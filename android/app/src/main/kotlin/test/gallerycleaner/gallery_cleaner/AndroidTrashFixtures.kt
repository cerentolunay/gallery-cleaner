package test.gallerycleaner.gallery_cleaner

import android.app.Activity
import android.content.ContentValues
import android.graphics.Bitmap
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.util.UUID
import java.util.concurrent.Executors

/** Debug-only generated-image catalog. Never enumerates personal albums. */
class AndroidTrashFixtures(private val activity: Activity, messenger: BinaryMessenger,
    private val runtime: AndroidTrashRuntime) {
    private val channel = MethodChannel(messenger, "gallery_cleaner/eng19_fixtures.v1")
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val file = File(activity.noBackupFilesDir, "eng19-fixtures.json")
    private var closed = false
    private fun hash(bytes: ByteArray) = MessageDigest.getInstance("SHA-256").digest(bytes).toList()
    private fun png(): ByteArray {
        val bitmap = Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)
        for (y in 0..63) for (x in 0..63) bitmap.setPixel(x, y,
            if ((x / 8 + y / 8) % 2 == 0) Color.CYAN else Color.MAGENTA)
        return ByteArrayOutputStream().use { output ->
            check(bitmap.compress(Bitmap.CompressFormat.PNG, 100, output))
            bitmap.recycle(); output.toByteArray()
        }
    }
    init {
        channel.setMethodCallHandler { call, reply ->
            if (call.method == "recreate") {
                // Preparing 100 rows can outlive the second busy reply. Recreate
                // only AFTER the actual launcher ran, never before dispatch.
                val deadline = android.os.SystemClock.elapsedRealtime() + 15000
                fun attempt() {
                    if (closed) return
                    if (runtime.confirmationOpen) {
                        reply.success(null)
                        activity.recreate()
                    } else if (android.os.SystemClock.elapsedRealtime() >= deadline) {
                        reply.error("fixtureUnavailable", "No live system confirmation", null)
                    } else main.postDelayed({ attempt() }, 100)
                }
                attempt()
            }
            else io.execute {
                try {
                    check(Build.VERSION.SDK_INT >= 30)
                    val value: Any? = when (call.method) {
                        "prepare" -> {
                            // Existing catalog is read-only recovery, including UNKNOWN.
                            // Only creating new media requires the mutation gate.
                            if (!file.exists()) {
                                check(!runtime.busy && !runtime.legacyBusy())
                                create()
                            }
                            catalog()
                        }
                        "catalog" -> if (file.exists()) catalog() else null
                        "saveOperation" -> {
                            val id = call.argument<String>("operationId") ?: error("invalid")
                            check(TrashProtocol.validOperation(id))
                            val json = JSONObject(file.readText()).put("operationId", id)
                            file.writeText(json.toString()); null
                        }
                        else -> error("invalid")
                    }
                    main.post { if (!closed) reply.success(value) }
                } catch (_: Exception) {
                    main.post { if (!closed) reply.error("fixtureUnavailable", "Synthetic fixture check failed", null) }
                }
            }
        }
    }
    private fun create() {
        val bytes = png()
        val entries = JSONArray()
        val run = UUID.randomUUID().toString()
        for (i in 1..100) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, "eng19_${run}_${i}.png")
                put(MediaStore.MediaColumns.MIME_TYPE, "image/png")
                put(MediaStore.MediaColumns.RELATIVE_PATH, "Pictures/GalleryCleaner_ENG19_Fixtures/")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = requireNotNull(activity.contentResolver.insert(
                MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values))
            requireNotNull(activity.contentResolver.openOutputStream(uri)).use { it.write(bytes) }
            activity.contentResolver.update(uri, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
            entries.put(JSONObject().put("nativeId", uri.lastPathSegment).put("volume", "external_primary").put("platform", "android"))
        }
        file.writeText(JSONObject().put("refs", entries).toString())
    }
    private fun catalog(): Map<String, Any?> {
        val json = JSONObject(file.readText())
        val entries = json.getJSONArray("refs")
        check(entries.length() == 100)
        val expected = hash(png())
        val refs = (0 until entries.length()).map { i ->
            val value = entries.getJSONObject(i)
            val ref = TrashRef(value.getString("nativeId"), value.getString("volume"))
            check(TrashProtocol.validRef(ref) && ref.volume == "external_primary")
            // Exact pinned catalog + original-byte hash, including trashed rows.
            val uri = runtime.uri(ref)
            val args = Bundle().apply { putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE) }
            activity.contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.RELATIVE_PATH,
                MediaStore.MediaColumns.MIME_TYPE, MediaStore.MediaColumns.DISPLAY_NAME), args, null)?.use { cursor ->
                check(cursor.count == 1 && cursor.moveToFirst())
                check(cursor.getString(0) == "Pictures/GalleryCleaner_ENG19_Fixtures/" &&
                    cursor.getString(1) == "image/png" && cursor.getString(2).startsWith("eng19_"))
            } ?: error("fixture unavailable")
            val actual = requireNotNull(activity.contentResolver.openInputStream(uri)).use { it.readBytes() }
            check(hash(actual) == expected)
            ref.wire()
        }
        return mapOf("refs" to refs, "operationId" to if (json.has("operationId")) json.getString("operationId") else null)
    }
    fun dispose() { closed = true; channel.setMethodCallHandler(null); io.shutdown() }
}
