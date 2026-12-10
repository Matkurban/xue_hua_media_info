package com.xuehua.xue_hua_media_info_android.handler

import android.media.MediaMetadataRetriever
import android.os.Build
import com.xuehua.xue_hua_media_info_android.AudioMetadataMessage
import com.xuehua.xue_hua_media_info_android.FlutterError
import com.xuehua.xue_hua_media_info_android.MediaKindMessage
import com.xuehua.xue_hua_media_info_android.MediaMetadataMessage
import com.xuehua.xue_hua_media_info_android.MediaSourceMessage
import com.xuehua.xue_hua_media_info_android.PixelSizeMessage
import com.xuehua.xue_hua_media_info_android.VideoMetadataMessage
import com.xuehua.xue_hua_media_info_android.parser.Iso6709Parser
import com.xuehua.xue_hua_media_info_android.parser.MediaKindSniffer
import com.xuehua.xue_hua_media_info_android.parser.WaveAudioParser
import com.xuehua.xue_hua_media_info_android.source.ByteArrayMediaDataSource
import com.xuehua.xue_hua_media_info_android.source.HEADER_BYTES
import com.xuehua.xue_hua_media_info_android.source.MediaSourceLoader

/**
 * Reads audio and video container metadata via MediaMetadataRetriever and WAVE fallback.
 * 通过 MediaMetadataRetriever 与 WAVE 回退解析读取音视频容器元数据。
 */
internal class AvMetadataReader(
    private val loader: MediaSourceLoader,
) {
    fun read(source: MediaSourceMessage): MediaMetadataMessage {
        val prefix = loader.loadPrefix(source, HEADER_BYTES)
        val kind = MediaKindSniffer.sniff(prefix, source)
        if (kind == MediaKindMessage.IMAGE) {
            throw FlutterError("wrongKind", "Source is an image, not an AV container.", null)
        }
        // WAVE: MediaMetadataRetriever often omits duration/sampleRate/channels — parse fmt/data.
        if (kind == MediaKindMessage.AUDIO) {
            if (prefix.size >= 12 &&
                prefix.copyOfRange(0, 4).toString(Charsets.US_ASCII) == "RIFF" &&
                prefix.copyOfRange(8, 12).toString(Charsets.US_ASCII) == "WAVE"
            ) {
                WaveAudioParser.parse(loader.loadAll(source))?.let { return it }
            }
        }
        val retriever = MediaMetadataRetriever()
        try {
            loader.applyRetrieverSource(retriever, source)
            val meta = metadataFromRetriever(retriever)
            if (meta.kind == MediaKindMessage.AUDIO) {
                val audio = meta.audio
                if (audio != null && (audio.durationMs == null || audio.sampleRate == null || audio.channelCount == null)) {
                    WaveAudioParser.parse(loader.loadAll(source))?.let { return it }
                }
            }
            return meta
        } catch (error: FlutterError) {
            throw error
        } catch (error: Exception) {
            // Last-chance WAVE parse when MMR rejects the container.
            if (kind == MediaKindMessage.AUDIO) {
                WaveAudioParser.parse(loader.loadAll(source))?.let { return it }
            }
            throw FlutterError("unsupportedFormat", error.message ?: "Unable to read container.", null)
        } finally {
            retriever.release()
        }
    }

    fun readFromBytes(data: ByteArray): MediaMetadataMessage {
        if (data.size >= 12 &&
            data.copyOfRange(0, 4).toString(Charsets.US_ASCII) == "RIFF" &&
            data.copyOfRange(8, 12).toString(Charsets.US_ASCII) == "WAVE"
        ) {
            WaveAudioParser.parse(data)?.let { return it }
        }
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(ByteArrayMediaDataSource(data))
            val meta = metadataFromRetriever(retriever)
            if (meta.kind == MediaKindMessage.AUDIO) {
                val audio = meta.audio
                if (audio != null && (audio.durationMs == null || audio.sampleRate == null || audio.channelCount == null)) {
                    WaveAudioParser.parse(data)?.let { return it }
                }
            }
            return meta
        } finally {
            retriever.release()
        }
    }

    private fun metadataFromRetriever(retriever: MediaMetadataRetriever): MediaMetadataMessage {
        val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
        val encodedWidth = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toLongOrNull()
        val encodedHeight = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toLongOrNull()
        val bitrate = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)?.toLongOrNull()
        val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toLongOrNull()
        val mime = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE)
        val hasVideo = encodedWidth != null && encodedHeight != null && encodedWidth > 0 && encodedHeight > 0
        val gps = Iso6709Parser.parse(retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_LOCATION))
        val sampleRate =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_SAMPLERATE)
                    ?.toLongOrNull()
            } else {
                null
            }
        if (hasVideo) {
            val display = displaySize(encodedWidth, encodedHeight, rotation)
            val video = VideoMetadataMessage(
                durationMs = durationMs,
                size = display,
                bitrate = bitrate,
                rotationDegrees = rotation,
                make = null,
                model = null,
                gps = gps,
                extraTags = emptyList(),
            )
            return MediaMetadataMessage(kind = MediaKindMessage.VIDEO, video = video)
        }
        val hasAudio =
            (durationMs != null && durationMs > 0) ||
                sampleRate != null ||
                mime?.startsWith("audio") == true
        if (!hasAudio) {
            throw FlutterError("trackNotFound", "No video or audio track.", null)
        }
        val audio = AudioMetadataMessage(
            durationMs = durationMs,
            bitrate = bitrate,
            sampleRate = sampleRate,
            channelCount = null,
            make = null,
            model = null,
            gps = gps,
            extraTags = emptyList(),
        )
        return MediaMetadataMessage(kind = MediaKindMessage.AUDIO, audio = audio)
    }

    internal fun displaySize(width: Long, height: Long, rotation: Long?): PixelSizeMessage {
        val quarterTurns = ((rotation ?: 0) % 360 + 360) % 360
        return if (quarterTurns == 90L || quarterTurns == 270L) {
            PixelSizeMessage(width = height, height = width)
        } else {
            PixelSizeMessage(width = width, height = height)
        }
    }
}
