package fyi.procrastinator.phoebe

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.view.WindowManager
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import fyi.procrastinator.phoebe.backup.BackupCopy
import fyi.procrastinator.phoebe.capture.NoteSettings
import fyi.procrastinator.phoebe.capture.SmsHistory
import fyi.procrastinator.phoebe.nfc.CardReader
import fyi.procrastinator.phoebe.update.Updater
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// FlutterFragmentActivity (not FlutterActivity) is required by local_auth.
class MainActivity : FlutterFragmentActivity() {
    private val appChannel = "fyi.procrastinator.phoebe/app"
    private val smsChannel = "fyi.procrastinator.phoebe/sms"
    private var allowScreenshots = false
    private var pendingPermission: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    private val smsPermissions = arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS)

    private var pendingFile: MethodChannel.Result? = null

    /// The open picker is for a picture: hand back its bytes, not text.
    private var pendingIsImage = false

    // Android's document picker; no storage permission or plugin needed.
    private val fileLauncher =
        registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
            val result = pendingFile ?: return@registerForActivityResult
            val isImage = pendingIsImage
            pendingFile = null
            if (uri == null) {
                result.success(null)
                return@registerForActivityResult
            }
            Thread {
                try {
                    val content: Any? = contentResolver.openInputStream(uri)?.use { input ->
                        val bytes = input.readBytes()
                        if (bytes.size > 20 * 1024 * 1024) throw IllegalStateException("File is larger than 20 MB")
                        if (isImage) bytes else String(bytes, Charsets.UTF_8)
                    }
                    main.post { result.success(content) }
                } catch (e: Exception) {
                    main.post { result.error("read", e.message, null) }
                }
            }.start()
        }

    /// What to write once the user has chosen where.
    private var pendingSave: Pair<MethodChannel.Result, ByteArray>? = null
    private val saveLauncher =
        registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { done ->
            val (result, bytes) = pendingSave ?: return@registerForActivityResult
            pendingSave = null
            val uri = done.data?.data
            if (done.resultCode != RESULT_OK || uri == null) {
                result.success(false)
                return@registerForActivityResult
            }
            Thread {
                try {
                    contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes) }
                    main.post { result.success(true) }
                } catch (e: Exception) {
                    main.post { result.error("write", "The file could not be saved there", null) }
                }
            }.start()
        }

    private var pendingPlace: MethodChannel.Result? = null
    private val placeLauncher =
        registerForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri ->
            val result = pendingPlace ?: return@registerForActivityResult
            pendingPlace = null
            if (uri != null) {
                val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { if (it.moveToFirst()) it.getString(0) else null }
                BackupCopy.setTarget(applicationContext, uri, name ?: "Phoebe backup")
            }
            result.success(uri != null)
        }

    /// Where a picked backup is copied to, while its picker is open.
    private var pendingBackup: Pair<MethodChannel.Result, String>? = null
    private val backupLauncher =
        registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
            val (result, to) = pendingBackup ?: return@registerForActivityResult
            pendingBackup = null
            if (uri == null) {
                result.success(false)
                return@registerForActivityResult
            }
            Thread {
                try {
                    contentResolver.openInputStream(uri)!!.use { i -> File(to).outputStream().use { i.copyTo(it) } }
                    main.post { result.success(true) }
                } catch (e: Exception) {
                    main.post { result.error("read", "The file could not be read", null) }
                }
            }.start()
        }

    private fun onBackupCall(call: io.flutter.plugin.common.MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "place" -> result.success(BackupCopy.target(this))
            "placeLasts" -> result.success(BackupCopy.lasts(this))
            "choosePlace" -> {
                if (pendingPlace != null) return result.error("busy", "Already choosing", null)
                pendingPlace = result
                placeLauncher.launch("Phoebe backup.db")
            }
            "save" -> Thread {
                val ok = BackupCopy.run(applicationContext)
                main.post { result.success(ok) }
            }.start()
            "pick" -> {
                if (pendingBackup != null) return result.error("busy", "Already choosing", null)
                pendingBackup = result to call.arguments as String
                backupLauncher.launch(arrayOf("*/*"))
            }
            "forget" -> {
                BackupCopy.forget(this)
                result.success(null)
            }
            "restart" -> {
                val open = packageManager.getLaunchIntentForPackage(packageName)!!
                startActivity(Intent.makeRestartActivityTask(open.component))
                // Every isolate must go: the database file is about to change.
                Runtime.getRuntime().exit(0)
            }
            else -> result.notImplemented()
        }
    }

    private var updater: Updater? = null

    override fun onDestroy() {
        updater?.close()
        updater = null
        super.onDestroy()
    }

    private val permissionLauncher =
        registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) {
            pendingPermission?.success(hasSmsPermission())
            pendingPermission = null
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Plan §8.11: hide the recent-apps preview and block screenshots.
        applySecureFlag()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "filesDir" -> result.success(filesDir.absolutePath)
                    "pickTextFile" -> {
                        if (pendingFile != null) {
                            result.error("busy", "A file picker is already open", null)
                        } else {
                            pendingFile = result
                            pendingIsImage = false
                            fileLauncher.launch(
                                arrayOf("text/*", "application/csv", "application/vnd.ms-excel", "application/octet-stream"),
                            )
                        }
                    }
                    "pickImageFile" -> {
                        if (pendingFile != null) {
                            result.error("busy", "A file picker is already open", null)
                        } else {
                            pendingFile = result
                            pendingIsImage = true
                            fileLauncher.launch(arrayOf("image/*"))
                        }
                    }
                    "saveFile" -> {
                        if (pendingSave != null) {
                            result.error("busy", "Already saving", null)
                        } else {
                            pendingSave = result to call.argument<ByteArray>("bytes")!!
                            saveLauncher.launch(
                                Intent(Intent.ACTION_CREATE_DOCUMENT)
                                    .addCategory(Intent.CATEGORY_OPENABLE)
                                    .setType(call.argument<String>("mime"))
                                    .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")),
                            )
                        }
                    }
                    "setAllowScreenshots" -> {
                        allowScreenshots = call.arguments as? Boolean ?: false
                        applySecureFlag()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fyi.procrastinator.phoebe/backup")
            .setMethodCallHandler(::onBackupCall)
        BackupCopy.schedule(applicationContext)
        updater?.close()
        updater = Updater(this).also {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fyi.procrastinator.phoebe/update")
                .setMethodCallHandler(it::onCall)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fyi.procrastinator.phoebe/notes")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "allowed" -> result.success(NoteSettings.allowed(this))
                    "apps" -> result.success(NoteSettings.installed(this))
                    "set" -> {
                        NoteSettings.set(this, call.argument<String>("id")!!, call.argument<Boolean>("on")!!)
                        result.success(null)
                    }
                    "openSettings" -> {
                        NoteSettings.openSettings(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        val nfc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fyi.procrastinator.phoebe/nfc")
        val cards = CardReader(this) { found -> main.post { nfc.invokeMethod("card", found) } }
        nfc.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> result.success(cards.start())
                "stop" -> {
                    cards.stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, smsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> result.success(hasSmsPermission())
                    "requestPermission" -> {
                        if (hasSmsPermission()) {
                            result.success(true)
                        } else if (pendingPermission != null) {
                            result.error("busy", "A permission request is already open", null)
                        } else {
                            pendingPermission = result
                            permissionLauncher.launch(smsPermissions)
                        }
                    }
                    "importHistory" -> {
                        if (!hasSmsPermission()) {
                            result.error("permission", "SMS permission not granted", null)
                        } else {
                            val afterId = (call.argument<Number>("afterId") ?: 0).toLong()
                            Thread {
                                try {
                                    val out = SmsHistory.import(applicationContext, afterId)
                                    main.post { result.success(out) }
                                } catch (e: Exception) {
                                    main.post { result.error("import", e.message, null) }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasSmsPermission(): Boolean = smsPermissions.all {
        ContextCompat.checkSelfPermission(this, it) == PackageManager.PERMISSION_GRANTED
    }

    private fun applySecureFlag() {
        if (allowScreenshots) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.setFlags(
                WindowManager.LayoutParams.FLAG_SECURE,
                WindowManager.LayoutParams.FLAG_SECURE,
            )
        }
    }
}
