package com.imaratech.fupi.engine

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry

/**
 * Opens the system video picker and hands back the selected content:// URI.
 *
 * Uses the system photo picker when available, the document picker otherwise.
 * Neither requires a runtime permission.
 */
internal class VideoPicker : PluginRegistry.ActivityResultListener {
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingCallback: ((Uri?) -> Unit)? = null

    fun attach(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    /** Detaches from the activity. A picker still open is reported as cancelled when [cancelPending]. */
    fun detach(cancelPending: Boolean) {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        if (cancelPending) {
            pendingCallback?.invoke(null)
            pendingCallback = null
        }
    }

    /** Opens the picker. [onResult] receives `null` when the user cancels. */
    fun pick(onResult: (Uri?) -> Unit) {
        val activity = activityBinding?.activity
            ?: throw EngineException(EngineErrorCode.NO_ACTIVITY, "No activity to host the video picker")
        if (pendingCallback != null) {
            throw EngineException(EngineErrorCode.BUSY, "A video picker is already open")
        }
        pendingCallback = onResult
        try {
            activity.startActivityForResult(createIntent(), REQUEST_CODE)
        } catch (e: ActivityNotFoundException) {
            pendingCallback = null
            throw EngineException(EngineErrorCode.INTERNAL, "No app can pick a video", cause = e)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val callback = pendingCallback ?: return true
        pendingCallback = null
        callback(if (resultCode == Activity.RESULT_OK) data?.data else null)
        return true
    }

    private fun createIntent(): Intent =
        if (isSystemPhotoPickerAvailable()) {
            Intent(MediaStore.ACTION_PICK_IMAGES).setType(VIDEO_MIME_TYPE)
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType(VIDEO_MIME_TYPE)
        }

    private fun isSystemPhotoPickerAvailable(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)

    private companion object {
        const val REQUEST_CODE = 0x4650
        const val VIDEO_MIME_TYPE = "video/*"
    }
}
