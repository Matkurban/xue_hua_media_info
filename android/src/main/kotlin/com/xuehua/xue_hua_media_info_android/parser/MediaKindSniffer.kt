package com.xuehua.xue_hua_media_info_android.parser

import android.os.Build
import com.xuehua.xue_hua_media_info_android.FlutterError
import com.xuehua.xue_hua_media_info_android.MediaKindMessage
import com.xuehua.xue_hua_media_info_android.MediaSourceMessage

/**
 * Magic-byte and extension media kind detection.
 * 基于魔数与扩展名的媒体类型探测。
 */
internal object MediaKindSniffer {
    fun sniff(prefix: ByteArray, source: MediaSourceMessage): MediaKindMessage {
        val name = source.uri?.lowercase() ?: ""
        if (name.endsWith(".raf") || name.endsWith(".cr3") || name.endsWith(".iiq")) {
            throw FlutterError("unsupportedFormat", "RAW formats are not supported.", null)
        }
        if (prefix.size >= 15 && String(prefix, 0, 15, Charsets.US_ASCII) == "FUJIFILMCCD-RAW") {
            throw FlutterError("unsupportedFormat", "Fujifilm RAF is not supported.", null)
        }
        if (prefix.size >= 3 && prefix[0] == 0xFF.toByte() && prefix[1] == 0xD8.toByte()) {
            return MediaKindMessage.IMAGE
        }
        if (prefix.size >= 8 &&
            prefix[0] == 0x89.toByte() &&
            prefix[1] == 0x50.toByte() &&
            prefix[2] == 0x4E.toByte() &&
            prefix[3] == 0x47.toByte()
        ) {
            return MediaKindMessage.IMAGE
        }
        if (prefix.size >= 4 &&
            (
                (prefix[0] == 0x49.toByte() && prefix[1] == 0x49.toByte()) ||
                    (prefix[0] == 0x4D.toByte() && prefix[1] == 0x4D.toByte())
            )
        ) {
            val ascii = String(prefix, Charsets.ISO_8859_1)
            if (ascii.contains("IIQ") || ascii.contains("Phase One")) {
                throw FlutterError("unsupportedFormat", "Phase One IIQ is not supported.", null)
            }
            return MediaKindMessage.IMAGE
        }
        if (prefix.size >= 12 &&
            prefix.copyOfRange(4, 8).toString(Charsets.US_ASCII) == "ftyp"
        ) {
            val brand = prefix.copyOfRange(8, minOf(12, prefix.size)).toString(Charsets.US_ASCII)
            if (brand.startsWith("crx")) {
                throw FlutterError("unsupportedFormat", "Canon CR3 is not supported.", null)
            }
            val imageBrands = setOf("heic", "heif", "mif1", "msf1", "avif", "avis")
            if (imageBrands.contains(brand)) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
                    throw FlutterError("unsupportedFormat", "HEIC/HEIF requires Android API 28+.", null)
                }
                return MediaKindMessage.IMAGE
            }
            return MediaKindMessage.VIDEO
        }
        if (prefix.size >= 4 &&
            prefix[0] == 0x1A.toByte() &&
            prefix[1] == 0x45.toByte() &&
            prefix[2] == 0xDF.toByte() &&
            prefix[3] == 0xA3.toByte()
        ) {
            return MediaKindMessage.VIDEO
        }
        // Magic-byte audio (BytesSource has no extension) — parity with Linux/Windows/Darwin/Web.
        if (prefix.size >= 12 &&
            prefix.copyOfRange(0, 4).toString(Charsets.US_ASCII) == "RIFF" &&
            prefix.copyOfRange(8, 12).toString(Charsets.US_ASCII) == "WAVE"
        ) {
            return MediaKindMessage.AUDIO
        }
        if (prefix.size >= 3 &&
            (
                (prefix[0] == 0x49.toByte() && prefix[1] == 0x44.toByte() && prefix[2] == 0x33.toByte()) ||
                    (prefix[0] == 0xFF.toByte() && (prefix[1].toInt() and 0xE0) == 0xE0)
            )
        ) {
            return MediaKindMessage.AUDIO
        }
        if (name.endsWith(".m4a") ||
            name.endsWith(".aac") ||
            name.endsWith(".mp3") ||
            name.endsWith(".wav") ||
            name.endsWith(".flac") ||
            name.endsWith(".ogg")
        ) {
            return MediaKindMessage.AUDIO
        }
        throw FlutterError("unsupportedFormat", "Unrecognized media header.", null)
    }
}
