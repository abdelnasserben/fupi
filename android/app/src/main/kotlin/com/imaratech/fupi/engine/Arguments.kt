package com.imaratech.fupi.engine

import io.flutter.plugin.common.MethodCall

/** Helpers decoding channel arguments. Every failure is an `invalid_argument` [EngineException]. */

internal fun invalidArgument(message: String): Nothing =
    throw EngineException(EngineErrorCode.INVALID_ARGUMENT, message)

internal fun MethodCall.argumentMap(): Map<*, *> =
    arguments as? Map<*, *> ?: invalidArgument("$method expects a map of arguments")

/**
 * Reads an integer field. Dart integers arrive as Int or Long depending on their magnitude.
 *
 * [path] prefixes the field name in the error message, for instance `clips[1]`.
 */
internal fun Map<*, *>.readLong(key: String, path: String? = null): Long =
    when (val value = this[key]) {
        is Int -> value.toLong()
        is Long -> value
        else -> invalidArgument("${if (path == null) key else "$path.$key"} must be an integer")
    }
