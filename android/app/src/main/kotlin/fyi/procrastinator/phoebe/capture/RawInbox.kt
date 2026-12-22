package fyi.procrastinator.phoebe.capture

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.io.File

/**
 * Plain SQLite queue in app-private storage (plan §2). Kotlin only appends;
 * Dart (`lib/platform/raw_inbox_sqlite.dart`) copies rows into the encrypted
 * database and deletes them within seconds. Keep the schema identical to
 * `SqliteRawInbox.schema` in Dart.
 */
object RawInbox {
    const val FILE_NAME = "raw_inbox.db"

    private const val SCHEMA = """
CREATE TABLE IF NOT EXISTS raw_inbox (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  source TEXT NOT NULL,
  origin TEXT NOT NULL,
  received_at INTEGER NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL
)"""

    @Synchronized
    private fun open(context: Context): SQLiteDatabase {
        val db = SQLiteDatabase.openOrCreateDatabase(File(context.filesDir, FILE_NAME), null)
        db.enableWriteAheadLogging()
        db.execSQL(SCHEMA)
        return db
    }

    fun insert(context: Context, source: String, origin: String, receivedAt: Long, body: String, title: String = "") {
        insertAll(context, listOf(Row(source, origin, receivedAt, title, body)))
    }

    data class Row(val source: String, val origin: String, val receivedAt: Long, val title: String, val body: String)

    @Synchronized
    fun insertAll(context: Context, rows: List<Row>) {
        if (rows.isEmpty()) return
        val db = open(context)
        try {
            db.beginTransaction()
            try {
                for (r in rows) {
                    db.insertOrThrow("raw_inbox", null, ContentValues().apply {
                        put("source", r.source)
                        put("origin", r.origin)
                        put("received_at", r.receivedAt)
                        put("title", r.title)
                        put("body", r.body)
                    })
                }
                db.setTransactionSuccessful()
            } finally {
                db.endTransaction()
            }
        } finally {
            db.close()
        }
    }
}
