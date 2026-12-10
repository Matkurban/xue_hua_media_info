#ifndef XUE_HUA_MEDIA_INFO_LINUX_PARSER_MEDIA_KIND_SNIFFER_H_
#define XUE_HUA_MEDIA_INFO_LINUX_PARSER_MEDIA_KIND_SNIFFER_H_

#include <cstdint>
#include <vector>

#include "../messages.g.h"

namespace xue_hua_media_info_linux {

class MediaKindSniffer {
 public:
  static XhmiMessagesMediaKindMessage Sniff(const std::vector<uint8_t>& prefix,
                                            const char* uri);
};

}  // namespace xue_hua_media_info_linux

#endif  // XUE_HUA_MEDIA_INFO_LINUX_PARSER_MEDIA_KIND_SNIFFER_H_
