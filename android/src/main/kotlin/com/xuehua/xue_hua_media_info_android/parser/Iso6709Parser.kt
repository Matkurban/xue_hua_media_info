package com.xuehua.xue_hua_media_info_android.parser

import com.xuehua.xue_hua_media_info_android.GpsLocationMessage

/**
 * Parses ISO-6709 GPS coordinate strings into [GpsLocationMessage].
 * 将 ISO-6709 坐标字符串解析为 [GpsLocationMessage]。
 */
internal object Iso6709Parser {
    fun parse(raw: String?): GpsLocationMessage? {
        if (raw.isNullOrEmpty()) {
            return null
        }
        val match = Regex("""([+-]\d+\.?\d*)([+-]\d+\.?\d*)([+-]\d+\.?\d*)?/?""").find(raw) ?: return null
        val lat = match.groupValues[1].toDoubleOrNull() ?: return null
        val lng = match.groupValues[2].toDoubleOrNull() ?: return null
        val alt = match.groupValues.getOrNull(3)?.toDoubleOrNull()
        return GpsLocationMessage(latitude = lat, longitude = lng, altitudeMeters = alt)
    }
}
