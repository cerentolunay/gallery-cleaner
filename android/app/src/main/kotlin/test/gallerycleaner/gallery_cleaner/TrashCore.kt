package test.gallerycleaner.gallery_cleaner

import java.util.concurrent.atomic.AtomicReference

/** A stale/null Activity callback cannot release another request's live lease. */
class TrashRequestLease {
    private data class Owner(val id: String, val launched: Boolean = false)
    private val owner = AtomicReference<Owner?>(null)
    val held get() = owner.get() != null
    val launched get() = owner.get()?.launched == true
    fun claim(operationId: String) = owner.compareAndSet(null, Owner(operationId))
    fun release(operationId: String?) {
        if (operationId == null) return
        while (true) {
            val old = owner.get() ?: return
            if (old.id != operationId || owner.compareAndSet(old, null)) return
        }
    }
    fun markLaunched(operationId: String) {
        while (true) {
            val old = owner.get() ?: return
            if (old.id != operationId || old.launched || owner.compareAndSet(old, old.copy(launched = true))) return
        }
    }
}
/** Pure Kotlin protocol/state machine; accessed only on the serial IO executor. */
data class TrashRef(val nativeId: String, val volume: String) {
    fun wire(): Map<String, String> = mapOf("platform" to "android", "nativeId" to nativeId, "volume" to volume)
}
/** Physical identity pinned before the system request, independent of aliases. */
data class TrashIdentity(val volume: String, val version: String, val generation: Long) {
    fun valid(ref: TrashRef) = volume != "external" && TrashProtocol.validRef(TrashRef(ref.nativeId, volume)) &&
        (ref.volume == "external" || ref.volume == volume) && version.isNotEmpty() && generation >= 0
}
data class TrashPhoto(val ref: TrashRef, val identity: TrashIdentity, val trashed: Boolean?, val favorite: Boolean?)
data class TrashRequest(val operationId: String, val refs: List<TrashRef>)
data class TrashOutcome(val status: String, val error: String? = null) {
    fun wire(ref: TrashRef): Map<String, Any?> = mapOf(
        "ref" to ref.wire(), "status" to status, "error" to error,
        "verified" to (status == "success" || status == "cancelled")
    )
}
data class TrashRecord(val request: TrashRequest, val outcomes: List<TrashOutcome>, val approval: Boolean? = null, val identities: List<TrashIdentity> = emptyList()) {
    val unresolved get() = outcomes.any { it.status == "unknown" }
    fun wire(): Map<String, Any> = mapOf("version" to 1, "operationId" to request.operationId,
        "items" to request.refs.mapIndexed { i, ref -> outcomes[i].wire(ref) })
}
interface TrashJournal {
    fun readAll(): List<TrashRecord>
    fun write(record: TrashRecord)
}
sealed class TrashStart {
    data class Launch(val request: TrashRequest) : TrashStart()
    data class Done(val record: TrashRecord) : TrashStart()
}
object TrashProtocol {
    const val MAX_BATCH = 100
    fun validOperation(id: String) = Regex("[A-Za-z0-9][A-Za-z0-9._:-]{0,79}").matches(id)
    fun validRef(ref: TrashRef) =
        Regex("[1-9][0-9]{0,18}").matches(ref.nativeId) &&
        ref.nativeId.toLongOrNull()?.let { it > 0 } == true &&
        (ref.volume in setOf("external", "external_primary") ||
            Regex("[0-9a-f]{4}-[0-9a-f]{4}").matches(ref.volume))
    fun valid(request: TrashRequest) = validOperation(request.operationId) &&
        request.refs.size in 1..MAX_BATCH && request.refs.map { it.nativeId }.distinct().size == request.refs.size &&
        request.refs.all(::validRef)
    fun uniform(request: TrashRequest, status: String, error: String) =
        TrashRecord(request, request.refs.map { TrashOutcome(status, error) })
    fun observeIdentity(ref: TrashRef, expected: TrashIdentity?, current: TrashPhoto?): Boolean? =
        if (expected != null && expected.valid(ref) && current != null &&
            current.ref.nativeId == ref.nativeId && current.ref.volume == expected.volume &&
            current.identity == expected) current.trashed else null
    fun observe(approved: Boolean?, trashed: Boolean?): TrashOutcome = when {
        trashed == true && approved != false -> TrashOutcome("success")
        trashed == false && approved == false -> TrashOutcome("cancelled")
        else -> TrashOutcome("unknown", "unknown")
    }
}

