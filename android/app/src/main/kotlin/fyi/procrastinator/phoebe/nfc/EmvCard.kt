package fyi.procrastinator.phoebe.nfc

import java.io.ByteArrayOutputStream
import java.security.SecureRandom

/**
 * Asks a contactless bank card who it is. It reads what every shop terminal
 * reads first and stops there: no amount, no payment.
 *
 * The full card number exists only inside [read]. Only its last 4 digits
 * leave, and nothing here may ever log a response.
 */
class EmvCard(private val send: (ByteArray) -> ByteArray) {
    class NotABankCard : Exception()

    private class App(val aid: ByteArray, val label: String, val priority: Int)

    /** last4, network, type (credit, debit, prepaid) and label; null if the chip does not say. */
    fun read(): Map<String, String?> {
        val apps = listed().ifEmpty { KNOWN.map { App(hex(it), "", 99) } }
        var sawApp = false
        for (app in apps.sortedBy { it.priority }) {
            val fci = ok(send(select(app.aid))) ?: continue
            sawApp = true
            val label = text(find(fci, 0x50)).ifEmpty { app.label }
            val number = cardNumber(find(fci, 0x9F38)) ?: continue
            val aid = app.aid.toHex()
            return mapOf(
                "last4" to number.takeLast(4),
                "network" to NETWORKS.entries.firstOrNull { aid.startsWith(it.key) }?.value,
                "type" to when {
                    label.contains("DEBIT", true) || aid.startsWith("A0000000043060") -> "debit"
                    label.contains("CREDIT", true) -> "credit"
                    label.contains("PREPAID", true) -> "prepaid"
                    else -> null
                },
                "label" to label.ifEmpty { null },
            )
        }
        if (!sawApp) throw NotABankCard()
        return mapOf("last4" to null)
    }

    /** The payment apps the card lists, credit and debit side by side on some. */
    private fun listed(): List<App> {
        val dir = ok(send(select("2PAY.SYS.DDF01".toByteArray()))) ?: return emptyList()
        return all(dir, 0x61).mapNotNull { e ->
            val aid = find(e, 0x4F) ?: return@mapNotNull null
            val p = (find(e, 0x87)?.firstOrNull()?.toInt() ?: 0) and 0x0F
            App(aid, text(find(e, 0x50)), if (p == 0) 98 else p)
        }
    }

    private fun cardNumber(pdol: ByteArray?): String? {
        val data = answers(pdol)
        val start = byteArrayOf(0x80.toByte(), 0xA8.toByte(), 0, 0, (data.size + 2).toByte(), 0x83.toByte(), data.size.toByte())
        val opened = ok(send(start + data + byteArrayOf(0)))
        if (opened != null) {
            number(opened)?.let { return it }
            // Where its records are: tag 94, or after 2 bytes in the short form.
            val afl = find(opened, 0x94)
                ?: find(opened, 0x80)?.let { if (it.size > 2) it.copyOfRange(2, it.size) else null }
            if (afl != null) {
                for (i in 0..afl.size - 4 step 4) {
                    val sfi = (afl[i].toInt() and 0xFF) shr 3
                    for (r in (afl[i + 1].toInt() and 0xFF)..(afl[i + 2].toInt() and 0xFF)) {
                        record(sfi, r)?.let { number(it) }?.let { return it }
                    }
                }
                return null
            }
        }
        // Some cards refuse the question above but still show their records.
        for (sfi in 1..3) for (r in 1..4) record(sfi, r)?.let { number(it) }?.let { return it }
        return null
    }

    private fun record(sfi: Int, r: Int): ByteArray? =
        ok(send(byteArrayOf(0, 0xB2.toByte(), r.toByte(), ((sfi shl 3) or 4).toByte(), 0)))

    /** From tag 5A, or the start of the "track 2" copy up to its separator. */
    private fun number(d: ByteArray): String? {
        find(d, 0x5A)?.let { return digits(it.toHex().trimEnd('F')) }
        for (tag in intArrayOf(0x57, 0x9F6B)) {
            val t = find(d, tag)?.toHex() ?: continue
            if (t.contains('D')) return digits(t.substringBefore('D'))
        }
        return null
    }

