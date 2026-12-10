import Foundation
import ImageIO

/// Reads still image metadata via ImageIO along with PNG tEXt and Motion Photo detection.
/// 通过 ImageIO 读取静态图片元数据，并附带 PNG tEXt 与动态照片检测。
internal enum ImageMetadataReader {
  static func read(from data: Data) throws -> ImageMetadataMessage {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
      throw MediaErrorMapper.fail("unsupportedFormat", "ImageIO could not open the image.")
    }
    let props =
      CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
    let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]
    let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
    let gpsDict = props[kCGImagePropertyGPSDictionary] as? [CFString: Any] ?? [:]

    let width = (props[kCGImagePropertyPixelWidth] as? NSNumber)?.int64Value
    let height = (props[kCGImagePropertyPixelHeight] as? NSNumber)?.int64Value
    let size: PixelSizeMessage? =
      if let width, let height, width > 0, height > 0 {
        PixelSizeMessage(width: width, height: height)
      } else {
        nil
      }

    let orientation = (props[kCGImagePropertyOrientation] as? NSNumber)?.int64Value
    return ImageMetadataMessage(
      make: tiff[kCGImagePropertyTIFFMake] as? String,
      model: tiff[kCGImagePropertyTIFFModel] as? String,
      software: tiff[kCGImagePropertyTIFFSoftware] as? String,
      size: size,
      orientation: orientation,
      dateTimeOriginal: exif[kCGImagePropertyExifDateTimeOriginal] as? String,
      dateTimeDigitized: exif[kCGImagePropertyExifDateTimeDigitized] as? String,
      dateTimeModified: tiff[kCGImagePropertyTIFFDateTime] as? String,
      gps: parseGps(gpsDict),
      hasMotionPhoto: MotionPhotoParser.offset(data) != nil,
      pngText: PngTextParser.parse(data),
      extraTags: []
    )
  }

  private static func parseGps(_ gps: [CFString: Any]) -> GpsLocationMessage? {
    guard var lat = (gps[kCGImagePropertyGPSLatitude] as? NSNumber)?.doubleValue,
      var lng = (gps[kCGImagePropertyGPSLongitude] as? NSNumber)?.doubleValue
    else {
      return nil
    }
    if (gps[kCGImagePropertyGPSLatitudeRef] as? String) == "S" {
      lat = -lat
    }
    if (gps[kCGImagePropertyGPSLongitudeRef] as? String) == "W" {
      lng = -lng
    }
    var altitude = (gps[kCGImagePropertyGPSAltitude] as? NSNumber)?.doubleValue
    if let current = altitude,
      (gps[kCGImagePropertyGPSAltitudeRef] as? NSNumber)?.intValue == 1
    {
      altitude = -current
    }
    return GpsLocationMessage(latitude: lat, longitude: lng, altitudeMeters: altitude)
  }
}
