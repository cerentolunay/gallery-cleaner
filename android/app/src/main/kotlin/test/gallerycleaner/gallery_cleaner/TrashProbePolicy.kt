package test.gallerycleaner.gallery_cleaner

/** Pure policy: a callback or an invisible row alone never proves trashing. */
object TrashProbePolicy {
    fun outcome(approved: Boolean?, trashed: Boolean?): String = when {
        approved == true && trashed == true -> "success"
        approved == false && trashed == false -> "cancelled"
        else -> "unknown"
    }

    fun validOperation(id: String?): Boolean =
        id != null && Regex("[A-Za-z0-9-]{1,80}").matches(id)

    fun validMediaUri(scheme: String?, authority: String?, segments: List<String>): Boolean =
        scheme == "content" && authority == "media" &&
            segments.size == 4 && segments[0] == "external_primary" &&
            segments[1] == "images" && segments[2] == "media" &&
            segments[3].toLongOrNull()?.let { it > 0 } == true
}
