import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/common/widgets/video_card/preview_danmaku.dart';
import 'package:PiliPlus/grpc/dm.dart';
import 'package:PiliPlus/http/browser_ua.dart';
import 'package:PiliPlus/http/constants.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/search.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/services/download/btr_config.dart';
import 'package:PiliPlus/services/download/btr_proxy.dart';
import 'package:PiliPlus/services/open_timing.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/id_utils.dart';
import 'package:PiliPlus/utils/play_url_cache.dart';
import 'package:PiliPlus/utils/play_url_select.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;
import 'package:media_kit_video/media_kit_video.dart';

/// Cid and position (milliseconds) of a preview.
typedef PreviewProgress = ({int cid, int ms});

/// Streams of a preview: video, optional audio, and the cid.
typedef PreviewSource = ({String video, String? audio, int cid});

/// Long press on a video card: the card plays a low quality preview of the
/// video in place of its cover, muted at the start. Only one card plays at
/// a time.
abstract final class VideoPreview {
  /// Setting: long press on a home video card shows a preview.
  static bool get enabled =>
      GStorage.setting.get(SettingBoxKey.videoCardPreview, defaultValue: true);

  /// Setting: show CC subtitles in the preview. The CC button on the
  /// preview changes it.
  static bool get subtitle => GStorage.setting.get(
    SettingBoxKey.videoPreviewSubtitle,
    defaultValue: true,
  );

  static set subtitle(bool value) =>
      GStorage.setting.put(SettingBoxKey.videoPreviewSubtitle, value);

  /// Setting: show danmaku in the preview. The danmaku button on the preview
  /// changes it.
  static bool get danmaku => GStorage.setting.get(
    SettingBoxKey.videoPreviewDanmaku,
    defaultValue: true,
  );

  static set danmaku(bool value) =>
      GStorage.setting.put(SettingBoxKey.videoPreviewDanmaku, value);

  /// The item of the card that plays a preview, or null.
  static final active = ValueNotifier<Object?>(null);

  /// The item whose preview plays in the long press popup now, or null.
  /// [active] stays the card item (the related list uses it to pause the
  /// main player); the card itself shows no preview then, so only the popup
  /// holds an [InlineVideoPreview] for the item.
  static final popupItem = ValueNotifier<Object?>(null);

  static void start(Object item) {
    // A new preview starts: the old position is void.
    _progress = null;
    active.value = item;
  }

  static void stop([Object? item]) {
    if (item == null || active.value == item) active.value = null;
  }

  /// One player for all previews. Creating and disposing an mpv player
  /// and its video texture for every card drops frames while the list
  /// scrolls, so the player stays and only the media changes.
  static Future<(Player, VideoController)>? _shared;

  /// The preview that uses the shared player now. A new card starts
  /// (initState) before the old card goes away (dispose), so only the
  /// owner may stop the player.
  static Object? _owner;
  static Timer? _idleTimer;

  /// The shared player is disposed after this time without a preview.
  static const _idleTime = Duration(seconds: 30);

  static Future<(Player, VideoController)> _acquire(Object owner) {
    _idleTimer?.cancel();
    final hadOwner = _owner != null;
    _owner = owner;
    final shared = _shared;
    if (shared != null) {
      // Stop the media of the previous card at once.
      if (hadOwner) shared.then((p) => p.$1.stop()).ignore();
      return shared;
    }
    final created = _createPlayer();
    _shared = created;
    // A failed player is not kept: the next preview tries again.
    created.then(
      (_) {},
      onError: (Object _) {
        if (_shared == created) _shared = null;
      },
    );
    return created;
  }

  /// For other preview widgets that share the player (live preview).
  static Future<(Player, VideoController)> acquire(Object owner) =>
      _acquire(owner);

  static void release(Object owner) => _release(owner);

  static void _release(Object owner) {
    if (_owner != owner) return;
    _owner = null;
    _shared?.then((p) => p.$1.stop()).ignore();
    _idleTimer?.cancel();
    _idleTimer = Timer(_idleTime, () {
      if (_owner != null) return;
      final shared = _shared;
      _shared = null;
      shared?.then((p) => p.$1.dispose()).ignore();
    });
  }

