package com.xuehua.xue_hua_media_info_android.parser

import com.xuehua.xue_hua_media_info_android.AudioMetadataMessage
import com.xuehua.xue_hua_media_info_android.MediaKindMessage
import com.xuehua.xue_hua_media_info_android.MediaMetadataMessage
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Parses RIFF/WAVE fmt and data chunks for duration, sampleRate, and channelCount.
 * 解析 RIFF/WAVE 的 fmt 与 data 块，补齐时长、采样率与声道数。
 */
internal object WaveAudioParser {
    fun parse(data: ByteArray): MediaMetadataMessage? {
        if (data.size < 12 ||
            data.copyOfRange(0, 4).toString(Charsets.US_ASCII) != "RIFF" ||
            data.copyOfRange(8, 12).toString(Charsets.US_ASCII) != "WAVE"
        ) {
            return null
        }
        val totalLength = data.size.toLong()
        var offset = 12L
        var channels: Long? = null
        var sampleRate: Long? = null
        var byteRate: Long? = null
        var bitsPerSample: Long? = null
        var dataSize: Long? = null
        while (offset + 8L <= totalLength) {
            val offInt = offset.toInt()
            val id = data.copyOfRange(offInt, offInt + 4).toString(Charsets.US_ASCII)
            val size =
                ByteBuffer.wrap(data, offInt + 4, 4).order(ByteOrder.LITTLE_ENDIAN).int.toLong() and 0xffffffffL
            val payload = offset + 8L
            if (payload + size > totalLength) {
                break
            }
            val payloadInt = payload.toInt()
            val endInt = (payload + size).toInt()
            when (id) {
                "fmt " -> {
                    if (endInt - payloadInt >= 16) {
                        val buf = ByteBuffer.wrap(data, payloadInt, endInt - payloadInt).order(ByteOrder.LITTLE_ENDIAN)
                        buf.short // audioFormat
                        channels = buf.short.toLong() and 0xffffL
                        sampleRate = buf.int.toLong() and 0xffffffffL
                        byteRate = buf.int.toLong() and 0xffffffffL
                        buf.short // blockAlign
                        bitsPerSample = buf.short.toLong() and 0xffffL
                    }
                }
                "data" -> dataSize = size
            }
            val padded = size + (size and 1L)
            offset += 8L + padded
        }
        if (channels == null || sampleRate == null || sampleRate == 0L) {
            return null
        }
        val durationMs =
            when {
                byteRate != null && byteRate > 0 && dataSize != null -> (dataSize * 1000L) / byteRate
                bitsPerSample != null && bitsPerSample > 0 && dataSize != null && channels > 0 -> {
                    val bytesPerSec = sampleRate * channels * (bitsPerSample / 8)
                    if (bytesPerSec > 0) (dataSize * 1000L) / bytesPerSec else null
                }
                else -> null
            }
        val bitrate =
            when {
                byteRate != null && byteRate > 0 -> byteRate * 8
                else -> null
            }
        val audio =
            AudioMetadataMessage(
                durationMs = durationMs,
                bitrate = bitrate,
                sampleRate = sampleRate,
                channelCount = channels,
                make = null,
                model = null,
                gps = null,
                extraTags = emptyList(),
            )
        return MediaMetadataMessage(kind = MediaKindMessage.AUDIO, audio = audio)
    }
}
