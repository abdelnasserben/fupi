package com.imaratech.fupi.engine

import java.io.IOException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ExportStorageTest {
    @Test
    fun `estimate covers the size measured on device with margin`() {
        // Measured on SM A556E: 26 888 ms at 1080x1920 gave 30 735 048 bytes.
        val estimate = ExportStorage.estimateBytes(26_888, 1080, 1920)

        // (1080 × 1920 × 30 × 0.25 + 320 000) bit/s × 26.888 s / 8
        assertNear(53_345_792, estimate, 1)
        assertTrue(estimate > 30_735_048 * 1.5)
    }

    @Test
    fun `estimate grows with duration and frame size`() {
        val base = ExportStorage.estimateBytes(10_000, 1080, 1920)

        assertNear(base * 2, ExportStorage.estimateBytes(20_000, 1080, 1920), 1)
        assertTrue(ExportStorage.estimateBytes(10_000, 720, 1280) < base)
        assertEquals(0, ExportStorage.estimateBytes(0, 1080, 1920))
    }

    @Test
    fun `required space adds the reserve`() {
        assertEquals(
            ExportStorage.estimateBytes(6_000, 1080, 1920) + 100L * 1024 * 1024,
            ExportStorage.requiredBytes(6_000, 1080, 1920),
        )
    }

    @Test
    fun `detects a full disk anywhere in the cause chain`() {
        val enospc = IOException("write failed: ENOSPC (No space left on device)")

        assertTrue(ExportStorage.isOutOfSpace(enospc))
        assertTrue(ExportStorage.isOutOfSpace(RuntimeException("Muxer error", enospc)))
        assertTrue(
            ExportStorage.isOutOfSpace(
                RuntimeException(IllegalStateException(IOException("No space left on device"))),
            ),
        )
    }

    @Test
    fun `ignores other failures`() {
        assertFalse(ExportStorage.isOutOfSpace(null))
        assertFalse(ExportStorage.isOutOfSpace(IOException("Permission denied")))
        assertFalse(ExportStorage.isOutOfSpace(RuntimeException(null as String?)))
    }

    private fun assertNear(expected: Long, actual: Long, delta: Long) {
        assertTrue("expected $expected ± $delta, got $actual", kotlin.math.abs(expected - actual) <= delta)
    }
}
