package test.gallerycleaner.gallery_cleaner

import android.Manifest
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore

/** Exact Images-row metadata only; no paths, bytes, thumbnails or logging. */
internal class AndroidTrashPhotos(private val context: Context) {
    fun canRead(): Boolean = when {
        Build.VERSION.SDK_INT >= 34 -> context.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
        Build.VERSION.SDK_INT >= 33 -> context.checkSelfPermission(Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
        else -> context.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
    }
    fun inspect(ref: TrashRef): TrashPhoto? {
        if (Build.VERSION.SDK_INT < 30 || !TrashProtocol.validRef(ref)) return null
        if (!canRead()) throw SecurityException()
        val volumes = MediaStore.getExternalVolumeNames(context)
        val args = Bundle().apply { putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE) }
        val resolver = context.contentResolver
        // Resolve an aggregate alias once, then read/version the physical volume.
        val physical = if (ref.volume != "external") ref else {
            resolver.query(uri(ref), arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.VOLUME_NAME), args, null)?.use { c ->
                if (c.count != 1 || !c.moveToFirst() || c.isNull(0) || c.isNull(1) || c.getLong(0).toString() != ref.nativeId) null
                else TrashRef(ref.nativeId, c.getString(1))
            } ?: return null
        }
        if (physical.volume !in volumes || physical.volume == "external") return null
        val before = MediaStore.getVersion(context, physical.volume) ?: return null
        val row = resolver.query(uri(physical), arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.VOLUME_NAME,
            MediaStore.MediaColumns.GENERATION_ADDED, MediaStore.MediaColumns.IS_TRASHED,
            MediaStore.MediaColumns.IS_FAVORITE, MediaStore.MediaColumns.MIME_TYPE), args, null)?.use { c ->
            if (c.count != 1 || !c.moveToFirst() || (0..2).any { c.isNull(it) } || c.isNull(5)) return@use null
            if (c.getLong(0).toString() != physical.nativeId || c.getString(1) != physical.volume || !c.getString(5).startsWith("image/")) return@use null
            val identity = TrashIdentity(physical.volume, before, c.getLong(2))
            if (!identity.valid(ref)) return@use null
            TrashPhoto(physical, identity, if (c.isNull(3)) null else c.getInt(3) == 1,
                if (c.isNull(4)) null else c.getInt(4) == 1)
        }
        if (!canRead()) throw SecurityException()
        return row.takeIf { MediaStore.getVersion(context, physical.volume) == before }
    }
    companion object {
        fun uri(ref: TrashRef): android.net.Uri {
            require(TrashProtocol.validRef(ref))
            return ContentUris.withAppendedId(MediaStore.Images.Media.getContentUri(ref.volume), ref.nativeId.toLong())
        }
    }
}