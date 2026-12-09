package com.imaratech.fupi.engine

/** Error codes of the engine channel contract. See docs/ARCHITECTURE.md, section 5. */
enum class EngineErrorCode(val wireValue: String) {
    INVALID_ARGUMENT("invalid_argument"),
    INVALID_STATE("invalid_state"),
    BUSY("busy"),
    NO_ACTIVITY("no_activity"),
    MEDIA_UNREADABLE("media_unreadable"),
    UNSUPPORTED_FORMAT("unsupported_format"),
    INSUFFICIENT_STORAGE("insufficient_storage"),
    EXPORT_FAILED("export_failed"),
    PREVIEW_FAILED("preview_failed"),
    INTERNAL("internal"),
}

/** An expected engine failure, reported to Dart with a structured [code]. */
class EngineException(
    val code: EngineErrorCode,
    message: String,
    val details: Map<String, Any?>? = null,
    cause: Throwable? = null,
) : Exception(message, cause)
