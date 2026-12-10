package com.xuehua.xue_hua_media_info_android.parser

import com.xuehua.xue_hua_media_info_android.PngTextChunkMessage
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Extracts PNG tEXt chunks from raw image bytes.
 * 从原始图片字节中提取 PNG tEXt 文本块。
 */
internal object PngTextParser {
    fun parse(data: ByteArray): List<PngTextChunkMessage> {
        if (data.size < 8 || data[0] != 0x89.toByte() || data[1] != 0x50.toByte()) {
            return emptyList()
        }
        val chunks = mutableListOf<PngTextChunkMessage>()
        var offset = 8
        while (offset + 12 <= data.size) {
            val length = ByteBuffer.wrap(data, offset, 4).order(ByteOrder.BIG_ENDIAN).int
            if (length < 0 || length > data.size - offset - 12) {
                break
            }
            val type = data.copyOfRange(offset + 4, offset + 8).toString(Charsets.US_ASCII)
            if (type == "tEXt") {
                val payload = data.copyOfRange(offset + 8, offset + 8 + length)
                val split = payload.indexOf(0)
                if (split > 0) {
                    val key = payload.copyOfRange(0, split).toString(Charsets.ISO_8859_1)
                    val value = payload.copyOfRange(split + 1, payload.size).toString(Charsets.ISO_8859_1)
                    chunks.add(PngTextChunkMessage(key = key, value = value))
                }
            }
            if (type == "IEND") {
                break
            }
            offset += 12 + length
        }
        return chunks
    }
}
