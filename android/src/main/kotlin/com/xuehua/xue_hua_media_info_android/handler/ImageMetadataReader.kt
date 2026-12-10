package com.xuehua.xue_hua_media_info_android.handler

import androidx.exifinterface.media.ExifInterface
import com.xuehua.xue_hua_media_info_android.FlutterError
import com.xuehua.xue_hua_media_info_android.GpsLocationMessage
import com.xuehua.xue_hua_media_info_android.ImageMetadataMessage
import com.xuehua.xue_hua_media_info_android.MediaKindMessage
import com.xuehua.xue_hua_media_info_android.MediaSourceMessage
import com.xuehua.xue_hua_media_info_android.PixelSizeMessage
import com.xuehua.xue_hua_media_info_android.parser.MediaKindSniffer
import com.xuehua.xue_hua_media_info_android.parser.MotionPhotoParser
import com.xuehua.xue_hua_media_info_android.parser.PngTextParser
import com.xuehua.xue_hua_media_info_android.source.HEADER_BYTES
import com.xuehua.xue_hua_media_info_android.source.MediaSourceLoader

/**
 * Reads still image EXIF, GPS, PNG tEXt, and Motion Photo presence.
 * 读取静态图片 EXIF、GPS、PNG tEXt 与动态照片标记。
 */
internal class ImageMetadataReader(
    private val loader: MediaSourceLoader,
) {
    fun read(source: MediaSourceMessage): ImageMetadataMessage {
        val kind = MediaKindSniffer.sniff(loader.loadPrefix(source, HEADER_BYTES), source)
        if (kind != MediaKindMessage.IMAGE) {
            throw FlutterError("wrongKind", "Source is not an image.", null)
        }
        val exif = loader.openExif(source)
        val gps =
            exif.latLong?.let { latLong ->
                val alt = exif.getAltitude(Double.NaN)
                GpsLocationMessage(
                    latitude = latLong[0],
                    longitude = latLong[1],
                    altitudeMeters = if (alt.isNaN()) null else alt,
                )
            }
        val width = exif.getAttributeInt(ExifInterface.TAG_IMAGE_WIDTH, -1)
        val height = exif.getAttributeInt(ExifInterface.TAG_IMAGE_LENGTH, -1)
        val size =
            if (width > 0 && height > 0) {
                PixelSizeMessage(width = width.toLong(), height = height.toLong())
            } else {
                loader.decodeBitmapSize(source)
            }
        val orientation = exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, 0)
        val data = runCatching { loader.loadAll(source) }.getOrNull()
        val pngText = if (data != null) PngTextParser.parse(data) else emptyList()
        val hasMotion = data != null && MotionPhotoParser.offset(data) != null
        return ImageMetadataMessage(
            make = exif.getAttribute(ExifInterface.TAG_MAKE),
            model = exif.getAttribute(ExifInterface.TAG_MODEL),
            software = exif.getAttribute(ExifInterface.TAG_SOFTWARE),
            size = size,
            orientation = if (orientation == 0) null else orientation.toLong(),
            dateTimeOriginal = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL),
            dateTimeDigitized = exif.getAttribute(ExifInterface.TAG_DATETIME_DIGITIZED),
            dateTimeModified = exif.getAttribute(ExifInterface.TAG_DATETIME),
            gps = gps,
            hasMotionPhoto = hasMotion,
            pngText = pngText,
            extraTags = emptyList(),
        )
    }
}
