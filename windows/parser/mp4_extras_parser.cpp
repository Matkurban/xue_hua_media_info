#include "mp4_extras_parser.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <utility>
#include <vector>

namespace xue_hua_media_info_windows {
namespace {

uint32_t Be32(const uint8_t* p) {
  return (uint32_t(p[0]) << 24) | (uint32_t(p[1]) << 16) |
         (uint32_t(p[2]) << 8) | uint32_t(p[3]);
}

constexpr uint32_t FourCC(char a, char b, char c, char d) {
  return (uint32_t(uint8_t(a)) << 24) | (uint32_t(uint8_t(b)) << 16) |
         (uint32_t(uint8_t(c)) << 8) | uint32_t(uint8_t(d));
}

void ParseIso6709Into(const std::string& raw, AvExtras* extras) {
  size_t i = 0;
  auto parse_num = [&](double* out) -> bool {
    if (i >= raw.size() || (raw[i] != '+' && raw[i] != '-')) {
      return false;
    }
    const size_t start = i++;
    while (i < raw.size() &&
           (std::isdigit(static_cast<unsigned char>(raw[i])) ||
            raw[i] == '.')) {
      ++i;
    }
    if (i == start + 1) {
      return false;
    }
    try {
      *out = std::stod(raw.substr(start, i - start));
    } catch (...) {
      return false;
    }
    return true;
  };
  double lat = 0, lng = 0, alt = 0;
  if (!parse_num(&lat) || !parse_num(&lng)) {
    return;
  }
  extras->lat = lat;
  extras->lng = lng;
  if (parse_num(&alt)) {
    extras->alt = alt;
  }
}

void AssignUserData(uint32_t key, std::string text, AvExtras* extras) {
  while (!text.empty() && (text.back() == 0 || text.back() == ' ')) {
    text.pop_back();
  }
  if (text.empty()) {
    return;
  }
  if (key == 0xA96D616B) {  // ©mak
    extras->make = text;
  } else if (key == 0xA96D6F64) {  // ©mod
    extras->model = text;
  } else if (key == 0xA978797A) {  // ©xyz
    ParseIso6709Into(text, extras);
  }
}

void ParseTkhd(const uint8_t* p, size_t n, AvExtras* extras) {
  if (n < 84) {
    return;
  }
  const uint8_t version = p[0];
  const size_t matrix_off = version == 1 ? 52 : 40;
  if (matrix_off + 44 > n) {
    return;
  }
  const uint32_t width = Be32(p + matrix_off + 36) >> 16;
  const uint32_t height = Be32(p + matrix_off + 40) >> 16;
  if (width == 0 || height == 0) {
    return;
  }
  const int32_t a = static_cast<int32_t>(Be32(p + matrix_off));
  const int32_t b = static_cast<int32_t>(Be32(p + matrix_off + 4));
  const double angle =
      std::atan2(b / 65536.0, a / 65536.0) * 180.0 / 3.14159265358979323846;
  int deg = static_cast<int>(std::lround(angle));
  deg = ((deg % 360) + 360) % 360;
  int snapped = 0;
  if (deg >= 45 && deg < 135) {
    snapped = 90;
  } else if (deg >= 135 && deg < 225) {
    snapped = 180;
  } else if (deg >= 225 && deg < 315) {
    snapped = 270;
  }
  extras->rotation = snapped;
}

bool IsBoxContainer(uint32_t type) {
  return type == FourCC('m', 'o', 'o', 'v') ||
         type == FourCC('t', 'r', 'a', 'k') ||
         type == FourCC('m', 'd', 'i', 'a') ||
         type == FourCC('m', 'i', 'n', 'f') ||
         type == FourCC('s', 't', 'b', 'l') ||
         type == FourCC('u', 'd', 't', 'a') ||
         type == FourCC('m', 'e', 't', 'a') ||
         type == FourCC('i', 'l', 's', 't');
}

void WalkMp4Boxes(const uint8_t* data, size_t start, size_t end,
                  uint32_t parent, AvExtras* extras) {
  size_t offset = start;
  while (offset + 8 <= end) {
    uint64_t size = Be32(data + offset);
    const uint32_t type = Be32(data + offset + 4);
    size_t header = 8;
    if (size == 1) {
      if (offset + 16 > end) {
        break;
      }
      size =
          (uint64_t(Be32(data + offset + 8)) << 32) | Be32(data + offset + 12);
      header = 16;
    } else if (size == 0) {
      size = end - offset;
    }
    if (size < header || size > static_cast<uint64_t>(end - offset)) {
      break;
    }
    const size_t payload = offset + header;
    const size_t box_end = offset + static_cast<size_t>(size);
    size_t child_start = payload;
    if (type == FourCC('m', 'e', 't', 'a') && payload + 4 <= box_end) {
      child_start = payload + 4;
    }
    if (parent == FourCC('i', 'l', 's', 't')) {
      WalkMp4Boxes(data, payload, box_end, type, extras);
    } else if (IsBoxContainer(type)) {
      WalkMp4Boxes(data, child_start, box_end, type, extras);
    } else if (type == FourCC('t', 'k', 'h', 'd')) {
      ParseTkhd(data + payload, box_end - payload, extras);
    } else if (type == FourCC('d', 'a', 't', 'a') && box_end > payload + 8) {
      const uint8_t format = data[payload + 3];
      if (format == 1 || format == 0) {
        std::string text(reinterpret_cast<const char*>(data + payload + 8),
                         box_end - payload - 8);
        AssignUserData(parent, std::move(text), extras);
      }
    } else if ((type & 0xFF000000) == 0xA9000000 &&
               parent == FourCC('u', 'd', 't', 'a')) {
      size_t i = (box_end - payload >= 4) ? 4 : 0;
      std::string text(reinterpret_cast<const char*>(data + payload + i),
                       box_end > payload + i ? box_end - payload - i : 0);
      AssignUserData(type, std::move(text), extras);
    }
    offset = box_end;
  }
}

}  // namespace

AvExtras Mp4ExtrasParser::Parse(const uint8_t* data, size_t size) {
  AvExtras extras;
  size_t offset = 0;
  while (offset + 8 <= size) {
    uint64_t box = Be32(data + offset);
    const uint32_t type = Be32(data + offset + 4);
    size_t header = 8;
    if (box == 1) {
      if (offset + 16 > size) {
        break;
      }
      box =
          (uint64_t(Be32(data + offset + 8)) << 32) | Be32(data + offset + 12);
      header = 16;
    } else if (box == 0) {
      box = size - offset;
    }
    if (box < header || box > static_cast<uint64_t>(size - offset)) {
      break;
    }
    if (type == FourCC('m', 'o', 'o', 'v')) {
      WalkMp4Boxes(data, offset + header, offset + static_cast<size_t>(box),
                   type, &extras);
      break;
    }
    offset += static_cast<size_t>(box);
  }
  return extras;
}

AvExtras Mp4ExtrasParser::ParseFromPath(const std::wstring& path) {
  std::ifstream in(std::filesystem::path(path), std::ios::binary);
  if (!in) {
    return {};
  }
  in.seekg(0, std::ios::end);
  const int64_t file_end = in.tellg();
  if (file_end <= 0) {
    return {};
  }
  in.seekg(0);
  int64_t offset = 0;
  while (offset + 8 <= file_end) {
    in.seekg(offset);
    uint8_t hdr[16] = {};
    in.read(reinterpret_cast<char*>(hdr), 8);
    if (in.gcount() < 8) {
      break;
    }
    uint64_t size = Be32(hdr);
    const uint32_t type = Be32(hdr + 4);
    int header = 8;
    if (size == 1) {
      in.read(reinterpret_cast<char*>(hdr), 8);
      if (in.gcount() < 8) {
        break;
      }
      size = (uint64_t(Be32(hdr)) << 32) | Be32(hdr + 4);
      header = 16;
    } else if (size == 0) {
      size = static_cast<uint64_t>(file_end - offset);
    }
    if (size < static_cast<uint64_t>(header) ||
        size > static_cast<uint64_t>(file_end - offset)) {
      break;
    }
    if (type == FourCC('m', 'o', 'o', 'v')) {
      if (size > 64ull * 1024ull * 1024ull) {
        break;
      }
      std::vector<uint8_t> moov(static_cast<size_t>(size));
      in.seekg(offset);
      in.read(reinterpret_cast<char*>(moov.data()),
              static_cast<std::streamsize>(size));
      moov.resize(
          static_cast<size_t>((std::max<std::streamsize>)(0, in.gcount())));
      AvExtras extras;
      if (moov.size() > static_cast<size_t>(header)) {
        WalkMp4Boxes(moov.data(), static_cast<size_t>(header), moov.size(),
                     type, &extras);
      }
      return extras;
    }
    offset += static_cast<int64_t>(size);
  }
  return {};
}

}  // namespace xue_hua_media_info_windows
