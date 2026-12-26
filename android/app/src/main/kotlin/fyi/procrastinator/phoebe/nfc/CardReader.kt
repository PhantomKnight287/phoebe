package fyi.procrastinator.phoebe.nfc

import android.app.Activity
import android.nfc.NfcAdapter
import android.nfc.TagLostException
import android.nfc.tech.IsoDep
import android.util.Log
import java.io.IOException

/** Listens for a card held to the phone while the app is open. */
class CardReader(private val activity: Activity, private val onResult: (Map<String, String?>) -> Unit) {
    private val nfc: NfcAdapter? = NfcAdapter.getDefaultAdapter(activity)

    fun start(): String {
        val a = nfc ?: return "none"
        if (!a.isEnabled) return "off"
        a.enableReaderMode(
            activity,
            { tag -> onResult(read(IsoDep.get(tag))) },
            NfcAdapter.FLAG_READER_NFC_A or NfcAdapter.FLAG_READER_NFC_B or NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK or
                NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS, // A card in the phone's case would beep all day.
            null,
        )
        return "ready"
    }

    fun stop() {
        nfc?.disableReaderMode(activity)
    }

    private fun read(card: IsoDep?): Map<String, String?> {
        if (card == null) return mapOf("error" to "not_a_card")
        var chip: EmvCard? = null
        val found = try {
            card.use {
                it.connect()
                it.timeout = 3000
                EmvCard(it::transceive).also { c -> chip = c }.read()
            }
        } catch (e: EmvCard.NotABankCard) {
            mapOf("error" to "not_a_card")
        } catch (e: TagLostException) {
            mapOf("error" to "moved")
        } catch (e: IOException) {
            mapOf("error" to "moved")
        } catch (e: Exception) {
            // The kind only: a message could quote what the card sent.
            mapOf("error" to "failed", "detail" to e.javaClass.simpleName)
        }
        // Status codes, field names and sizes only (see EmvCard.steps).
        val steps = chip?.steps.orEmpty()
        steps.forEach { Log.i("PhoebeNfc", it) }
        return found + ("steps" to steps.joinToString("\n"))
    }
}
