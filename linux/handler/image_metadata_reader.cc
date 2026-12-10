#include "image_metadata_reader.h"

#include <flutter_linux/flutter_linux.h>

#include "../models/image_fields.h"
#include "../models/media_exception.h"
#include "../parser/jpeg_exif_parser.h"
#include "../parser/motion_photo_parser.h"
#include "../parser/png_parser.h"

namespace xue_hua_media_info_linux {

XhmiMessagesImageMetadataMessage* ImageMetadataReader::Read(
    const std::vector<uint8_t>& data) {
  ImageFields fields;
  if (data.size() >= 3 && data[0] == 0xFF && data[1] == 0xD8) {
    JpegExifParser::Parse(data, &fields);
  } else if (data.size() >= 8 && data[0] == 0x89) {
    PngParser::Parse(data, &fields);
  } else {
    MediaException::Throw("unsupportedFormat", "Not a JPEG or PNG image.");
  }
  fields.has_motion_photo = MotionPhotoParser::Offset(data).has_value();

  g_autoptr(XhmiMessagesPixelSizeMessage) size = nullptr;
  if (fields.width && fields.height) {
    size = xhmi_messages_pixel_size_message_new(*fields.width, *fields.height);
  }
  int64_t orientation = 0;
  int64_t* orientation_ptr = nullptr;
  if (fields.orientation) {
    orientation = *fields.orientation;
    orientation_ptr = &orientation;
  }
  g_autoptr(XhmiMessagesGpsLocationMessage) gps = nullptr;
  if (fields.lat && fields.lng) {
    double alt = 0;
    double* alt_ptr = nullptr;
    if (fields.alt) {
      alt = *fields.alt;
      alt_ptr = &alt;
    }
    gps = xhmi_messages_gps_location_message_new(*fields.lat, *fields.lng,
                                                 alt_ptr);
  }
  g_autoptr(FlValue) png_text = fl_value_new_list();
  for (const auto& chunk : fields.png_text) {
    XhmiMessagesPngTextChunkMessage* item =
        xhmi_messages_png_text_chunk_message_new(chunk.first.c_str(),
                                                 chunk.second.c_str());
    fl_value_append_take(
        png_text,
        fl_value_new_custom_object(xhmi_messages_png_text_chunk_message_type_id,
                                   G_OBJECT(item)));
    g_object_unref(item);
  }
  g_autoptr(FlValue) extra = fl_value_new_list();
  return xhmi_messages_image_metadata_message_new(
      fields.make ? fields.make->c_str() : nullptr,
      fields.model ? fields.model->c_str() : nullptr,
      fields.software ? fields.software->c_str() : nullptr, size,
      orientation_ptr,
      fields.date_original ? fields.date_original->c_str() : nullptr,
      fields.date_digitized ? fields.date_digitized->c_str() : nullptr,
      fields.date_modified ? fields.date_modified->c_str() : nullptr, gps,
      fields.has_motion_photo ? TRUE : FALSE, png_text, extra);
}

}  // namespace xue_hua_media_info_linux
