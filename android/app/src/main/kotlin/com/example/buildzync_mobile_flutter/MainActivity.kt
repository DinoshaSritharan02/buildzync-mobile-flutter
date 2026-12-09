package com.example.buildzync_mobile_flutter

import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    companion object {
        private const val UPDATER_CHANNEL = "com.buildzync/app_updater"
        private const val DOC_TOOLS_CHANNEL = "com.buildzync/document_tools"
    }

    private val ioExecutor = Executors.newCachedThreadPool()

    override fun onDestroy() {
        ioExecutor.shutdown()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAppVersion" -> {
                    try {
                        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                android.content.pm.PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        val updatesDir = File(cacheDir, "updates").apply { mkdirs() }
                        val primaryAbi = Build.SUPPORTED_ABIS.firstOrNull() ?: "arm64-v8a"
                        result.success(
                            mapOf(
                                "versionCode" to PackageInfoCompat.getLongVersionCode(pkgInfo).toInt(),
                                "versionName" to (pkgInfo.versionName ?: "1.0.0"),
                                "updatesDir" to updatesDir.absolutePath,
                                "primaryAbi" to primaryAbi
                            )
                        )
                    } catch (e: Exception) {
                        result.error("VERSION_ERROR", e.message, null)
                    }
                }

                "canInstallPackages" -> {
                    val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                        packageManager.canRequestPackageInstalls()
                    result.success(allowed)
                }

                "openUnknownSourcesSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                            Uri.parse("package:$packageName")
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                    }
                    result.success(true)
                }

                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "APK path is required.", null)
                        return@setMethodCallHandler
                    }
                    val file = File(path)
                    if (!file.exists()) {
                        result.error("FILE_NOT_FOUND", "APK file not found at $path", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val contentUri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            file
                        )
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(contentUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INSTALL_ERROR", e.message, null)
                    }
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOC_TOOLS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "renderPdfPages" -> {
                    val path = call.argument<String>("path")
                    val maxPages = (call.argument<Int>("maxPages") ?: 25).coerceIn(1, 50)
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "PDF file path is required.", null)
                        return@setMethodCallHandler
                    }
                    ioExecutor.execute {
                        try {
                            val rendered = renderPdfToPngs(File(path), maxPages)
                            runOnUiThread { result.success(rendered) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("PDF_RENDER_ERROR", e.message ?: "Unable to render PDF.", null) }
                        }
                    }
                }

                "openFileExternally" -> {
                    val path = call.argument<String>("path")
                    val mimeType = call.argument<String>("mimeType") ?: "*/*"
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "File path is required.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val src = File(path)
                        if (!src.exists()) {
                            result.error("FILE_NOT_FOUND", "File does not exist at $path", null)
                            return@setMethodCallHandler
                        }
                        val shareDir = File(cacheDir, "shared_docs").apply { mkdirs() }
                        val shareFile = File(shareDir, src.name)
                        if (src.absolutePath != shareFile.absolutePath) {
                            src.copyTo(shareFile, overwrite = true)
                        }
                        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", shareFile)
                        val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, mimeType)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        val chooser = Intent.createChooser(viewIntent, "Open Document").apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(chooser)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("OPEN_ERROR", e.message ?: "Unable to open file.", null)
                    }
                }

                "saveToDownloads" -> {
                    val path = call.argument<String>("path")
                    val fileName = call.argument<String>("fileName") ?: "document.pdf"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "Source file path is required.", null)
                        return@setMethodCallHandler
                    }
                    ioExecutor.execute {
                        try {
                            val savedLocation = exportToDownloads(File(path), fileName, mimeType)
                            runOnUiThread { result.success(savedLocation) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("SAVE_ERROR", e.message ?: "Unable to save to Downloads.", null) }
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun renderPdfToPngs(file: File, maxPages: Int): Map<String, Any> {
        if (!file.exists() || file.length() < 8L) {
            throw IllegalArgumentException("PDF file is missing or empty.")
        }
        val outDir = File(cacheDir, "pdf_pages").apply { mkdirs() }
        val fileKey = "${file.nameWithoutExtension.replace(Regex("[^a-zA-Z0-9_-]"), "_")}_${file.length()}_${file.lastModified()}"

        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                val totalPages = renderer.pageCount
                val limit = min(totalPages, maxPages)
                val renderedPaths = mutableListOf<String>()

                for (i in 0 until limit) {
                    val outFile = File(outDir, "${fileKey}_p$i.png")
                    if (outFile.exists() && outFile.length() > 0L) {
                        renderedPaths.add(outFile.absolutePath)
                        continue
                    }

                    renderer.openPage(i).use { page ->
                        val scale = if (page.width > 0) (1440.0 / page.width).coerceIn(1.2, 2.5) else 2.0
                        val targetWidth = (page.width * scale).roundToInt().coerceIn(480, 1800)
                        val targetHeight = (page.height * scale).roundToInt().coerceIn(480, 2400)
                        val bitmap = Bitmap.createBitmap(targetWidth, targetHeight, Bitmap.Config.ARGB_8888)
                        try {
                            val canvas = Canvas(bitmap)
                            canvas.drawColor(Color.WHITE)
                            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            FileOutputStream(outFile).use { fos ->
                                bitmap.compress(Bitmap.CompressFormat.PNG, 92, fos)
                            }
                        } finally {
                            bitmap.recycle()
                        }
                    }
                    renderedPaths.add(outFile.absolutePath)
                }

                return mapOf(
                    "pageCount" to totalPages,
                    "renderedPages" to renderedPaths
                )
            }
        }
    }

    private fun exportToDownloads(srcFile: File, rawFileName: String, mimeType: String): String {
        if (!srcFile.exists()) {
            throw IllegalArgumentException("Source file does not exist.")
        }
        val safeName = rawFileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/BuildZync")
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Failed to create MediaStore download entry.")
            contentResolver.openOutputStream(uri)?.use { out ->
                srcFile.inputStream().use { input -> input.copyTo(out) }
            } ?: throw IllegalStateException("Failed to open Downloads output stream.")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return "Downloads/BuildZync/$safeName"
        }

        @Suppress("DEPRECATION")
        val legacyDir = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            "BuildZync"
        ).apply { mkdirs() }
        val destFile = File(legacyDir, safeName)
        srcFile.copyTo(destFile, overwrite = true)
        return destFile.absolutePath
    }
}
