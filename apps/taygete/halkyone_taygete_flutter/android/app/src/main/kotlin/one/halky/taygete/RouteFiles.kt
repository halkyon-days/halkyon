package one.halky.taygete

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Routes' files (ADR 0030, D45): a GPX file opened with Taygete or shared to it,
 * handed to the app as it listens (now, or once it does), and a route shared
 * out through Android's share sheet.
 */
class RouteFiles(private val activity: Activity) : MethodChannel.MethodCallHandler {
  companion object {
    /** A route's file is far smaller; anything larger isn't read. */
    const val MAX_BYTES = 20L * 1024 * 1024
  }

  private var sink: EventChannel.EventSink? = null
  private val waiting = mutableListOf<Map<String, Any>>()

  val opened =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        waiting.forEach(events::success)
        waiting.clear()
      }

      override fun onCancel(arguments: Any?) {
        sink = null
      }
    }

  /** Takes in the file [intent] opens or shares, if any. */
  fun onIntent(intent: Intent?) {
    val uri =
      when (intent?.action) {
        Intent.ACTION_VIEW -> intent.data
        Intent.ACTION_SEND ->
          @Suppress("DEPRECATION")
          (intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))
        else -> null
      } ?: return
    val file = read(uri) ?: return
    sink?.success(file) ?: waiting.add(file)
  }

  private fun read(uri: Uri): Map<String, Any>? =
    try {
      val resolver = activity.contentResolver
      var name = uri.lastPathSegment ?: "route.gpx"
      var size = -1L
      resolver.query(uri, null, null, null, null)?.use { cursor ->
        if (cursor.moveToFirst()) {
          cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME).takeIf { it >= 0 }?.let {
            cursor.getString(it)?.let { shown -> name = shown }
          }
          cursor.getColumnIndex(OpenableColumns.SIZE).takeIf { it >= 0 }?.let {
            size = cursor.getLong(it)
          }
        }
      }
      if (size > MAX_BYTES) {
        null
      } else {
        resolver.openInputStream(uri)?.use { input ->
          val bytes = input.readUpTo(MAX_BYTES + 1)
          if (bytes.size > MAX_BYTES) null else mapOf("name" to name, "bytes" to bytes)
        }
      }
    } catch (_: Exception) {
      null
    }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    if (call.method != "share") {
      result.notImplemented()
      return
    }
    val name = File(call.argument<String>("name")!!).name
    val bytes = call.argument<ByteArray>("bytes")!!
    // A folder of its own, emptied each time: only the file shared last stays.
    val folder = File(activity.cacheDir, "shared").apply {
      deleteRecursively()
      mkdirs()
    }
    val file = File(folder, name).apply { writeBytes(bytes) }
    val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.files", file)
    val send =
      Intent(Intent.ACTION_SEND).apply {
        type = call.argument<String>("mimeType") ?: "application/gpx+xml"
        putExtra(Intent.EXTRA_STREAM, uri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
      }
    activity.startActivity(Intent.createChooser(send, null))
    result.success(null)
  }
}

/** Up to [limit] bytes of the stream. */
private fun java.io.InputStream.readUpTo(limit: Long): ByteArray {
  val out = java.io.ByteArrayOutputStream()
  val buffer = ByteArray(64 * 1024)
  var total = 0L
  while (total < limit) {
    val read = read(buffer, 0, minOf(buffer.size.toLong(), limit - total).toInt())
    if (read < 0) break
    out.write(buffer, 0, read)
    total += read
  }
  return out.toByteArray()
}
