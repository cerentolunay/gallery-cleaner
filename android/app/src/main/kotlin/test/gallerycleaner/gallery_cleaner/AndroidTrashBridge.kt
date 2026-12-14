package test.gallerycleaner.gallery_cleaner

import android.app.Activity
import android.app.PendingIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/** Strict wire boundary; replies contain codes only, never raw exceptions. */
class AndroidTrashBridge(
    messenger: BinaryMessenger,
    private val runtime: AndroidTrashRuntime,
    private val canLaunch: () -> Boolean,
    private val launch: (String, PendingIntent) -> Unit
) {
    private val channel = MethodChannel(messenger, "app.gallery/platform.v1")
    private var closed = false
    private val replies = mutableSetOf<Reply>()
    private var pendingRequest: TrashRequest? = null
    private var pendingReply: Reply? = null
    private inner class Reply(private val result: MethodChannel.Result) {
        private val sent = AtomicBoolean(false)
        fun send(value: Any?) { if (sent.compareAndSet(false, true)) { replies.remove(this); result.success(value) } }
        fun invalid() { if (sent.compareAndSet(false, true)) { replies.remove(this); result.error("invalidArguments", "Invalid trash protocol payload", null) } }
    }
    init {
        channel.setMethodCallHandler { call, result ->
            val reply = Reply(result).also { replies += it }
            try {
                val args = call.arguments as? Map<*, *>
                require(args?.get("version") == 1)
                when (call.method) {
                    "capabilities" -> runtime.capabilities { reply.send(it) }
                    "canPresentTrash" -> {
                        require(args?.keys == setOf("version"))
                        reply.send(mapOf("version" to 1, "ready" to (android.os.Build.VERSION.SDK_INT >= 30 &&
                            !closed && canLaunch() && !runtime.busy && !runtime.legacyBusy())))
                    }
                    "requestTrash", "reconcile" -> {
                        val request = parse(requireNotNull(args))
                        if (call.method == "reconcile") runtime.reconcile(request) { reply.send(it.wire()) }
                        else if (!canLaunch()) reply.send(TrashProtocol.uniform(request, "failed", "busy").wire())
                        else runtime.request(request, { intent ->
                            if (closed || !canLaunch() || runtime.legacyBusy()) {
                                runtime.notLaunched(request.operationId) { record ->
                                    reply.send((record ?: TrashProtocol.uniform(request, "unknown", "unknown")).wire())
                                }
                            } else {
                                pendingRequest = request
                                pendingReply = reply
                                try { launch(request.operationId, intent) }
                                catch (_: Exception) {
                                    runtime.abandoned(request.operationId)
                                    pendingReply = null
                                    reply.send(TrashProtocol.uniform(request, "unknown", "unknown").wire())
                                }
                            }
                        }, { reply.send(it.wire()) })
                    }
                    else -> reply.invalid()
                }
            } catch (_: Exception) { reply.invalid() }
        }
    }
    private fun parse(args: Map<*, *>): TrashRequest {
        require(args.keys.all { it in setOf("version", "operationId", "refs") })
        val id = args["operationId"] as? String ?: error("invalid")
        val refs = (args["refs"] as? List<*>)?.map { value ->
            val ref = value as? Map<*, *> ?: error("invalid")
            require(ref.keys == setOf("platform", "nativeId", "volume") && ref["platform"] == "android")
            TrashRef(ref["nativeId"] as? String ?: error("invalid"), ref["volume"] as? String ?: error("invalid"))
        } ?: error("invalid")
        return TrashRequest(id, refs).also { require(TrashProtocol.valid(it)) }
    }
    fun onResult(id: String?, resultCode: Int) {
        val reply = if (pendingRequest?.operationId == id) pendingReply else null
        if (reply != null) { pendingReply = null; pendingRequest = null }
        val approved = when (resultCode) { Activity.RESULT_OK -> true; Activity.RESULT_CANCELED -> false; else -> null }
        runtime.completed(id, approved) { record ->
            if (record != null) reply?.send(record.wire())
        }
    }
    fun dispose() {
        closed = true
        channel.setMethodCallHandler(null)
        runtime.abandoned(pendingRequest?.operationId)
        val unknown = pendingRequest?.let { TrashProtocol.uniform(it, "unknown", "unknown").wire() }
        replies.toList().forEach { it.send(unknown) }
        pendingReply = null
        pendingRequest = null
    }
}