    private fun digits(s: String): String? = s.takeIf { it.length in 12..19 && it.all(Char::isDigit) }

    /** What the card wants to know about the terminal: India, rupees, amount zero. */
    private fun answers(pdol: ByteArray?): ByteArray {
        val out = ByteArrayOutputStream()
        if (pdol == null) return ByteArray(0)
        var i = 0
        while (i < pdol.size) {
            var tag = pdol[i++].toInt() and 0xFF
            if (tag and 0x1F == 0x1F && i < pdol.size) tag = (tag shl 8) or (pdol[i++].toInt() and 0xFF)
            if (i >= pdol.size) break
            val size = pdol[i++].toInt() and 0xFF
            val v = when (tag) {
                0x9F66 -> hex("B6004000")
                0x9F1A, 0x5F2A -> hex("0356")
                0x9F35 -> hex("22")
                0x9A -> hex(java.text.SimpleDateFormat("yyMMdd", java.util.Locale.ROOT).format(java.util.Date()))
                0x9F37 -> ByteArray(size).also { SecureRandom().nextBytes(it) }
                else -> ByteArray(0)
            }
            out.write(v.copyOf(size))
        }
        return out.toByteArray()
    }

    private fun select(name: ByteArray) =
        byteArrayOf(0, 0xA4.toByte(), 4, 0, name.size.toByte()) + name + byteArrayOf(0)

    /** The answer without its status, or null if the card said no. */
    private fun ok(r: ByteArray): ByteArray? {
        val n = r.size
        if (n < 2 || r[n - 2] != 0x90.toByte() || r[n - 1] != 0.toByte()) return null
        return r.copyOf(n - 2)
    }

    private fun find(d: ByteArray, tag: Int): ByteArray? = all(d, tag).firstOrNull()

    /** Every value of [tag], at any depth. Broken data ends the search. */
    private fun all(d: ByteArray, tag: Int): List<ByteArray> {
        val out = mutableListOf<ByteArray>()
        var i = 0
        while (i < d.size) {
            val first = d[i++].toInt() and 0xFF
            if (first == 0 || first == 0xFF) continue
            var t = first
            if (first and 0x1F == 0x1F) {
                do {
                    if (i >= d.size) return out
                    t = (t shl 8) or (d[i].toInt() and 0xFF)
                } while (d[i++].toInt() and 0x80 != 0)
            }
            if (i >= d.size) return out
            var len = d[i++].toInt() and 0xFF
            if (len and 0x80 != 0) {
                val more = len and 0x7F
                if (more > 2 || i + more > d.size) return out
                len = 0
                repeat(more) { len = (len shl 8) or (d[i++].toInt() and 0xFF) }
            }
            if (i + len > d.size) return out
            val v = d.copyOfRange(i, i + len)
            if (t == tag) out += v
            if (first and 0x20 != 0) out += all(v, tag)
            i += len
        }
        return out
    }

    private fun text(b: ByteArray?) =
        b?.filter { it in 0x20..0x7E }?.map { it.toInt().toChar() }?.joinToString("")?.trim() ?: ""

    private fun ByteArray.toHex() = joinToString("") { "%02X".format(it) }
    private fun hex(s: String) = ByteArray(s.length / 2) { s.substring(it * 2, it * 2 + 2).toInt(16).toByte() }

    private companion object {
        /** Asked one by one when a card gives no list. */
        val KNOWN = listOf(
            "A0000000031010", "A0000000041010", "A0000005241010", "A0000000043060", "A00000002501", "A0000001523010",
        )
        val NETWORKS = mapOf(
            "A000000003" to "visa", "A000000004" to "mastercard", "A000000524" to "rupay",
            "A000000025" to "amex", "A000000152" to "diners",
        )
    }
}
