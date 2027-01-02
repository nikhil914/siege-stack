package com.redbrickdev.siegestack.appupdate

import android.app.Activity
import android.content.IntentSender
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallState
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability

/** What Google Play answered. [status] is none, available, in_progress or downloaded. */
internal data class UpdateCheck(
    val status: String,
    val versionCode: Int,
    val priority: Int,
    val flexibleAllowed: Boolean,
    val immediateAllowed: Boolean,
)

/**
 * Reports and starts Google Play updates. It decides nothing: which updates to offer, and how,
 * is up to the game. Call it on the main thread.
 *
 * [onProgress] gets downloading, downloaded, cancelled or failed.
 */
internal class PlayUpdates(
    private val manager: AppUpdateManager,
    private val launcher: ActivityResultLauncher<IntentSenderRequest>,
    private val onChecked: (UpdateCheck) -> Unit,
    private val onProgress: (String) -> Unit,
) : InstallStateUpdatedListener {
    private var listening = false
    private var starting = false

    /** Says nothing when the check fails: offline, no Play Store, or not installed from it. */
    fun check() {
        manager.appUpdateInfo.addOnSuccessListener { info ->
            val status = when {
                info.installStatus() == InstallStatus.DOWNLOADED -> "downloaded"
                info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS -> "in_progress"
                info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE -> "available"
                else -> "none"
            }
            // The download may have been started by an earlier run of the game.
            if (status == "in_progress") listen()
            onChecked(
                UpdateCheck(
                    status,
                    info.availableVersionCode(),
                    info.updatePriority(),
                    info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE),
                    info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE),
                ),
            )
        }
    }

    /** Asks Play again first, because each answer can start only one update. */
    fun start(immediate: Boolean) {
        if (starting) return
        starting = true
        manager.appUpdateInfo
            .addOnCompleteListener { starting = false }
            .addOnSuccessListener { launch(it, if (immediate) AppUpdateType.IMMEDIATE else AppUpdateType.FLEXIBLE) }
            .addOnFailureListener { end("failed") }
    }

    fun complete() {
        manager.completeUpdate().addOnFailureListener { end("failed") }
    }

    fun onFlowResult(resultCode: Int) {
        when (resultCode) {
            Activity.RESULT_OK -> Unit
            Activity.RESULT_CANCELED -> end("cancelled")
            else -> end("failed")
        }
    }

    override fun onStateUpdate(state: InstallState) {
        when (state.installStatus()) {
            InstallStatus.PENDING, InstallStatus.DOWNLOADING -> onProgress("downloading")
            InstallStatus.DOWNLOADED -> end("downloaded")
            InstallStatus.CANCELED -> end("cancelled")
            InstallStatus.FAILED -> end("failed")
            InstallStatus.INSTALLED -> stopListening()
            else -> Unit
        }
    }

    fun stopListening() {
        if (listening) manager.unregisterListener(this)
        listening = false
    }

    private fun launch(info: AppUpdateInfo, type: Int) {
        listen()
        val started = try {
            manager.startUpdateFlowForResult(info, launcher, AppUpdateOptions.newBuilder(type).build())
        } catch (_: IntentSender.SendIntentException) {
            false
        }
        if (!started) end("failed")
    }

    private fun listen() {
        if (!listening) manager.registerListener(this)
        listening = true
    }

    private fun end(status: String) {
        stopListening()
        onProgress(status)
    }
}
