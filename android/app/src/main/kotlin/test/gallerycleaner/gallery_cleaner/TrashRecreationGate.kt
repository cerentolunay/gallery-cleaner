package test.gallerycleaner.gallery_cleaner

/** Debug harness only. Recreate once, after the matching launch and Activity pause. */
class TrashRecreationGate {
    private var armed: String? = null
    private var launched: String? = null
    fun arm(operationId: String) {
        require(TrashProtocol.validOperation(operationId))
        // A preflight failure may finish without launching; it may be re-armed.
        check(launched == null)
        armed = operationId
    }
    fun launched(operationId: String) {
        if (armed == operationId) launched = operationId
    }
    fun consumePaused(operationId: String?): Boolean {
        if (operationId == null || operationId != armed || operationId != launched) return false
        clear(operationId)
        return true
    }
    fun clear(operationId: String?) {
        if (operationId != null && armed == operationId) {
            armed = null
            launched = null
        }
    }
}
