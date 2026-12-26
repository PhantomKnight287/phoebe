package fyi.procrastinator.phoebe.backup

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.io.File
import java.io.InputStream
import java.security.MessageDigest
import java.util.concurrent.TimeUnit

/**
 * Saves the finished backup (`backup.ready`, made and checked by Dart, see
 * lib/data/backup) to the file the user created, and reads it back.
 * Dart sees the outcome in `backup_last.json` or `backup_problem.txt`.
 */
object BackupCopy {
    private const val PREFS = "backup"
    private const val WORK = "backup_copy"
    private const val FLAGS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun target(c: Context): String? = prefs(c).getString("name", null)

    /** Whether the place lets Phoebe write there again later. */
    fun lasts(c: Context): Boolean = prefs(c).getBoolean("lasts", false)

    fun setTarget(c: Context, uri: Uri, name: String) {
        val before = prefs(c).getString("uri", null)
        val lasts = try {
            c.contentResolver.takePersistableUriPermission(uri, FLAGS)
            true
        } catch (e: SecurityException) {
            false
        }
        prefs(c).edit().putString("uri", uri.toString()).putString("name", name).putBoolean("lasts", lasts).commit()
        if (before != null && before != uri.toString()) release(c, before)
        schedule(c)
    }

    /** Phoebe forgets the file; the file itself stays where it is. */
    fun forget(c: Context) {
        prefs(c).getString("uri", null)?.let { release(c, it) }
        prefs(c).edit().clear().commit()
        WorkManager.getInstance(c).cancelUniqueWork(WORK)
    }

    private fun release(c: Context, uri: String) {
        try {
            c.contentResolver.releasePersistableUriPermission(Uri.parse(uri), FLAGS)
        } catch (e: SecurityException) {
            // Was never kept.
        }
    }

    fun schedule(c: Context) {
        if (target(c) == null) return
        WorkManager.getInstance(c).enqueueUniquePeriodicWork(
            WORK,
            ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<BackupCopyWorker>(6, TimeUnit.HOURS).build(),
        )
    }

    /** True if there was nothing to do or it is saved. */
    @Synchronized
    fun run(c: Context): Boolean {
        val ready = File(c.filesDir, "backup.ready")
        val problem = File(c.filesDir, "backup_problem.txt")
        if (!ready.exists()) return true
        val uri = prefs(c).getString("uri", null)?.let(Uri::parse) ?: return true
        try {
            // "wt" cuts off what was there; without it a longer old file would
            // leave its tail behind.
            val out = c.contentResolver.openOutputStream(uri, "wt") ?: throw IllegalStateException("no stream")
            out.use { o -> ready.inputStream().use { it.copyTo(o) } }
            val saved = c.contentResolver.openInputStream(uri)?.use(::hash)
            if (!hash(ready).contentEquals(saved)) throw IllegalStateException("not the same when read back")
        } catch (e: Exception) {
            problem.writeText("The backup could not be saved there. Phoebe will try again.")
            return false
        }
        File(c.filesDir, "backup.ready.json").renameTo(File(c.filesDir, "backup_last.json"))
        ready.delete()
        problem.delete()
        return true
    }

    private fun hash(f: File) = f.inputStream().use(::hash)

    private fun hash(i: InputStream): ByteArray {
        val d = MessageDigest.getInstance("SHA-256")
        val b = ByteArray(1 shl 16)
        while (true) {
            val n = i.read(b)
            if (n < 0) return d.digest()
            d.update(b, 0, n)
        }
    }
}

class BackupCopyWorker(c: Context, p: WorkerParameters) : Worker(c, p) {
    // A failure waits for the next round; Phoebe also tries when it is opened.
    override fun doWork(): Result {
        BackupCopy.run(applicationContext)
        return Result.success()
    }
}
