package com.imaratech.fupi.engine

/** One clip of a [CompositionSpec]. */
internal data class ClipSpec(
    val uri: String,
    val mediaDurationMs: Long,
    val startMs: Long,
    val endMs: Long,
)

/** `CompositionSpec` of the channel contract. See docs/ARCHITECTURE.md, section 2.2. */
internal data class CompositionSpec(val clips: List<ClipSpec>) {
    companion object {
        /**
         * Parses and validates a decoded channel argument.
         *
         * Throws an [EngineException] with [EngineErrorCode.INVALID_ARGUMENT] naming the first
         * invalid field.
         */
        fun fromArgument(argument: Any?): CompositionSpec {
            val map = argument as? Map<*, *> ?: invalid("composition must be a map")
            val rawClips = map["clips"] as? List<*> ?: invalid("composition.clips must be a list")
            if (rawClips.isEmpty()) invalid("composition.clips must not be empty")
            return CompositionSpec(rawClips.mapIndexed(::parseClip))
        }

        private fun parseClip(index: Int, raw: Any?): ClipSpec {
            val field = "clips[$index]"
            val clip = raw as? Map<*, *> ?: invalid("$field must be a map")
            val uri = (clip["uri"] as? String)?.takeIf { it.isNotEmpty() }
                ?: invalid("$field.uri must be a non-empty string")
            val mediaDurationMs = clip.readLong("mediaDurationMs", field)
            val startMs = clip.readLong("startMs", field)
            val endMs = clip.readLong("endMs", field)
            if (mediaDurationMs <= 0) invalid("$field.mediaDurationMs must be > 0")
            if (startMs < 0) invalid("$field.startMs must be >= 0")
            if (endMs <= startMs) invalid("$field.endMs must be > startMs")
            if (endMs > mediaDurationMs) invalid("$field.endMs must be <= mediaDurationMs")
            return ClipSpec(uri, mediaDurationMs, startMs, endMs)
        }

        /** Dart integers arrive as Int or Long depending on their magnitude. */
        private fun Map<*, *>.readLong(key: String, field: String): Long =
            when (val value = this[key]) {
                is Int -> value.toLong()
                is Long -> value
                else -> invalid("$field.$key must be an integer")
            }

        private fun invalid(message: String): Nothing =
            throw EngineException(EngineErrorCode.INVALID_ARGUMENT, message)
    }
}
