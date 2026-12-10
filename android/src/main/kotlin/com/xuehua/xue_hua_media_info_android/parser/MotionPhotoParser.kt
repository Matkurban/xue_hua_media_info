package com.xuehua.xue_hua_media_info_android.parser

/**
 * Locates embedded Motion Photo MP4 trailer offset from XMP metadata.
 * 从 XMP 元数据定位动态照片内嵌 MP4 的起始偏移。
 */
internal object MotionPhotoParser {
    fun offset(data: ByteArray): Int? {
        val xmp = extractXmp(data) ?: return null
        val patterns =
            listOf(
                Regex("""GCamera:MicroVideoOffset\s*=\s*"(\d+)""""),
                Regex("""MicroVideoOffset>\s*(\d+)"""),
                Regex("""GCamera:MotionPhotoOffset\s*=\s*"(\d+)""""),
                Regex("""MotionPhotoOffset\s*=\s*"(\d+)""""),
                Regex("""MotionPhotoOffset>\s*(\d+)"""),
            )
        for (pattern in patterns) {
            val match = pattern.find(xmp) ?: continue
            val fromEnd = match.groupValues[1].toIntOrNull() ?: continue
            val start = data.size - fromEnd
            if (start in 1 until data.size) {
                return start
            }
        }
        if (!xmp.contains("MotionPhoto") && !xmp.contains("MicroVideo")) {
            return null
        }
        val itemLength = Regex("""Item:Length(?:="|>)\s*(\d+)""").findAll(xmp).lastOrNull()
        if (itemLength != null) {
            val fromEnd = itemLength.groupValues[1].toIntOrNull() ?: return null
            val start = data.size - fromEnd
            return if (start in 1 until data.size) start else null
        }
        return null
    }

    private fun extractXmp(data: ByteArray): String? {
        val start = indexOfAscii(data, "<x:xmpmeta", 0) ?: return null
        val end = indexOfAscii(data, "</x:xmpmeta>", start) ?: return null
        return String(data, start, end + 12 - start, Charsets.UTF_8)
    }

    private fun indexOfAscii(data: ByteArray, needle: String, from: Int): Int? {
        val bytes = needle.toByteArray(Charsets.US_ASCII)
        outer@ for (i in from..(data.size - bytes.size)) {
            for (j in bytes.indices) {
                if (data[i + j] != bytes[j]) {
                    continue@outer
                }
            }
            return i
        }
        return null
    }
}
