package test.gallerycleaner.gallery_cleaner

import android.Manifest
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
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
    private lateinit var core: TrashCore
    private val lease = TrashRequestLease()
    @Volatile private var blocked = true
    val busy get() = blocked || lease.held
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
    fun uri(ref: TrashRef): Uri = ContentUris.withAppendedId(
        MediaStore.Images.Media.getContentUri(ref.volume), ref.nativeId.toLong())
    private fun hasPermission(): Boolean = when {
        Build.VERSION.SDK_INT >= 34 -> context.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
        Build.VERSION.SDK_INT >= 33 -> context.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        else -> context.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
    }
    private fun volumeAvailable(ref: TrashRef) = Build.VERSION.SDK_INT >= 30 &&
        (ref.volume == "external" || ref.volume in MediaStore.getExternalVolumeNames(context))
    private fun query(ref: TrashRef): Pair<Boolean, Boolean>? {
        if (Build.VERSION.SDK_INT < 30 || !hasPermission() || !volumeAvailable(ref)) return null
        val args = Bundle().apply { putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE) }
        return context.contentResolver.query(uri(ref), arrayOf(MediaStore.MediaColumns.IS_TRASHED,
            MediaStore.MediaColumns.IS_FAVORITE, MediaStore.MediaColumns.MIME_TYPE), args, null)?.use { cursor ->
            if (cursor.count != 1 || !cursor.moveToFirst() || cursor.isNull(0) || cursor.isNull(1) ||
                !cursor.getString(2).startsWith("image/")) null
            else Pair(cursor.getInt(0) == 1, cursor.getInt(1) == 1)
        }
    }
    private fun preflight(ref: TrashRef): String? = try {
        if (!hasPermission()) "permissionDenied"
        else {
            val row = query(ref)
            when {
                row == null -> "missingAsset"
                row.first -> "missingAsset"
                row.second -> "platformFailure" // Favorites never enter a system request.
                else -> null
            }
        }
    } catch (_: SecurityException) { "permissionDenied" }
      catch (_: Exception) { "platformFailure" }
    private fun observe(ref: TrashRef): Boolean? = try { query(ref)?.first } catch (_: Exception) { null }

    fun request(request: TrashRequest, launch: (PendingIntent) -> Unit, reply: (TrashRecord) -> Unit) {
        if (legacyBusy() || !lease.claim(request.operationId)) {
            reply(TrashProtocol.uniform(request, "failed", "busy")); return
        }
        io.execute {
            try {
                when (val start = core.begin(request, Build.VERSION.SDK_INT >= 30, ::preflight)) {
                    is TrashStart.Done -> {
                        lease.release(request.operationId)
                        blocked = core.busy
                        main.post { reply(start.record) }
                    }
                    is TrashStart.Launch -> {
                        blocked = true
                        // The durable pending record precedes request construction and launch.
                        val pending = MediaStore.createTrashRequest(context.contentResolver, request.refs.map(::uri), true)
                        main.post { launch(pending) }
                    }
                }
            } catch (_: Exception) {
                blocked = core.busy
                lease.release(request.operationId)
                main.post { reply(TrashProtocol.uniform(request, "unknown", "unknown")) }
            }
        }
    }
    fun completed(id: String?, approved: Boolean?, reply: (TrashRecord?) -> Unit) = io.execute {
        val record = core.complete(id, approved, ::observe)
        blocked = core.busy
        lease.release(id)
        main.post { reply(record) }
    }
    fun reconcile(request: TrashRequest, reply: (TrashRecord) -> Unit) = io.execute {
        val record = core.reconcile(request, ::observe)
        blocked = core.busy
        main.post { reply(record) }
    }
    fun abandoned(id: String?) {
        // Only drops the Activity's live lease; the durable unresolved gate remains.
        lease.release(id)
    }
}
