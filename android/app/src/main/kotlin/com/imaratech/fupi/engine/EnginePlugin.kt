package com.imaratech.fupi.engine

import android.os.Build
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.MediaLibraryInfo
import androidx.media3.common.util.UnstableApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Native side of the engine channel contract. See docs/ARCHITECTURE.md. */
class EnginePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var methodChannel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getEngineInfo" -> result.success(engineInfo())
                else -> result.notImplemented()
            }
        } catch (e: EngineException) {
            result.error(e.code.wireValue, e.message, e.details)
        } catch (e: Exception) {
            Log.e(TAG, "Unexpected error in ${call.method}", e)
            result.error(EngineErrorCode.INTERNAL.wireValue, e.message ?: e.javaClass.name, null)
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

    private companion object {
        const val TAG = "FupiEngine"
        const val METHOD_CHANNEL = "com.imaratech.fupi/engine"
        const val CONTRACT_VERSION = 1
    }
}
