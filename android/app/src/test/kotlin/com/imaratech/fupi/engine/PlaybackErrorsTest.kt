package com.imaratech.fupi.engine

import androidx.media3.common.PlaybackException
import org.junit.Assert.assertEquals
import org.junit.Test

class PlaybackErrorsTest {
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
}
