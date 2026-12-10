#include "jpeg_exif_parser.h"

#include <cstddef>
#include <cstring>
#include <map>
#include <optional>
#include <string>

#include "../models/tiff_entry.h"

namespace xue_hua_media_info_windows {
namespace {

uint16_t U16(const uint8_t* p, bool little) {
  return little ? uint16_t(p[0] | (p[1] << 8)) : uint16_t((p[0] << 8) | p[1]);
}

uint32_t U32(const uint8_t* p, bool little) {
  return little ? p[0] | (p[1] << 8) | (p[2] << 16) | (p[3] << 24)
                : (p[0] << 24) | (p[1] << 16) | (p[2] << 8) | p[3];
}

void ReadIfd(const uint8_t* base, size_t size, size_t offset, bool little,
             std::map<uint16_t, TiffEntry>* entries) {
  if (offset > size || size - offset < 2) {
    return;
  }
  const uint16_t count = U16(base + offset, little);
  size_t cursor = offset + 2;
  for (uint16_t i = 0; i < count; ++i) {
    if (cursor > size || size - cursor < 12) {
      break;
    }
    const uint16_t tag = U16(base + cursor, little);
    TiffEntry entry;
    entry.type = U16(base + cursor + 2, little);
    entry.count = U32(base + cursor + 4, little);
    entry.value = base + cursor + 8;
    (*entries)[tag] = entry;
    cursor += 12;
  }
}

const uint8_t* EntryPayload(const uint8_t* base, size_t size,
                            const TiffEntry& e, bool little, size_t* out_size) {
  size_t unit = 1;
  if (e.type == 3) unit = 2;
  if (e.type == 4) unit = 4;
  if (e.type == 5 || e.type == 10) unit = 8;
  if (e.count > size / unit) {
    *out_size = 0;
    return nullptr;
  }
  *out_size = unit * static_cast<size_t>(e.count);
  if (*out_size <= 4) {
    return e.value;
  }
  const size_t off = U32(e.value, little);
  if (off > size || *out_size > size - off) {
    *out_size = 0;
    return nullptr;
  }
  return base + off;
}

std::optional<std::string> EntryAscii(
    const uint8_t* base, size_t size,
    const std::map<uint16_t, TiffEntry>& entries, uint16_t tag, bool little) {
  const auto it = entries.find(tag);
  if (it == entries.end() || it->second.type != 2) {
    return std::nullopt;
  }
  size_t n = 0;
  const uint8_t* p = EntryPayload(base, size, it->second, little, &n);
  if (!p || n == 0) {
    return std::nullopt;
  }
  while (n > 0 && p[n - 1] == 0) {
    --n;
  }
  if (n == 0) {
    return std::nullopt;
  }
  return std::string(reinterpret_cast<const char*>(p), n);
}

}  // namespace

void JpegExifParser::Parse(const std::vector<uint8_t>& data, ImageFields* out) {
  size_t offset = 2;
  while (offset + 4 <= data.size() && data[offset] == 0xFF) {
    const uint8_t marker = data[offset + 1];
    if (marker == 0xDA || marker == 0xD9) {
      break;
    }
    if (marker >= 0xD0 && marker <= 0xD7) {
      offset += 2;
      continue;
    }
    const uint16_t length = (data[offset + 2] << 8) | data[offset + 3];
    if (length < 2 || length > data.size() - offset - 2) {
      break;
    }
    const uint8_t* payload = data.data() + offset + 4;
    const size_t payload_size = length - 2;
    if ((marker >= 0xC0 && marker <= 0xC3) && payload_size >= 5) {
      out->height = (payload[1] << 8) | payload[2];
      out->width = (payload[3] << 8) | payload[4];
    }
    if (marker == 0xE1 && payload_size >= 14 &&
        std::memcmp(payload, "Exif\0\0", 6) == 0) {
      const uint8_t* tiff = payload + 6;
      const size_t tiff_size = payload_size - 6;
      const bool little = tiff[0] == 0x49;
      if (U16(tiff + 2, little) == 42) {
        std::map<uint16_t, TiffEntry> ifd0;
        ReadIfd(tiff, tiff_size, U32(tiff + 4, little), little, &ifd0);
        out->make = EntryAscii(tiff, tiff_size, ifd0, 0x010F, little);
        out->model = EntryAscii(tiff, tiff_size, ifd0, 0x0110, little);
        out->software = EntryAscii(tiff, tiff_size, ifd0, 0x0131, little);
        out->date_modified = EntryAscii(tiff, tiff_size, ifd0, 0x0132, little);
        auto read_dim = [&](const std::map<uint16_t, TiffEntry>& entries,
                            uint16_t tag) -> std::optional<int64_t> {
          const auto it = entries.find(tag);
          if (it == entries.end()) {
            return std::nullopt;
          }
          size_t n = 0;
          const uint8_t* p =
              EntryPayload(tiff, tiff_size, it->second, little, &n);
          if (!p) {
            return std::nullopt;
          }
          if (it->second.type == 3 && n >= 2) {
            return U16(p, little);
          }
          if (it->second.type == 4 && n >= 4) {
            return U32(p, little);
          }
          return std::nullopt;
        };
        if (!out->width) {
          if (auto w = read_dim(ifd0, 0x0100)) {
            out->width = *w;
          }
        }
        if (!out->height) {
          if (auto h = read_dim(ifd0, 0x0101)) {
            out->height = *h;
          }
        }
        const auto ori = ifd0.find(0x0112);
        if (ori != ifd0.end()) {
          size_t n = 0;
          const uint8_t* p =
              EntryPayload(tiff, tiff_size, ori->second, little, &n);
          if (p && n >= 2) {
            out->orientation = U16(p, little);
          }
        }
        auto read_sub = [&](uint16_t tag,
                            std::map<uint16_t, TiffEntry>* dest) {
          const auto it = ifd0.find(tag);
          if (it == ifd0.end()) {
            return;
          }
          size_t n = 0;
          const uint8_t* p =
              EntryPayload(tiff, tiff_size, it->second, little, &n);
          if (p && n >= 4) {
            ReadIfd(tiff, tiff_size, U32(it->second.value, little), little,
                    dest);
          }
        };
        std::map<uint16_t, TiffEntry> exif;
        read_sub(0x8769, &exif);
        out->date_original = EntryAscii(tiff, tiff_size, exif, 0x9003, little);
        out->date_digitized = EntryAscii(tiff, tiff_size, exif, 0x9004, little);
        if (!out->width) {
          if (auto w = read_dim(exif, 0xA002)) {
            out->width = *w;
          }
        }
        if (!out->height) {
          if (auto h = read_dim(exif, 0xA003)) {
            out->height = *h;
          }
        }
        std::map<uint16_t, TiffEntry> gps;
        read_sub(0x8825, &gps);
        auto rational3 = [&](uint16_t tag) -> std::optional<double> {
          const auto it = gps.find(tag);
          if (it == gps.end()) {
            return std::nullopt;
          }
          size_t n = 0;
          const uint8_t* p =
              EntryPayload(tiff, tiff_size, it->second, little, &n);
          if (!p || n < 24) {
            return std::nullopt;
          }
          auto rat = [&](int i) {
            const uint32_t num = U32(p + i * 8, little);
            const uint32_t den = U32(p + i * 8 + 4, little);
            return den == 0 ? 0.0 : double(num) / double(den);
          };
          return rat(0) + rat(1) / 60.0 + rat(2) / 3600.0;
        };
        auto lat = rational3(0x0002);
        auto lng = rational3(0x0004);
        auto lat_ref = EntryAscii(tiff, tiff_size, gps, 0x0001, little);
        auto lng_ref = EntryAscii(tiff, tiff_size, gps, 0x0003, little);
        if (lat && lng) {
          if (lat_ref && *lat_ref == "S") {
            *lat = -*lat;
          }
          if (lng_ref && *lng_ref == "W") {
            *lng = -*lng;
          }
          out->lat = lat;
          out->lng = lng;
          auto rational1 = [&](uint16_t tag) -> std::optional<double> {
            const auto it = gps.find(tag);
            if (it == gps.end()) {
              return std::nullopt;
            }
            size_t n = 0;
            const uint8_t* p =
                EntryPayload(tiff, tiff_size, it->second, little, &n);
            if (!p || n < 8) {
              return std::nullopt;
            }
            const uint32_t num = U32(p, little);
            const uint32_t den = U32(p + 4, little);
            return den == 0 ? 0.0 : double(num) / double(den);
          };
          auto alt = rational1(0x0006);
          if (alt) {
            const auto ref = gps.find(0x0005);
            if (ref != gps.end()) {
              size_t n = 0;
              const uint8_t* p =
                  EntryPayload(tiff, tiff_size, ref->second, little, &n);
              if (p && n >= 1 && p[0] == 1) {
                *alt = -*alt;
              }
            }
            out->alt = alt;
          }
        }
      }
    }
    offset += 2 + length;
  }
}

}  // namespace xue_hua_media_info_windows
