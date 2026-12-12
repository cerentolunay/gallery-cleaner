package test.gallerycleaner.gallery_cleaner

import org.junit.Assert.*
import org.junit.Test

class TrashCoreTest {
    @Test fun absentActivityOperationCannotReleaseLiveLease() {
        val lease = TrashRequestLease(); assertTrue(lease.claim("operation-a"))
        lease.release(null)
        assertTrue(lease.held); assertFalse(lease.claim("operation-b"))
    }
    @Test fun staleActivityCannotReleaseNewOperationLease() {
        val lease = TrashRequestLease(); lease.claim("operation-a"); lease.release("operation-a")
        assertTrue(lease.claim("operation-b")); lease.release("operation-a")
        assertTrue(lease.held); assertFalse(lease.claim("operation-c"))
    }
    @Test fun matchingOperationReleasesLeaseExactlyOnce() {
        val lease = TrashRequestLease(); lease.claim("operation-a"); lease.release("operation-a")
        assertFalse(lease.held); lease.release("operation-a")
        assertTrue(lease.claim("operation-b"))
    }
    private val ref = TrashRef("7", "external")
    private fun request(id: String = "op-1", refs: List<TrashRef> = listOf(ref)) = TrashRequest(id, refs)
    private class MemoryJournal : TrashJournal {
        val records = mutableMapOf<String, TrashRecord>()
        var failRead = false
        var failWrite = false
        override fun readAll() = if (failRead) error("storage") else records.values.toList()
        override fun write(record: TrashRecord) {
            if (failWrite) error("storage")
            records[record.request.operationId] = record
        }
    }
    @Test fun validatesProtocolBoundaries() {
        assertTrue(TrashProtocol.valid(request()))
        for (id in listOf("", "../op", "x".repeat(81), "op/path")) assertFalse(TrashProtocol.valid(request(id)))
        for (id in listOf("0", "-1", "01", "1/path", "9223372036854775808"))
            assertFalse(TrashProtocol.validRef(TrashRef(id, "external")))
        for (volume in listOf("", "internal", "../external", "content://media"))
            assertFalse(TrashProtocol.validRef(TrashRef("7", volume)))
        assertTrue(TrashProtocol.validRef(TrashRef("9223372036854775807", "ab12-34cd")))
        assertFalse(TrashProtocol.valid(request(refs = emptyList())))
        assertFalse(TrashProtocol.valid(request(refs = listOf(ref, ref))))
        assertFalse(TrashProtocol.valid(request(refs = listOf(ref, ref.copy(volume = "external_primary")))))
    }
    @Test fun batchOneHundredAcceptedOneHundredOneRejected() {
        val refs = (1..101).map { TrashRef(it.toString(), "external") }
        assertTrue(TrashProtocol.valid(request(refs = refs.take(100))))
        assertFalse(TrashProtocol.valid(request(refs = refs)))
    }
    @Test fun persistsBeforeLaunchAndBlocksAnotherOperation() {
        val store = MemoryJournal(); val core = TrashCore(store)
        assertTrue(core.begin(request(), true) { null } is TrashStart.Launch)
        assertTrue(store.records["op-1"]!!.unresolved)
        assertTrue(core.busy)
        val busy = core.begin(request("op-2"), true) { error("must not query") } as TrashStart.Done
        assertEquals("busy", busy.record.outcomes.single().error)
    }
    @Test fun sameIdNeverLaunchesTwiceEvenAfterRestart() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }
        val restarted = TrashCore(store)
        val replay = restarted.begin(request(), true) { error("must not query") }
        assertTrue(replay is TrashStart.Done)
        assertEquals("unknown", (replay as TrashStart.Done).record.outcomes.single().status)
    }
    @Test fun reusedIdWithDifferentPayloadIsRejected() {
        val core = TrashCore(MemoryJournal()); core.begin(request(), true) { null }
        val replay = core.begin(request(refs = listOf(TrashRef("8", "external"))), true) { null } as TrashStart.Done
        assertEquals("platformFailure", replay.record.outcomes.single().error)
    }
    @Test fun unsupportedNeverPersistsOrQueries() {
        val store = MemoryJournal(); val core = TrashCore(store)
        val result = core.begin(request(), false) { error("query") } as TrashStart.Done
        assertEquals("unsupported", result.record.outcomes.single().error)
        assertTrue(store.records.isEmpty())
    }
    @Test fun preflightFailureDoesNotSubmitEligibleSubset() {
        val store = MemoryJournal(); val core = TrashCore(store)
        val result = core.begin(request(refs = listOf(ref, TrashRef("8", "external"))), true) {
            if (it == ref) null else "permissionDenied"
        } as TrashStart.Done
        assertTrue(result.record.outcomes.all { it.status == "failed" })
        assertTrue(store.records.isEmpty())
    }
    @Test fun initialJournalFailurePreventsLaunch() {
        val store = MemoryJournal().also { it.failWrite = true }; val core = TrashCore(store)
        assertTrue(core.begin(request(), true) { null } is TrashStart.Done)
        assertFalse(core.healthy); assertTrue(core.busy)
    }
    @Test fun corruptJournalDisablesAllMutations() {
        val core = TrashCore(MemoryJournal().also { it.failRead = true })
        assertFalse(core.healthy)
        assertTrue(core.begin(request(), true) { error("query") } is TrashStart.Done)
    }
    @Test fun approvalRequiresObservableTrashedRow() {
        for (value in listOf(true, false, null)) {
            val core = TrashCore(MemoryJournal()); core.begin(request(), true) { null }
            val result = core.complete("op-1", true) { value }!!
            assertEquals(if (value == true) "success" else "unknown", result.outcomes.single().status)
            assertEquals(value != true, core.busy)
        }
    }
    @Test fun cancellationRequiresObservableUntrashedRow() {
        for (value in listOf(true, false, null)) {
            val core = TrashCore(MemoryJournal()); core.begin(request(), true) { null }
            val result = core.complete("op-1", false) { value }!!
            assertEquals(if (value == false) "cancelled" else "unknown", result.outcomes.single().status)
        }
    }
    @Test fun missingCallbackCannotBeInferredAsCancelled() {
        val store = MemoryJournal(); TrashCore(store).begin(request(), true) { null }
        val restarted = TrashCore(store)
        assertEquals("unknown", restarted.reconcile(request()) { false }.outcomes.single().status)
        assertTrue(restarted.busy)
        assertEquals("success", restarted.reconcile(request()) { true }.outcomes.single().status)
        assertFalse(restarted.busy)
    }
    @Test fun partialBatchKeepsGlobalGateUntilAllItemsVerified() {
        val core = TrashCore(MemoryJournal())
        val req = request(refs = listOf(ref, TrashRef("8", "external")))
        core.begin(req, true) { null }
        assertEquals(listOf("success", "unknown"), core.complete("op-1", true) { it == ref }.let { it!!.outcomes.map { it.status } })
        assertTrue(core.busy)
        assertTrue(core.reconcile(req) { true }.outcomes.all { it.status == "success" })
        assertFalse(core.busy)
    }
    @Test fun completedReceiptIsImmutableAndReplayDoesNotQuery() {
        val core = TrashCore(MemoryJournal()); core.begin(request(), true) { null }
        val result = core.complete("op-1", false) { false }
        assertEquals(result, core.complete("op-1", true) { error("query") })
        assertEquals(result, core.reconcile(request()) { error("query") })
        assertEquals(result, (core.begin(request(), true) { error("query") } as TrashStart.Done).record)
        assertTrue(core.begin(request("op-2"), true) { null } is TrashStart.Launch)
    }
    @Test fun staleCallbackDoesNotCompleteAnotherOperation() {
        val core = TrashCore(MemoryJournal()); core.begin(request(), true) { null }
        core.complete("op-1", false) { false }
        core.begin(request("op-2"), true) { null }
        core.complete("op-1", true) { true }
        assertTrue(core.busy)
        assertNull(core.complete("unrelated", true) { error("query") })
    }
    @Test fun completionWriteFailureIsUnknownAndFailClosed() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }; store.failWrite = true
        assertEquals("unknown", core.complete("op-1", true) { true }!!.outcomes.single().status)
        assertFalse(core.healthy)
        assertTrue(TrashCore(store).busy)
    }
    @Test fun unknownReconcileDoesNotInventAnOperation() {
        val store = MemoryJournal(); val core = TrashCore(store)
        assertEquals("unknown", core.reconcile(request()) { error("query") }.outcomes.single().status)
        assertTrue(store.records.isEmpty())
    }
    @Test fun cancellationCallbackSurvivesMissingRowAndProcessRestart() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }
        assertEquals("unknown", core.complete("op-1", false) { null }!!.outcomes.single().status)
        assertEquals(false, store.records["op-1"]!!.approval)
        val restarted = TrashCore(store)
        assertEquals("cancelled", restarted.reconcile(request()) { false }.outcomes.single().status)
        assertFalse(restarted.busy)
    }
    @Test fun callbackIsDurableBeforeAnObservationThrows() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }
        val unknown = core.complete("op-1", false) {
            assertEquals(false, store.records["op-1"]!!.approval)
            error("read permission lost")
        }!!
        assertTrue(unknown.unresolved)
        assertEquals("cancelled", TrashCore(store).reconcile(request()) { false }.outcomes.single().status)
    }
    @Test fun conflictingCallbackCannotReplaceKnownCancellation() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }
        core.complete("op-1", false) { null }
        val conflict = core.complete("op-1", true) { error("must not observe") }!!
        assertTrue(conflict.unresolved)
        assertEquals(false, conflict.approval)
        assertEquals("cancelled", core.reconcile(request()) { false }.outcomes.single().status)
    }
    @Test fun callbackWriteFailureDoesNotQueryAndKeepsDurablePending() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true) { null }; store.failWrite = true
        assertTrue(core.complete("op-1", false) { error("must not query") }!!.unresolved)
        assertFalse(core.healthy)
        assertNull(store.records["op-1"]!!.approval)
    }
    private val identity = TrashIdentity("external_primary", "store-version-a", 7)
    @Test fun physicalIdentityIsPinnedBeforeDispatchAndRetainedAfterRestart() {
        val store = MemoryJournal(); val core = TrashCore(store)
        assertTrue(core.begin(request(), true, identity = { identity }) { null } is TrashStart.Launch)
        assertEquals(identity, store.records["op-1"]!!.identities.single())
        val restarted = TrashCore(store)
        assertEquals(identity, restarted.identity("op-1", ref))
        assertNull(restarted.identity("op-1", TrashRef("8", "external")))
    }
    @Test fun missingOrInvalidPhysicalPinPreventsDispatch() {
        for (pin in listOf(null, identity.copy(volume = "external"), identity.copy(version = ""), identity.copy(generation = -1))) {
            val store = MemoryJournal(); val core = TrashCore(store)
            assertTrue(core.begin(request(), true, identity = { pin }) { null } is TrashStart.Done)
            assertTrue(store.records.isEmpty())
        }
    }
    @Test fun recycledIdOrVolumeAndMissingIdentityCannotProveSuccess() {
        val current = TrashPhoto(TrashRef("7", "external_primary"), identity, true, false)
        assertEquals(true, TrashProtocol.observeIdentity(ref, identity, current))
        for (changed in listOf(current.copy(identity = identity.copy(version = "reset")),
            current.copy(identity = identity.copy(generation = 8)),
            current.copy(ref = TrashRef("8", "external_primary")),
            current.copy(ref = TrashRef("7", "ab12-34cd")))) {
            assertNull(TrashProtocol.observeIdentity(ref, identity, changed))
        }
        assertNull(TrashProtocol.observeIdentity(ref, null, current))
        assertNull(TrashProtocol.observeIdentity(ref, identity, null))
    }
    @Test fun failedFinalFenceProducesDurableNonDispatchedReceipt() {
        val store = MemoryJournal(); val core = TrashCore(store)
        core.begin(request(), true, identity = { identity }) { null }
        assertEquals("failed", core.notDispatched("op-1", "platformFailure")!!.outcomes.single().status)
        assertFalse(core.busy)
        val replay = TrashCore(store).begin(request(), true) { error("must not query") } as TrashStart.Done
        assertEquals("failed", replay.record.outcomes.single().status)
        assertEquals(identity, replay.record.identities.single())
    }
    @Test fun missingHundredRowsAfterExternalGalleryActionRemainUnknownAcrossRestart() {
        val store = MemoryJournal()
        val req = request(refs = (1..100).map { TrashRef(it.toString(), "external_primary") })
        TrashCore(store).begin(req, true) { null }
        val restarted = TrashCore(store)
        val result = restarted.reconcile(req) { null }
        assertEquals(100, result.outcomes.count { it.status == "unknown" })
        assertEquals(1, store.records.size)
        assertTrue(TrashCore(store).busy)
        val blocked = restarted.begin(request("new-request"), true) { error("must not query") } as TrashStart.Done
        assertEquals("busy", blocked.record.outcomes.single().error)
        assertEquals(result, store.records[req.operationId])
    }
}