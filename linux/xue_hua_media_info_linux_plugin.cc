#include "include/xue_hua_media_info/xue_hua_media_info_linux_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gst/gst.h>

#include <cstdint>
#include <exception>
#include <vector>

#include "handler/av_metadata_reader.h"
#include "handler/image_metadata_reader.h"
#include "messages.g.h"
#include "models/media_exception.h"
#include "parser/media_kind_sniffer.h"
#include "parser/motion_photo_parser.h"
#include "source/media_source_loader.h"
#include "source/temp_file_guard.h"

#define XUE_HUA_MEDIA_INFO_LINUX_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), xue_hua_media_info_linux_plugin_get_type(), \
                              XueHuaMediaInfoLinuxPlugin))

struct _XueHuaMediaInfoLinuxPlugin {
  GObject parent_instance;
};

G_DEFINE_TYPE(XueHuaMediaInfoLinuxPlugin, xue_hua_media_info_linux_plugin,
              g_object_get_type())

namespace {

using xue_hua_media_info_linux::AvMetadataReader;
using xue_hua_media_info_linux::ImageMetadataReader;
using xue_hua_media_info_linux::MediaException;
using xue_hua_media_info_linux::MediaKindSniffer;
using xue_hua_media_info_linux::MediaSourceLoader;
using xue_hua_media_info_linux::MotionPhotoParser;
using xue_hua_media_info_linux::TempFileGuard;

template <typename Fn>
void Guard(XhmiMessagesMediaInfoHostApiResponseHandle* handle, Fn body,
           void (*on_error)(XhmiMessagesMediaInfoHostApiResponseHandle*,
                            const gchar*, const gchar*, FlValue*)) {
  try {
    body();
  } catch (const MediaException& error) {
    on_error(handle, error.code().c_str(), error.what(), nullptr);
  } catch (const std::exception& error) {
    on_error(handle, "malformed", error.what(), nullptr);
  }
}

void HandleRead(XhmiMessagesMediaSourceMessage* source,
                XhmiMessagesMediaInfoHostApiResponseHandle* handle,
                gpointer user_data) {
  (void)user_data;
  Guard(
      handle,
      [&] {
        const auto prefix = MediaSourceLoader::LoadPrefix(source);
        const auto kind = MediaKindSniffer::Sniff(
            prefix, xhmi_messages_media_source_message_get_uri(source));
        if (kind == XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_IMAGE) {
          const auto data = MediaSourceLoader::LoadBytes(source);
          g_autoptr(XhmiMessagesImageMetadataMessage) image =
              ImageMetadataReader::Read(data);
          g_autoptr(XhmiMessagesMediaMetadataMessage) message =
              xhmi_messages_media_metadata_message_new(kind, image, nullptr,
                                                       nullptr);
          xhmi_messages_media_info_host_api_respond_read(handle, message);
          return;
        }
        std::vector<uint8_t> payload;
        if (xhmi_messages_media_source_message_get_kind(source) ==
            XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES) {
          payload = MediaSourceLoader::LoadBytes(source);
        }
        TempFileGuard path_guard =
            MediaSourceLoader::ResolveFilePath(source, payload);
        g_autoptr(XhmiMessagesMediaMetadataMessage) message =
            AvMetadataReader::Discover(path_guard.path());
        xhmi_messages_media_info_host_api_respond_read(handle, message);
      },
      xhmi_messages_media_info_host_api_respond_error_read);
}

void HandleReadImage(XhmiMessagesMediaSourceMessage* source,
                     XhmiMessagesMediaInfoHostApiResponseHandle* handle,
                     gpointer user_data) {
  (void)user_data;
  Guard(
      handle,
      [&] {
        const auto prefix = MediaSourceLoader::LoadPrefix(source);
        const auto kind = MediaKindSniffer::Sniff(
            prefix, xhmi_messages_media_source_message_get_uri(source));
        if (kind != XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_IMAGE) {
          MediaException::Throw("wrongKind", "Source is not an image.");
        }
        const auto data = MediaSourceLoader::LoadBytes(source);
        g_autoptr(XhmiMessagesImageMetadataMessage) image =
            ImageMetadataReader::Read(data);
        xhmi_messages_media_info_host_api_respond_read_image(handle, image);
      },
      xhmi_messages_media_info_host_api_respond_error_read_image);
}

void HandleReadAv(XhmiMessagesMediaSourceMessage* source,
                  XhmiMessagesMediaInfoHostApiResponseHandle* handle,
                  gpointer user_data) {
  (void)user_data;
  Guard(
      handle,
      [&] {
        const auto prefix = MediaSourceLoader::LoadPrefix(source);
        const auto kind = MediaKindSniffer::Sniff(
            prefix, xhmi_messages_media_source_message_get_uri(source));
        if (kind == XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_IMAGE) {
          MediaException::Throw("wrongKind",
                                "Source is an image, not an AV container.");
        }
        std::vector<uint8_t> payload;
        if (xhmi_messages_media_source_message_get_kind(source) ==
            XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES) {
          payload = MediaSourceLoader::LoadBytes(source);
        }
        TempFileGuard path_guard =
            MediaSourceLoader::ResolveFilePath(source, payload);
        g_autoptr(XhmiMessagesMediaMetadataMessage) message =
            AvMetadataReader::Discover(path_guard.path());
        xhmi_messages_media_info_host_api_respond_read_av(handle, message);
      },
      xhmi_messages_media_info_host_api_respond_error_read_av);
}

void HandleProbe(XhmiMessagesMediaSourceMessage* source,
                 XhmiMessagesMediaInfoHostApiResponseHandle* handle,
                 gpointer user_data) {
  (void)user_data;
  Guard(
      handle,
      [&] {
        const auto data = MediaSourceLoader::LoadPrefix(source);
        const auto kind = MediaKindSniffer::Sniff(
            data, xhmi_messages_media_source_message_get_uri(source));
        xhmi_messages_media_info_host_api_respond_probe(handle, kind);
      },
      xhmi_messages_media_info_host_api_respond_error_probe);
}

void HandleReadMotionPhoto(XhmiMessagesMediaSourceMessage* source,
                           XhmiMessagesMediaInfoHostApiResponseHandle* handle,
                           gpointer user_data) {
  (void)user_data;
  Guard(
      handle,
      [&] {
        const auto data = MediaSourceLoader::LoadBytes(source);
        const auto offset = MotionPhotoParser::Offset(data);
        if (!offset) {
          MediaException::Throw("trackNotFound",
                                "No embedded Motion Photo video.");
        }
        std::vector<uint8_t> embedded(data.begin() + *offset, data.end());
        g_autoptr(XhmiMessagesMediaSourceMessage) bytes_source =
            xhmi_messages_media_source_message_new(
                XUE_HUA_MEDIA_INFO_SOURCE_KIND_MESSAGE_BYTES, nullptr,
                embedded.data(), embedded.size());
        TempFileGuard path_guard =
            MediaSourceLoader::ResolveFilePath(bytes_source, embedded);
        g_autoptr(XhmiMessagesMediaMetadataMessage) message =
            AvMetadataReader::Discover(path_guard.path());
        XhmiMessagesVideoMetadataMessage* video =
            xhmi_messages_media_metadata_message_get_video(message);
        if (video == nullptr) {
          MediaException::Throw("trackNotFound",
                                "Embedded trailer is not a video.");
        }
        xhmi_messages_media_info_host_api_respond_read_motion_photo(handle,
                                                                    video);
      },
      xhmi_messages_media_info_host_api_respond_error_read_motion_photo);
}

const XhmiMessagesMediaInfoHostApiVTable kVtable = {
    .read = HandleRead,
    .read_image = HandleReadImage,
    .read_av = HandleReadAv,
    .probe = HandleProbe,
    .read_motion_photo = HandleReadMotionPhoto,
};

}  // namespace

static void xue_hua_media_info_linux_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(xue_hua_media_info_linux_plugin_parent_class)->dispose(object);
}

static void xue_hua_media_info_linux_plugin_class_init(
    XueHuaMediaInfoLinuxPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = xue_hua_media_info_linux_plugin_dispose;
}

static void xue_hua_media_info_linux_plugin_init(
    XueHuaMediaInfoLinuxPlugin* self) {
  (void)self;
}

void xue_hua_media_info_linux_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  gst_init(nullptr, nullptr);
  XueHuaMediaInfoLinuxPlugin* plugin = XUE_HUA_MEDIA_INFO_LINUX_PLUGIN(
      g_object_new(xue_hua_media_info_linux_plugin_get_type(), nullptr));
  xhmi_messages_media_info_host_api_set_method_handlers(
      fl_plugin_registrar_get_messenger(registrar), nullptr, &kVtable,
      g_object_ref(plugin), g_object_unref);
  g_object_unref(plugin);
}
