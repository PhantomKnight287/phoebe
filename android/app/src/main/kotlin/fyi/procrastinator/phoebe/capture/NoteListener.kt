package fyi.procrastinator.phoebe.capture

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import androidx.core.app.NotificationManagerCompat

/**
 * Keeps payment notifications of the apps the user switched on (plan §5.1).
 * Like SMS capture: store it, wake Dart, understand nothing here.
 */
class NoteListener : NotificationListenerService() {
    private val repeats = NoteFilter.Repeats()

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val n = sbn?.notification ?: return
        val app = sbn.packageName
        if (app !in NoteSettings.on(this)) return
        if (n.flags and (Notification.FLAG_GROUP_SUMMARY or Notification.FLAG_ONGOING_EVENT) != 0) return
        try {
            val e = n.extras
            val title = e.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
            val body = NoteFilter.fullest(
                e.getCharSequence(Notification.EXTRA_BIG_TEXT),
                e.getCharSequence(Notification.EXTRA_TEXT),
                e.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.joinToString("\n"),
            )
            if (!NoteFilter.keeps(title, body) || repeats.isRepeat(app, title, body, sbn.postTime)) return
            RawInbox.insert(this, "notification", app, sbn.postTime, body, title)
            InboxWork.enqueue(this)
        } catch (ex: Exception) {
            // The kind only: the message could quote the notification.
            Log.e("PhoebeNotes", "capture failed: ${ex.javaClass.simpleName}")
        }
    }

    override fun onListenerDisconnected() {
        requestRebind(ComponentName(this, NoteListener::class.java))
    }
}

object NoteSettings {
    private const val KEY = "note_apps"
    private fun prefs(c: Context) = c.getSharedPreferences(SmsFilter.PREFS, Context.MODE_PRIVATE)

    fun on(c: Context): Set<String> = prefs(c).getStringSet(KEY, emptySet()).orEmpty()

    fun set(c: Context, app: String, on: Boolean) {
        if (app !in NoteFilter.APPS) return
        val now = on(c)
        prefs(c).edit().putStringSet(KEY, if (on) now + app else now - app).apply()
    }

    fun allowed(c: Context) = c.packageName in NotificationManagerCompat.getEnabledListenerPackages(c)

    /** The payment apps on this phone: package, name and whether it is on. */
    fun installed(c: Context): List<Map<String, Any>> = NoteFilter.APPS.filterKeys {
        try {
            c.packageManager.getPackageInfo(it, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }.map { (id, name) -> mapOf("id" to id, "name" to name, "on" to (id in on(c))) }

    fun openSettings(c: Context) {
        val one = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
            Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
            ComponentName(c, NoteListener::class.java).flattenToString(),
        )
        c.startActivity(
            if (one.resolveActivity(c.packageManager) != null) one else Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS),
        )
    }
}
