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

enum class TrashFixtureProfile(val tag: String, val count: Int, val album: String) {
    BRIDGE("eng19", 100, "GalleryCleaner_ENG19_Fixtures"),
    ORCHESTRATION("eng21", 201, "GalleryCleaner_ENG21_Fixtures")
}
/** Debug-only generated-image catalog. Never enumerates personal albums. */
class AndroidTrashFixtures(private val activity: Activity, messenger: BinaryMessenger,
    private val runtime: AndroidTrashRuntime, private val armRecreation: (String) -> Unit,
    private val profile: TrashFixtureProfile = TrashFixtureProfile.BRIDGE) {
    private val channel = MethodChannel(messenger, "gallery_cleaner/${profile.tag}_fixtures.v1")
    private val album = when {
        profile != TrashFixtureProfile.ORCHESTRATION -> profile.album
        activity.packageName.endsWith(".eng22receiptsandbox") -> "GalleryCleaner_ENG22_Receipt_Fixtures"
        activity.packageName.endsWith(".eng22sandbox") -> "GalleryCleaner_ENG22_Recovery_Fixtures"
        activity.packageName.endsWith(".eng21sandbox2") -> "${profile.album}_Run2"
        else -> profile.album
    }
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val file = File(activity.noBackupFilesDir, "${profile.tag}-fixtures.json")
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
            io.execute {
                try {
                    check(Build.VERSION.SDK_INT >= 30)
                    val value: Any? = when (call.method) {
                        "prepare" -> {
                            check(!runtime.busy && !runtime.legacyBusy())
                            if (!file.exists()) create()
                            catalog(verifyMedia = true)
                        }
                        "catalog" -> if (file.exists()) catalog() else null
                        "validate" -> {
                            check(!runtime.busy && !runtime.legacyBusy())
                            catalog(verifyMedia = true)
                        }
                        "saveOperation" -> {
                            val id = call.argument<String>("operationId") ?: error("invalid")
                            check(TrashProtocol.validOperation(id))
                            val json = JSONObject(file.readText()).put("operationId", id)
                            file.writeText(json.toString()); null
                        }
                        "armRecreation" -> {
                            val id = call.argument<String>("operationId") ?: error("invalid")
                            check(!runtime.busy && !runtime.legacyBusy())
                            check(TrashProtocol.validOperation(id) && JSONObject(file.readText()).getString("operationId") == id)
                            main.post {
                                if (!closed) {
                                    try { armRecreation(id); reply.success(null) }
                                    catch (_: Exception) { reply.error("fixtureUnavailable", "Synthetic fixture check failed", null) }
                                }
                            }
                            return@execute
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
        for (i in 1..profile.count) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, "${profile.tag}_${run}_${i}.png")
                put(MediaStore.MediaColumns.MIME_TYPE, "image/png")
                put(MediaStore.MediaColumns.RELATIVE_PATH, "Pictures/${album}/")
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
    private fun catalog(verifyMedia: Boolean = false): Map<String, Any?> {
        val json = JSONObject(file.readText())
        val entries = json.getJSONArray("refs")
        check(entries.length() == profile.count)
        val expected = if (verifyMedia) hash(png()) else null
        val refs = (0 until entries.length()).map { i ->
            val value = entries.getJSONObject(i)
            val ref = TrashRef(value.getString("nativeId"), value.getString("volume"))
            check(value.getString("platform") == "android" && TrashProtocol.validRef(ref) && ref.volume == "external_primary")
            // Recovery loads only validated private refs: missing media stays UNKNOWN.
            if (verifyMedia) verifyFixture(ref, requireNotNull(expected))
            ref.wire()
        }
        check(refs.map { it["nativeId"] }.distinct().size == profile.count)
        val operation = if (json.has("operationId")) json.getString("operationId") else null
        check(operation == null || TrashProtocol.validOperation(operation))
        return mapOf("refs" to refs, "operationId" to operation)
    }
    private fun verifyFixture(ref: TrashRef, expected: List<Byte>) {
        // New requests require the exact album/MIME/name and original-byte hash.
        val uri = runtime.uri(ref)
        val args = Bundle().apply { putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE) }
        activity.contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.RELATIVE_PATH,
            MediaStore.MediaColumns.MIME_TYPE, MediaStore.MediaColumns.DISPLAY_NAME), args, null)?.use { cursor ->
            check(cursor.count == 1 && cursor.moveToFirst())
            check(cursor.getString(0) == "Pictures/${album}/" &&
                cursor.getString(1) == "image/png" && cursor.getString(2).startsWith("${profile.tag}_"))
        } ?: error("fixture unavailable")
        val actual = requireNotNull(activity.contentResolver.openInputStream(uri)).use { it.readBytes() }
        check(hash(actual) == expected)
    }
    fun dispose() { closed = true; channel.setMethodCallHandler(null); io.shutdown() }
}
