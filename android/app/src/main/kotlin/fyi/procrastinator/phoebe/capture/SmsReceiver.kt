package fyi.procrastinator.phoebe.capture

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.util.Log

/**
 * Captures incoming SMS (plan §5.2). Dumb and durable: concatenate the parts
 * of a multipart message, store it in the raw inbox, wake Dart. No parsing.
 *
 * The timestamp is the message's sent time (SmsMessage.timestampMillis),
 * which the SMS provider stores as `date_sent`; the historical import uses
 * the same field, so both paths produce the same content hash in Dart.
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val pending = goAsync()
        Thread {
            try {
                val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return@Thread
                val rows = parts.filterNotNull()
                    .groupBy { it.displayOriginatingAddress ?: it.originatingAddress ?: "" }
                    .filter { (sender, _) -> SmsFilter.accepts(context, sender) }
                    .map { (sender, msgs) ->
                        RawInbox.Row(
                            source = "sms",
                            origin = sender,
                            receivedAt = msgs.first().timestampMillis,
                            title = "",
                            body = msgs.joinToString("") { it.displayMessageBody ?: it.messageBody ?: "" },
                        )
                    }
                if (rows.isNotEmpty()) {
                    RawInbox.insertAll(context, rows)
                    InboxWork.enqueue(context)
                }
            } catch (e: Exception) {
                // Never crash the receiver; the historical import can recover the message.
                Log.e("PhoebeSms", "capture failed", e)
            } finally {
                pending.finish()
            }
        }.start()
    }
}
