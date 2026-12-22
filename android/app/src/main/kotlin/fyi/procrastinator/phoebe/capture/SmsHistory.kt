package fyi.procrastinator.phoebe.capture

import android.content.Context
import android.net.Uri

/**
 * Historical import (plan §5.2): reads the SMS inbox after a cursor id,
 * keeps bank-style senders, and appends them to the raw inbox. Returns how
 * many rows were queued and the highest id seen, which Dart stores in
 * `sync_state` as the next cursor.
 */
object SmsHistory {
    fun import(context: Context, afterId: Long): Map<String, Long> {
        var maxId = afterId
        var imported = 0L
        val batch = ArrayList<RawInbox.Row>(200)
        context.contentResolver.query(
            Uri.parse("content://sms/inbox"),
            arrayOf("_id", "address", "body", "date", "date_sent"),
            "_id > ?",
            arrayOf(afterId.toString()),
            "_id ASC",
        )?.use { c ->
            val iId = c.getColumnIndexOrThrow("_id")
            val iAddr = c.getColumnIndexOrThrow("address")
            val iBody = c.getColumnIndexOrThrow("body")
            val iDate = c.getColumnIndexOrThrow("date")
            val iSent = c.getColumnIndexOrThrow("date_sent")
            while (c.moveToNext()) {
                val id = c.getLong(iId)
                if (id > maxId) maxId = id
                val sender = c.getString(iAddr)
                if (!SmsFilter.accepts(context, sender)) continue
                val sent = c.getLong(iSent)
                batch.add(
                    RawInbox.Row(
                        source = "sms",
                        origin = sender,
                        receivedAt = if (sent > 0) sent else c.getLong(iDate),
                        title = "",
                        body = c.getString(iBody) ?: "",
                    ),
                )
                if (batch.size >= 200) {
                    RawInbox.insertAll(context, batch)
                    imported += batch.size
                    batch.clear()
                }
            }
        }
        RawInbox.insertAll(context, batch)
        imported += batch.size
        return mapOf("imported" to imported, "maxId" to maxId)
    }
}
