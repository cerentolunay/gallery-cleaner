package test.gallerycleaner.gallery_cleaner

import org.junit.Assert.*
import org.junit.Test

class TrashRecreationGateTest {
    @Test fun pauseBeforeMatchingLaunchCannotRecreate() {
        val gate = TrashRecreationGate()
        gate.arm("fixture-a")
        assertFalse(gate.consumePaused("fixture-a"))
        gate.launched("other-request")
        assertFalse(gate.consumePaused("fixture-a"))
        gate.launched("fixture-a")
        assertTrue(gate.consumePaused("fixture-a"))
        assertFalse(gate.consumePaused("fixture-a"))
    }
    @Test fun nullAndStaleOperationsNeverConsumeArmedRequest() {
        val gate = TrashRecreationGate()
        gate.arm("fixture-a"); gate.launched("fixture-a")
        assertFalse(gate.consumePaused(null))
        assertFalse(gate.consumePaused("old-fixture"))
        gate.clear("old-fixture"); gate.clear(null)
        assertTrue(gate.consumePaused("fixture-a"))
    }
    @Test fun completionOrLaunchFailureDisarmsRecreation() {
        val gate = TrashRecreationGate()
        gate.arm("fixture-a"); gate.launched("fixture-a"); gate.clear("fixture-a")
        assertFalse(gate.consumePaused("fixture-a"))
        gate.arm("fixture-b"); gate.launched("fixture-b")
        assertTrue(gate.consumePaused("fixture-b"))
    }
    @Test fun preflightFailureCanBeRearmedWithoutARecreation() {
        val gate = TrashRecreationGate()
        gate.arm("fixture-a"); gate.arm("fixture-b")
        gate.launched("fixture-a")
        assertFalse(gate.consumePaused("fixture-a"))
        gate.launched("fixture-b")
        assertTrue(gate.consumePaused("fixture-b"))
    }
    @Test fun newActivityDoesNotRepeatThePreviousTestHook() {
        val gate = TrashRecreationGate()
        gate.launched("fixture-a")
        assertFalse(gate.consumePaused("fixture-a"))
    }
    @Test(expected = IllegalStateException::class)
    fun cannotReplaceAnArmedLaunchedRequest() {
        val gate = TrashRecreationGate()
        gate.arm("fixture-a"); gate.launched("fixture-a"); gate.arm("fixture-b")
    }
}
