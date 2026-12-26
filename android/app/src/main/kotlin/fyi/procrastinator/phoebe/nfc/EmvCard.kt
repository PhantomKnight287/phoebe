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

    /**
     * What was asked, the card's status code, and which fields came back with
     * their sizes. Never a value, so it is safe to show and to log.
     */
    val steps = mutableListOf<String>()

    private class App(val aid: ByteArray, val label: String, val priority: Int)

    /** last4, network, type (credit, debit, prepaid) and label; null if the chip does not say. */
    fun read(): Map<String, String?> {
        val apps = listed().ifEmpty { KNOWN.map { App(hex(it), "", 99) } }
        var sawApp = false
        for (app in apps.sortedBy { it.priority }) {
            val fci = ask("app ${app.aid.toHex()}", select(app.aid)) ?: continue
            sawApp = true
            val label = text(find(fci, 0x50)).ifEmpty { app.label }
            val number = cardNumber(app.aid, find(fci, 0x9F38)) ?: continue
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
                "memory" to memory(fci, number).joinToString("\n"),
            )
        }
        if (!sawApp) throw NotABankCard()
        return mapOf("last4" to null)
    }

    /**
     * What the card remembers: its balance and past payments, if it shows
     * them. For the screen only, never the log. Anything holding the card
     * number is left out.
     */
    private fun memory(fci: ByteArray, number: String): List<String> {
        val out = mutableListOf<String>()
        fun shown(d: ByteArray) = d.toHex().let { if (number in it) "left out, has the card number" else it }
        for ((tag, name) in BALANCES) {
            val d = data(tag) ?: continue
            out += "$name: " + (find(d, tag)?.let { shown(it) } ?: shown(d))
        }
        find(fci, 0xDF07)?.let { out += "Services DF07: ${shown(it)}" }
        // 9F4D: which file the log is in, and how many entries it can hold.
        val log = find(fci, 0x9F4D)
        if (log == null || log.size != 2) return out + "Log: the card names none"
        val file = log[0].toInt() and 0xFF
        val most = log[1].toInt() and 0xFF
        val format = data(0x9F4F)?.let { find(it, 0x9F4F) ?: it }
        out += "Log: file $file, up to $most entries, " + (format?.let { "format ${wanted(it)}" } ?: "no format given")
        if (file !in 1..30) return out
        for (r in 1..minOf(most, 30)) {
            val d = record(file, r)
            if (d == null) {
                if (r == 1) out += "Log: not readable or empty"
                break
            }
            out += "$r: " + if (number in d.toHex()) shown(d) else entry(d, format)
        }
        return out
    }

    private fun data(tag: Int): ByteArray? =
        ask("data %X".format(tag), byteArrayOf(0x80.toByte(), 0xCA.toByte(), (tag shr 8).toByte(), tag.toByte(), 0))

    /** One log entry, laid out as the card's [format] says. */
    private fun entry(d: ByteArray, format: ByteArray?): String {
        val fields = format?.let { asked(it) } ?: return d.toHex()
        if (fields.sumOf { it.second } != d.size) return d.toHex()
        var i = 0
        return fields.joinToString("  ") { (tag, size) ->
            val v = d.copyOfRange(i, i + size).toHex()
            i += size
            when (tag) {
                0x9A -> "20${v.chunked(2).joinToString("-")}"
                0x9F21 -> v.chunked(2).joinToString(":")
                0x9F02 -> "amount " + (v.toLongOrNull()?.let { "%d.%02d".format(it / 100, it % 100) } ?: v)
                else -> "%X=".format(tag) + v
            }
        }
    }

    /** The payment apps the card lists, credit and debit side by side on some. */
    private fun listed(): List<App> {
        val dir = ask("list", select("2PAY.SYS.DDF01".toByteArray())) ?: return emptyList()
        return all(dir, 0x61).mapNotNull { e ->
            val aid = find(e, 0x4F) ?: return@mapNotNull null
            val p = (find(e, 0x87)?.firstOrNull()?.toInt() ?: 0) and 0x0F
            App(aid, text(find(e, 0x50)), if (p == 0) 98 else p)
        }
    }

    private fun cardNumber(aid: ByteArray, pdol: ByteArray?): String? {
        steps += "wants " + (pdol?.let { wanted(it) } ?: "nothing")
        // Cards differ in which kind of terminal they talk to.
        for ((i, terminal) in TERMINALS.withIndex()) {
            if (i > 0) {
                // Only worth asking again if the card looks at what differs.
                if (pdol == null || terminal.keys.none { it in tags(pdol) }) break
                ask("app again", select(aid)) ?: break
            }
            open(pdol, i + 1, terminal)?.let { return it }
        }
        // Some cards refuse the question above but still show their records.
        ask("app again", select(aid))
        for (sfi in 1..10) for (r in 1..6) {
            val d = record(sfi, r) ?: break
            number(d)?.let { return it }
        }
        return null
    }

    private fun open(pdol: ByteArray?, attempt: Int, terminal: Map<Int, String>): String? {
        val data = answers(pdol, terminal)
        val start = byteArrayOf(0x80.toByte(), 0xA8.toByte(), 0, 0, (data.size + 2).toByte(), 0x83.toByte(), data.size.toByte())
        val opened = ask("open as terminal $attempt", start + data + byteArrayOf(0))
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
            }
        }
        return null
    }

    private fun record(sfi: Int, r: Int): ByteArray? =
        ask("record $sfi.$r", byteArrayOf(0, 0xB2.toByte(), r.toByte(), ((sfi shl 3) or 4).toByte(), 0))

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
    private fun answers(pdol: ByteArray?, terminal: Map<Int, String>): ByteArray {
        val out = ByteArrayOutputStream()
        if (pdol == null) return ByteArray(0)
        for ((tag, size) in asked(pdol)) {
            val now = java.util.Date()
            fun clock(f: String) = hex(java.text.SimpleDateFormat(f, java.util.Locale.ROOT).format(now))
            val v = when {
                tag in terminal -> hex(terminal.getValue(tag))
                tag == 0x9A -> clock("yyMMdd")
                tag == 0x9F21 -> clock("HHmmss")
                tag == 0x9F37 -> ByteArray(size).also { SecureRandom().nextBytes(it) }
                else -> STANDARD[tag]?.let { hex(it) } ?: ByteArray(0)
            }
            out.write(v.copyOf(size))
        }
        return out.toByteArray()
    }

    private fun select(name: ByteArray) =
        byteArrayOf(0, 0xA4.toByte(), 4, 0, name.size.toByte()) + name + byteArrayOf(0)

    /** Sends [cmd], doing what the card asks for with 61 (more) and 6C (other size). */
    private fun ask(name: String, cmd: ByteArray): ByteArray? {
        var r = send(cmd)
        fun sw(i: Int) = if (r.size >= 2) r[r.size - 2 + i].toInt() and 0xFF else 0
        if (sw(0) == 0x6C) r = send(cmd.copyOf(cmd.size - 1) + byteArrayOf(sw(1).toByte()))
        var body = ByteArray(0)
        while (sw(0) == 0x61 && body.size < 4096) {
            body += r.copyOf(r.size - 2)
            r = send(byteArrayOf(0, 0xC0.toByte(), 0, 0, sw(1).toByte()))
        }
        val d = ok(r)?.let { body + it }
        steps += "$name: %02X%02X".format(sw(0), sw(1)) + (d?.let { " " + fields(it) } ?: "")
        return d
    }

    /** "77[82(2) 94(8)]": tags and sizes only. */
    private fun fields(d: ByteArray): String {
        val out = mutableListOf<String>()
        walk(d) { tag, v, group -> out += "%X".format(tag) + if (group) "[${fields(v)}]" else "(${v.size})" }
        return out.joinToString(" ")
    }

    /** The tags a card asks about, with the size it wants for each. */
    private fun asked(pdol: ByteArray): List<Pair<Int, Int>> {
        val out = mutableListOf<Pair<Int, Int>>()
        var i = 0
        while (i < pdol.size) {
            var tag = pdol[i++].toInt() and 0xFF
            if (tag and 0x1F == 0x1F && i < pdol.size) tag = (tag shl 8) or (pdol[i++].toInt() and 0xFF)
            if (i < pdol.size) out += tag to (pdol[i++].toInt() and 0xFF)
        }
        return out
    }

    private fun tags(pdol: ByteArray) = asked(pdol).map { it.first }

    private fun wanted(pdol: ByteArray) = asked(pdol).joinToString(" ") { "%X(%d)".format(it.first, it.second) }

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
        walk(d) { t, v, group ->
            if (t == tag) out += v
            if (group) out += all(v, tag)
        }
        return out
    }

    private fun walk(d: ByteArray, each: (Int, ByteArray, Boolean) -> Unit) {
        var i = 0
        while (i < d.size) {
            val first = d[i++].toInt() and 0xFF
            if (first == 0 || first == 0xFF) continue
            var t = first
            if (first and 0x1F == 0x1F) {
                do {
                    if (i >= d.size) return
                    t = (t shl 8) or (d[i].toInt() and 0xFF)
                } while (d[i++].toInt() and 0x80 != 0)
            }
            if (i >= d.size) return
            var len = d[i++].toInt() and 0xFF
            if (len and 0x80 != 0) {
                val more = len and 0x7F
                if (more > 2 || i + more > d.size) return
                len = 0
                repeat(more) { len = (len shl 8) or (d[i++].toInt() and 0xFF) }
            }
            if (i + len > d.size) return
            each(t, d.copyOfRange(i, i + len), first and 0x20 != 0)
            i += len
        }
    }

    private fun text(b: ByteArray?) =
        b?.filter { it in 0x20..0x7E }?.map { it.toInt().toChar() }?.joinToString("")?.trim() ?: ""

    private fun ByteArray.toHex() = joinToString("") { "%02X".format(it) }
    private fun hex(s: String) = ByteArray(s.length / 2) { s.substring(it * 2, it * 2 + 2).toInt(16).toByte() }

    private companion object {
        /** Where cards keep an offline balance; which one varies. */
        val BALANCES = listOf(0x9F50 to "Balance 9F50", 0x9F79 to "Balance 9F79", 0x9F5D to "Balance 9F5D")

        /** A plain Indian shop terminal, as EMV Book 4 writes these fields. */
        val STANDARD = mapOf(
            0x9F1A to "0356", 0x5F2A to "0356", // India, rupees
            0x9F35 to "22", // attended, online and offline
            0x9F15 to "5411", // a grocery shop
            0x9F09 to "0002",
            0x9F1C to "3030303030303031",
        )

        /**
         * Terminals to be, in turn: 9F66 for Visa, 9F33 and 9F40 (what the
         * terminal can do) and DF3A, RuPay's extension of 9F40, for RuPay.
         * No public source gives DF3A's bits, so its values are experiments.
         */
        val TERMINALS = listOf(
            mapOf(0x9F66 to "B6004000", 0x9F33 to "E0F8C8", 0x9F40 to "6000F0A001", 0xDF3A to "0000000000"),
            mapOf(0x9F66 to "27004000", 0x9F33 to "E0F8C8", 0x9F40 to "FF80F0A001", 0xDF3A to "8000000000"),
            mapOf(0x9F66 to "F0204000", 0x9F33 to "0008C8", 0x9F40 to "6000F0A001", 0xDF3A to "0000000000"),
            mapOf(0x9F33 to "E0F8C8", 0x9F40 to "FF80F0A001", 0xDF3A to "4000000000"),
            mapOf(0x9F33 to "E0F8C8", 0x9F40 to "FF80F0A001", 0xDF3A to "FFFFFFFFFF"),
        )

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
