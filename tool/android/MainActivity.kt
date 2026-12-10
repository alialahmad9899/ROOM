package com.orbitai.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.StatFs
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException

class MainActivity : FlutterActivity() {
    private companion object {
        const val BACKUP_REQUEST_CODE = 8421
    }

    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupAction: String? = null
    private var pendingBackupPath: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitai.app/storage"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "readCapacity" -> {
                    try {
                        val databaseDirectory = getDatabasePath("orbit_ai.db").parentFile
                            ?: filesDir
                        val stats = StatFs(databaseDirectory.absolutePath)
                        result.success(
                            mapOf(
                                "totalBytes" to stats.totalBytes,
                                "availableBytes" to stats.availableBytes,
                                "freeBytes" to stats.freeBytes
                            )
                        )
                    } catch (error: Exception) {
                        result.error(
                            "STORAGE_STATS_UNAVAILABLE",
                            error.message ?: "Unable to read device storage.",
                            null
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitai.app/backup"
        ).setMethodCallHandler { call, result ->
            if (pendingBackupResult != null) {
                result.error(
                    "BACKUP_PICKER_BUSY",
                    "Another backup file selection is already in progress.",
                    null
                )
                return@setMethodCallHandler
            }

            when (call.method) {
                "saveBackup" -> {
                    val sourcePath = call.argument<String>("path")
                    if (sourcePath.isNullOrBlank()) {
                        result.error(
                            "BACKUP_SOURCE_MISSING",
                            "Backup source file path is missing.",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    val suggestedName =
                        call.argument<String>("fileName") ?: "orbit_ai_backup.orbitbackup"
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/octet-stream"
                        putExtra(Intent.EXTRA_TITLE, suggestedName)
                    }
                    pendingBackupResult = result
                    pendingBackupAction = "save"
                    pendingBackupPath = sourcePath
                    try {
                        startActivityForResult(intent, BACKUP_REQUEST_CODE)
                    } catch (error: Exception) {
                        clearPendingBackup()
                        result.error(
                            "BACKUP_SAVE_PICKER_FAILED",
                            error.message ?: "Unable to open the save dialog.",
                            null
                        )
                    }
                }
                "openBackup" -> {
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }
                    pendingBackupResult = result
                    pendingBackupAction = "open"
                    pendingBackupPath = null
                    try {
                        startActivityForResult(intent, BACKUP_REQUEST_CODE)
                    } catch (error: Exception) {
                        clearPendingBackup()
                        result.error(
                            "BACKUP_OPEN_PICKER_FAILED",
                            error.message ?: "Unable to open the file picker.",
                            null
                        )
                    }
                }
                "stageBackup" -> {
                    try {
                        val uri = call.argument<String>("uri")
                        val maxBytes = call.argument<Number>("maxBytes")?.toLong()
                        result.success(stageBackupFile(uri, maxBytes))
                    } catch (error: Exception) {
                        result.error(
                            "BACKUP_STAGE_FAILED",
                            error.message ?: "Unable to stage the selected backup safely.",
                            null
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }

    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != BACKUP_REQUEST_CODE) return

        val result = pendingBackupResult ?: return
        val action = pendingBackupAction
        val sourcePath = pendingBackupPath
        clearPendingBackup()

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return
        }

        val selectedUri = data.data!!
        try {
            when (action) {
                "save" -> {
                    val sourceFile = File(
                        sourcePath ?: throw FileNotFoundException(
                            "Backup source path was not retained."
                        )
                    )
                    if (!sourceFile.isFile) {
                        throw FileNotFoundException("Backup source file was not found.")
                    }
                    val destination = contentResolver.openOutputStream(selectedUri)
                        ?: throw FileNotFoundException("Unable to open the selected destination.")
                    destination.use { output ->
                        sourceFile.inputStream().buffered().use { input ->
                            input.copyTo(output)
                        }
                    }
                    result.success(true)
                }
                "open" -> {
                    result.success(
                        mapOf(
                            "uri" to selectedUri.toString(),
                            "sizeBytes" to queryDocumentSize(selectedUri)
                        )
                    )
                }
                else -> result.error(
                    "BACKUP_PICKER_STATE_INVALID",
                    "Backup picker action was lost.",
                    null
                )
            }
        } catch (error: Exception) {
            result.error(
                "BACKUP_FILE_TRANSFER_FAILED",
                error.message ?: "Backup file transfer failed.",
                null
            )
        }
    }

    private fun queryDocumentSize(uri: Uri): Long? {
        return try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.SIZE),
                null,
                null,
                null
            )?.use { cursor ->
                val sizeColumn = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (sizeColumn < 0 || !cursor.moveToFirst()) {
                    null
                } else {
                    cursor.getLong(sizeColumn).takeIf { it >= 0L }
                }
            }
        } catch (_: Exception) {
            // Providers may not expose OpenableColumns.SIZE. The staged
            // streaming byte cap still protects the application cache.
            null
        }
    }

    // Copies a selected document only after Dart has checked the current
    // storage budget. The streaming cap also protects providers that cannot
    // report an accurate OpenableColumns.SIZE value.
    private fun stageBackupFile(uriString: String?, maxBytes: Long?): String {
        if (uriString.isNullOrBlank()) {
            throw IllegalArgumentException("Selected backup URI is missing.")
        }
        if (maxBytes == null || maxBytes <= 0L) {
            throw IllegalArgumentException("Safe backup staging limit is invalid.")
        }

        val sourceUri = Uri.parse(uriString)
        val importFile = File.createTempFile(
            "orbit_ai_backup_import_",
            ".orbitbackup",
            cacheDir
        )
        try {
            val input = contentResolver.openInputStream(sourceUri)
                ?: throw FileNotFoundException("Unable to open the selected backup.")
            input.use { source ->
                importFile.outputStream().buffered().use { output ->
                    val buffer = ByteArray(16 * 1024)
                    var copiedBytes = 0L
                    while (true) {
                        val count = source.read(buffer)
                        if (count < 0) break
                        if (count == 0) continue
                        val nextBytes = count.toLong()
                        if (nextBytes > maxBytes - copiedBytes) {
                            throw FileNotFoundException(
                                "Selected backup exceeds the safe temporary storage limit."
                            )
                        }
                        copiedBytes += nextBytes
                        output.write(buffer, 0, count)
                    }
                }
            }
            return importFile.absolutePath
        } catch (error: Exception) {
            importFile.delete()
            throw error
        }
    }

    private fun clearPendingBackup() {
        pendingBackupResult = null
        pendingBackupAction = null
        pendingBackupPath = null
    }

}
