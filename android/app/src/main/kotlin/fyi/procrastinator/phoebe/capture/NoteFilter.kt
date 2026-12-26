package fyi.procrastinator.phoebe.capture

/** Which notifications are kept. Plain Kotlin, so it can be tested anywhere. */
object NoteFilter {
    /** Payment apps, by package. No others are ever read. */
    val APPS = linkedMapOf(
        "com.google.android.apps.nbu.paisa.user" to "Google Pay",
        "com.phonepe.app" to "PhonePe",
        "net.one97.paytm" to "Paytm",
        "com.hdfcbank.android.now" to "HDFC Bank",
        "com.snapwork.hdfc" to "HDFC Bank (old app)",
        "com.hdfcbank.payzapp" to "PayZapp",
        "com.axis.mobile" to "Axis Bank",
        "cards.scapia.android" to "Scapia",
        "com.samsung.android.spay" to "Samsung Wallet",
        "com.dreamplug.androidapp" to "CRED",
        "in.org.npci.upiapp" to "BHIM",
    )

    private val amount = Regex("(₹|\\bRs\\.?|\\bINR)\\s?\\d", RegexOption.IGNORE_CASE)
    private val moved = Regex(
        "\\b(paid|sent|received|debited|credited|spent|charged|payment|transaction|txn|refund(ed)?|transferred)\\b",
        RegexOption.IGNORE_CASE,
    )
    private val secret = Regex("\\b(otp|one[- ]time password|verification code)\\b", RegexOption.IGNORE_CASE)

    fun keeps(title: String, body: String): Boolean {
        val all = "$title\n$body"
        return amount.containsMatchIn(all) && moved.containsMatchIn(all) && !secret.containsMatchIn(all)
    }

    /** The fullest wording among what a notification carries. */
    fun fullest(vararg texts: CharSequence?): String =
        texts.mapNotNull { it?.toString()?.trim() }.maxByOrNull { it.length }.orEmpty()

    /**
     * Apps post the same notification again while they update it. Remembers
     * the last few for two minutes.
     */
    class Repeats(private val windowMs: Long = 2 * 60 * 1000) {
        private val seen = LinkedHashMap<String, Long>()

        @Synchronized
        fun isRepeat(app: String, title: String, body: String, at: Long): Boolean {
            seen.values.removeAll { at - it > windowMs }
            val key = "$app\n$title\n$body".replace(Regex("\\s+"), " ")
            if (key in seen) return true
            seen[key] = at
            return false
        }
    }
}
