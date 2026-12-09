package com.imaratech.fupi.engine

import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence

/**
 * Builds the Media3 [Composition] shared by preview and export.
 *
 * Clips play one after another in a single audio and video sequence. Each item carries the full
 * source duration, which `CompositionPlayer` requires to compute the clipped duration.
 */
@OptIn(UnstableApi::class)
internal fun CompositionSpec.toMedia3Composition(): Composition {
    val items = clips.map { clip ->
        val mediaItem = MediaItem.Builder()
            .setUri(clip.uri)
            .setClippingConfiguration(
                MediaItem.ClippingConfiguration.Builder()
                    .setStartPositionMs(clip.startMs)
                    .setEndPositionMs(clip.endMs)
                    .build(),
            )
            .build()
        EditedMediaItem.Builder(mediaItem)
            .setDurationUs(clip.mediaDurationMs * 1_000)
            .build()
    }
    return Composition.Builder(EditedMediaItemSequence.withAudioAndVideoFrom(items)).build()
}
