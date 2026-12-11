package de.hulul.hulul

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    // In-app calls (2026-11-25): the screen goes dark at the ear, like a
    // normal phone call (proximity sensor). Dart: EarScreen in call_controller.dart.
    private var ear: PowerManager.WakeLock? = null

    // Round 14 (owner): attaching opens a chooser like WhatsApp (Gallery,
    // Files, Drive, Acrobat ...) instead of Drive only. Dart: pickAttachments.
    private var pickResult: MethodChannel.Result? = null
    private val pickCode = 4711

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hulul/pick")
            .setMethodCallHandler { call, result ->
                if (call.method != "pick") { result.notImplemented(); return@setMethodCallHandler }
                pickResult?.success(null)
                pickResult = result
                val get = Intent(Intent.ACTION_GET_CONTENT).apply {
                    type = "*/*"
                    addCategory(Intent.CATEGORY_OPENABLE)
                    putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/*", "application/pdf"))
                    putExtra(Intent.EXTRA_ALLOW_MULTIPLE, call.argument<Boolean>("multiple") ?: true)
                }
                try {
                    startActivityForResult(Intent.createChooser(get, call.argument<String>("title") ?: ""), pickCode)
                } catch (e: Exception) {
                    pickResult = null
                    result.error("no_picker", e.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hulul/proximity")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "on" -> { earOn(); result.success(null) }
                    "off" -> { earOff(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun earOn() {
        if (ear?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (!pm.isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK)) return
        ear = pm.newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK, "hulul:call-ear").apply {
            setReferenceCounted(false)
            acquire(3 * 60 * 60 * 1000L) // never longer than the longest call
        }
    }

    private fun earOff() {
        ear?.let { if (it.isHeld) it.release(PowerManager.RELEASE_FLAG_WAIT_FOR_NO_PROXIMITY) }
        ear = null
    }

    @Deprecated("Activity result API would need a fragment; this is enough here")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickCode) return
        val result = pickResult ?: return
        pickResult = null
        if (resultCode != Activity.RESULT_OK || data == null) { result.success(emptyList<Any>()); return }
        val uris = mutableListOf<Uri>()
        data.clipData?.let { c -> for (i in 0 until c.itemCount) uris.add(c.getItemAt(i).uri) }
        if (uris.isEmpty()) data.data?.let { uris.add(it) }
        Thread {
            val out = uris.take(5).mapNotNull { u -> try { readPicked(u) } catch (e: Exception) { null } }
            runOnUiThread { result.success(out) }
        }.start()
    }

    /** Name + bytes; photos are made smaller (max 2000 px, JPEG 70) like before. */
    private fun readPicked(uri: Uri): Map<String, Any>? {
        var name = "file"
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) c.getString(0)?.let { name = it }
        }
        val mime = contentResolver.getType(uri) ?: ""
        if (mime == "application/pdf" || name.lowercase().endsWith(".pdf")) {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return null
            return mapOf("name" to if (name.lowercase().endsWith(".pdf")) name else "$name.pdf", "bytes" to bytes)
        }
        if (!mime.startsWith("image/")) {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return null
            return mapOf("name" to name, "bytes" to bytes)
        }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= 2000) sample *= 2
        var bmp = contentResolver.openInputStream(uri)?.use {
            BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample })
        } ?: return null
        if (Build.VERSION.SDK_INT >= 24) {
            val turn = contentResolver.openInputStream(uri)?.use {
                when (ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)) {
                    ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                    ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                    ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                    else -> 0f
                }
            } ?: 0f
            if (turn != 0f) {
                bmp = Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, Matrix().apply { postRotate(turn) }, true)
            }
        }
        val big = maxOf(bmp.width, bmp.height)
        if (big > 2000) {
            val f = 2000f / big
            bmp = Bitmap.createScaledBitmap(bmp, (bmp.width * f).toInt(), (bmp.height * f).toInt(), true)
        }
        val buf = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.JPEG, 70, buf)
        val base = name.substringBeforeLast('.', name)
        return mapOf("name" to "$base.jpg", "bytes" to buf.toByteArray())
    }

    override fun onDestroy() {
        earOff()
        super.onDestroy()
    }
}
