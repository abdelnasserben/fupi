package com.imaratech.fupi.engine

/**
 * Free space rules for exports. See docs/ARCHITECTURE.md, section 3.
 *
 * The estimate is deliberately pessimistic: on a Galaxy A55, H.264 exports measured about
 * 0.14 bit per pixel per frame, against 0.25 assumed here.
 */
internal object ExportStorage {
    private const val FRAME_RATE = 30
    private const val VIDEO_BITS_PER_PIXEL = 0.25
    private const val AUDIO_BITS_PER_SECOND = 320_000.0

    /** Space always left free so that an export never fills the device. */
    const val RESERVE_BYTES = 100L * 1024 * 1024

    /** Pessimistic size of an MP4 of [durationMs] at [width]x[height]. */
    fun estimateBytes(durationMs: Long, width: Int, height: Int): Long {
        val videoBitsPerSecond = width.toDouble() * height * FRAME_RATE * VIDEO_BITS_PER_PIXEL
        val bitsPerSecond = videoBitsPerSecond + AUDIO_BITS_PER_SECOND
        return (bitsPerSecond * durationMs / 1_000 / 8).toLong()
    }

    /** Free space required before starting the export: estimate plus [RESERVE_BYTES]. */
    fun requiredBytes(durationMs: Long, width: Int, height: Int): Long =
        estimateBytes(durationMs, width, height) + RESERVE_BYTES

    /** Whether [error] or one of its causes reports a full disk (ENOSPC). */
    fun isOutOfSpace(error: Throwable?): Boolean =
        generateSequence(error) { it.cause }
            .take(MAX_CAUSE_DEPTH)
            .any { cause ->
                val message = cause.message ?: return@any false
                message.contains("ENOSPC") || message.contains("No space left on device")
            }

    private const val MAX_CAUSE_DEPTH = 16
}
