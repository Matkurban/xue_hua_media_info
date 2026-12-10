#include "image_metadata_reader.h"

#include <objidl.h>
#include <shlwapi.h>
#include <wincodec.h>
#include <windows.h>
#include <wrl/client.h>

#include <optional>
#include <string>

#include "../models/image_fields.h"
#include "../models/media_exception.h"
#include "../parser/jpeg_exif_parser.h"
#include "../parser/motion_photo_parser.h"
#include "../parser/png_parser.h"
#include "../source/utf_convert.h"

using Microsoft::WRL::ComPtr;

namespace xue_hua_media_info_windows {
namespace {

std::optional<std::string> QueryString(IWICMetadataQueryReader* reader,
                                       const wchar_t* path) {
  PROPVARIANT var;
  PropVariantInit(&var);
  const HRESULT hr = reader->GetMetadataByName(path, &var);
  std::optional<std::string> result;
  if (SUCCEEDED(hr)) {
    if (var.vt == VT_LPSTR && var.pszVal) {
      result = var.pszVal;
    } else if (var.vt == VT_LPWSTR && var.pwszVal) {
      result = UtfConvert::WideToUtf8(var.pwszVal);
    }
  }
  PropVariantClear(&var);
  return result;
}

}  // namespace

ImageMetadataMessage ImageMetadataReader::Read(
    const std::vector<uint8_t>& data) {
  ImageFields fields;
  if (data.size() >= 3 && data[0] == 0xFF && data[1] == 0xD8) {
    JpegExifParser::Parse(data, &fields);
  }
  PngParser::Parse(data, &fields);
  fields.has_motion_photo = MotionPhotoParser::Offset(data).has_value();

  ComPtr<IWICImagingFactory> factory;
  if (SUCCEEDED(CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                                 CLSCTX_INPROC_SERVER,
                                 IID_PPV_ARGS(&factory)))) {
    ComPtr<IStream> stream;
    stream.Attach(
        SHCreateMemStream(data.data(), static_cast<UINT>(data.size())));
    if (stream) {
      ComPtr<IWICBitmapDecoder> decoder;
      if (SUCCEEDED(factory->CreateDecoderFromStream(
              stream.Get(), nullptr, WICDecodeMetadataCacheOnDemand,
              &decoder))) {
        ComPtr<IWICBitmapFrameDecode> frame;
        if (SUCCEEDED(decoder->GetFrame(0, &frame))) {
          UINT w = 0, h = 0;
          if (SUCCEEDED(frame->GetSize(&w, &h)) && w > 0 && h > 0) {
            fields.width = w;
            fields.height = h;
          }
          ComPtr<IWICMetadataQueryReader> reader;
          if (SUCCEEDED(frame->GetMetadataQueryReader(&reader))) {
            if (!fields.make) {
              fields.make = QueryString(reader.Get(), L"/app1/ifd/{ushort=271}");
            }
            if (!fields.model) {
              fields.model =
                  QueryString(reader.Get(), L"/app1/ifd/{ushort=272}");
            }
            if (!fields.software) {
              fields.software =
                  QueryString(reader.Get(), L"/app1/ifd/{ushort=305}");
            }
          }
        }
      } else {
        const bool jpeg =
            data.size() >= 2 && data[0] == 0xFF && data[1] == 0xD8;
        const bool png =
            data.size() >= 8 && data[0] == 0x89 && data[1] == 0x50;
        if (!jpeg && !png && !fields.width) {
          MediaException::Throw("unsupportedFormat",
                                "WIC could not decode this image.");
        }
      }
    }
  }

  ImageMetadataMessage image(fields.has_motion_photo, flutter::EncodableList{},
                             flutter::EncodableList{});
  if (fields.make) image.set_make(*fields.make);
  if (fields.model) image.set_model(*fields.model);
  if (fields.software) image.set_software(*fields.software);
  if (fields.width && fields.height) {
    image.set_size(PixelSizeMessage(*fields.width, *fields.height));
  }
  if (fields.orientation) image.set_orientation(*fields.orientation);
  if (fields.date_original) image.set_date_time_original(*fields.date_original);
  if (fields.date_digitized) {
    image.set_date_time_digitized(*fields.date_digitized);
  }
  if (fields.date_modified) image.set_date_time_modified(*fields.date_modified);
  if (fields.lat && fields.lng) {
    if (fields.alt) {
      const double alt = *fields.alt;
      image.set_gps(GpsLocationMessage(*fields.lat, *fields.lng, &alt));
    } else {
      image.set_gps(GpsLocationMessage(*fields.lat, *fields.lng));
    }
  }
  flutter::EncodableList png_text;
  for (const auto& chunk : fields.png_text) {
    png_text.push_back(flutter::EncodableValue(flutter::CustomEncodableValue(
        PngTextChunkMessage(chunk.first, chunk.second))));
  }
  image.set_png_text(png_text);
  return image;
}

}  // namespace xue_hua_media_info_windows
