#include "av_metadata_reader.h"

#include <flutter_linux/flutter_linux.h>
#include <gst/gst.h>
#include <gst/pbutils/pbutils.h>

#include <cstdlib>

#include "../models/media_exception.h"

namespace xue_hua_media_info_linux {

XhmiMessagesMediaMetadataMessage* AvMetadataReader::Discover(
    const std::string& path) {
  g_autoptr(GError) error = nullptr;
  g_autofree gchar* uri = gst_filename_to_uri(path.c_str(), &error);
  if (uri == nullptr) {
    MediaException::Throw(
        "io", error && error->message ? error->message : "Invalid path.");
  }
  g_autoptr(GstDiscoverer) discoverer =
      gst_discoverer_new(5 * GST_SECOND, &error);
  if (discoverer == nullptr) {
    MediaException::Throw(
        "unsupportedFormat",
        error && error->message ? error->message : "GstDiscoverer failed.");
  }
  g_autoptr(GstDiscovererInfo) info =
      gst_discoverer_discover_uri(discoverer, uri, &error);
  if (info == nullptr) {
    MediaException::Throw("unsupportedFormat",
                          error && error->message
                              ? error->message
                              : "Unable to read container.");
  }
  const GstDiscovererResult result = gst_discoverer_info_get_result(info);
  if (result != GST_DISCOVERER_OK && result != GST_DISCOVERER_MISSING_PLUGINS) {
    MediaException::Throw("unsupportedFormat",
                          "GStreamer could not discover this container.");
  }

  int64_t duration_ms = 0;
  int64_t* duration_ptr = nullptr;
  const GstClockTime duration = gst_discoverer_info_get_duration(info);
  if (GST_CLOCK_TIME_IS_VALID(duration)) {
    duration_ms = static_cast<int64_t>(duration / GST_MSECOND);
    duration_ptr = &duration_ms;
  }

  const GstTagList* tags = gst_discoverer_info_get_tags(info);
  gchar* make = nullptr;
  gchar* model = nullptr;
  if (tags != nullptr) {
    gst_tag_list_get_string(tags, GST_TAG_DEVICE_MANUFACTURER, &make);
    gst_tag_list_get_string(tags, GST_TAG_DEVICE_MODEL, &model);
  }
  g_autoptr(XhmiMessagesGpsLocationMessage) gps = nullptr;
  if (tags != nullptr) {
    gdouble lat = 0, lng = 0, alt = 0;
    const gboolean has_lat =
        gst_tag_list_get_double(tags, GST_TAG_GEO_LOCATION_LATITUDE, &lat);
    const gboolean has_lng =
        gst_tag_list_get_double(tags, GST_TAG_GEO_LOCATION_LONGITUDE, &lng);
    if (has_lat && has_lng) {
      double* alt_ptr = nullptr;
      if (gst_tag_list_get_double(tags, GST_TAG_GEO_LOCATION_ELEVATION, &alt)) {
        alt_ptr = &alt;
      }
      gps = xhmi_messages_gps_location_message_new(lat, lng, alt_ptr);
    }
  }

  GList* videos = gst_discoverer_info_get_video_streams(info);
  GList* audios = gst_discoverer_info_get_audio_streams(info);
  if (videos == nullptr && audios == nullptr) {
    g_free(make);
    g_free(model);
    MediaException::Throw("trackNotFound", "No video or audio track.");
  }
  g_autoptr(FlValue) extra = fl_value_new_list();
  XhmiMessagesMediaMetadataMessage* message = nullptr;
  if (videos != nullptr) {
    auto* video_info = GST_DISCOVERER_VIDEO_INFO(videos->data);
    int64_t width = gst_discoverer_video_info_get_width(video_info);
    int64_t height = gst_discoverer_video_info_get_height(video_info);
    int64_t rotation = 0;
    int64_t* rotation_ptr = nullptr;
    if (tags != nullptr) {
      gchar* orientation = nullptr;
      if (gst_tag_list_get_string(tags, GST_TAG_IMAGE_ORIENTATION,
                                  &orientation) &&
          orientation != nullptr) {
        if (g_str_has_prefix(orientation, "rotate-")) {
          rotation = std::atoi(orientation + 7);
          rotation = ((rotation % 360) + 360) % 360;
          rotation_ptr = &rotation;
          if (rotation == 90 || rotation == 270) {
            const int64_t tmp = width;
            width = height;
            height = tmp;
          }
        }
        g_free(orientation);
      }
    }
    g_autoptr(XhmiMessagesPixelSizeMessage) size = nullptr;
    if (width > 0 && height > 0) {
      size = xhmi_messages_pixel_size_message_new(width, height);
    }
    guint bitrate = gst_discoverer_video_info_get_bitrate(video_info);
    int64_t bitrate64 = bitrate;
    int64_t* bitrate_ptr = bitrate > 0 ? &bitrate64 : nullptr;
    g_autoptr(XhmiMessagesVideoMetadataMessage) video =
        xhmi_messages_video_metadata_message_new(
            duration_ptr, size, bitrate_ptr, rotation_ptr, make, model, gps,
            extra);
    message = xhmi_messages_media_metadata_message_new(
        XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_VIDEO, nullptr, video, nullptr);
  } else {
    int64_t sample_rate = 0;
    int64_t channels = 0;
    int64_t bitrate64 = 0;
    int64_t* sample_ptr = nullptr;
    int64_t* channel_ptr = nullptr;
    int64_t* bitrate_ptr = nullptr;
    if (audios != nullptr) {
      auto* audio_info = GST_DISCOVERER_AUDIO_INFO(audios->data);
      sample_rate = gst_discoverer_audio_info_get_sample_rate(audio_info);
      channels = gst_discoverer_audio_info_get_channels(audio_info);
      bitrate64 = gst_discoverer_audio_info_get_bitrate(audio_info);
      if (sample_rate > 0) sample_ptr = &sample_rate;
      if (channels > 0) channel_ptr = &channels;
      if (bitrate64 > 0) bitrate_ptr = &bitrate64;
    }
    g_autoptr(XhmiMessagesAudioMetadataMessage) audio =
        xhmi_messages_audio_metadata_message_new(duration_ptr, bitrate_ptr,
                                                 sample_ptr, channel_ptr, make,
                                                 model, gps, extra);
    message = xhmi_messages_media_metadata_message_new(
        XUE_HUA_MEDIA_INFO_MEDIA_KIND_MESSAGE_AUDIO, nullptr, nullptr, audio);
  }
  if (videos) gst_discoverer_stream_info_list_free(videos);
  if (audios) gst_discoverer_stream_info_list_free(audios);
  g_free(make);
  g_free(model);
  return message;
}

}  // namespace xue_hua_media_info_linux
