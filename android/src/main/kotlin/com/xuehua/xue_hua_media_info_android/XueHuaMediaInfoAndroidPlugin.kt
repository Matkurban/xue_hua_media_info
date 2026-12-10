package com.xuehua.xue_hua_media_info_android

import com.xuehua.xue_hua_media_info_android.handler.AvMetadataReader
import com.xuehua.xue_hua_media_info_android.handler.ImageMetadataReader
import com.xuehua.xue_hua_media_info_android.handler.MediaErrorMapper
import com.xuehua.xue_hua_media_info_android.parser.MediaKindSniffer
import com.xuehua.xue_hua_media_info_android.parser.MotionPhotoParser
import com.xuehua.xue_hua_media_info_android.source.HEADER_BYTES
import com.xuehua.xue_hua_media_info_android.source.MediaSourceLoader
import io.flutter.embedding.engine.plugins.FlutterPlugin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Android implementation: ExifInterface for still images, MediaMetadataRetriever
 * for audio/video containers.
 *
 * Android 实现：图片走 ExifInterface，音视频容器走 MediaMetadataRetriever。
 */
class XueHuaMediaInfoAndroidPlugin :
    FlutterPlugin,
    MediaInfoHostApi {
    private lateinit var sourceLoader: MediaSourceLoader
    private lateinit var imageReader: ImageMetadataReader
    private lateinit var avReader: AvMetadataReader

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        sourceLoader = MediaSourceLoader(binding.applicationContext, binding.flutterAssets)
        imageReader = ImageMetadataReader(sourceLoader)
        avReader = AvMetadataReader(sourceLoader)
        MediaInfoHostApiRegistrar().register(this, binding)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        MediaInfoHostApiRegistrar().unregister(this, binding)
    }

    override suspend fun read(source: MediaSourceMessage): MediaMetadataMessage {
        return withContext(Dispatchers.IO) {
            MediaErrorMapper.runMedia {
                val bytes = sourceLoader.loadPrefix(source, HEADER_BYTES)
                when (MediaKindSniffer.sniff(bytes, source)) {
                    MediaKindMessage.IMAGE -> {
                        val image = imageReader.read(source)
                        MediaMetadataMessage(
                            kind = MediaKindMessage.IMAGE,
                            image = image,
                        )
                    }
                    MediaKindMessage.VIDEO,
                    MediaKindMessage.AUDIO,
                    -> avReader.read(source)
                }
            }
        }
    }

    override suspend fun readImage(source: MediaSourceMessage): ImageMetadataMessage {
        return withContext(Dispatchers.IO) {
            MediaErrorMapper.runMedia { imageReader.read(source) }
        }
    }

    override suspend fun readAv(source: MediaSourceMessage): MediaMetadataMessage {
        return withContext(Dispatchers.IO) {
            MediaErrorMapper.runMedia { avReader.read(source) }
        }
    }

    override suspend fun probe(source: MediaSourceMessage): MediaKindMessage {
        return withContext(Dispatchers.IO) {
            MediaErrorMapper.runMedia {
                MediaKindSniffer.sniff(sourceLoader.loadPrefix(source, HEADER_BYTES), source)
            }
        }
    }

    override suspend fun readMotionPhoto(source: MediaSourceMessage): VideoMetadataMessage {
        return withContext(Dispatchers.IO) {
            MediaErrorMapper.runMedia {
                val data = sourceLoader.loadAll(source)
                val offset = MotionPhotoParser.offset(data)
                    ?: throw FlutterError("trackNotFound", "No embedded Motion Photo video.", null)
                val embedded = data.copyOfRange(offset, data.size)
                avReader.readFromBytes(embedded).video
                    ?: throw FlutterError("trackNotFound", "Embedded trailer is not a video.", null)
            }
        }
    }
}
