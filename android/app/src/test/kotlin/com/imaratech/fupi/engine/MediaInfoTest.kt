package com.imaratech.fupi.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test

class MediaInfoTest {
    private fun build(
        hasVideo: String? = "yes",
        durationMs: String? = "12000",
        width: String? = "1920",
        height: String? = "1080",
        rotationDegrees: String? = "0",
        displayName: String? = "clip.mp4",
    ) = mediaInfoFromMetadata(
        uri = "content://media/video/1",
        displayName = displayName,
        hasVideo = hasVideo,
        durationMs = durationMs,
        width = width,
        height = height,
        rotationDegrees = rotationDegrees,
    )

    private fun assertUnreadable(block: () -> Unit) {
        val error = assertThrows(EngineException::class.java) { block() }
        assertEquals(EngineErrorCode.MEDIA_UNREADABLE, error.code)
    }

    @Test
    fun `keeps dimensions without rotation`() {
        val info = build()

        assertEquals(12000L, info.durationMs)
        assertEquals(1920, info.width)
        assertEquals(1080, info.height)
        assertEquals("clip.mp4", info.displayName)
    }

    @Test
    fun `swaps dimensions for sideways rotations`() {
        for (rotation in listOf("90", "270", "-90")) {
            val info = build(rotationDegrees = rotation)

            assertEquals(1080, info.width)
            assertEquals(1920, info.height)
        }
    }

    @Test
    fun `keeps dimensions for upside down rotation`() {
        val info = build(rotationDegrees = "180")

        assertEquals(1920, info.width)
        assertEquals(1080, info.height)
    }

    @Test
    fun `treats missing rotation and display name as absent`() {
        val info = build(rotationDegrees = null, displayName = null)

        assertEquals(1920, info.width)
        assertNull(info.displayName)
    }

    @Test
    fun `rejects media without video track`() {
        assertUnreadable { build(hasVideo = null) }
    }

    @Test
    fun `rejects missing or invalid duration`() {
        assertUnreadable { build(durationMs = null) }
        assertUnreadable { build(durationMs = "0") }
        assertUnreadable { build(durationMs = "abc") }
    }

    @Test
    fun `rejects missing or invalid dimensions`() {
        assertUnreadable { build(width = null) }
        assertUnreadable { build(height = "0") }
    }

    @Test
    fun `serializes every contract field`() {
        assertEquals(
            mapOf(
                "uri" to "content://media/video/1",
                "durationMs" to 12000L,
                "width" to 1920,
                "height" to 1080,
                "displayName" to "clip.mp4",
            ),
            build().toMap(),
        )
    }
}
