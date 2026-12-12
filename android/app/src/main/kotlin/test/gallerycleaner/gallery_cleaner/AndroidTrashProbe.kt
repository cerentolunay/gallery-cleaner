package test.gallerycleaner.gallery_cleaner

import android.Manifest
import android.app.Activity
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** ENG-06 debug-only, one-fixture spike. No arbitrary URI or file path input. */
class AndroidTrashProbe(private val activity: Activity, messenger: BinaryMessenger,
    private val productionBusy: () -> Boolean = { false }) {
    companion object {
        const val TRASH_REQUEST = 6061
        const val PERMISSION_REQUEST = 6062
        const val FIXTURE_PATH = "Pictures/GalleryCleaner_ENG06_Fixtures/"
        const val FIXTURE_NAME = "eng06_fixture.png"
    }
    private val channel = MethodChannel(messenger, "gallery_cleaner/eng06_trash.v1")
    private val journal = activity.getSharedPreferences("eng06_trash_journal", 0)
    private var trashReply: MethodChannel.Result? = null
    private var permissionReply: MethodChannel.Result? = null
    private val resolver get() = activity.contentResolver

    init {
        channel.setMethodCallHandler { call, reply ->
            // This handler runs on Flutter's platform (main) thread.
            try {
                when (call.method) {
                    "snapshot" -> reply.success(snapshot())
                    "requestPermission" -> requestPermission(reply)
                    "requestTrash" -> requestTrash(call, reply)
                    "reconcile" -> reply.success(reconcile())
                    else -> reply.notImplemented()
                }
            } catch (_: SecurityException) {
                reply.success(response("failed", error = "permissionDenied"))
            } catch (_: Exception) {
                // Never log exception messages, which can contain media references.
                reply.success(response("failed", error = "platformFailure"))
            }
        }
    }

    private fun response(
        status: String,
        canRequest: Boolean = false,
        error: String? = null,
        verified: Boolean = false
    ): Map<String, Any?> = mapOf(
        "version" to 1, "status" to status, "canRequest" to canRequest,
        "error" to error, "verified" to verified
    )

    private fun permissionGranted(): Boolean = when {
        Build.VERSION.SDK_INT >= 34 ->
            activity.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED ||
                activity.checkSelfPermission(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
        Build.VERSION.SDK_INT >= 33 ->
            activity.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        else -> activity.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestPermission(reply: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 30) {
            reply.success(response("unsupported", error = "unsupported"))
            return
        }
        if (productionBusy() || trashReply != null || permissionReply != null || journal.getBoolean("pending", false)) {
            reply.success(response("unknown", error = "busy"))
            return
        }
        if (permissionGranted()) {
            reply.success(snapshot())
            return
        }
        permissionReply = reply
        val permissions = when {
            Build.VERSION.SDK_INT >= 34 -> arrayOf(
                Manifest.permission.READ_MEDIA_IMAGES,
                Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
            )
            Build.VERSION.SDK_INT >= 33 -> arrayOf(Manifest.permission.READ_MEDIA_IMAGES)
            else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        try {
            activity.requestPermissions(permissions, PERMISSION_REQUEST)
        } catch (_: Exception) {
            permissionReply = null
            reply.success(response("failed", error = "platformFailure"))
        }
    }

    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        val reply = permissionReply
        permissionReply = null
        reply?.success(safeSnapshot())
        return true
    }

    private fun safeSnapshot(): Map<String, Any?> = try {
        snapshot()
    } catch (_: Exception) {
        response("failed", error = "platformFailure")
    }

    private fun snapshot(): Map<String, Any?> {
        if (Build.VERSION.SDK_INT < 30) return response("unsupported", error = "unsupported")
        if (journal.getBoolean("pending", false)) return response("unknown", error = "unknown")
        if (!permissionGranted()) return response("permissionDenied", error = "permissionDenied")
        val last = journal.getString("status", null)
        if (last == "success") return reconcile()
        val record = findFixture()
            ?: return response("missingFixture", error = "missingAsset")
        return if (record.second) {
            response("alreadyTrashed", verified = true)
        } else response(if (last == "cancelled") "cancelled" else "ready",
            canRequest = true, verified = true)
    }

    /** Only this exact, generated PNG in its dedicated primary-volume directory. */
    private fun findFixture(): Pair<Uri, Boolean>? {
        if (Build.VERSION.SDK_INT < 30) return null
        val collection = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val args = Bundle().apply {
            putString(ContentResolver.QUERY_ARG_SQL_SELECTION,
                "${MediaStore.MediaColumns.RELATIVE_PATH} = ? AND ${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.MIME_TYPE} = ?")
            putStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS,
                arrayOf(FIXTURE_PATH, FIXTURE_NAME, "image/png"))
            putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE)
        }
        resolver.query(collection, arrayOf(MediaStore.Images.Media._ID,
            MediaStore.MediaColumns.IS_TRASHED), args, null)?.use { cursor ->
            // Refuse duplicate matches rather than silently picking an item.
            if (cursor.count != 1 || !cursor.moveToFirst()) return null
            val uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
            if (!TrashProbePolicy.validMediaUri(uri.scheme, uri.authority, uri.pathSegments)) return null
            return Pair(uri, cursor.getInt(1) == 1)
        }
        return null
    }

    private fun requestTrash(call: MethodCall, reply: MethodChannel.Result) {
        val id = call.argument<String>("operationId")
        if (call.argument<Boolean>("confirmed") != true || !TrashProbePolicy.validOperation(id)) {
            reply.success(response("failed", error = "platformFailure"))
            return
        }
        if (Build.VERSION.SDK_INT < 30) {
            reply.success(response("unsupported", error = "unsupported"))
            return
        }
        if (productionBusy() || trashReply != null || permissionReply != null || journal.getBoolean("pending", false)) {
            reply.success(response("unknown", error = "busy"))
            return
        }
        if (journal.getString("operation", null) == id) {
            reply.success(safeSnapshot())
            return
        }
        if (!permissionGranted()) {
            reply.success(response("permissionDenied", error = "permissionDenied"))
            return
        }
        val record = findFixture()
        if (record == null || record.second || journal.getString("status", null) == "success") {
            reply.success(response("failed", error = "missingAsset"))
            return
        }
        val pendingIntent = MediaStore.createTrashRequest(resolver, listOf(record.first), true)
        // Persist before launching. A lost Activity/callback blocks repeat requests.
        val persisted = journal.edit().putBoolean("pending", true)
            .putString("operation", id).putString("uri", record.first.toString())
            .putString("status", "unknown").commit()
        if (!persisted) {
            reply.success(response("failed", error = "platformFailure"))
            return
        }
        trashReply = reply
        try {
            @Suppress("DEPRECATION")
            activity.startIntentSenderForResult(pendingIntent.intentSender, TRASH_REQUEST,
                null, 0, 0, 0)
        } catch (_: Exception) {
            // Launch uncertainty is not cancellation. Keep the journal unresolved.
            trashReply = null
            reply.success(response("unknown", error = "unknown"))
        }
    }

    /** Query the pinned, previously validated fixture URI, including trashed rows. */
    private fun pinnedTrashed(): Boolean? {
        if (Build.VERSION.SDK_INT < 30 || !permissionGranted()) return null
        val raw = journal.getString("uri", null) ?: return null
        val uri = Uri.parse(raw)
        if (!TrashProbePolicy.validMediaUri(uri.scheme, uri.authority, uri.pathSegments)) return null
        val args = Bundle().apply {
            putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE)
        }
        return try {
            resolver.query(uri, arrayOf(MediaStore.MediaColumns.IS_TRASHED), args, null)?.use {
                if (it.count == 1 && it.moveToFirst()) it.getInt(0) == 1 else null
            }
        } catch (_: Exception) { null }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != TRASH_REQUEST) return false
        // Ignore duplicate callbacks after a verified completion.
        if (!journal.getBoolean("pending", false)) return true
        val approved = when (resultCode) {
            Activity.RESULT_OK -> true
            Activity.RESULT_CANCELED -> false
            else -> null
        }
        val status = TrashProbePolicy.outcome(approved, pinnedTrashed())
        val committed = journal.edit().putString("status", status)
            .putBoolean("pending", status == "unknown").commit()
        val reply = trashReply
        trashReply = null
        if (!committed) {
            reply?.success(response("unknown", error = "unknown"))
        } else {
            reply?.success(response(status, canRequest = status == "cancelled",
                error = if (status == "unknown") "unknown" else null,
                verified = status != "unknown"))
        }
        return true
    }

    private fun reconcile(): Map<String, Any?> {
        if (trashReply != null) return response("unknown", error = "busy")
        if (journal.getString("uri", null) == null || (!journal.getBoolean("pending", false) && journal.getString("status", null) == "cancelled")) return snapshot()
        // A missing/inaccessible row or IS_TRASHED=0 cannot resolve a lost callback.
        if (pinnedTrashed() != true) return response("unknown", error = "unknown")
        if (!journal.edit().putString("status", "success").putBoolean("pending", false).commit())
            return response("unknown", error = "unknown")
        return response("success", verified = true)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        val trash = trashReply
        trashReply = null
        trash?.success(response("unknown", error = "unknown"))
        val permission = permissionReply
        permissionReply = null
        permission?.success(response("failed", error = "platformFailure"))
    }
}
