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
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Native side of the engine channel contract. See docs/ARCHITECTURE.md. */
class EnginePlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val videoPicker = VideoPicker()
    private val events = EngineEvents()
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var mediaInfoReader: MediaInfoReader? = null
    private var backgroundExecutor: ExecutorService? = null
    private var preview: PreviewController? = null
    private var export: ExportController? = null
    private var activityStopObserver: ActivityStopObserver? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        mediaInfoReader = MediaInfoReader(binding.applicationContext)
        backgroundExecutor = Executors.newSingleThreadExecutor()
        preview = PreviewController(binding.applicationContext, binding.textureRegistry, events)
        export = ExportController(binding.applicationContext, events)
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL).also {
            it.setMethodCallHandler(this)
        }
        eventChannel = EventChannel(binding.binaryMessenger, EVENT_CHANNEL).also {
            it.setStreamHandler(events)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        preview?.dispose()
        preview = null
        export?.release()
        export = null
        events.close()
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        backgroundExecutor?.shutdownNow()
        backgroundExecutor = null
        mediaInfoReader = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attachActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = detachActivity(cancelPendingPick = false)

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        attachActivity(binding)

    override fun onDetachedFromActivity() = detachActivity(cancelPendingPick = true)

    private fun attachActivity(binding: ActivityPluginBinding) {
        videoPicker.attach(binding)
        // Never play the preview while the app is not visible. See docs/ARCHITECTURE.md, section 3.
        activityStopObserver = ActivityStopObserver(binding.activity) { preview?.pauseIfPlaying() }
    }

    private fun detachActivity(cancelPendingPick: Boolean) {
        activityStopObserver?.dispose()
        activityStopObserver = null
        videoPicker.detach(cancelPendingPick)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getEngineInfo" -> result.success(engineInfo())
                "pickVideo" -> pickVideo(result)
                "previewCreate" -> result.success(previewCreate(call))
                "previewPlay" -> {
                    requirePreview().play()
                    result.success(null)
                }
                "previewPause" -> {
                    requirePreview().pause()
                    result.success(null)
                }
                "previewSeekTo" -> {
                    previewSeekTo(call)
                    result.success(null)
                }
                "previewDispose" -> {
                    preview?.dispose()
                    result.success(null)
                }
                "exportStart" -> result.success(exportStart(call))
                "exportCancel" -> {
                    exportCancel(call)
                    result.success(null)
                }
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

    private fun requirePreview(): PreviewController =
        preview ?: throw EngineException(EngineErrorCode.INTERNAL, "Engine is not attached")

    private fun previewCreate(call: MethodCall): Map<String, Any?> {
        val arguments = call.argumentMap()
        val spec = CompositionSpec.fromArgument(arguments["composition"])
        val (width, height) = arguments.readOutputSize()
        return mapOf("textureId" to requirePreview().create(spec, width, height))
    }

    private fun exportStart(call: MethodCall): Map<String, Any?> {
        val arguments = call.argumentMap()
        val spec = CompositionSpec.fromArgument(arguments["composition"])
        val (width, height) = arguments.readOutputSize()
        val controller = export
            ?: throw EngineException(EngineErrorCode.INTERNAL, "Engine is not attached")
        return mapOf("exportId" to controller.start(spec, width, height))
    }

    private fun exportCancel(call: MethodCall) {
        val exportId = (call.argumentMap()["exportId"] as? String)?.takeIf { it.isNotEmpty() }
            ?: invalidArgument("exportId must be a non-empty string")
        export?.cancel(exportId)
    }

    /** Reads the `width` and `height` output frame size shared by preview and export. */
    private fun Map<*, *>.readOutputSize(): Pair<Int, Int> {
        val width = readLong("width")
        val height = readLong("height")
        if (width !in 1..MAX_OUTPUT_DIMENSION || height !in 1..MAX_OUTPUT_DIMENSION) {
            invalidArgument("width and height must be between 1 and $MAX_OUTPUT_DIMENSION")
        }
        return width.toInt() to height.toInt()
    }

    private fun previewSeekTo(call: MethodCall) {
        val positionMs = call.argumentMap().readLong("positionMs")
        if (positionMs < 0) invalidArgument("positionMs must be >= 0")
        requirePreview().seekTo(positionMs)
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
        const val EVENT_CHANNEL = "com.imaratech.fupi/engine/events"
        const val CONTRACT_VERSION = 1

        /** Upper bound guarding against absurd surface sizes; covers 4K in both orientations. */
        const val MAX_OUTPUT_DIMENSION = 4096L
    }
}
