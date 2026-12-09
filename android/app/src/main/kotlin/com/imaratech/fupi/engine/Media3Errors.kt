package com.imaratech.fupi.engine

import androidx.media3.common.PlaybackException
import androidx.media3.transformer.ExportException

/** Maps a Media3 [PlaybackException] error code. See docs/ARCHITECTURE.md, section 5.1. */
internal fun engineErrorCodeForPlayback(errorCode: Int): EngineErrorCode = when (errorCode) {
    PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
    PlaybackException.ERROR_CODE_IO_NO_PERMISSION,
    PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED,
    -> EngineErrorCode.MEDIA_UNREADABLE

    PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
    PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED,
    -> EngineErrorCode.UNSUPPORTED_FORMAT

    else -> EngineErrorCode.PREVIEW_FAILED
}

/** Maps a Media3 [ExportException] error code. See docs/ARCHITECTURE.md, section 5.1. */
internal fun engineErrorCodeForExport(errorCode: Int): EngineErrorCode = when (errorCode) {
    ExportException.ERROR_CODE_IO_FILE_NOT_FOUND,
    ExportException.ERROR_CODE_IO_NO_PERMISSION,
    ExportException.ERROR_CODE_IO_READ_POSITION_OUT_OF_RANGE,
    -> EngineErrorCode.MEDIA_UNREADABLE

    ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
    ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED,
    -> EngineErrorCode.UNSUPPORTED_FORMAT

    else -> EngineErrorCode.EXPORT_FAILED
}
