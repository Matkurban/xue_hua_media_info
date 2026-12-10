package com.xuehua.xue_hua_media_info_android.source

import android.content.Context
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import androidx.exifinterface.media.ExifInterface
import com.xuehua.xue_hua_media_info_android.FlutterError
import com.xuehua.xue_hua_media_info_android.MediaSourceMessage
import com.xuehua.xue_hua_media_info_android.PixelSizeMessage
import com.xuehua.xue_hua_media_info_android.SourceKindMessage
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.io.ByteArrayInputStream
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.io.InputStream

internal const val HEADER_BYTES = 256

/**
 * Loads media bytes, ExifInterface, Bitmap bounds, and MediaMetadataRetriever sources.
 * 加载媒体字节、ExifInterface、Bitmap 尺寸与 MediaMetadataRetriever 数据源。
 */
internal class MediaSourceLoader(
    private val context: Context,
    private val flutterAssets: FlutterPlugin.FlutterAssets,
) {
    fun openExif(source: MediaSourceMessage): ExifInterface {
        return when (source.kind) {
            SourceKindMessage.FILE -> ExifInterface(source.uri ?: throw missingPath())
            SourceKindMessage.BYTES ->
                ExifInterface(ByteArrayInputStream(source.bytes ?: throw missingBytes()))
            SourceKindMessage.ASSET -> {
                val assetPath = flutterAssets.getAssetFilePathByName(source.uri ?: throw missingPath())
                context.assets.open(assetPath).use { ExifInterface(it) }
            }
        }
    }

    fun applyRetrieverSource(
        retriever: MediaMetadataRetriever,
        source: MediaSourceMessage,
    ) {
        when (source.kind) {
            SourceKindMessage.FILE -> retriever.setDataSource(source.uri ?: throw missingPath())
            SourceKindMessage.BYTES ->
                retriever.setDataSource(ByteArrayMediaDataSource(source.bytes ?: throw missingBytes()))
            SourceKindMessage.ASSET -> {
                val assetPath = flutterAssets.getAssetFilePathByName(source.uri ?: throw missingPath())
                try {
                    context.assets.openFd(assetPath).use { fd ->
                        retriever.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                    }
                } catch (_: IOException) {
                    // Compressed APK assets cannot be opened as FDs; stream via bytes.
                    retriever.setDataSource(ByteArrayMediaDataSource(loadAll(source)))
                }
            }
        }
    }

    fun loadPrefix(source: MediaSourceMessage, count: Int = HEADER_BYTES): ByteArray {
        if (count <= 0) {
            return ByteArray(0)
        }
        return when (source.kind) {
            SourceKindMessage.BYTES -> {
                val data = source.bytes ?: throw missingBytes()
                data.copyOfRange(0, minOf(count, data.size))
            }
            SourceKindMessage.FILE -> {
                FileInputStream(File(source.uri ?: throw missingPath())).use { input ->
                    readUpTo(input, count)
                }
            }
            SourceKindMessage.ASSET -> {
                val assetPath = flutterAssets.getAssetFilePathByName(source.uri ?: throw missingPath())
                context.assets.open(assetPath).use { input ->
                    readUpTo(input, count)
                }
            }
        }
    }

    fun loadAll(source: MediaSourceMessage): ByteArray {
        return when (source.kind) {
            SourceKindMessage.BYTES -> source.bytes ?: throw missingBytes()
            SourceKindMessage.FILE -> File(source.uri ?: throw missingPath()).readBytes()
            SourceKindMessage.ASSET -> {
                val assetPath = flutterAssets.getAssetFilePathByName(source.uri ?: throw missingPath())
                context.assets.open(assetPath).use { it.readBytes() }
            }
        }
    }

    fun decodeBitmapSize(source: MediaSourceMessage): PixelSizeMessage? {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        when (source.kind) {
            SourceKindMessage.FILE ->
                BitmapFactory.decodeFile(source.uri ?: return null, options)
            SourceKindMessage.BYTES -> {
                val data = source.bytes ?: return null
                BitmapFactory.decodeByteArray(data, 0, data.size, options)
            }
            SourceKindMessage.ASSET -> {
                val assetPath = flutterAssets.getAssetFilePathByName(source.uri ?: return null)
                context.assets.open(assetPath).use { BitmapFactory.decodeStream(it, null, options) }
            }
        }
        if (options.outWidth <= 0 || options.outHeight <= 0) {
            return null
        }
        return PixelSizeMessage(
            width = options.outWidth.toLong(),
            height = options.outHeight.toLong(),
        )
    }

    internal fun readUpTo(input: InputStream, count: Int): ByteArray {
        if (count <= 0) {
            return ByteArray(0)
        }
        val buffer = ByteArray(count)
        var totalRead = 0
        while (totalRead < count) {
            val read = input.read(buffer, totalRead, count - totalRead)
            if (read <= 0) {
                break
            }
            totalRead += read
        }
        return if (totalRead == 0) ByteArray(0) else buffer.copyOf(totalRead)
    }

    private fun missingPath(): FlutterError = FlutterError("notFound", "Missing path or asset key.", null)

    private fun missingBytes(): FlutterError = FlutterError("notFound", "Missing byte payload.", null)
}