class TrashCore(private val journal: TrashJournal) {
    private val records = mutableMapOf<String, TrashRecord>()
    var healthy = true
        private set
    init {
        try {
            for (record in journal.readAll()) {
                require(TrashProtocol.valid(record.request))
                require(record.outcomes.size == record.request.refs.size)
                require(record.identities.isEmpty() || (record.identities.size == record.request.refs.size &&
                    record.identities.withIndex().all { (i, pin) -> pin.valid(record.request.refs[i]) }))
                require(records.put(record.request.operationId, record) == null)
            }
            require(records.values.count { it.unresolved } <= 1)
        } catch (_: Exception) { healthy = false }
    }
    val busy get() = !healthy || records.values.any { it.unresolved }
    fun begin(request: TrashRequest, supported: Boolean, identity: ((TrashRef) -> TrashIdentity?)? = null, preflight: (TrashRef) -> String?): TrashStart {
        if (!TrashProtocol.valid(request)) return done(request, "failed", "platformFailure")
        if (!healthy) return done(request, "unknown", "unknown")
        val previous = records[request.operationId]
        if (previous != null) return if (previous.request == request) TrashStart.Done(previous)
            else done(request, "failed", "platformFailure")
        if (!supported) return done(request, "failed", "unsupported")
        if (busy) return done(request, "failed", "busy")
        val errors = request.refs.map(preflight)
        if (errors.any { it != null }) {
            // All-or-none preflight. An eligible item is not silently sent alone.
            val record = TrashRecord(request, errors.map { TrashOutcome("failed", it ?: "platformFailure") })
            return TrashStart.Done(record)
        }
        val pins = if (identity == null) emptyList() else request.refs.map { ref ->
            identity(ref)?.takeIf { it.valid(ref) } ?: return done(request, "failed", "platformFailure")
        }
        val pending = TrashProtocol.uniform(request, "unknown", "unknown").copy(identities = pins)
        if (!persist(pending)) return done(request, "failed", "platformFailure")
        return TrashStart.Launch(request)
    }
    fun complete(id: String?, approved: Boolean?, observe: (TrashRef) -> Boolean?): TrashRecord? {
        val old = records[id] ?: return null
        if (!healthy || !old.unresolved) return old
        // Persist the callback before querying rows: permission can disappear now.
        // A duplicate or stale contradictory callback cannot change that decision.
        if (old.approval != null && approved != old.approval) return old
        val pinned = if (approved != null && old.approval == null) old.copy(approval = approved) else old
        if (pinned !== old && !persist(pinned)) return TrashProtocol.uniform(old.request, "unknown", "unknown")
        return resolve(pinned, pinned.approval, observe)
    }
    fun reconcile(request: TrashRequest, observe: (TrashRef) -> Boolean?): TrashRecord {
        if (!healthy) return TrashProtocol.uniform(request, "unknown", "unknown")
        val old = records[request.operationId]
            ?: return TrashProtocol.uniform(request, "unknown", "unknown")
        if (old.request != request) return TrashProtocol.uniform(request, "failed", "platformFailure")
        if (!old.unresolved) return old
        return resolve(old, old.approval, observe)
    }
    private fun resolve(old: TrashRecord, approved: Boolean?, observe: (TrashRef) -> Boolean?): TrashRecord {
        val result = TrashRecord(old.request, old.outcomes.mapIndexed { index, prior ->
            if (prior.status != "unknown") prior
            else TrashProtocol.observe(approved, try { observe(old.request.refs[index]) } catch (_: Exception) { null })
        }, old.approval, old.identities)
        if (!persist(result)) return TrashProtocol.uniform(old.request, "unknown", "unknown")
        return result
    }
    fun identity(id: String?, ref: TrashRef): TrashIdentity? {
        val old = records[id] ?: return null
        val index = old.request.refs.indexOf(ref)
        return if (index < 0) null else old.identities.getOrNull(index)
    }
    /** Only before launcher invocation: a failed final preflight is known not dispatched. */
    fun notDispatched(id: String, error: String): TrashRecord? {
        val old = records[id] ?: return null
        if (!healthy || old.approval != null) return TrashProtocol.uniform(old.request, "unknown", "unknown")
        if (!old.unresolved) return old
        val stopped = old.copy(outcomes = old.request.refs.map { TrashOutcome("failed", error) })
        return if (persist(stopped)) stopped else TrashProtocol.uniform(old.request, "unknown", "unknown")
    }
    private fun persist(record: TrashRecord): Boolean = try {
        journal.write(record)
        records[record.request.operationId] = record
        true
    } catch (_: Exception) { healthy = false; false }
    private fun done(request: TrashRequest, status: String, error: String) =
        TrashStart.Done(TrashProtocol.uniform(request, status, error))
}
