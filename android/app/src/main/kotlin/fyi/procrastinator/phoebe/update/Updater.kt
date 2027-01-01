package fyi.procrastinator.phoebe.update

import android.app.Activity
import android.app.DownloadManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/**
 * Downloads a release with Android's download manager, which carries on when
 * the app is left, and installs it over this app. Android itself asks the user,
 * and refuses anything not signed with the same key.
 */
class Updater(private val activity: Activity) {
    private val main = Handler(Looper.getMainLooper())
    private val action = "${activity.packageName}.UPDATE_STATUS"
    private var pending: MethodChannel.Result? = null
    private var session = -1

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            // An earlier try that was replaced has nothing more to say.
            if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != session) return
            when (val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
                PackageInstaller.STATUS_PENDING_USER_ACTION ->
                    IntentCompat.getParcelableExtra(intent, Intent.EXTRA_INTENT, Intent::class.java)
                        ?.let { activity.startActivity(it) }
                PackageInstaller.STATUS_SUCCESS -> finish { it.success(true) }
                PackageInstaller.STATUS_FAILURE_ABORTED -> finish { it.success(false) }
                else -> finish { it.error("install", reason(status), null) }
            }
        }
    }

    init {
        ContextCompat.registerReceiver(activity, receiver, IntentFilter(action), ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    fun close() = activity.unregisterReceiver(receiver)

    fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "version" -> result.success(activity.packageManager.getPackageInfo(activity.packageName, 0).versionName)
            "download" -> try {
                result.success(download(call.argument<String>("url")!!, call.argument<String>("file")!!))
            } catch (e: Exception) {
                result.error("download", "Couldn't start the download. Try again.", null)
            }
            "progress" -> result.success(progress((call.arguments as Number).toLong()))
            "discard" -> {
                discard()
                result.success(null)
            }
            "install" -> {
                finish { it.success(false) }
                pending = result
                val apk = File(call.argument<String>("path")!!)
                val sha256 = call.argument<String>("sha256")!!
                Thread {
                    try {
                        if (digest(apk) != sha256) {
                            fail("The download was damaged. Try again.")
                        } else {
                            commit(apk)
                        }
                    } catch (e: Exception) {
                        fail("Couldn't open the download. Try again.")
                    }
                }.start()
            }
            else -> result.notImplemented()
        }
    }

    private val downloads get() = activity.getSystemService(DownloadManager::class.java)
    private val kept get() = activity.getSharedPreferences("update", Context.MODE_PRIVATE)

    /** The download of [file]: the one already here or under way, or a new one. */
    private fun download(url: String, file: String): Long {
        val old = kept.getLong("id", -1)
        if (old >= 0 && kept.getString("file", null) == file && progress(old)["error"] == null) return old
        discard()
        val request = DownloadManager.Request(Uri.parse(url))
            // Ghost gives a file's details, not the file, unless asked like this.
            .addRequestHeader("Accept", "application/octet-stream")
            .addRequestHeader("User-Agent", "Phoebe")
            .setTitle("Phoebe update")
            .setMimeType("application/vnd.android.package-archive")
            .setDestinationInExternalFilesDir(activity, "update", file)
        val id = downloads.enqueue(request)
        kept.edit().putLong("id", id).putString("file", file).apply()
        return id
    }

    /** How many bytes are here, then `path` once done or `error` if it failed. */
    private fun progress(id: Long): Map<String, Any?> {
        downloads.query(DownloadManager.Query().setFilterById(id)).use { c ->
            if (c == null || !c.moveToFirst()) return mapOf("bytes" to 0, "error" to "Download cancelled.")
            fun number(column: String) = c.getLong(c.getColumnIndexOrThrow(column))
            val bytes = number(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR).coerceAtLeast(0)
            return when (number(DownloadManager.COLUMN_STATUS).toInt()) {
                DownloadManager.STATUS_SUCCESSFUL -> {
                    val path = c.getString(c.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI))
                        ?.let { Uri.parse(it).path }
                    if (path != null && File(path).exists()) mapOf("bytes" to bytes, "path" to path)
                    else mapOf("bytes" to 0, "error" to "Couldn't find the download. Try again.")
                }
                DownloadManager.STATUS_FAILED -> mapOf(
                    "bytes" to bytes,
                    "error" to when (number(DownloadManager.COLUMN_REASON).toInt()) {
                        DownloadManager.ERROR_INSUFFICIENT_SPACE -> "Your phone is out of space."
                        else -> "Couldn't download the update. Check your internet and try again."
                    },
                )
                else -> mapOf("bytes" to bytes)
            }
        }
    }

    private fun discard() {
        val id = kept.getLong("id", -1)
        if (id >= 0) downloads.remove(id)
        kept.edit().clear().apply()
        activity.getExternalFilesDir("update")?.deleteRecursively()
    }

    private fun commit(apk: File) {
        val installer = activity.packageManager.packageInstaller
        // Left over from a question nobody answered.
        installer.mySessions.forEach { runCatching { installer.abandonSession(it.sessionId) } }
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        params.setSize(apk.length())
        val id = installer.createSession(params)
        installer.openSession(id).use { s ->
            s.openWrite("phoebe.apk", 0, apk.length()).use { out ->
                apk.inputStream().use { it.copyTo(out) }
                s.fsync(out)
            }
            val status = PendingIntent.getBroadcast(
                activity, id, Intent(action).setPackage(activity.packageName),
                // Android adds the status to it.
                PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (android.os.Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0),
            )
            main.post { session = id }
            s.commit(status.intentSender)
        }
    }

    private fun digest(f: File): String {
        val sha = MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buffer = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                sha.update(buffer, 0, n)
            }
        }
        return sha.digest().joinToString("") { "%02x".format(it) }
    }

    private fun reason(status: Int) = when (status) {
        PackageInstaller.STATUS_FAILURE_CONFLICT ->
            "This update can't replace the version of Phoebe you have."
        PackageInstaller.STATUS_FAILURE_INCOMPATIBLE -> "This update doesn't work on your phone."
        PackageInstaller.STATUS_FAILURE_STORAGE -> "Your phone is out of space."
        PackageInstaller.STATUS_FAILURE_BLOCKED -> "Your phone blocked the update. Check its security settings."
        else -> "Couldn't install the update. Try again."
    }

    private fun fail(message: String) = main.post { finish { it.error("install", message, null) } }

    private fun finish(answer: (MethodChannel.Result) -> Unit) {
        val r = pending ?: return
        pending = null
        answer(r)
    }
}
