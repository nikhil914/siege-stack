package com.redbrickdev.siegestack.appupdate

import androidx.activity.ComponentActivity
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot

/** Hands [PlayUpdates] to the game as the AppUpdate singleton. kit/play_updater.gd uses it. */
class AppUpdatePlugin(godot: Godot) : GodotPlugin(godot) {
    // Both are made on the first call from the game and dropped with the activity.
    private var updates: PlayUpdates? = null
    private var launcher: ActivityResultLauncher<IntentSenderRequest>? = null

    override fun getPluginName() = "AppUpdate"

    override fun getPluginSignals() = setOf(CHECKED, PROGRESSED)

    @UsedByGodot
    fun check() = onUpdates { it.check() }

    @UsedByGodot
    fun start(immediate: Boolean) = onUpdates { it.start(immediate) }

    @UsedByGodot
    fun complete() = onUpdates { it.complete() }

    override fun onMainDestroy() {
        updates?.stopListening()
        updates = null
        launcher?.unregister()
        launcher = null
    }

    private fun onUpdates(action: (PlayUpdates) -> Unit) = runOnHostThread {
        (updates ?: create())?.let(action)
    }

    private fun create(): PlayUpdates? {
        val activity = activity as? ComponentActivity ?: return null
        if (activity.isDestroyed) return null
        val launcher = activity.activityResultRegistry.register(
            "app_update",
            ActivityResultContracts.StartIntentSenderForResult(),
        ) { updates?.onFlowResult(it.resultCode) }
        this.launcher = launcher
        return PlayUpdates(
            AppUpdateManagerFactory.create(activity.applicationContext),
            launcher,
            onChecked = { emit(CHECKED, it.status, it.versionCode, it.priority, it.flexibleAllowed, it.immediateAllowed) },
            onProgress = { emit(PROGRESSED, it) },
        ).also { updates = it }
    }

    /** The game's scripts run on the render thread. */
    private fun emit(signal: SignalInfo, vararg args: Any) = runOnRenderThread { emitSignal(signal, *args) }

    private companion object {
        val CHECKED = SignalInfo(
            "checked",
            String::class.java,
            Int::class.javaObjectType,
            Int::class.javaObjectType,
            Boolean::class.javaObjectType,
            Boolean::class.javaObjectType,
        )
        val PROGRESSED = SignalInfo("progressed", String::class.java)
    }
}
