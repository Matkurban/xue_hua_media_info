#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MEDIA_KIND_SNIFFER_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MEDIA_KIND_SNIFFER_H_

#include <cstdint>
#include <string>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_windows {

class MediaKindSniffer {
 public:
  static MediaKindMessage Sniff(const std::vector<uint8_t>& prefix,
                                const std::string* uri);
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_PARSER_MEDIA_KIND_SNIFFER_H_
