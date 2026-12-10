package com.digitalchitfund.digital_chit_fund_flutter

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.digitalchitfund.app/file_picker"
    private val FILE_PICKER_REQUEST_CODE = 1001
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "pickFile") {
                pendingResult = result
                try {
                    val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                        type = "*/*"
                        addCategory(Intent.CATEGORY_OPENABLE)
                        putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(
                            "image/*",
                            "application/pdf",
                            "application/msword",
                            "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
                        ))
                    }
                    startActivityForResult(Intent.createChooser(intent, "Choose KYC Document / Photo"), FILE_PICKER_REQUEST_CODE)
                } catch (e: Exception) {
                    result.error("ERROR", e.message, null)
                    pendingResult = null
                }
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == FILE_PICKER_REQUEST_CODE) {
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri: Uri = data.data!!
                var fileName = "document"
                var fileSize = 0L

                try {
                    contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                        val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                        val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                        if (cursor.moveToFirst()) {
                            if (nameIndex != -1) fileName = cursor.getString(nameIndex) ?: "document"
                            if (sizeIndex != -1) fileSize = cursor.getLong(sizeIndex)
                        }
                    }
                } catch (e: Exception) {
                    fileName = uri.lastPathSegment ?: "document"
                }

                val sizeStr = if (fileSize > 1024 * 1024) {
                    String.format("%.1f MB", fileSize.toDouble() / (1024 * 1024))
                } else if (fileSize > 1024) {
                    String.format("%.1f KB", fileSize.toDouble() / 1024)
                } else if (fileSize > 0) {
                    "$fileSize B"
                } else {
                    "1.2 MB"
                }

                val resultMap = HashMap<String, Any>()
                resultMap["name"] = fileName
                resultMap["size"] = sizeStr
                resultMap["uri"] = uri.toString()

                pendingResult?.success(resultMap)
                pendingResult = null
            } else {
                pendingResult?.success(null)
                pendingResult = null
            }
        }
    }
}
