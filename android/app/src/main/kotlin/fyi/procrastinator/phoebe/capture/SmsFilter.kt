package fyi.procrastinator.phoebe.capture

import android.content.Context

/**
 * Which SMS senders are captured (plan §5.2): bank-style ids such as
 * `AX-HDFCBK` (optionally with a suffix like `-S`), plus senders the user
 * adds in Settings. Personal messages are never stored.
 */
object SmsFilter {
    private val bankStyle = Regex("^[A-Z]{2}-[A-Z0-9]{6}")
    const val PREFS = "phoebe_capture"
    const val EXTRA_SENDERS = "extra_sms_senders"

    fun accepts(context: Context, sender: String?): Boolean {
        if (sender.isNullOrBlank()) return false
        val s = sender.trim().uppercase()
        if (bankStyle.containsMatchIn(s)) return true
        val extra = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getStringSet(EXTRA_SENDERS, emptySet()) ?: emptySet()
        return extra.any { it.trim().uppercase() == s }
    }
}
