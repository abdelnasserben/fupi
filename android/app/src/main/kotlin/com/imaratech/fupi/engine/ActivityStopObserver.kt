package com.imaratech.fupi.engine

import android.app.Activity
import android.app.Application
import android.os.Bundle

/**
 * Calls [onStop] each time [activity] stops, that is when it is no longer visible: home button,
 * screen lock, or back button moving the task to the background.
 */
internal class ActivityStopObserver(
    private val activity: Activity,
    private val onStop: () -> Unit,
) : Application.ActivityLifecycleCallbacks {
    init {
        activity.application.registerActivityLifecycleCallbacks(this)
    }

    fun dispose() {
        activity.application.unregisterActivityLifecycleCallbacks(this)
    }

    override fun onActivityStopped(stopped: Activity) {
        if (stopped === activity) onStop()
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}

    override fun onActivityStarted(activity: Activity) {}

    override fun onActivityResumed(activity: Activity) {}

    override fun onActivityPaused(activity: Activity) {}

    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}

    override fun onActivityDestroyed(activity: Activity) {}
}
