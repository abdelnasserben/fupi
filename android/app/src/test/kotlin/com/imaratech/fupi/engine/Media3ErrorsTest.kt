package com.imaratech.fupi.engine

import androidx.media3.common.PlaybackException
import androidx.media3.transformer.ExportException
import org.junit.Assert.assertEquals
import org.junit.Test

class Media3ErrorsTest {
    @Test
    fun `maps unreadable media errors`() {
        for (code in listOf(
            PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
            PlaybackException.ERROR_CODE_IO_NO_PERMISSION,
            PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED,
        )) {
            assertEquals(EngineErrorCode.MEDIA_UNREADABLE, engineErrorCodeForPlayback(code))
        }
    }

    @Test
    fun `maps unsupported format errors`() {
        for (code in listOf(
            PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
            PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED,
        )) {
            assertEquals(EngineErrorCode.UNSUPPORTED_FORMAT, engineErrorCodeForPlayback(code))
        }
    }

    @Test
    fun `maps any other error to preview_failed`() {
        for (code in listOf(
            PlaybackException.ERROR_CODE_UNSPECIFIED,
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
            PlaybackException.ERROR_CODE_VIDEO_FRAME_PROCESSING_FAILED,
        )) {
            assertEquals(EngineErrorCode.PREVIEW_FAILED, engineErrorCodeForPlayback(code))
        }
    }

    @Test
    fun `maps unreadable media export errors`() {
        for (code in listOf(
            ExportException.ERROR_CODE_IO_FILE_NOT_FOUND,
            ExportException.ERROR_CODE_IO_NO_PERMISSION,
            ExportException.ERROR_CODE_IO_READ_POSITION_OUT_OF_RANGE,
        )) {
            assertEquals(EngineErrorCode.MEDIA_UNREADABLE, engineErrorCodeForExport(code))
        }
    }

    @Test
    fun `maps unsupported format export errors`() {
        for (code in listOf(
            ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
            ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
        )) {
            assertEquals(EngineErrorCode.UNSUPPORTED_FORMAT, engineErrorCodeForExport(code))
        }
    }

    @Test
    fun `maps any other export error to export_failed`() {
        for (code in listOf(
            ExportException.ERROR_CODE_UNSPECIFIED,
            ExportException.ERROR_CODE_IO_UNSPECIFIED,
            ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
            ExportException.ERROR_CODE_MUXING_FAILED,
        )) {
            assertEquals(EngineErrorCode.EXPORT_FAILED, engineErrorCodeForExport(code))
        }
    }
}
