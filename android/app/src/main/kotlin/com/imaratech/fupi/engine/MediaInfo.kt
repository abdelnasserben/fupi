package com.imaratech.fupi.engine

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.OpenableColumns

/** `MediaInfo` object of the channel contract. See docs/ARCHITECTURE.md, section 2.1. */
internal data class MediaInfo(
    val uri: String,
    val durationMs: Long,
    val width: Int,
    val height: Int,
    val displayName: String?,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "uri" to uri,
        "durationMs" to durationMs,
        "width" to width,
        "height" to height,
        "displayName" to displayName,
    )
}

/** Reads the [MediaInfo] of a content:// URI without converting it to a file path. */
internal class MediaInfoReader(private val context: Context) {
    /** Blocking: call off the main thread. */
    fun read(uri: Uri): MediaInfo {
        val retriever = MediaMetadataRetriever()
        try {
            try {
                retriever.setDataSource(context, uri)
            } catch (e: RuntimeException) {
                throw EngineException(EngineErrorCode.MEDIA_UNREADABLE, "Cannot open $uri", cause = e)
            }
            return mediaInfoFromMetadata(
                uri = uri.toString(),
                displayName = queryDisplayName(uri),
                hasVideo = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_VIDEO),
                durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION),
                width = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH),
                height = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT),
                rotationDegrees = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION),
            )
        } finally {
            runCatching { retriever.release() }
        }
    }

    private fun queryDisplayName(uri: Uri): String? = runCatching {
        context.contentResolver
            .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
    }.getOrNull()
}

/**
 * Builds a [MediaInfo] from raw `MediaMetadataRetriever` values.
 *
 * Width and height are swapped for a 90 or 270 degree rotation so they describe the displayed
 * frame. Missing or invalid values make the media unreadable rather than partially described.
 */
internal fun mediaInfoFromMetadata(
    uri: String,
    displayName: String?,
    hasVideo: String?,
    durationMs: String?,
    width: String?,
    height: String?,
    rotationDegrees: String?,
): MediaInfo {
    if (hasVideo != "yes") {
        throw EngineException(EngineErrorCode.MEDIA_UNREADABLE, "No video track in $uri")
    }
    val duration = durationMs?.toLongOrNull()?.takeIf { it > 0 }
        ?: throw EngineException(EngineErrorCode.MEDIA_UNREADABLE, "Invalid duration '$durationMs' in $uri")
    val codedWidth = width?.toIntOrNull()?.takeIf { it > 0 }
        ?: throw EngineException(EngineErrorCode.MEDIA_UNREADABLE, "Invalid width '$width' in $uri")
    val codedHeight = height?.toIntOrNull()?.takeIf { it > 0 }
        ?: throw EngineException(EngineErrorCode.MEDIA_UNREADABLE, "Invalid height '$height' in $uri")
    val isRotatedSideways = (rotationDegrees?.toIntOrNull() ?: 0) % 180 != 0
    return MediaInfo(
        uri = uri,
        durationMs = duration,
        width = if (isRotatedSideways) codedHeight else codedWidth,
        height = if (isRotatedSideways) codedWidth else codedHeight,
        displayName = displayName,
    )
}
