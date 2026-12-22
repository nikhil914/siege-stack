package com.redbrickdev.siegestack.appupdate

import android.app.Activity
import android.os.Looper
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContract
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.app.ActivityOptionsCompat
import com.google.android.play.core.appupdate.testing.FakeAppUpdateManager
import com.google.android.play.core.install.model.ActivityResult
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallErrorCode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class PlayUpdatesTest {
    private val play = FakeAppUpdateManager(RuntimeEnvironment.getApplication())
    private val checks = mutableListOf<UpdateCheck>()
    private val progress = mutableListOf<String>()
    private val updates = newUpdates()

    @Test
    fun `no update is reported as none`() {
        check()
        assertEquals("none", checks.single().status)
    }

    @Test
    fun `an available update carries what the game needs to choose`() {
        play.setUpdateAvailable(NEW_CODE, AppUpdateType.IMMEDIATE)
        play.setUpdatePriority(4)
        check()
        assertEquals(UpdateCheck("available", NEW_CODE, 4, flexibleAllowed = false, immediateAllowed = true), checks.single())
    }

    @Test
    fun `a failed check says nothing`() {
        play.setInstallErrorCode(InstallErrorCode.ERROR_API_NOT_AVAILABLE)
        check()
        assertTrue(checks.isEmpty())
        assertTrue(progress.isEmpty())
    }

    @Test
    fun `a flexible update downloads and then installs`() {
        startFlexible()
        assertTrue(play.isConfirmationDialogVisible)
        play.userAcceptsUpdate()
        play.downloadStarts()
        play.downloadCompletes()
        idle()
        assertEquals("downloading", progress.first())
        assertEquals("downloaded", progress.last())

        check()
        assertEquals("downloaded", checks.last().status)

        updates.complete()
        idle()
        assertTrue(play.isInstallSplashScreenVisible)
    }

    @Test
    fun `an immediate update opens the full screen flow`() {
        play.setUpdateAvailable(NEW_CODE)
        updates.start(immediate = true)
        idle()
        assertTrue(play.isImmediateFlowVisible)
        assertFalse(play.isConfirmationDialogVisible)
    }

    @Test
    fun `a download left by an earlier run is picked up again`() {
        startFlexible()
        play.userAcceptsUpdate()
        play.downloadStarts()
        idle()
        updates.stopListening()
        progress.clear()

        val restarted = newUpdates()
        restarted.check()
        idle()
        assertEquals("in_progress", checks.last().status)
        play.downloadCompletes()
        idle()
        assertEquals(listOf("downloaded"), progress)
    }

    @Test
    fun `a failed download is reported once and ends the listening`() {
        startFlexible()
        play.userAcceptsUpdate()
        play.downloadStarts()
        play.downloadFails()
        idle()
        assertEquals(1, progress.count { it == "failed" })
    }

    @Test
    fun `a cancelled download is reported`() {
        startFlexible()
        play.userAcceptsUpdate()
        play.downloadStarts()
        play.userCancelsDownload()
        idle()
        assertEquals("cancelled", progress.last())
    }

    @Test
    fun `closing or breaking the Play dialog is reported`() {
        updates.onFlowResult(Activity.RESULT_OK)
        updates.onFlowResult(Activity.RESULT_CANCELED)
        updates.onFlowResult(ActivityResult.RESULT_IN_APP_UPDATE_FAILED)
        assertEquals(listOf("cancelled", "failed"), progress)
    }

    @Test
    fun `starting offline is reported as failed`() {
        play.setInstallErrorCode(InstallErrorCode.ERROR_API_NOT_AVAILABLE)
        updates.start(immediate = false)
        idle()
        assertEquals(listOf("failed"), progress)
    }

    private fun newUpdates() = PlayUpdates(play, NoLauncher, { checks += it }, { progress += it })

    private fun check() {
        updates.check()
        idle()
    }

    private fun startFlexible() {
        play.setUpdateAvailable(NEW_CODE)
        updates.start(immediate = false)
        idle()
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    /** The fake manager shows no dialog, so nothing is launched. */
    private object NoLauncher : ActivityResultLauncher<IntentSenderRequest>() {
        override fun getContract(): ActivityResultContract<IntentSenderRequest, *> = ActivityResultContracts.StartIntentSenderForResult()

        override fun launch(input: IntentSenderRequest, options: ActivityOptionsCompat?) = Unit

        override fun unregister() = Unit
    }

    private companion object {
        const val NEW_CODE = 99999
    }
}
