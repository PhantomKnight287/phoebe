package fyi.procrastinator.phoebe.capture

import android.content.Context
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.WorkManager
import dev.fluttercommunity.workmanager.BackgroundWorker
import dev.fluttercommunity.workmanager.buildTaskInputData

/**
 * Wakes the Dart `process_inbox` task (lib/background/entrypoint.dart)
 * through the workmanager plugin's own worker, so capture works with the
 * app closed. The task name and unique name must match Dart's.
 */
object InboxWork {
    const val TASK = "process_inbox"

    fun enqueue(context: Context) {
        val request = OneTimeWorkRequestBuilder<BackgroundWorker>()
            .setInputData(
                buildTaskInputData(
                    dartTask = TASK,
                    payload = mapOf("filesDir" to context.filesDir.absolutePath),
                    uniqueName = TASK,
                ),
            )
            .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
            .build()
        WorkManager.getInstance(context)
            .enqueueUniqueWork(TASK, ExistingWorkPolicy.APPEND_OR_REPLACE, request)
    }
}
