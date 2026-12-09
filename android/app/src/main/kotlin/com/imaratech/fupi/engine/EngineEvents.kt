package com.imaratech.fupi.engine

import io.flutter.plugin.common.EventChannel

/** The single engine event stream. See docs/ARCHITECTURE.md, section 4. */
internal class EngineEvents : EventChannel.StreamHandler {
    private var sink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    /** Sends an event of [type]. Call on the main thread. Dropped when nobody listens. */
    fun emit(type: String, fields: Map<String, Any?>) {
        sink?.success(mapOf("type" to type) + fields)
    }

    fun close() {
        sink?.endOfStream()
        sink = null
    }
}
