package test.gallerycleaner.gallery_cleaner

import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest

/** Private no-backup native receipts, not the application's session database. */
class AndroidTrashJournal(private val directory: File) : TrashJournal {
    private fun name(id: String) = MessageDigest.getInstance("SHA-256")
        .digest(id.toByteArray(Charsets.UTF_8)).joinToString("") { "%02x".format(it) } + ".json"

    override fun readAll(): List<TrashRecord> {
        if (!directory.exists()) return emptyList()
        require(directory.isDirectory)
        val names = requireNotNull(directory.list()).map {
            if (it.endsWith(".json.bak")) it.removeSuffix(".bak") else it
        }.filter { it.endsWith(".json") }.toSet()
        return names.map { filename ->
            val json = JSONObject(AtomicFile(File(directory, filename)).openRead().use {
                it.readBytes().toString(Charsets.UTF_8)
            })
            require(json.getInt("version") == 1)
            val id = json.getString("operationId")
            require(filename == name(id))
            val entries = json.getJSONArray("items")
            val refs = mutableListOf<TrashRef>()
            val outcomes = mutableListOf<TrashOutcome>()
            for (i in 0 until entries.length()) {
                val item = entries.getJSONObject(i)
                val ref = item.getJSONObject("ref")
                require(ref.getString("platform") == "android")
                refs += TrashRef(ref.getString("nativeId"), ref.getString("volume"))
                val status = item.getString("status")
                val error = if (item.isNull("error")) null else item.getString("error")
                require(status in setOf("success", "cancelled", "failed", "unknown"))
                require(error == null || error in setOf("permissionDenied", "unsupported", "missingAsset", "busy", "platformFailure", "unknown"))
                require(if (status in setOf("success", "cancelled")) error == null else error != null)
                outcomes += TrashOutcome(status, error)
            }
            TrashRecord(TrashRequest(id, refs), outcomes)
        }
    }

    override fun write(record: TrashRecord) {
        require(directory.isDirectory || directory.mkdirs())
        val file = AtomicFile(File(directory, name(record.request.operationId)))
        val items = JSONArray()
        record.request.refs.forEachIndexed { i, ref -> items.put(JSONObject(record.outcomes[i].wire(ref))) }
        val bytes = JSONObject().put("version", 1).put("operationId", record.request.operationId)
            .put("items", items).toString().toByteArray(Charsets.UTF_8)
        val stream = file.startWrite()
        try {
            stream.write(bytes)
            file.finishWrite(stream)
            check(file.openRead().use { it.readBytes().contentEquals(bytes) })
        } catch (failure: Exception) {
            file.failWrite(stream)
            throw failure
        }
    }
}
