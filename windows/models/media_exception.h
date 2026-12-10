#ifndef XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_MEDIA_EXCEPTION_H_
#define XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_MEDIA_EXCEPTION_H_

#include <stdexcept>
#include <string>
#include <utility>

namespace xue_hua_media_info_windows {

class MediaException : public std::runtime_error {
 public:
  MediaException(std::string code, std::string message)
      : std::runtime_error(message),
        code_(std::move(code)),
        message_(std::move(message)) {}

  const std::string& code() const { return code_; }
  const std::string& message() const { return message_; }

  [[noreturn]] static void Throw(const char* code, const std::string& message) {
    throw MediaException(code, message);
  }

 private:
  std::string code_;
  std::string message_;
};

}  // namespace xue_hua_media_info_windows

#endif  // XUE_HUA_MEDIA_INFO_WINDOWS_MODELS_MEDIA_EXCEPTION_H_
