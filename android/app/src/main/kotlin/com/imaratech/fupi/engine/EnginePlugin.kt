package com.imaratech.fupi.engine

import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.MediaLibraryInfo
import androidx.media3.common.util.UnstableApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Native side of the engine channel contract. See docs/ARCHITECTURE.md. */
class EnginePlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val videoPicker = VideoPicker()
    private var methodChannel: MethodChannel? = null
    private var mediaInfoReader: MediaInfoReader? = null
    private var backgroundExecutor: ExecutorService? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        mediaInfoReader = MediaInfoReader(binding.applicationContext)
        backgroundExecutor = Executors.newSingleThreadExecutor()
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        backgroundExecutor?.shutdownNow()
        backgroundExecutor = null
        mediaInfoReader = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = videoPicker.attach(binding)

    override fun onDetachedFromActivityForConfigChanges() = videoPicker.detach(cancelPending = false)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        videoPicker.attach(binding)

    override fun onDetachedFromActivity() = videoPicker.detach(cancelPending = true)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getEngineInfo" -> result.success(engineInfo())
                "pickVideo" -> pickVideo(result)
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.engineError(call.method, e)
        }
    }

    @OptIn(UnstableApi::class)
    private fun engineInfo(): Map<String, Any?> = mapOf(
        "contractVersion" to CONTRACT_VERSION,
        "platform" to "android",
        "osVersion" to Build.VERSION.RELEASE,
        "mediaFramework" to "media3",
        "mediaFrameworkVersion" to MediaLibraryInfo.VERSION,
    )

    private fun pickVideo(result: MethodChannel.Result) {
        val reader = mediaInfoReader
        val executor = backgroundExecutor
        if (reader == null || executor == null) {
            throw EngineException(EngineErrorCode.INTERNAL, "Engine is not attached")
        }
        videoPicker.pick { uri ->
            if (uri == null) {
                result.success(null)
                return@pick
            }
            try {
                executor.execute {
                    try {
                        val info = reader.read(uri).toMap()
                        mainHandler.post { result.success(info) }
                    } catch (e: Exception) {
                        mainHandler.post { result.engineError("pickVideo", e) }
                    }
                }
            } catch (e: Exception) {
                result.engineError("pickVideo", e)
            }
        }
    }

    /** Reports [e] to Dart, as a structured code when it is an [EngineException]. */
    private fun MethodChannel.Result.engineError(method: String, e: Exception) {
        if (e is EngineException) {
            Log.w(TAG, "$method failed: ${e.code.wireValue}: ${e.message}", e.cause)
            error(e.code.wireValue, e.message, e.details)
        } else {
            Log.e(TAG, "Unexpected error in $method", e)
            error(EngineErrorCode.INTERNAL.wireValue, e.message ?: e.javaClass.name, null)
        }
    }

    private companion object {
        const val TAG = "FupiEngine"
        const val METHOD_CHANNEL = "com.imaratech.fupi/engine"
        const val CONTRACT_VERSION = 1
    }
}
