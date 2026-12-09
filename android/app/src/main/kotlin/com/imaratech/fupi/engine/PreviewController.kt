package com.imaratech.fupi.engine

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.CompositionPlayer
import io.flutter.view.TextureRegistry

/**
 * Renders a [CompositionSpec] into a Flutter texture with Media3 [CompositionPlayer].
 *
 * At most one preview exists at a time. Must be used on the main thread, which is also the
 * player's application thread.
 */
@OptIn(UnstableApi::class)
internal class PreviewController(
    private val context: Context,
    private val textureRegistry: TextureRegistry,
    private val events: EngineEvents,
) {
    private var session: Session? = null

    /** Creates the texture and a paused, preparing player. Returns the texture id. */
    fun create(spec: CompositionSpec, width: Int, height: Int): Long {
        if (session != null) {
            throw EngineException(EngineErrorCode.BUSY, "A preview already exists")
        }
        return Session(spec.toMedia3Composition(width, height), Size(width, height))
            .also { session = it }
            .textureId
    }

    fun play() = requireSession().player.play()

    fun pause() = requireSession().player.pause()

    /** Pauses the preview if it plays or is about to. No effect without a preview. */
    fun pauseIfPlaying() {
        val current = session ?: return
        if (current.player.playWhenReady) {
            current.player.pause()
            Log.i(TAG, "Preview ${current.textureId} paused: app no longer visible")
        }
    }

    /** Seeks within the whole composition. Positions past the end are clamped to the end. */
    fun seekTo(positionMs: Long) {
        val player = requireSession().player
        val durationMs = player.duration
        player.seekTo(if (durationMs == C.TIME_UNSET) positionMs else minOf(positionMs, durationMs))
    }

    /** Releases the player and the texture. No effect without a preview. */
    fun dispose() {
        session?.release()
        session = null
    }

    private fun requireSession(): Session =
        session ?: throw EngineException(EngineErrorCode.INVALID_STATE, "No preview")

    private inner class Session(
        composition: Composition,
        private val outputSize: Size,
    ) : Player.Listener, TextureRegistry.SurfaceProducer.Callback {
        private val handler = Handler(Looper.getMainLooper())
        private val producer = textureRegistry.createSurfaceProducer()
        val player: CompositionPlayer = CompositionPlayer.Builder(context).build()
        val textureId: Long = producer.id()

        private val positionTicker = object : Runnable {
            override fun run() {
                emitPosition()
                handler.postDelayed(this, POSITION_INTERVAL_MS)
            }
        }

        init {
            try {
                producer.setSize(outputSize.width, outputSize.height)
                producer.setCallback(this)
                player.addListener(this)
                player.setVideoSurface(producer.surface, outputSize)
                player.setComposition(composition)
                player.prepare()
            } catch (e: Exception) {
                release()
                throw e
            }
            Log.i(TAG, "Preview $textureId created at ${outputSize.width}x${outputSize.height}")
        }

        fun release() {
            handler.removeCallbacks(positionTicker)
            player.removeListener(this)
            player.release()
            producer.setCallback(null)
            producer.release()
            Log.i(TAG, "Preview $textureId released")
        }

        // Flutter may destroy the surface under memory pressure and recreate it later.
        override fun onSurfaceAvailable() {
            Log.i(TAG, "Preview $textureId surface available")
            player.setVideoSurface(producer.surface, outputSize)
        }

        override fun onSurfaceCleanup() {
            Log.i(TAG, "Preview $textureId surface cleanup")
            player.clearVideoSurface()
        }

        override fun onEvents(player: Player, events: Player.Events) {
            if (events.containsAny(
                    Player.EVENT_PLAYBACK_STATE_CHANGED,
                    Player.EVENT_IS_PLAYING_CHANGED,
                    Player.EVENT_TIMELINE_CHANGED,
                )
            ) {
                emitState()
            }
            if (events.contains(Player.EVENT_IS_PLAYING_CHANGED)) {
                handler.removeCallbacks(positionTicker)
                if (player.isPlaying) handler.post(positionTicker) else emitPosition()
            }
            if (events.contains(Player.EVENT_POSITION_DISCONTINUITY)) emitPosition()
        }

        override fun onPlayerError(error: PlaybackException) {
            handler.removeCallbacks(positionTicker)
            events.emit(
                "preview.failed",
                mapOf(
                    "textureId" to textureId,
                    "code" to engineErrorCodeForPlayback(error.errorCode).wireValue,
                    "message" to (error.message ?: error.errorCodeName),
                    "details" to mapOf(
                        "nativeErrorCode" to error.errorCode,
                        "nativeErrorName" to error.errorCodeName,
                    ),
                ),
            )
        }

        private fun emitState() {
            val state = when (player.playbackState) {
                Player.STATE_BUFFERING -> "buffering"
                Player.STATE_READY -> "ready"
                Player.STATE_ENDED -> "ended"
                else -> "idle"
            }
            events.emit(
                "preview.state",
                mapOf(
                    "textureId" to textureId,
                    "state" to state,
                    "isPlaying" to player.isPlaying,
                    "durationMs" to player.duration.takeIf { it != C.TIME_UNSET },
                ),
            )
        }

        private fun emitPosition() {
            events.emit(
                "preview.position",
                mapOf("textureId" to textureId, "positionMs" to player.currentPosition),
            )
        }
    }

    private companion object {
        const val TAG = "FupiEngine"
        const val POSITION_INTERVAL_MS = 200L
    }
}