  static Future<(Player, VideoController)> _createPlayer() async {
    final player = await Player.create(
      configuration: const PlayerConfiguration(
        logLevel: .error,
        options: {
          // Start as soon as possible, and keep little data.
          'cache-pause-initial': 'no',
          'demuxer-max-bytes': '16MiB',
          'demuxer-readahead-secs': '10',
        },
      ),
    );
    try {
      final controller = await VideoController.create(
        player,
        configuration: _videoConfiguration,
      );
      player
        ..setMediaHeader(userAgent: BrowserUa.pc, referer: HttpString.baseUrl)
        ..setPlaylistMode(.single);
      return (player, controller);
    } catch (e) {
      player.dispose();
      rethrow;
    }
  }

  /// Android: MediaCodec draws into the surface itself
  /// (`vo=mediacodec_embed`). With the default `vo=gpu`, media_kit sets
  /// `vo=gpu` again when the video size of each new card is known, and mpv
  /// rebuilds its GL output on the UI thread: the list stops for a moment
  /// just when the preview starts while it scrolls. The preview streams are
  /// H.264 (see [_pickVideo]), which MediaCodec decodes on all devices.
  /// A test build can use the old output with
  /// `--dart-define=btr.previewGpu=true`.
  static VideoControllerConfiguration get _videoConfiguration =>
      Platform.isAndroid && !const bool.fromEnvironment('btr.previewGpu')
      ? const VideoControllerConfiguration(
          vo: 'mediacodec_embed',
          hwdec: 'mediacodec',
          androidAttachSurfaceAfterVideoParameters: false,
        )
      : const VideoControllerConfiguration();

  /// Place of the playing preview: its bvid, cid and position.
  static ({String bvid, int cid, int ms})? _progress;

  /// Returns the cid and position (milliseconds) of the preview of [bvid]
  /// if it plays, so the video page can continue from there.
  static ({int cid, int ms})? progressOf(String bvid) {
    final p = _progress;
    if (p == null || p.bvid != bvid) return null;
    return (cid: p.cid, ms: p.ms);
  }

  /// Like [progressOf], but only while a card previews [bvid] now, and it
  /// stops the preview. For a card that opens the video on tap.
  static PreviewProgress? takeProgress(String bvid) {
    if (active.value == null) return null;
    final p = progressOf(bvid);
    if (p != null) stop();
    return p;
  }

  /// Recent source requests by bvid. The play URLs expire after some time,
  /// so an entry is used only while it is new.
  static final _sources =
      <String, ({DateTime time, Future<PreviewSource?> future})>{};
  static const _maxSources = 6;
  static const _sourceTtl = Duration(minutes: 5);

  /// Starts to get the streams early (for example, when the finger touches
  /// the card), so the preview starts faster after a long press.
  ///
  /// The playurl is fetched with the same params as the video page and kept
  /// in [PlayUrlCache], even when the preview is off (no preview player is
  /// created then). Without a cid, only the preview (if on) resolves it.
  static void prefetch({int? aid, required String bvid, int? cid}) {
    if (cid != null) _warmHead(bvid, cid).ignore();
    if (enabled) {
      source(aid: aid, bvid: bvid, cid: cid);
    } else if (cid != null) {
      PlayUrlCache.prefetch(bvid: bvid, cid: cid);
    }
  }

  /// BTR only: when the playurl is already in [PlayUrlCache] (completed), loads
  /// the head of the streams the video page will play. Does not wait for a
  /// request that is still running.
  static Future<void> _warmHead(String bvid, int cid) async {
    if (!BtrConfig.playback) return;
    final params = await PlayUrlCache.defaultParams();
    final data = PlayUrlCache.completedOf(
      bvid: bvid,
      cid: cid,
      params: params,
    );
    if (data != null) await warmStreams(data, qn: params.qn);
  }

  /// Streams for the preview of [bvid] (about 480P).
  static Future<PreviewSource?> source({
    int? aid,
    required String bvid,
    int? cid,
  }) {
    final now = DateTime.now();
    final cached = _sources[bvid];
    if (cached != null && now.difference(cached.time) < _sourceTtl) {
      return cached.future;
    }
    final future = _fetchSource(aid: aid, bvid: bvid, cid: cid);
    _sources
      ..remove(bvid)
      ..[bvid] = (time: now, future: future);
    while (_sources.length > _maxSources) {
      _sources.remove(_sources.keys.first);
    }
    // Do not keep a failure.
    future.then((value) {
      if (value == null && _sources[bvid]?.future == future) {
        _sources.remove(bvid);
      }
    });
    return future;
  }

