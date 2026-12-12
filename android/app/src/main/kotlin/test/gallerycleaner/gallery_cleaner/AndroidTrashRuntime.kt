package test.gallerycleaner.gallery_cleaner

import android.app.PendingIntent
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import java.io.File
import java.util.concurrent.Executors

/** One process-wide IO lane; no Activity is retained across recreation. */
class AndroidTrashRuntime private constructor(private val context: Context) {
    companion object {
        @Volatile private var instance: AndroidTrashRuntime? = null
        fun get(context: Context): AndroidTrashRuntime = instance ?: synchronized(this) {
            instance ?: AndroidTrashRuntime(context.applicationContext).also { instance = it }
        }
    }
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val photos = AndroidTrashPhotos(context)
    private lateinit var core: TrashCore
    private val lease = TrashRequestLease()
    @Volatile private var blocked = true
    val busy get() = blocked || lease.held
    val confirmationOpen get() = lease.launched
    fun launched(id: String) = lease.markLaunched(id)
    init {
        io.execute {
            core = TrashCore(AndroidTrashJournal(File(context.noBackupFilesDir, "trash-v1")))
            blocked = core.busy
        }
    }
    fun capabilities(reply: (Map<String, Any>) -> Unit) = io.execute {
        val value = mapOf("version" to 1, "supported" to (Build.VERSION.SDK_INT >= 30 && core.healthy),
            "maxBatchSize" to TrashProtocol.MAX_BATCH)
        main.post { reply(value) }
    }
    fun legacyBusy() = context.getSharedPreferences("eng06_trash_journal", 0).getBoolean("pending", false)
    fun uri(ref: TrashRef): Uri = AndroidTrashPhotos.uri(ref)
    private fun preflight(ref: TrashRef, snapshots: MutableMap<TrashRef, TrashPhoto>): String? = try {
        if (!photos.canRead()) "permissionDenied"
        else {
            val row = photos.inspect(ref)
            when {
                row == null || row.trashed != false -> "missingAsset"
                row.favorite != false -> "platformFailure"
                else -> { snapshots[ref] = row; null }
            }
        }
    } catch (_: SecurityException) { "permissionDenied" }
      catch (_: Exception) { "platformFailure" }
    private fun observe(id: String?, ref: TrashRef): Boolean? = try {
        TrashProtocol.observeIdentity(ref, core.identity(id, ref), photos.inspect(ref))
    } catch (_: Exception) { null }
    private fun finalPreflight(request: TrashRequest): String? = try {
        if (!photos.canRead()) "permissionDenied"
        else if (request.refs.any { ref ->
            val row = photos.inspect(ref)
            TrashProtocol.observeIdentity(ref, core.identity(request.operationId, ref), row) != false || row?.favorite != false
        }) "platformFailure" else null
    } catch (_: SecurityException) { "permissionDenied" }
      catch (_: Exception) { "platformFailure" }

    fun request(request: TrashRequest, launch: (PendingIntent) -> Unit, reply: (TrashRecord) -> Unit) {
        if (legacyBusy() || !lease.claim(request.operationId)) {
            reply(TrashProtocol.uniform(request, "failed", "busy")); return
        }
        io.execute {
            try {
                val snapshots = mutableMapOf<TrashRef, TrashPhoto>()
                when (val start = core.begin(request, Build.VERSION.SDK_INT >= 30,
                    identity = { snapshots[it]?.identity }, preflight = { preflight(it, snapshots) })) {
                    is TrashStart.Done -> {
                        lease.release(request.operationId)
                        blocked = core.busy
                        main.post { reply(start.record) }
                    }
                    is TrashStart.Launch -> {
                        blocked = true
                        val error = finalPreflight(request)
                        if (error != null) {
                            val row = core.notDispatched(request.operationId, error)!!
                            blocked = core.busy; lease.release(request.operationId)
                            main.post { reply(row) }
                        } else {
                            // Durable record and a second identity/favorite fence precede construction.
                            val pending = try {
                                if (Build.VERSION.SDK_INT < 30) throw UnsupportedOperationException()
                                MediaStore.createTrashRequest(context.contentResolver, request.refs.map { ref ->
                                    uri(TrashRef(ref.nativeId, requireNotNull(core.identity(request.operationId, ref)).volume))
                                }, true)
                            } catch (failure: Exception) {
                                val row = core.notDispatched(request.operationId, if (failure is SecurityException) "permissionDenied" else "platformFailure")!!
                                blocked = core.busy; lease.release(request.operationId)
                                main.post { reply(row) }
                                return@execute
                            }
                            main.post { launch(pending) }
                        }
                    }
                }
            } catch (_: Exception) {
                blocked = core.busy
                lease.release(request.operationId)
                main.post { reply(TrashProtocol.uniform(request, "unknown", "unknown")) }
            }
        }
    }
    /** Called only when the Activity was disposed before launcher invocation. */
    fun notLaunched(id: String, reply: (TrashRecord?) -> Unit) = io.execute {
        val record = core.notDispatched(id, "busy")
        blocked = core.busy; lease.release(id)
        main.post { reply(record) }
    }
    fun completed(id: String?, approved: Boolean?, reply: (TrashRecord?) -> Unit) = io.execute {
        val record = core.complete(id, approved) { observe(id, it) }
        blocked = core.busy
        lease.release(id)
        main.post { reply(record) }
    }
    fun reconcile(request: TrashRequest, reply: (TrashRecord) -> Unit) = io.execute {
        // A live system prompt cannot be settled by a parallel read.
        val record = if (lease.held) TrashProtocol.uniform(request, "unknown", "busy")
            else core.reconcile(request) { observe(request.operationId, it) }
        blocked = core.busy
        main.post { reply(record) }
    }
    fun abandoned(id: String?) {
        // Only drops the Activity's live lease; the durable unresolved gate remains.
        lease.release(id)
    }
}