package com.imaratech.fupi.engine

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import java.io.File
import java.util.UUID

/**
 * Exports a [CompositionSpec] to an H.264/AAC MP4 file in app-private storage with Media3
 * [Transformer].
 *
 * At most one export runs at a time. Must be used on the main thread, which is also the
 * Transformer's looper thread. A failed export never leaves a partial file.
 */
@OptIn(UnstableApi::class)
internal class ExportController(
    private val context: Context,
    private val events: EngineEvents,
) {
    private var session: Session? = null

    /** Starts exporting [spec] at [width]x[height]. Returns the export id. */
    fun start(spec: CompositionSpec, width: Int, height: Int): String {
        if (session != null) {
            throw EngineException(EngineErrorCode.BUSY, "An export is already running")
        }
        val exportId = UUID.randomUUID().toString()
        val exportsDir = File(context.filesDir, EXPORTS_DIR)
        if (!exportsDir.isDirectory && !exportsDir.mkdirs()) {
            throw EngineException(EngineErrorCode.EXPORT_FAILED, "Cannot create $exportsDir")
        }
        val requiredBytes = ExportStorage.requiredBytes(spec.durationMs, width, height)
        val availableBytes = exportsDir.usableSpace
        if (availableBytes < requiredBytes) {
            throw EngineException(
                EngineErrorCode.INSUFFICIENT_STORAGE,
                "Export needs $requiredBytes bytes free, $availableBytes available",
                mapOf("requiredBytes" to requiredBytes, "availableBytes" to availableBytes),
            )
        }
        val session = Session(exportId, File(exportsDir, "$exportId.mp4"))
        this.session = session
        try {
            session.start(spec.toMedia3Composition(width, height))
        } catch (e: Exception) {
            this.session = null
            session.abort()
            throw e
        }
        return exportId
    }

    /**
     * Cancels the export [exportId], deletes its partial file, then emits `export.cancelled`.
     * No effect if this export is not running, for instance because it already ended.
     */
    fun cancel(exportId: String) {
        val current = session?.takeIf { it.exportId == exportId } ?: return
        session = null
        current.abort()
        events.emit("export.cancelled", mapOf("exportId" to exportId))
    }

    /** Cancels the running export, if any, and deletes its partial file. Emits no event. */
    fun release() {
        session?.abort()
        session = null
    }

    private inner class Session(
        val exportId: String,
        private val output: File,
    ) : Transformer.Listener {
        private val handler = Handler(Looper.getMainLooper())
        private val progressHolder = ProgressHolder()
        private val transformer = Transformer.Builder(context)
            .setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC)
            .addListener(this)
            .build()

        private val progressTicker = object : Runnable {
            override fun run() {
                emitProgress()
                handler.postDelayed(this, PROGRESS_INTERVAL_MS)
            }
        }

        fun start(composition: Composition) {
            transformer.start(composition, output.absolutePath)
            handler.postDelayed(progressTicker, PROGRESS_INTERVAL_MS)
            Log.i(TAG, "Export $exportId started")
        }

        /** Stops the export without reporting it and deletes the partial file. */
        fun abort() {
            handler.removeCallbacks(progressTicker)
            transformer.cancel()
            deleteOutput()
            Log.i(TAG, "Export $exportId cancelled, partial file exists: ${output.exists()}")
        }

        override fun onCompleted(composition: Composition, exportResult: ExportResult) {
            finish()
            Log.i(TAG, "Export $exportId completed: ${output.length()} bytes")
            events.emit(
                "export.completed",
                mapOf(
                    "exportId" to exportId,
                    "path" to output.absolutePath,
                    "sizeBytes" to output.length(),
                    "durationMs" to exportResult.durationMs,
                ),
            )
        }

        override fun onError(
            composition: Composition,
            exportResult: ExportResult,
            exportException: ExportException,
        ) {
            finish()
            deleteOutput()
            Log.w(TAG, "Export $exportId failed: ${exportException.errorCodeName}", exportException)
            val code = if (ExportStorage.isOutOfSpace(exportException)) {
                EngineErrorCode.INSUFFICIENT_STORAGE
            } else {
                engineErrorCodeForExport(exportException.errorCode)
            }
            events.emit(
                "export.failed",
                mapOf(
                    "exportId" to exportId,
                    "code" to code.wireValue,
                    "message" to (exportException.message ?: exportException.errorCodeName),
                    "details" to mapOf(
                        "nativeErrorCode" to exportException.errorCode,
                        "nativeErrorName" to exportException.errorCodeName,
                    ),
                ),
            )
        }

        /** Ends this session after a listener callback. */
        private fun finish() {
            handler.removeCallbacks(progressTicker)
            if (session === this) session = null
        }

        private fun emitProgress() {
            val state = transformer.getProgress(progressHolder)
            events.emit(
                "export.progress",
                mapOf(
                    "exportId" to exportId,
                    "percent" to progressHolder.progress.takeIf {
                        state == Transformer.PROGRESS_STATE_AVAILABLE
                    },
                ),
            )
        }

        private fun deleteOutput() {
            if (output.exists() && !output.delete()) {
                Log.e(TAG, "Cannot delete partial export ${output.absolutePath}")
            }
        }
    }

    private companion object {
        const val TAG = "FupiEngine"
        const val EXPORTS_DIR = "exports"
        const val PROGRESS_INTERVAL_MS = 200L
    }
}