  static Future<PreviewSource?> _fetchSource({
    int? aid,
    required String bvid,
    int? cid,
  }) async {
    try {
      if (cid == null) {
        if (await SearchHttp.ab2cWithDimension(aid: aid, bvid: bvid)
            case final res?) {
          cid = res.cid;
        }
      }
      if (cid == null) return null;
      // Same params as the video page: the full response is shared.
      final res = await PlayUrlCache.get(
        bvid: bvid,
        cid: cid,
        params: await PlayUrlCache.defaultParams(),
      );
      final dash = switch (res) {
        Success(:final response) => response.dash,
        _ => null,
      };
      if (dash == null) return null;
      final video = _pickVideo(dash);
      if (video == null) return null;
      return (video: video, audio: _pickAudio(dash), cid: cid);
    } catch (e) {
      if (kDebugMode) debugPrint('VideoPreview source: $e');
      return null;
    }
  }

  /// Video stream: about 480P, H.264 when possible (it decodes on all
  /// devices).
  static String? _pickVideo(Dash dash) {
    final videos = dash.video;
    if (videos == null || videos.isEmpty) return null;
    final avc = videos.where((v) => v.codecid == 7).toList();
    final list = (avc.isNotEmpty ? avc : List.of(videos))
      ..sort((a, b) => a.id.compareTo(b.id));
    final item = list.lastWhere((v) => v.id <= 32, orElse: () => list.first);
    return item.baseUrl;
  }

  /// Audio stream with the lowest bit rate.
  static String? _pickAudio(Dash dash) {
    final audios = dash.audio;
    if (audios == null || audios.isEmpty) return null;
    final list = List.of(audios)
      ..sort((a, b) => (a.bandWidth ?? 0).compareTo(b.bandWidth ?? 0));
    return list.first.baseUrl;
  }
}

/// Preview player that fills the cover area of a card.
class InlineVideoPreview extends StatefulWidget {
  const InlineVideoPreview({
    super.key,
    required this.item,
    this.aid,
    required this.bvid,
    this.cid,
    this.inPopup = false,
  });

  /// True for the preview in the long press popup.
  final bool inPopup;

  /// The card item (see [VideoPreview.active]).
  final Object item;
  final int? aid;
  final String bvid;
  final int? cid;

  @override
  State<InlineVideoPreview> createState() => _InlineVideoPreviewState();
}

/// 預覽的聲音開關，所有影片與直播預覽共用：一個開聲音，之後的預覽也開；
/// 一個靜音，之後的預覽也靜音。只存在記憶體，重開 App 後回到靜音。
abstract final class PreviewAudio {
  static bool muted = true;
}

