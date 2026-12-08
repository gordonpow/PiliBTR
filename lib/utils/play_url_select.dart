import 'dart:io' show Platform;

import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/services/download/btr_config.dart';
import 'package:PiliPlus/services/download/btr_proxy.dart';
import 'package:PiliPlus/utils/connectivity_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/video_utils.dart';

/// Streams the video page plays for one DASH playurl response.
typedef SelectedStreams = ({
  int targetQuality,
  FormatItem targetFormat,
  VideoDecodeFormatType targetDecode,
  VideoItem video,
  AudioItem? audio,
  String videoUrl,
  String audioUrl,
});

/// Picks the video stream (target quality + codec preference) and the audio
/// stream (audio preference) of a DASH response, and their CDN URLs
/// ([VideoUtils.getCdnUrl] already starts from the backup URL when BTR is on).
///
/// The video page and the tap-down warm-up both call this, so they get the
/// same URL. Returns null when [data] has no DASH video list.
SelectedStreams? selectStreams(
  PlayUrlModel data, {
  required int qn,
  required int audioQa,
  required List<VideoDecodeFormatType> preferCodecs,
}) {
  final dash = data.dash;
  final videos = dash?.video;
  if (dash == null || videos == null || videos.isEmpty) return null;
  final (
    int targetQuality,
    FormatItem targetFormat,
    VideoDecodeFormatType targetDecode,
    VideoItem targetVideo,
  ) = VideoUtils.findTargetVideo(
    videos,
    qn,
    data.acceptQuality,
    data.supportFormats!,
    preferCodecs,
  );
  AudioItem? audio;
  String audioUrl = '';
  final audioList = dash.audio;
  if (audioList != null && audioList.isNotEmpty) {
    audio = VideoUtils.findTargetAudio(audioList, audioQa);
    audioUrl = VideoUtils.getCdnUrl(audio.playUrls, isAudio: true);
  }
  return (
    targetQuality: targetQuality,
    targetFormat: targetFormat,
    targetDecode: targetDecode,
    video: targetVideo,
    audio: audio,
    videoUrl: VideoUtils.getCdnUrl(targetVideo.playUrls),
    audioUrl: audioUrl,
  );
}

/// Audio quality and codec preference the video page would use right now
/// (same rules as `VideoDetailController._queryVideoUrl`).
Future<({int audioQa, List<VideoDecodeFormatType> preferCodecs})>
defaultSelectParams() async {
  final player = PlPlayerController.instance;
  var audioQa = player?.cacheAudioQa ?? Pref.defaultAudioQa;
  var preferCodecs = Pref.preferCodecs;
  if (PlatformUtils.isMobile || Platform.isLinux) {
    final isWiFi = await ConnectivityUtils.isWiFi;
    if (player?.cacheVideoQa == null) {
      audioQa = isWiFi ? Pref.defaultAudioQa : Pref.defaultAudioQaCellular;
    }
    preferCodecs = isWiFi ? Pref.preferCodecs : Pref.preferCodecsCellular;
  }
  return (audioQa: audioQa, preferCodecs: preferCodecs);
}

/// Starts to load the head of the streams the page will play (BTR only).
/// Does nothing when BTR playback is off. Completes when both downloads end.
Future<void> warmStreams(
  PlayUrlModel data, {
  required int qn,
  String? owner,
  int seconds = _warmSeconds,
}) async {
  if (!BtrConfig.playback) return;
  final params = await defaultSelectParams();
  final selected = selectStreams(
    data,
    qn: qn,
    audioQa: params.audioQa,
    preferCodecs: params.preferCodecs,
  );
  if (selected == null) return;
  await Future.wait([
    BtrProxy.warm(
      selected.videoUrl,
      owner: owner,
      bytes: warmBytes(
        selected.video.bandWidth,
        video: true,
        seconds: seconds,
      ),
    ),
    if (selected.audioUrl.isNotEmpty)
      BtrProxy.warm(
        selected.audioUrl,
        owner: owner,
        bytes: warmBytes(
          selected.audio?.bandWidth,
          video: false,
          seconds: seconds,
        ),
      ),
  ]);
}

/// Warm size of one stream: about [_warmSeconds] of media, so the player can
/// show the first frame without waiting for the CDN (from Taiwan a new range
/// takes 0.5-0.7 s to its first byte). 512 KB was too small for 1080P: the
/// player still asked the CDN for more before the first frame.
const _warmSeconds = 3;

/// [seconds] below [_warmSeconds] (the 「夠用」 warm level) scales the limits
/// down: the first frame still comes from memory, and the player gets the
/// rest from the CDN while it plays the warm part.
int warmBytes(
  int? bandWidth, {
  required bool video,
  int seconds = _warmSeconds,
}) {
  final min = (video ? 512 * 1024 : 128 * 1024) * seconds ~/ _warmSeconds;
  final max = (video ? 2 * 1024 * 1024 : 512 * 1024) * seconds ~/ _warmSeconds;
  if (bandWidth == null || bandWidth <= 0) {
    return (video ? 1024 * 1024 : 512 * 1024) * seconds ~/ _warmSeconds;
  }
  // Init segment and index come first: add 64 KB for them.
  return (bandWidth ~/ 8 * seconds + 64 * 1024).clamp(min, max);
}

/// True when every stream [warmStreams] would warm already has warm bytes (or
/// is downloading them). Reads the BtrProxy state, so released warms count as
/// not warmed.
Future<bool> allStreamsWarm(PlayUrlModel data, {required int qn}) async {
  final params = await defaultSelectParams();
  final selected = selectStreams(
    data,
    qn: qn,
    audioQa: params.audioQa,
    preferCodecs: params.preferCodecs,
  );
  if (selected == null) return true;
  return BtrProxy.isWarm(selected.videoUrl) &&
      (selected.audioUrl.isEmpty || BtrProxy.isWarm(selected.audioUrl));
}

/// Opens a CDN connection for the video stream of a prefetched playurl, so
/// the connection is ready when the player starts (BTR only).
Future<void> preconnectStreams(PlayUrlModel data, {required int qn}) async {
  if (!BtrConfig.playback) return;
  final params = await defaultSelectParams();
  final selected = selectStreams(
    data,
    qn: qn,
    audioQa: params.audioQa,
    preferCodecs: params.preferCodecs,
  );
  if (selected == null) return;
  BtrProxy.preconnect(selected.videoUrl);
}
