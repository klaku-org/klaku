package org.klaku.files

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import java.io.File

/** A file in shared storage, handed to another app to open: a `content:`
 *  address for it, which Android lets only the app it was given to read,
 *  for as long as it has it. AndroidX's FileProvider, the little of it
 *  Files needs. */
class OpenProvider : ContentProvider() {
    override fun onCreate() = true

    override fun getType(uri: Uri): String = typeOf(fileOf(uri))

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor =
        ParcelFileDescriptor.open(fileOf(uri), ParcelFileDescriptor.MODE_READ_ONLY)

    /** Its name and size, which the app opening it asks to show. */
    override fun query(uri: Uri, projection: Array<out String>?, selection: String?, args: Array<out String>?, sort: String?): Cursor {
        val file = fileOf(uri)
        val columns = arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        return MatrixCursor(columns, 1).apply { addRow(arrayOf<Any>(file.name, file.length())) }
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = 0

    companion object {
        private const val authority = "org.klaku.files.open"

        fun uriFor(file: File): Uri = Uri.Builder().scheme("content").authority(authority).path(file.absolutePath).build()

        fun fileOf(uri: Uri) = File(uri.path!!)

        fun typeOf(file: File): String =
            MimeTypeMap.getSingleton().getMimeTypeFromExtension(file.extension.lowercase()) ?: "application/octet-stream"
    }
}