class _InlineVideoPreviewState extends State<InlineVideoPreview>
    with WidgetsBindingObserver {
  bool get _inPopup => widget.inPopup;
  Player? _player;
  VideoController? _video;
  bool _muted = true;
  bool _playing = false;

  /// True after the first video frame shows. Until then the cover stays
  /// visible (no black frame).
  bool _firstFrame = false;
  String? _error;
  final List<StreamSubscription> _subs = [];
  bool _disposed = false;

  int? _cid;

  /// True after this card's media opened: earlier position events belong
  /// to the previous card of the shared player.
  bool _opened = false;

  /// Media of this card. Events of the shared player count only while it
  /// plays this media, not a late event of the previous card.
  String? _media;

  bool get _isMine {
    if (!_opened) return false;
    final playlist = _player?.state.playlist;
    if (playlist == null || playlist.medias.isEmpty) return false;
    return playlist
            .medias[playlist.index.clamp(0, playlist.medias.length - 1)]
            .uri ==
        _media;
  }

  /// Position and subtitle text change many times a second: only the
  /// progress bar and the subtitle rebuild, not the whole preview.
  final _position = ValueNotifier(Duration.zero);
  final _cueText = ValueNotifier<String?>(null);
  Duration _duration = Duration.zero;

  /// Part of the video (0 to 1) while the finger drags the progress bar.
  double? _dragValue;

  /// CC subtitles: on/off, the cues (seconds), and the current text.
  bool _subtitleOn = VideoPreview.subtitle;
  List<({double from, double to, String text})>? _cues;

  /// Danmaku on/off (see [VideoPreview.danmaku]).
  bool _danmakuOn = VideoPreview.danmaku;

  /// 彈窗內水平拖動快進：目標位置（拖動中才有值），畫面中央顯示。
  final _swipeTarget = ValueNotifier<Duration?>(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Another page covers this one: stop.
    if (!TickerMode.valuesOf(context).enabled) _stopLater();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stopLater();
  }

  void _stopLater() {
    // Do not change the notifier during a build.
    scheduleMicrotask(() {
      // The card hands its preview to the popup: do not stop it.
      if (VideoPreview.popupItem.value == widget.item && !_inPopup) return;
      VideoPreview.stop(widget.item);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    for (final sub in _subs) {
      sub.cancel();
    }
    _position.dispose();
    _cueText.dispose();
    _swipeTarget.dispose();
    // The player is shared: stop it only if this card still owns it.
    VideoPreview._release(this);
    // The card went away (for example, it scrolled out of the list).
    _stopLater();
    super.dispose();
  }

  void _fail() {
    if (mounted) setState(() => _error = '無法預覽此影片');
  }

  Future<void> _load() async {
    // The player gets ready while the streams load.
    final playerFuture = VideoPreview._acquire(this);
    final source = await VideoPreview.source(
      aid: widget.aid,
      bvid: widget.bvid,
      cid: widget.cid,
    );
    final Player player;
    final VideoController controller;
    try {
      (player, controller) = await playerFuture;
    } catch (e) {
      if (kDebugMode) debugPrint('VideoPreview player: $e');
      return _fail();
    }
    if (_disposed) return;
    _player = player;
    if (source == null) return _fail();
    _cid = source.cid;
    _loadSubtitle(source.cid);
    try {
      if (mounted) setState(() => _muted = PreviewAudio.muted);
      player.setVolume(_muted ? 0 : 100);
      // BTR: fetch from several CDN nodes in parallel.
      final video = await BtrProxy.wrap(source.video);
      final audio = source.audio == null
          ? null
          : await BtrProxy.wrap(source.audio!);
      if (_disposed) return;
      final media = audio == null
          ? video
          : 'edl://!no_chapters;%${video.length}%$video;'
                '!new_stream;!no_chapters;%${audio.length}%$audio';
      _subs
        ..add(
          player.stream.playing.listen((playing) {
            if (_isMine && mounted) setState(() => _playing = playing);
          }),
        )
        ..add(player.stream.position.listen(_onPosition))
        ..add(
          player.stream.duration.listen((duration) {
            if (_isMine && mounted) setState(() => _duration = duration);
          }),
        );
      setState(() => _video = controller);
      final item = Media(media);
      // Compare with the uri as Media keeps it (it can normalize it).
      _media = item.uri;
      if (OpenTiming.log) debugPrint('PREVIEW open ${widget.bvid}');
      await player.open(item);
      if (_disposed) return;
      _opened = true;
      // Events that came before `_opened` were ignored (`_isMine` was
      // false), and `playing` is not sent again: take the current state, or
      // the loading circle stays although the video plays.
      setState(() {
        _playing = player.state.playing;
        _duration = player.state.duration;
      });
    } catch (e) {
      if (kDebugMode) debugPrint('VideoPreview: $e');
      _fail();
    }
  }

  /// Loads the first CC subtitle (Chinese first, AI subtitles last).
  Future<void> _loadSubtitle(int cid) async {
    try {
      List<Subtitle>? subs;
      final res = await VideoHttp.playInfo(bvid: widget.bvid, cid: cid);
      if (res case Success(:final response)) {
        subs = response.subtitle?.subtitles;
      }
      if ((subs == null || subs.isEmpty) && !Accounts.main.isLogin) {
        // Without login, playInfo has no subtitles: use the dm view.
        final aid = widget.aid ?? IdUtils.bv2av(widget.bvid);
        if (await DmGrpc.dmView(aid, cid) case Success(:final response)
            when response.hasSubtitle()) {
          subs = response.subtitle.subtitles
              .map(
                (i) => Subtitle(
                  lan: i.lan,
                  lanDoc: i.lanDoc,
                  subtitleUrl: i.subtitleUrl,
                  isAi: i.type == .AI,
                ),
              )
              .toList();
        }
      }
      if (_disposed || subs == null || subs.isEmpty) return;
      var url = (List.of(subs)..sort()).first.subtitleUrl;
      if (url == null || url.isEmpty) return;
      if (url.startsWith('//')) url = 'https:$url';
      final body = await Request().get(url);
      if (_disposed) return;
      if (body.data?['body'] case List list) {
        final cues = <({double from, double to, String text})>[];
        for (final e in list) {
          if (e case {
            'from': num from,
            'to': num to,
            'content': String text,
          }) {
            cues.add((from: from.toDouble(), to: to.toDouble(), text: text));
          }
        }
        if (cues.isNotEmpty) setState(() => _cues = cues);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('VideoPreview subtitle: $e');
    }
  }

  void _onPosition(Duration position) {
    if (!mounted || !_isMine) return;
    // The shared player renders frames of every card: show the video
    // only after this card's media plays (no frame of the previous card).
    if (!_firstFrame && position > Duration.zero) {
      if (OpenTiming.log) debugPrint('PREVIEW first frame ${widget.bvid}');
      setState(() => _firstFrame = true);
    }
    String? text;
    final cues = _cues;
    if (_subtitleOn && cues != null) {
      final t = position.inMilliseconds / 1000;
      for (final cue in cues) {
        if (cue.from > t) break;
        if (t < cue.to) {
          text = cue.text;
          break;
        }
      }
    }
    if (_cid case final cid?) {
      VideoPreview._progress = (
        bvid: widget.bvid,
        cid: cid,
        ms: position.inMilliseconds,
      );
    }
    _position.value = position;
    _cueText.value = text;
  }

  void _toggleSubtitle() {
    setState(() => _subtitleOn = !_subtitleOn);
    if (!_subtitleOn) _cueText.value = null;
    VideoPreview.subtitle = _subtitleOn;
  }

  void _toggleDanmaku() {
    setState(() => _danmakuOn = !_danmakuOn);
    VideoPreview.danmaku = _danmakuOn;
  }

  /// 拖滿預覽寬度 = 影片長度的 1/3（至少 60 秒，最多整部影片）。
  int get _swipeSpanMs {
    final total = _duration.inMilliseconds;
    return (total ~/ 3).clamp(total < 60000 ? total : 60000, total);
  }

  void _onSwipeStart(DragStartDetails d) {
    if (_duration <= Duration.zero || !_isMine) return;
    _swipeTarget.value = _position.value;
  }

  void _onSwipeUpdate(DragUpdateDetails d) {
    final target = _swipeTarget.value;
    final width = context.size?.width ?? 0;
    if (target == null || width <= 0) return;
    final ms = (target.inMilliseconds + _swipeSpanMs * d.delta.dx / width)
        .round()
        .clamp(0, _duration.inMilliseconds);
    _swipeTarget.value = Duration(milliseconds: ms);
  }

  void _onSwipeEnd() {
    final target = _swipeTarget.value;
    _swipeTarget.value = null;
    if (target == null) return;
    _position.value = target;
    _player?.seek(target);
  }

  static String _fmt(Duration d) {
    final s = d.inSeconds;
    String two(int n) => n.toString().padLeft(2, '0');
    final h = s ~/ 3600;
    final ms = '${two(s % 3600 ~/ 60)}:${two(s % 60)}';
    return h > 0 ? '$h:$ms' : ms;
  }

  Widget _swipeLabel() => ValueListenableBuilder(
    valueListenable: _swipeTarget,
    builder: (context, target, _) => target == null
        ? const SizedBox.shrink()
        : Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: Text(
                  '${_fmt(target)} / ${_fmt(_duration)}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ),
          ),
  );

  void _toggleMute() {
    final player = _player;
    if (player == null) return;
    setState(() => _muted = !_muted);
    PreviewAudio.muted = _muted;
    player.setVolume(_muted ? 0 : 100);
  }

  double _valueAt(Offset local, double width) =>
      width <= 0 ? 0 : (local.dx / width).clamp(0.0, 1.0);

  void _seekTo(double value) {
    final ms = (_duration.inMilliseconds * value).round();
    _player?.seek(Duration(milliseconds: ms));
  }

  Widget _progressBar() => ValueListenableBuilder(
    valueListenable: _position,
    builder: (context, position, _) => _progressBarAt(position),
  );

  Widget _progressBarAt(Duration position) {
    final total = _duration.inMilliseconds;
    final value =
        _dragValue ??
        (total > 0 ? (position.inMilliseconds / total).clamp(0.0, 1.0) : 0.0);
    final dragging = _dragValue != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _seekTo(_valueAt(d.localPosition, width)),
          onHorizontalDragStart: (d) =>
              setState(() => _dragValue = _valueAt(d.localPosition, width)),
          onHorizontalDragUpdate: (d) =>
              setState(() => _dragValue = _valueAt(d.localPosition, width)),
          onHorizontalDragEnd: (_) {
            if (_dragValue case final v?) _seekTo(v);
            setState(() => _dragValue = null);
          },
          onHorizontalDragCancel: () => setState(() => _dragValue = null),
          // A taller touch area than the bar.
          child: SizedBox(
            height: 20,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    height: dragging ? 4 : 3,
                    width: width,
                    child: ColoredBox(
                      color: Colors.white.withValues(alpha: .3),
                    ),
                  ),
                  SizedBox(
                    height: dragging ? 4 : 3,
                    width: width * value,
                    child: const ColoredBox(color: Color(0xFFFB7299)),
                  ),
                  if (dragging)
                    Positioned(
                      left: width * value - 6,
                      top: -4,
                      child: const SizedBox.square(
                        dimension: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFFFB7299),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        // The cover (under this widget) shows until the first frame.
        if (video != null && _firstFrame)
          ColoredBox(
            color: Colors.black,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SimpleVideo(controller: video),
            ),
          ),
        if (_error case final error?)
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                child: Text(
                  error,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          )
        else if (!_firstFrame || !_playing)
          const Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
          ),
        if (video != null && _firstFrame && _danmakuOn && _cid != null)
          Positioned.fill(
            child: PreviewDanmaku(
              cid: _cid!,
              position: _position,
              playing: _playing,
            ),
          ),
        if (_subtitleOn)
          Positioned(
            left: 8,
            right: 8,
            bottom: 12,
            child: ValueListenableBuilder(
              valueListenable: _cueText,
              builder: (context, cue, _) => cue == null
                  ? const SizedBox.shrink()
                  : Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            cue,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        if (video != null && _duration > Duration.zero)
          Positioned(left: 0, right: 0, bottom: 0, child: _progressBar()),
        if (video != null)
          Positioned(
            right: _cues != null ? 78 : 40,
            top: 2,
            child: IconButton(
              tooltip: _danmakuOn ? '關閉彈幕' : '開啟彈幕',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              color: Colors.white,
              style: IconButton.styleFrom(backgroundColor: Colors.black45),
              icon: Icon(
                _danmakuOn ? Icons.comment : Icons.comments_disabled_outlined,
              ),
              onPressed: _toggleDanmaku,
            ),
          ),
        if (video != null && _cues != null)
          Positioned(
            right: 40,
            top: 2,
            child: IconButton(
              tooltip: _subtitleOn ? '關閉字幕' : '開啟字幕',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              color: Colors.white,
              style: IconButton.styleFrom(backgroundColor: Colors.black45),
              icon: Icon(
                _subtitleOn
                    ? Icons.closed_caption
                    : Icons.closed_caption_disabled_outlined,
              ),
              onPressed: _toggleSubtitle,
            ),
          ),
        if (video != null)
          Positioned(
            right: 2,
            top: 2,
            child: IconButton(
              tooltip: _muted ? '開啟聲音' : '靜音',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              color: Colors.white,
              style: IconButton.styleFrom(backgroundColor: Colors.black45),
              icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
              onPressed: _toggleMute,
            ),
          ),
        if (_inPopup) _swipeLabel(),
      ],
    );
    // 只有彈窗內可左右滑快進；卡片上的預覽不加水平手勢（會和列表滑動、換卡
    // 衝突）。只設水平拖動，不攔截點擊與垂直手勢。
    if (!_inPopup) return stack;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _onSwipeStart,
      onHorizontalDragUpdate: _onSwipeUpdate,
      onHorizontalDragEnd: (_) => _onSwipeEnd(),
      onHorizontalDragCancel: () => _swipeTarget.value = null,
      child: stack,
    );
  }
}
