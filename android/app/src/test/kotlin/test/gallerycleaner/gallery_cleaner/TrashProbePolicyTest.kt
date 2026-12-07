package test.gallerycleaner.gallery_cleaner

import org.junit.Assert.*
import org.junit.Test

class TrashProbePolicyTest {
    @Test fun successRequiresBothApprovalAndObservedTrash() {
        assertEquals("success", TrashProbePolicy.outcome(true, true))
        assertEquals("unknown", TrashProbePolicy.outcome(true, false))
        assertEquals("unknown", TrashProbePolicy.outcome(true, null))
    }
    @Test fun cancellationRequiresObservedPreservation() {
        assertEquals("cancelled", TrashProbePolicy.outcome(false, false))
        assertEquals("unknown", TrashProbePolicy.outcome(false, true))
        assertEquals("unknown", TrashProbePolicy.outcome(false, null))
    }
    @Test fun lostCallbackNeverBecomesSuccessFromVisibilityAlone() {
        assertEquals("unknown", TrashProbePolicy.outcome(null, null))
        assertEquals("unknown", TrashProbePolicy.outcome(null, false))
        assertEquals("unknown", TrashProbePolicy.outcome(null, true))
    }
    @Test fun rejectsNonMediaOrNonPrimaryImageUris() {
        assertTrue(TrashProbePolicy.validMediaUri("content", "media", listOf("external_primary", "images", "media", "1")))
        for (segments in listOf(
            listOf("external_primary", "video", "media", "1"),
            listOf("external", "images", "media", "1"),
            listOf("external_primary", "images", "media", "-1"),
            listOf("external_primary", "images", "media", "0"),
            listOf("external_primary", "images", "media", "abc"),
            listOf("external_primary", "images", "media")
        )) assertFalse(TrashProbePolicy.validMediaUri("content", "media", segments))
        assertFalse(TrashProbePolicy.validMediaUri("file", "media", listOf("external_primary", "images", "media", "1")))
        assertFalse(TrashProbePolicy.validMediaUri("content", "other", listOf("external_primary", "images", "media", "1")))
    }
    @Test fun validatesOperationIdsBeforeAnyRequest() {
        assertTrue(TrashProbePolicy.validOperation("eng06-123-1"))
        for (id in listOf(null, "", "../asset", "photo id", "x".repeat(81)))
            assertFalse(TrashProbePolicy.validOperation(id))
    }
}
