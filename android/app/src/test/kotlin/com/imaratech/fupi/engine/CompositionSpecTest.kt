package com.imaratech.fupi.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class CompositionSpecTest {
    private fun clip(
        uri: Any? = "content://media/video/1",
        mediaDurationMs: Any? = 15000,
        startMs: Any? = 1000,
        endMs: Any? = 4000,
    ): Map<String, Any?> = mapOf(
        "uri" to uri,
        "mediaDurationMs" to mediaDurationMs,
        "startMs" to startMs,
        "endMs" to endMs,
    )

    private fun composition(vararg clips: Any?) = mapOf("clips" to clips.toList())

    private fun assertInvalid(argument: Any?, expectedField: String) {
        val error = assertThrows(EngineException::class.java) {
            CompositionSpec.fromArgument(argument)
        }
        assertEquals(EngineErrorCode.INVALID_ARGUMENT, error.code)
        assertTrue("'${error.message}' should name $expectedField", error.message!!.contains(expectedField))
    }

    @Test
    fun `parses clips in order`() {
        val spec = CompositionSpec.fromArgument(
            composition(clip(), clip(uri = "content://media/video/2", startMs = 0, endMs = 2500)),
        )

        assertEquals(
            listOf(
                ClipSpec("content://media/video/1", 15000, 1000, 4000),
                ClipSpec("content://media/video/2", 15000, 0, 2500),
            ),
            spec.clips,
        )
    }

    @Test
    fun `accepts Long values and a clip covering the whole media`() {
        val spec = CompositionSpec.fromArgument(
            composition(clip(mediaDurationMs = 5_000_000_000L, startMs = 0, endMs = 5_000_000_000L)),
        )

        assertEquals(5_000_000_000L, spec.clips.single().endMs)
    }

    @Test
    fun `rejects a malformed composition`() {
        assertInvalid(null, "composition")
        assertInvalid(mapOf("clips" to "nope"), "composition.clips")
        assertInvalid(composition(), "composition.clips")
        assertInvalid(composition("nope"), "clips[0]")
    }

    @Test
    fun `rejects missing or mistyped fields`() {
        assertInvalid(composition(clip(uri = null)), "clips[0].uri")
        assertInvalid(composition(clip(uri = "")), "clips[0].uri")
        assertInvalid(composition(clip(mediaDurationMs = null)), "clips[0].mediaDurationMs")
        assertInvalid(composition(clip(startMs = 1.5)), "clips[0].startMs")
        assertInvalid(composition(clip(endMs = "4000")), "clips[0].endMs")
    }

    @Test
    fun `rejects inconsistent bounds`() {
        assertInvalid(composition(clip(mediaDurationMs = 0)), "clips[0].mediaDurationMs")
        assertInvalid(composition(clip(startMs = -1)), "clips[0].startMs")
        assertInvalid(composition(clip(startMs = 4000, endMs = 4000)), "clips[0].endMs")
        assertInvalid(composition(clip(endMs = 15001)), "clips[0].endMs")
    }

    @Test
    fun `sums the clip durations`() {
        val spec = CompositionSpec.fromArgument(
            composition(clip(), clip(startMs = 0, endMs = 2500)),
        )

        assertEquals(5500L, spec.durationMs)
    }

    @Test
    fun `names the index of the invalid clip`() {
        assertInvalid(composition(clip(), clip(startMs = -1)), "clips[1].startMs")
    }
}
