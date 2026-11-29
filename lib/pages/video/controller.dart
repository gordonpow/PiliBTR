import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' show min;
import 'dart:ui';

import 'package:PiliPlus/common/style.dart';
import 'package:PiliPlus/common/widgets/pair.dart';
import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:PiliPlus/common/widgets/scaffold/mini_scaffold.dart';
import 'package:PiliPlus/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:PiliPlus/grpc/dm.dart';
import 'package:PiliPlus/http/browser_ua.dart';
import 'package:PiliPlus/http/fav.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/user.dart';
import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/models/common/account_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/action_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/post_segment_model.dart';
import 'package:PiliPlus/models/common/sponsor_block/segment_model.dart';
import 'package:PiliPlus/models/common/sponsor_block/segment_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/source_type.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/common/video/video_type.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/models_new/download/bili_download_entry_info.dart';
import 'package:PiliPlus/services/open_timing.dart';
import 'package:PiliPlus/models_new/media_list/media_list.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/result.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/episode.dart' as ugc;
import 'package:PiliPlus/models_new/video/video_pbp/data.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/models_new/video/video_stein_edgeinfo/data.dart';
import 'package:PiliPlus/pages/audio/view.dart';
import 'package:PiliPlus/pages/common/publish/publish_route.dart';
import 'package:PiliPlus/pages/search/widgets/search_text.dart';
import 'package:PiliPlus/pages/sponsor_block/block_mixin.dart';
import 'package:PiliPlus/pages/video/download_panel/view.dart';
import 'package:PiliPlus/pages/video/introduction/pgc/controller.dart';
import 'package:PiliPlus/pages/video/introduction/ugc/controller.dart';
import 'package:PiliPlus/pages/video/medialist/view.dart';
import 'package:PiliPlus/pages/video/note/view.dart';
import 'package:PiliPlus/pages/video/post_panel/view.dart';
import 'package:PiliPlus/pages/video/send_danmaku/view.dart';
import 'package:PiliPlus/pages/video/widgets/cast_sheet.dart';
import 'package:PiliPlus/pages/video/widgets/header_control.dart';
import 'package:PiliPlus/services/cast/tv_cast.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/heart_beat_type.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/services/download/download_service.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/connectivity_utils.dart';
import 'package:PiliPlus/utils/extension/context_ext.dart';
import 'package:PiliPlus/utils/extension/nested_scroll_ext.dart';
import 'package:PiliPlus/utils/extension/num_ext.dart';
import 'package:PiliPlus/utils/extension/size_ext.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/play_url_cache.dart';
import 'package:PiliPlus/utils/play_url_select.dart';
import 'package:PiliPlus/utils/reply_scheme_helper.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:PiliPlus/utils/video_utils.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart' show Options;
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint, compute;
import 'package:PiliPlus/services/translate/translator.dart';
import 'package:PiliPlus/utils/subtitle_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

class VideoDetailController extends GetxController
    with GetTickerProviderStateMixin, BlockMixin {
  /// 路由传参
  late final Map args;
  late String bvid;
  late int aid;
  late final RxInt cid;
  int? epId;
  int? seasonId;
  int? pgcType;
  late final String heroTag;
  late final RxString cover;

  // 视频类型 默认投稿视频
  late final VideoType videoType;
  @override
  late final isUgc = videoType == VideoType.ugc;
  VideoType? _actualVideoType;
  // 自動連播倒數（YouTube 式「接下來播放」）；null 表示沒有倒數
  final RxnInt upNextSeconds = RxnInt();
  Timer? _upNextTimer;
  VoidCallback? _upNextPlay;
  VoidCallback? _upNextOnCancel;
  ({String title, String? cover})? upNextInfo;

  /// 倒數被往下捲動中止時保留的參數；捲回播放器時用它從 5 重新倒數。
  ({
    VoidCallback play,
    ({String title, String? cover})? info,
    VoidCallback? onCancel,
  })?
  _upNextPaused;

  /// 開始 5 秒倒數，歸零時呼叫 [playNext]。
  void startUpNext(
    VoidCallback playNext, {
    ({String title, String? cover})? info,
    VoidCallback? onCancel,
  }) {
    cancelUpNext();
    upNextInfo = info;
    _upNextOnCancel = onCancel;
    _upNextPlay = playNext;
    upNextSeconds.value = 5;
    _upNextTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = (upNextSeconds.value ?? 1) - 1;
      if (left <= 0) {
        playUpNextNow();
      } else {
        upNextSeconds.value = left;
      }
    });
  }

  /// 取消倒數（不播放）。
  void cancelUpNext() {
    _upNextTimer?.cancel();
    _upNextTimer = null;
    _upNextPlay = null;
    _upNextOnCancel = null;
    _upNextPaused = null;
    if (upNextSeconds.value != null) upNextSeconds.value = null;
  }

  /// 使用者往下捲動：停止倒數，但保留下一部，捲回播放器時
  /// [resumeUpNextIfPaused] 會從 5 重新開始。
  void pauseUpNextByScroll() {
    final play = _upNextPlay;
    if (_upNextTimer == null || play == null) return;
    final paused = (play: play, info: upNextInfo, onCancel: _upNextOnCancel);
    cancelUpNext();
    _upNextPaused = paused;
  }

  /// 捲回播放器：若倒數曾被捲動中止，從 5 重新開始。
  void resumeUpNextIfPaused() {
    final paused = _upNextPaused;
    if (paused == null) return;
    startUpNext(paused.play, info: paused.info, onCancel: paused.onCancel);
  }

  /// 使用者按下「取消」：取消倒數，並執行 [startUpNext] 的 onCancel。
  void dismissUpNext() {
    final onCancel = _upNextOnCancel;
    cancelUpNext();
    onCancel?.call();
  }

  /// 立即播放下一部。
  void playUpNextNow() {
    final play = _upNextPlay;
    cancelUpNext();
    play?.call();
  }

  late final ugcIntroCtr = Get.find<UgcIntroController>(tag: heroTag);
  late final pgcIntroCtr = Get.find<PgcIntroController>(tag: heroTag);

  // 页面来源 稍后再看 收藏夹
  late bool isPlayAll;
  late SourceType sourceType;
  late BiliDownloadEntryInfo entry;
  @override
  late bool isFileSource;
  late bool _mediaDesc = false;
  late final RxList<MediaListItemModel> mediaList = <MediaListItemModel>[].obs;
  late String watchLaterTitle;

  /// tabs相关配置
  late TabController tabCtr;

  // 请求返回的视频信息
  late PlayUrlModel data;
  final RxBool videoState = false.obs;

  /// 播放器配置 画质 音质 解码格式
  final Rxn<VideoQuality> currentVideoQa = Rxn<VideoQuality>();
  AudioQuality? currentAudioQa;
  late VideoDecodeFormatType currentDecodeFormats;

  // 是否开始自动播放 存在多p的情况下，第二p需要为true
  final RxBool _autoPlay = Pref.autoPlayEnable.obs;

  final videoPlayerKey = GlobalKey();
  final childKey = GlobalKey<MiniScaffoldState>();

  final plPlayerController = PlPlayerController.getInstance()
    ..brightness.value = -1;
  bool get setSystemBrightness => plPlayerController.setSystemBrightness;
  bool get removeSafeArea => plPlayerController.removeSafeArea;
  double get uiScale => plPlayerController.uiScale;

  late VideoItem firstVideo;
  String? videoUrl;
  String? audioUrl;
  Duration? defaultST;
  Duration? playedTime;
  String playedTimePos(bool hasParams) {
    final pos = playedTime?.inMilliseconds;
    if (pos != null && pos > 0) {
      return '${hasParams ? '&' : '?'}t=${pos / 1000}';
    }
    return '';
  }

  // 亮度
  double? brightness;

  int? _rotate = PlatformUtils.isDesktop ? 0 : null;
  int calcRotate(int value) => (_rotate! + value) % 360;
  set rotate(int value) {
    if (_rotate == value) return;
    final player = plPlayerController.videoPlayerController;
    if (player == null) return;
    _rotate = value;
    player.setProperty('video-rotate', _rotate.toString());
  }

  late final headerCtrKey = GlobalKey<TimeBatteryMixin>();

  Box setting = GStorage.setting;

  // 预设的解码格式
  late List<VideoDecodeFormatType> preferCodecs = Pref.preferCodecs;

  bool get showReply => isFileSource
      ? false
      : isUgc
      ? plPlayerController.showVideoReply
      : plPlayerController.showBangumiReply;

  bool get showRelatedVideo =>
      isFileSource ? false : plPlayerController.showRelatedVideo;

  ScrollController? introScrollCtr;
  ScrollController get effectiveIntroScrollCtr =>
      introScrollCtr ??= ScrollController();

  PlayerStatus? playerStatus;

  late final scrollKey = GlobalKey<ExtendedNestedScrollViewState>();
  late final RxBool isVertical;
  late final RxDouble scrollRatio = 0.0.obs;

  ScrollController? _scrollCtr;
  ScrollController get scrollCtr => _scrollCtr ??= ScrollController();

  late bool isExpanding = false;
  late bool isCollapsing = false;

  late double minVideoHeight;
  late double maxVideoHeight;
  late double videoHeight;
  late double animHeight;

  AnimationController? animController;
  AnimationController get animationController =>
      animController ??= (AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addListener(_animListener));

  void refreshPage() {
    scrollKey.currentState?.refresh();
  }

  void _animListener() {
    if (animationController.isForwardOrCompleted) {
      _calcAnimHeight();
      refreshPage();
    }
  }

  void _calcAnimHeight() {
    if (isExpanding) {
      animHeight = clampDouble(
        videoHeight * animationController.value,
        kToolbarHeight,
        videoHeight,
      );
    } else if (isCollapsing) {
      animHeight = clampDouble(
        maxVideoHeight -
            (maxVideoHeight - minVideoHeight) * animationController.value,
        minVideoHeight,
        maxVideoHeight,
      );
    }
  }

  void animToTop() {
    scrollKey.currentState?.animToTop();
  }

  bool _needAnimOnDimensionChanged(bool isVertical) {
    if (isFullScreen) {
      if (PlatformUtils.isMobile) {
        plPlayerController.changeOrientation(isVertical: isVertical);
      }
      return false;
    }
    return true;
  }

  @pragma('vm:notify-debugger-on-exception')
  void _setVideoHeight() {
    try {
      var width = firstVideo.width;
      var height = firstVideo.height;
      if (width == null || height == null) {
        if (isUgc && !isFileSource) {
          final cid = this.cid.value;
          final part = ugcIntroCtr.videoDetail.value.pages?.firstWhereOrNull(
            (e) => e.cid == cid,
          );
          if (part != null) {
            final dimension = part.dimension!;
            width = dimension.width!;
            height = dimension.height!;
          } else {
            return;
          }
        } else {
          return;
        }
      }
      final isVertical = height > width;
      if (_scrollCtr?.hasClients != true) {
        videoHeight = isVertical ? maxVideoHeight : minVideoHeight;
        if (this.isVertical.value != isVertical) {
          this.isVertical.value = isVertical;
          _needAnimOnDimensionChanged(isVertical);
        }
        return;
      }
      if (this.isVertical.value != isVertical) {
        this.isVertical.value = isVertical;
        double videoHeight = isVertical ? maxVideoHeight : minVideoHeight;
        if (this.videoHeight != videoHeight) {
          if (videoHeight > this.videoHeight) {
            // current minVideoHeight
            if (_needAnimOnDimensionChanged(isVertical)) {
              isExpanding = true;
              animationController.forward(
                from: (minVideoHeight - scrollCtr.offset) / maxVideoHeight,
              );
            }
            this.videoHeight = maxVideoHeight;
          } else {
            // current maxVideoHeight
            final currentHeight = (maxVideoHeight - scrollCtr.offset)
                .toPrecision(2);
            double minVideoHeightPrecise = minVideoHeight.toPrecision(2);
            if (currentHeight == minVideoHeightPrecise) {
              this.videoHeight = minVideoHeight;
              if (_needAnimOnDimensionChanged(isVertical)) {
                isExpanding = true;
                animationController.forward(from: 1);
              }
            } else if (currentHeight < minVideoHeightPrecise) {
              // expand
              if (_needAnimOnDimensionChanged(isVertical)) {
                isExpanding = true;
                animationController.forward(
                  from: currentHeight / minVideoHeight,
                );
              }
              this.videoHeight = minVideoHeight;
            } else {
              // collapse
              if (_needAnimOnDimensionChanged(isVertical)) {
                isCollapsing = true;
                animationController.forward(
                  from: scrollCtr.offset / (maxVideoHeight - minVideoHeight),
                );
              }
              this.videoHeight = minVideoHeight;
            }
          }
        }
      } else {
        if (scrollCtr.offset != 0) {
          isExpanding = true;
          animationController.forward(from: 1 - scrollCtr.offset / videoHeight);
        }
      }
    } catch (_) {}
  }

  final isLoginVideo = Accounts.get(AccountType.video).isLogin;

  late final watchProgress = GStorage.watchProgress;
  void cacheLocalProgress() {
    if (plPlayerController.playerStatus.isCompleted) {
      watchProgress.put(cid.value.toString(), entry.totalTimeMilli);
    } else if (playedTime case final playedTime?) {
      watchProgress.put(cid.value.toString(), playedTime.inMilliseconds);
    }
  }

  void _initLocalSkipIfNeeded() {
    if (plPlayerController.enableBlock) {
      resetBlock();
      if (entry.segments case final list? when list.isNotEmpty) {
        handleSBData(list);
      }
    }
  }

  void initFileSource(BiliDownloadEntryInfo entry) {
    this.entry = entry;
    _initLocalSkipIfNeeded();
    firstVideo = VideoItem(
      id: entry.preferedVideoQuality,
      quality: VideoQuality.fromCode(entry.preferedVideoQuality),
      width: entry.ep?.width ?? entry.pageData?.width ?? 1,
      height: entry.ep?.height ?? entry.pageData?.height ?? 1,
    );
    if (watchProgress.get(cid.value.toString()) case final int progress?) {
      if (progress >= entry.totalTimeMilli - 400) {
        defaultST = Duration.zero;
      } else {
        defaultST = Duration(milliseconds: progress);
      }
    } else {
      defaultST = Duration.zero;
    }
    data = PlayUrlModel(timeLength: entry.totalTimeMilli);
    _setVideoHeight();
  }

  late final String trackId;
  late final String fromSpmid;

  /// 開播計時（debug log 用）：從進入影片頁到第一個畫面。
  final Stopwatch _openWatch = Stopwatch()..start();
  final _timing = OpenTimingRecord();
  bool _timingDone = false;

  /// Route arguments for opening this page again at the video that plays
  /// now. [args] keep the values of the first video: switching to another
  /// part, episode or list item only changes the fields below.
  Map<String, dynamic> currentArgs({int? seasonId}) {
    final result = Map<String, dynamic>.from(args)
      ..['bvid'] = bvid
      ..['aid'] = aid
      ..['cid'] = cid.value
      ..['cover'] = cover.value
      ..['isVertical'] = isVertical.value
      ..remove('progress');
    if (epId != null) result['epId'] = epId;
    if ((seasonId ?? this.seasonId) case final id?) result['seasonId'] = id;
    if (isFileSource) result['entry'] = entry;
    // A continued play-all list loads around [oid]: keep the current video
    // in the first page of the list.
    if (result['isContinuePlaying'] == true) result['oid'] = aid;
    return result;
  }

  @override
  void onInit() {
    super.onInit();
    OpenTiming.mark('page onInit');
    args = Get.arguments;
    videoType = args['videoType'];
    if (videoType == VideoType.pgc) {
      if (!isLoginVideo) {
        _actualVideoType = VideoType.ugc;
      }
    }

    bvid = args['bvid'];
    aid = args['aid'];
    cid = RxInt(args['cid']);
    epId = args['epId'];
    seasonId = args['seasonId'];
    pgcType = args['pgcType'];
    heroTag = args['heroTag'];
    // 推薦卡片點擊歸因（非推薦入口為空字串）
    trackId = args['trackId'] as String? ?? '';
    fromSpmid = args['fromSpmid'] as String? ?? '';
    cover = RxString(args['cover'] ?? '');
    isVertical = RxBool(args['isVertical'] ?? false);

    sourceType = args['sourceType'] ?? SourceType.normal;
    isFileSource = sourceType == SourceType.file;
    isPlayAll = sourceType != SourceType.normal && !isFileSource;
    if (isFileSource) {
      initFileSource(args['entry']);
    } else if (isPlayAll) {
      watchLaterTitle = args['favTitle'];
      _mediaDesc = args['desc'];
      getMediaList();
    }

    tabCtr = TabController(
      length: 2,
      vsync: this,
      initialIndex: Pref.defaultShowComment || args.containsKey(rootRpIdKey)
          ? 1
          : 0,
    );
  }

  Future<void> getMediaList({
    bool isReverse = false,
    bool isLoadPrevious = false,
  }) async {
    final count = args['count'];
    if (!isReverse && count != null && mediaList.length >= count) {
      return;
    }
    final res = await UserHttp.getMediaList(
      type: args['mediaType'] ?? sourceType.mediaType,
      bizId: args['mediaId'] ?? -1,
      ps: 20,
      direction: isLoadPrevious ? true : false,
      oid: isReverse
          ? null
          : mediaList.isEmpty
          ? args['isContinuePlaying'] == true
                ? args['oid']
                : null
          : isLoadPrevious
          ? mediaList.first.aid
          : mediaList.last.aid,
      otype: isReverse
          ? null
          : mediaList.isEmpty
          ? null
          : isLoadPrevious
          ? mediaList.first.type
          : mediaList.last.type,
      desc: _mediaDesc,
      sortField: args['sortField'] ?? 1,
      withCurrent: mediaList.isEmpty && args['isContinuePlaying'] == true
          ? true
          : false,
    );
    if (res case Success(:final response)) {
      if (response.mediaList.isNotEmpty) {
        if (isReverse) {
          mediaList.value = response.mediaList;
          for (final item in mediaList) {
            if (item.cid != null) {
              try {
                ugcIntroCtr.onChangeEpisode(item);
              } catch (_) {}
              break;
            }
          }
        } else if (isLoadPrevious) {
          mediaList.insertAll(0, response.mediaList);
        } else {
          mediaList.addAll(response.mediaList);
        }
      }
    } else {
      res.toast();
    }
  }

  void showMediaListPanel(BuildContext context) {
    if (mediaList.isNotEmpty) {
      Widget panel() => MediaListPanel(
        mediaList: mediaList,
        onChangeEpisode: (episode) {
          try {
            ugcIntroCtr.onChangeEpisode(episode);
          } catch (_) {}
        },
        panelTitle: watchLaterTitle,
        bvid: bvid,
        count: args['count'],
        loadMoreMedia: getMediaList,
        desc: _mediaDesc,
        onReverse: () {
          _mediaDesc = !_mediaDesc;
          getMediaList(isReverse: true);
        },
        loadPrevious: args['isContinuePlaying'] == true
            ? () => getMediaList(isLoadPrevious: true)
            : null,
        onDelete:
            sourceType == SourceType.watchLater ||
                (sourceType == SourceType.fav && args['isOwner'] == true)
            ? (item, index) async {
                if (sourceType == SourceType.watchLater) {
                  final res = await UserHttp.toViewDel(aids: item.aid!);
                  if (res.isSuccess) {
                    mediaList.removeAt(index);
                  }
                } else {
                  final res = await FavHttp.favVideo(
                    resources: '${item.aid}:${item.type}',
                    delIds: '${args['mediaId']}',
                  );
                  if (res.isSuccess) {
                    mediaList.removeAt(index);
                    SmartDialog.showToast('取消收藏');
                  } else {
                    res.toast();
                  }
                }
              }
            : null,
      );
      if (plPlayerController.isFullScreen.value || showVideoSheet) {
        PageUtils.showVideoBottomSheet(
          context,
          child: plPlayerController.darkVideoPage
              ? Theme(data: ThemeUtils.darkTheme, child: panel())
              : panel(),
        );
      } else {
        childKey.currentState?.showBottomSheet(
          constraints: const BoxConstraints(),
          (context) => panel(),
        );
      }
    } else {
      getMediaList();
    }
  }

  bool isPortrait = true;

  /// Landscape layout of this page (video and intro side by side). On
  /// Android phones it shows after the user leaves fullscreen in landscape.
  bool get horizontalScreen => plPlayerController.horizontalScreen;

  bool get showVideoSheet =>
      (!horizontalScreen && !isPortrait) || plPlayerController.isDesktopPip;

  @override
  late final RxString videoLabel = ''.obs;
  @override
  int? get timeLength => data.timeLength;
  @override
  BlockConfigMixin get blockConfig => plPlayerController;
  @override
  Player? get player => plPlayerController.videoPlayerController;
  @override
  bool get isFullScreen => plPlayerController.isFullScreen.value;
  @override
  bool get autoPlay => _autoPlay.value;
  set autoPlay(bool value) => _autoPlay.value = value;
  @override
  bool get preInitPlayer => plPlayerController.preInitPlayer;
  @override
  int get currPosInMilliseconds =>
      defaultST?.inMilliseconds ?? plPlayerController.positionInMilliseconds;
  @override
  Future<void> seekTo(Duration duration, {required bool isSeek}) =>
      plPlayerController.seekTo(duration, isSeek: isSeek);

  @override
  Widget buildItem(Object item, Animation<double> animation) {
    final theme = ThemeUtils.theme;
    return Align(
      alignment: Alignment.centerLeft,
      child: SlideTransition(
        position: animation.drive(
          Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: GestureDetector(
            onHorizontalDragUpdate: (DragUpdateDetails details) {
              if (details.delta.dx < 0) {
                onRemoveItem(listData.indexOf(item), item);
              }
            },
            child: SearchText(
              bgColor: theme.colorScheme.secondaryContainer.withValues(
                alpha: 0.8,
              ),
              textColor: theme.colorScheme.onSecondaryContainer,
              padding: const .symmetric(horizontal: 8, vertical: 4),
              fontSize: 14,
              text: item is SegmentModel
                  ? '跳過: ${item.segmentType.shortTitle}'
                  : '上次看到第${(item as int) + 1}P，點選跳轉',
              onTap: (_) {
                if (item is int) {
                  try {
                    final part = ugcIntroCtr.videoDetail.value.pages![item];
                    ugcIntroCtr.onChangeEpisode(part);
                    SmartDialog.showToast('已跳至第${item + 1}P');
                  } catch (e) {
                    if (kDebugMode) debugPrint('$e');
                    SmartDialog.showToast('跳轉失敗');
                  }
                  onRemoveItem(listData.indexOf(item), item);
                } else if (item is SegmentModel) {
                  onSkip(item, isSeek: false);
                  onRemoveItem(listData.indexOf(item), item);
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  ({int mode, int fontSize, Color color})? dmConfig;
  String? savedDanmaku;

  /// 发送弹幕
  Future<void> showShootDanmakuSheet() async {
    if (plPlayerController.dmState.contains(cid.value)) {
      SmartDialog.showToast('UP主已關閉彈幕');
      return;
    }
    final isPlaying =
        _autoPlay.value && plPlayerController.playerStatus.isPlaying;
    if (isPlaying) {
      await plPlayerController.pause();
    }
    await Get.key.currentState!.push(
      PublishRoute(
        pageBuilder: (buildContext, animation, secondaryAnimation) {
          final child = SendDanmakuPanel(
            cid: cid.value,
            bvid: bvid,
            progress: plPlayerController.positionInMilliseconds,
            initialValue: savedDanmaku,
            onSave: (danmaku) => savedDanmaku = danmaku,
            onSuccess: (danmakuModel) {
              savedDanmaku = null;
              plPlayerController.danmakuController?.addDanmaku(danmakuModel);
            },
            dmConfig: dmConfig,
            onSaveDmConfig: (dmConfig) => this.dmConfig = dmConfig,
          );
          if (plPlayerController.darkVideoPage) {
            return Theme(data: ThemeUtils.darkTheme, child: child);
          }
          return child;
        },
      ),
    );
    if (isPlaying) {
      plPlayerController.play();
    }
  }

  VideoItem findVideoByQa(int qa, {bool setCodecs = false}) {
    /// 根据currentVideoQa和currentDecodeFormats 重新设置videoUrl
    final videoList = data.dash!.video!.where((i) => i.id == qa).toList();

    final currentCodes = currentDecodeFormats.codes;
    VideoItem? bestVideo;
    int bestIndex = preferCodecs.length;
    for (final video in videoList) {
      final codecs = video.codecs!;
      if (currentCodes.any(codecs.startsWith)) {
        return video;
      }
      for (int i = 0; i < bestIndex; i++) {
        if (preferCodecs[i].codes.any(codecs.startsWith)) {
          bestIndex = i;
          bestVideo = video;
          break;
        }
      }
    }

    if (setCodecs) {
      if (bestIndex < preferCodecs.length) {
        currentDecodeFormats = preferCodecs[bestIndex];
      } else {
        currentDecodeFormats = VideoDecodeFormatType.fromString(
          videoList.first.codecs!,
        );
      }
    }

    return bestVideo ?? videoList.first;
  }

  /// 更新画质、音质
  void updatePlayer() {
    final currentVideoQa = this.currentVideoQa.value;
    if (currentVideoQa == null) return;
    _autoPlay.value = true;
    playedTime = plPlayerController.videoPlayerController?.state.position;
    plPlayerController
      ..isBuffering.value = false
      ..buffered.value = 0;

    firstVideo = findVideoByQa(currentVideoQa.code, setCodecs: true);
    videoUrl = VideoUtils.getCdnUrl(firstVideo.playUrls);

    /// 根据currentAudioQa 重新设置audioUrl
    if (currentAudioQa != null) {
      final firstAudio = data.dash!.audio!.firstWhere(
        (i) => i.id == currentAudioQa!.code,
        orElse: () => data.dash!.audio!.first,
      );
      audioUrl = VideoUtils.getCdnUrl(firstAudio.playUrls, isAudio: true);
    }

    playerInit();
  }

  Future<void>? initPlayerIfNeeded(bool autoFullScreenFlag) {
    if (_autoPlay.value ||
        (plPlayerController.preInitPlayer && !plPlayerController.processing) &&
            (isFileSource
                ? true
                : videoPlayerKey.currentState?.mounted == true)) {
      return playerInit(
        autoFullScreenFlag: autoFullScreenFlag && _autoPlay.value,
      );
    }
    return null;
  }

  /// The cover shows over the player until the first video frame, so the
  /// page does not show a black screen while the video loads.
  late final showCoverUntilFrame = true.obs;

  void _clearPendingTiming() {
    if (identical(OpenTiming.pending, _timing)) {
      OpenTiming.pending = null;
      OpenTiming.pendingUrls = {};
    }
  }

  void _watchFirstFrame() {
    final videoController = plPlayerController.videoController;
    if (videoController == null) {
      _clearPendingTiming();
      showCoverUntilFrame.value = false;
      return;
    }
    videoController.waitUntilFirstFrameRendered
        .timeout(const Duration(seconds: 8))
        .then(
          (_) {
            if (!_timingDone) {
              _timingDone = true;
              _timing.firstFrameMs = _openWatch.elapsedMilliseconds;
              OpenTiming.finish(_timing);
              OpenTiming.mark('FIRST FRAME ${_timing.summary()}');
            }
            if (kDebugMode) {
              debugPrint(
                'OPEN-TIME first frame ${_openWatch.elapsedMilliseconds} ms',
              );
            }
          },
          onError: (_) {
            _timingDone = true;
            if (kDebugMode) debugPrint('OPEN-TIME first frame timeout 8 s');
          },
        )
        .whenComplete(() {
          _clearPendingTiming();
          if (!isClosed) showCoverUntilFrame.value = false;
        });
  }

  Future<void> playerInit({
    bool? autoplay,
    bool autoFullScreenFlag = false,
  }) async {
    Duration? seek = defaultST ?? playedTime;
    if (seek == .zero) seek = null;
    seek ??= getFirstSegment();
    plPlayerController.hbQuality = currentVideoQa.value?.code ?? 0;
    final timingOpen = !_timingDone && !isFileSource;
    final openStart = _openWatch.elapsedMilliseconds;
    if (timingOpen) {
      OpenTiming.mark('setDataSource');
      OpenTiming.pending = _timing;
      OpenTiming.pendingUrls = {?videoUrl, ?audioUrl};
    }
    await plPlayerController.setDataSource(
      isFileSource
          ? FileSource(
              dir: args['dirPath'],
              typeTag: entry.typeTag!,
              isMp4: entry.mediaType == 1,
              hasDashAudio: entry.hasDashAudio,
            )
          : NetworkSource(
              videoSource: videoUrl!,
              audioSource: audioUrl,
            ),
      seekTo: seek,
      duration: data.timeLength == null
          ? null
          : Duration(milliseconds: data.timeLength!),
      isVertical: isVertical.value,
      aid: aid,
      bvid: bvid,
      cid: cid.value,
      autoplay: autoplay ?? _autoPlay.value,
      epid: isUgc ? null : epId,
      seasonId: isUgc ? null : seasonId,
      pgcType: isUgc ? null : pgcType,
      videoType: videoType,
      trackId: trackId,
      fromSpmid: fromSpmid,
      onInit: () {
        videoState.value = true;
        setSubtitle(vttSubtitlesIndex.value);
      },
      width: firstVideo.width,
      height: firstVideo.height,
      volume: volume,
      autoFullScreenFlag: autoFullScreenFlag,
      rotate: _rotate,
    );

    // pending 留到首幀（或逾時）才清：player.open 送出後才開始下載，
    // BTR 的首 byte 通常在 open 完成之後。
    if (timingOpen) {
      _timing.openMs = _openWatch.elapsedMilliseconds - openStart;
      OpenTiming.mark('setDataSource done');
    }
    if (isClosed) return;
    _watchFirstFrame();
    if (OpenTiming.log && timingOpen) {
      final p = plPlayerController.videoPlayerController;
      if (p != null) {
        final start = p.state.position;
        p.stream.position
            .firstWhere((d) => d > start)
            .timeout(const Duration(seconds: 10))
            .then(
              (_) => OpenTiming.mark('POSITION MOVED (real start)'),
              onError: (_) => OpenTiming.mark('position timeout'),
            );
      }
    }

    if (plPlayerController.enableBlock) {
      initSkip();
    }

    if (!isFileSource) {
      if (vttSubtitlesIndex.value == -1) {
        _queryPlayInfo();
      }

      if (plPlayerController.showDmChart && dmTrend.value == null) {
        _getDmTrend();
      }
    }

    defaultST = null;
  }

  bool isQuerying = false;

  final languages = Rxn<List<LanguageItem>>();
  final currLang = Rxn<String>();
  void setLanguage(String language) {
    if (currLang.value == language) return;
    if (!isLoginVideo) {
      SmartDialog.showToast('帳號未登入');
      return;
    }
    currLang.value = language;
    queryVideoUrl(fromReset: true);
  }

  Future<LoadingState<PlayUrlModel>> _getVideoUrl(int quality) {
    return VideoHttp.videoUrl(
      cid: cid.value,
      bvid: bvid,
      qn: quality,
      epid: epId,
      seasonId: seasonId,
      tryLook: plPlayerController.tryLook,
      videoType: _actualVideoType ?? videoType,
      language: currLang.value,
      voiceBalance: plPlayerController.enableAudioNormalization,
    );
  }

  /// 背景補齊「低於最高」缺少的畫質清單：只在目標畫質高於 1080P 時才執行
  /// （一般情況首播回應已含目標畫質，不再多打一次 playurl）。
  /// 不阻擋開播，只更新畫質清單，不重開播放器、不改目前畫質。
  Future<void> _supplementVideoQualities(PlayUrlModel model) async {
    try {
      final missing = model.missingVideoQualityBelowHighest;
      if (missing == -1) return;
      final result = await _getVideoUrl(missing);
      if (result case Success(:final response)) {
        model.dash?.video?.merge(response.dash?.video);
        // 期間若已換成新的回應（重新查詢），這份結果就不再使用。
        if (identical(model, data)) currentVideoQa.refresh();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('supplementVideoQualities: $e');
    }
  }

  /// 目前回應是否已有 [qa] 畫質的影片串流。
  bool hasVideoQuality(int qa) =>
      data.dash?.video?.any((i) => i.id == qa) ?? false;

  /// 畫質選單是否可選：回應已有，或帳號可用（accept_quality）但需要稍後再取。
  bool canSelectVideoQuality(int qa) =>
      hasVideoQuality(qa) || (data.acceptQuality?.contains(qa) ?? false);

  /// 使用者選了回應中沒有的畫質時才請求（延遲取得），合併進頁面自己的清單。
  /// 回傳 [qa] 是否已可用；失敗時由呼叫端提示並維持目前畫質。
  Future<bool> ensureVideoQuality(int qa) async {
    if (hasVideoQuality(qa)) return true;
    final model = data;
    final result = await _getVideoUrl(qa);
    if (!identical(model, data)) return false;
    if (result case Success(:final response)) {
      model.dash?.video?.merge(response.dash?.video);
      return hasVideoQuality(qa);
    }
    return false;
  }

  Volume? volume;

  // 视频链接
  /// TODO: merge [DownloadHttp.getVideoUrl].
  Future<void> queryVideoUrl({
    bool fromReset = false,
    bool autoFullScreenFlag = false,
  }) async {
    if (isFileSource) {
      return initPlayerIfNeeded(autoFullScreenFlag);
    }
    if (isQuerying) {
      return;
    }
    isQuerying = true;
    try {
      await _queryVideoUrl(fromReset, autoFullScreenFlag);
    } finally {
      isQuerying = false;
    }
  }

  @pragma('vm:prefer-inline')
  Future<void> _queryVideoUrl(bool fromReset, bool autoFullScreenFlag) async {
    OpenTiming.mark('query start');
    if (plPlayerController.enableSponsorBlock && isBlock && !fromReset) {
      querySponsorBlock(bvid: bvid, cid: cid.value);
    }
    if (PlatformUtils.isMobile || Platform.isLinux) {
      final isWiFi = await ConnectivityUtils.isWiFi;
      if (plPlayerController.cacheVideoQa == null) {
        plPlayerController
          ..cacheVideoQa = isWiFi
              ? Pref.defaultVideoQa
              : Pref.defaultVideoQaCellular
          ..cacheAudioQa = isWiFi
              ? Pref.defaultAudioQa
              : Pref.defaultAudioQaCellular;
      }
      preferCodecs = isWiFi ? Pref.preferCodecs : Pref.preferCodecsCellular;
    }
    OpenTiming.mark('wifi checked');

    // 首播用目標畫質請求（不再固定 qn=129）；更高畫質與缺少的畫質在背景補齊。
    final firstQn = plPlayerController.cacheVideoQa!;
    // 只有 UGC 的首次查詢（非重新查詢、未切換語言）才使用共用快取，
    // 且參數（qn、tryLook、voiceBalance）必須與預取時相同。
    final useCache =
        !fromReset &&
        currLang.value == null &&
        epId == null &&
        (_actualVideoType ?? videoType) == VideoType.ugc;
    final timePlayUrl = !fromReset && _timing.playUrlMs == null;
    if (useCache && timePlayUrl) {
      if (OpenTiming.log) {
        final done = PlayUrlCache.completedOf(
              bvid: bvid,
              cid: cid.value,
              params: (
                qn: firstQn,
                tryLook: plPlayerController.tryLook,
                voiceBalance: plPlayerController.enableAudioNormalization,
              ),
            ) !=
            null;
        OpenTiming.mark('cache completed=$done');
      }
      _timing.playUrlCacheHit = PlayUrlCache.has(
        bvid: bvid,
        cid: cid.value,
        params: (
          qn: firstQn,
          tryLook: plPlayerController.tryLook,
          voiceBalance: plPlayerController.enableAudioNormalization,
        ),
      );
    }
    final result = useCache
        ? await PlayUrlCache.get(
            bvid: bvid,
            cid: cid.value,
            params: (
              qn: firstQn,
              tryLook: plPlayerController.tryLook,
              voiceBalance: plPlayerController.enableAudioNormalization,
            ),
            fromDetail: true,
          )
        : await _getVideoUrl(firstQn);

    if (result case Success(:final response)) {
      if (timePlayUrl) {
        _timing.playUrlMs = _openWatch.elapsedMilliseconds;
        OpenTiming.mark('playurl ok hit=${_timing.playUrlCacheHit}');
      }
      // 用頁面自己的副本：之後合併畫質不會改到共用快取的物件。
      data = response.copyForPage();
      if (data.dash != null && firstQn > VideoQuality.high1080.code) {
        _supplementVideoQualities(data).ignore();
      }

      languages.value = data.language?.items;
      currLang.value = data.curLanguage;

      volume = data.volume;

      if (!fromReset) {
        final progress = args.remove('progress');
        if (progress != null) {
          defaultST = Duration(milliseconds: progress);
        } else {
          defaultST = Duration(milliseconds: data.lastPlayTime);
        }
      }

      if (!isUgc && !fromReset && plPlayerController.enablePgcSkip) {
        if (data.clipInfoList case final clipInfoList?) {
          resetBlock();
          handleSBData(clipInfoList);
        }
      }

      if (data.acceptDesc?.contains('试看') == true) {
        SmartDialog.showToast(
          '該影片為專屬影片，僅提供試看',
          displayTime: const Duration(seconds: 3),
        );
      }
      final dash = data.dash;
      if (dash == null) {
        if (data.durl case final durl?) {
          // it will cause all files to be opened simultaneously
          if (durl.length > 1) {
            // TODO: refa
            final sb = StringBuffer('edl://!no_chapters;');
            for (var i in durl) {
              final video = VideoUtils.getCdnUrl(i.playUrls);
              sb.write('%${video.length}%$video,length=${i.length! / 1000};');
            }
            videoUrl = sb.toString();
          } else {
            videoUrl = VideoUtils.getCdnUrl(durl.single.playUrls);
          }

          audioUrl = '';

          // 实际为FLV/MP4格式，但已被淘汰，这里仅做兜底处理
          final videoQuality = VideoQuality.fromFormat(
            data.quality!,
            data.supportFormats,
          );
          firstVideo = VideoItem(
            id: data.quality!,
            baseUrl: videoUrl,
            codecs: 'avc1',
            quality: videoQuality,
          );
          _setVideoHeight();
          currentDecodeFormats = VideoDecodeFormatType.AVC;
          currentVideoQa.value = videoQuality;
          await initPlayerIfNeeded(autoFullScreenFlag);
          return;
        } else {
          SmartDialog.showToast('影片資源不存在');
          _autoPlay.value = false;
          videoState.value = false;
          if (plPlayerController.isFullScreen.value) {
            plPlayerController.triggerFullScreen(status: false);
          }
          return;
        }
      }

      // 選串流邏輯與 tap-down 預熱共用（lib/utils/play_url_select.dart）。
      final selected = selectStreams(
        response,
        qn: plPlayerController.cacheVideoQa!,
        audioQa: plPlayerController.cacheAudioQa,
        preferCodecs: preferCodecs,
      )!;
      firstVideo = selected.video;
      currentDecodeFormats = selected.targetDecode;
      currentVideoQa.value = VideoQuality.fromCode(selected.targetQuality);
      _setVideoHeight();
      videoUrl = selected.videoUrl;

      if (selected.audio case final firstAudio?) {
        audioUrl = selected.audioUrl;
        currentAudioQa = AudioQuality.fromCode(firstAudio.id);
      } else {
        audioUrl = '';
      }
      await initPlayerIfNeeded(autoFullScreenFlag);
    } else {
      _autoPlay.value = false;
      videoState.value = false;
      if (plPlayerController.isFullScreen.value) {
        plPlayerController.triggerFullScreen(status: false);
      }
      result.toast();
    }
  }

  late final List<PostSegmentModel> postList = <PostSegmentModel>[];
  void onBlock(BuildContext context) {
    if (postList.isEmpty) {
      postList.add(
        PostSegmentModel(
          segment: Pair(
            first: 0,
            second: plPlayerController.positionInMilliseconds / 1000,
          ),
          category: SegmentType.sponsor,
          actionType: ActionType.skip,
        ),
      );
    }
    if (plPlayerController.isFullScreen.value || showVideoSheet) {
      final child = PostPanel(
        enableSlide: false,
        videoDetailController: this,
        plPlayerController: plPlayerController,
      );
      PageUtils.showVideoBottomSheet(
        context,
        child: plPlayerController.darkVideoPage
            ? Theme(data: ThemeUtils.darkTheme, child: child)
            : child,
      );
    } else {
      childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => PostPanel(
          videoDetailController: this,
          plPlayerController: plPlayerController,
        ),
      );
    }
  }

  RxList<Subtitle> subtitles = RxList<Subtitle>();
  final Map<int, ({bool isData, String id})> vttSubtitles = {};
  late final vttSubtitlesIndex = (-1).obs;
  late final showVP = true.obs;
  late final viewPointList = <ViewPointSegment>[].obs;

  // 设定字幕轨道
  /// Bumped on every [setSubtitle] call; guards async translation results.
  int _subtitleToken = 0;

  /// Translated VTT in memory, keyed by cid + lan.
  final Map<String, String> _translatedVtt = {};

  /// Translated subtitle bodies, keyed by cid + lan (used for copying).
  final Map<String, List> _translatedBodies = {};

  /// Raw subtitle bodies, keyed by cid + lan (needed to translate).
  final Map<String, List> _subtitleBodies = {};

  /// In-flight translation requests, keyed by cid + lan.
  final Map<String, Future<List<String>>> _translating = {};

  String _subtitleKey(Subtitle sub) => '${cid.value}|${sub.lan}';

  bool _canTranslate(Subtitle sub) =>
      Translator.isEnglishMode &&
      sub.isChinese &&
      !sub.isEnglish &&
      sub.subtitleUrl != null &&
      sub.subtitleUrl!.isNotEmpty;

  /// Menu label of a track, with " (Translated)" when its translation is
  /// ready.
  String subtitleLabel(int i) {
    final sub = subtitles[i];
    final label = sub.lanDoc ?? sub.lan;
    return _translatedVtt.containsKey(_subtitleKey(sub))
        ? '$label (Translated)'
        : label;
  }

  Future<void> setSubtitle(int index) async {
    final token = ++_subtitleToken;
    if (index <= 0) {
      await plPlayerController.videoPlayerController?.setSubtitleTrack(.no());
      vttSubtitlesIndex.value = index;
      return;
    }

    final sub = subtitles[index - 1];
    final subCid = cid.value;
    final key = _subtitleKey(sub);

    Future<void> setSub(({bool isData, String id}) subtitle) async {
      String subUri = subtitle.id;
      if (subtitle.isData) {
        subUri = 'memory://$subUri';
      }
      await plPlayerController.videoPlayerController?.setSubtitleTrack(
        SubtitleTrack(subUri, sub.lanDoc, sub.lan, uri: true),
      );
      vttSubtitlesIndex.value = index;
    }

    final canTranslate = _canTranslate(sub);
    final translatedVtt = canTranslate ? _translatedVtt[key] : null;
    if (translatedVtt != null) {
      await setSub((isData: true, id: translatedVtt));
      return;
    }

    var subtitle = vttSubtitles[index - 1];
    if (subtitle == null) {
      final List? body;
      try {
        body = await VideoHttp.getSubtitleBody(sub.subtitleUrl!);
      } catch (_) {
        return;
      }
      if (isClosed || body == null) return;
      final result = await compute<List, String>(SubtitleUtils.json2Vtt, body);
      if (isClosed) return;
      subtitle = (isData: true, id: result);
      vttSubtitles[index - 1] = subtitle;
      _subtitleBodies[key] = body;
      // A newer setSubtitle call owns the player now.
      if (token != _subtitleToken) return;
    }
    await setSub(subtitle);

    if (canTranslate && !isClosed && token == _subtitleToken) {
      // Original is shown first; the translation replaces it when ready.
      _translateSubtitle(sub, key, subCid, index, token);
    }
  }

  /// Copy all subtitle tracks of the current video to the clipboard.
  Future<void> copySubtitles(SubtitleCopyFormat format) async {
    final subs = subtitles.toList();
    final keys = [for (final sub in subs) _subtitleKey(sub)];
    final total = subs.length;
    if (total == 0) return;
    final labels = [for (var i = 0; i < total; i++) subtitleLabel(i)];
    SmartDialog.showToast('複製中…');

    Future<List?> load(int i) async {
      final key = keys[i];
      if (_translatedVtt.containsKey(key)) {
        final translated = _translatedBodies[key];
        if (translated != null) return translated;
      }
      final cached = _subtitleBodies[key];
      if (cached != null) return cached;
      final url = subs[i].subtitleUrl;
      if (url == null || url.isEmpty) return null;
      try {
        final body = await VideoHttp.getSubtitleBody(url);
        if (body != null) _subtitleBodies[key] = body;
        return body;
      } catch (_) {
        return null;
      }
    }

    final bodies = await Future.wait([for (var i = 0; i < total; i++) load(i)]);
    if (isClosed) return;

    final sections = <String>[];
    for (var i = 0; i < total; i++) {
      final body = bodies[i];
      if (body == null || body.isEmpty) continue;
      sections.add(
        '【${labels[i]}】\n${SubtitleUtils.convert(body, format)}',
      );
    }
    if (sections.isEmpty) {
      SmartDialog.showToast('複製字幕失敗');
      return;
    }
    await Utils.copyText(sections.join('\n\n'), needToast: false);
    if (isClosed) return;
    final failed = total - sections.length;
    SmartDialog.showToast(
      '已複製 ${sections.length} 條字幕${failed > 0 ? '，$failed 條下載失敗' : ''}',
    );
  }

  Future<void> _translateSubtitle(
    Subtitle sub,
    String key,
    int subCid,
    int index,
    int token,
  ) async {
    try {
      var body = _subtitleBodies[key];
      if (body == null) {
        body = await VideoHttp.getSubtitleBody(sub.subtitleUrl!);
        if (body == null) return;
        _subtitleBodies[key] = body;
      }
      final originals = [
        for (final item in body) (item['content'] as String).trim(),
      ];
      // Reuse a request already in flight for this cid + lan.
      final translated = await (_translating[key] ??= Translator.translateBatch(
        originals,
        online: Translator.onlineConfigured,
      ).whenComplete(() => _translating.remove(key)));
      // Nothing was translated (all failed): keep the original.
      var changed = false;
      for (var i = 0; i < originals.length; i++) {
        if (translated[i] != originals[i]) {
          changed = true;
          break;
        }
      }
      if (!changed || isClosed) return;
      final newBody = [
        for (var i = 0; i < body.length; i++)
          {...body[i] as Map, 'content': translated[i]},
      ];
      final vtt = await compute<List, String>(SubtitleUtils.json2Vtt, newBody);
      if (isClosed) return;
      _translatedVtt['$subCid|${sub.lan}'] = vtt;
      _translatedBodies['$subCid|${sub.lan}'] = newBody;
      // Replace only if nothing changed meanwhile: same cid, same track,
      // latest request.
      if (token != _subtitleToken ||
          cid.value != subCid ||
          vttSubtitlesIndex.value != index ||
          subtitles.length < index ||
          !identical(subtitles[index - 1], sub)) {
        return;
      }
      await plPlayerController.videoPlayerController?.setSubtitleTrack(
        SubtitleTrack('memory://$vtt', sub.lanDoc, sub.lan, uri: true),
      );
    } catch (e, s) {
      if (kDebugMode) debugPrint('translate subtitle: $e $s');
    }
  }

  // interactive video
  int? graphVersion;
  EdgeInfoData? steinEdgeInfo;
  late final RxBool showSteinEdgeInfo = false.obs;

  Future<void> getSteinEdgeInfo([int? edgeId]) async {
    steinEdgeInfo = null;
    try {
      final res = await Request().get(
        '/x/stein/edgeinfo_v2',
        queryParameters: {
          'bvid': bvid,
          'graph_version': graphVersion,
          'edge_id': ?edgeId,
        },
      );
      if (res.data['code'] == 0) {
        steinEdgeInfo = EdgeInfoData.fromJson(res.data['data']);
      } else {
        if (kDebugMode) {
          debugPrint('getSteinEdgeInfo error: ${res.data['message']}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('getSteinEdgeInfo: $e');
    }
  }

  late bool continuePlayingPart = Pref.continuePlayingPart;

  Future<void> _queryPlayInfo() async {
    vttSubtitles.clear();
    vttSubtitlesIndex.value = 0;
    if (plPlayerController.showViewPoints) {
      viewPointList.clear();
    }
    final res = await VideoHttp.playInfo(
      bvid: bvid,
      cid: cid.value,
      seasonId: seasonId,
      epId: epId,
    );
    if (res case Success(:final response)) {
      // interactive video
      if (isUgc && graphVersion == null) {
        try {
          if (ugcIntroCtr.videoDetail.value.rights?.isSteinGate == 1) {
            graphVersion = response.interaction?.graphVersion;
            getSteinEdgeInfo();
          }
        } catch (e) {
          if (kDebugMode) debugPrint('handle stein: $e');
        }
      }

      if (isUgc && continuePlayingPart) {
        continuePlayingPart = false;
        final lastCid = response.lastPlayCid;
        if (lastCid != null && lastCid != 0 && lastCid != cid.value) {
          try {
            final pages = ugcIntroCtr.videoDetail.value.pages;
            if (pages != null && pages.length > 1) {
              final index = pages.indexWhere((item) => item.cid == lastCid);
              if (index != -1) {
                onAddItem(index);
              }
            }
          } catch (_) {}
        }
      }

      if (plPlayerController.showViewPoints &&
          response.viewPoints?.firstOrNull?.type == 2) {
        try {
          viewPointList.value = response.viewPoints!.map((item) {
            final end = (item.to! / (data.timeLength! / 1000)).clamp(0.0, 1.0);
            return ViewPointSegment(
              end: end,
              title: item.content,
              url: item.imgUrl,
              from: item.from,
              to: item.to,
            );
          }).toList();
        } catch (_) {}
      }

      if (response.subtitle?.subtitles case final sub? when (sub.isNotEmpty)) {
        _setSubtitle(sub);
      } else if (!Accounts.main.isLogin) {
        final res = await DmGrpc.dmView(aid, cid.value);
        if (res case Success(:final response)) {
          if (response.hasSubtitle() &&
              response.subtitle.subtitles.isNotEmpty) {
            _setSubtitle(
              response.subtitle.subtitles
                  .map(
                    (i) => Subtitle(
                      lan: i.lan,
                      lanDoc: i.lanDoc,
                      subtitleUrl: i.subtitleUrl.replaceFirst(
                        RegExp('^https?:'),
                        '',
                      ),
                      isAi: i.type == .AI,
                    ),
                  )
                  .toList()
                ..sort(),
            );
          }
        } else {
          res.toast();
        }
      }
    }
  }

  Future<void> _setSubtitle(List<Subtitle> sub) async {
    subtitles.value = sub;
    final idx = switch (Pref.subtitlePreferenceV2) {
      .off => 0,
      .on => 1,
      .withoutAi => sub.first.lan.startsWith('ai') ? 0 : 1,
      .auto =>
        !sub.first.lan.startsWith('ai') ||
                (PlatformUtils.isMobile &&
                    (await FlutterVolumeController.getVolume() ?? 0.0) <= 0.0)
            ? 1
            : 0,
    };
    await setSubtitle(idx);
  }

  void updateMediaListHistory(int aid) {
    if (args['sortField'] != null) {
      VideoHttp.medialistHistory(
        desc: _mediaDesc ? 1 : 0,
        oid: aid,
        upperMid: args['mediaId'],
      );
    }
  }

  void makeHeartBeat() {
    if (plPlayerController.enableHeart &&
        !plPlayerController.playerStatus.isCompleted &&
        playedTime != null) {
      try {
        plPlayerController.makeHeartBeat(
          data.timeLength != null
              ? (data.timeLength! - playedTime!.inMilliseconds).abs() <= 1000
                    ? -1
                    : playedTime!.inSeconds
              : playedTime!.inSeconds,
          type: HeartBeatType.completed,
          isManual: true,
          aid: aid,
          bvid: bvid,
          cid: cid.value,
          epid: isUgc ? null : epId,
          seasonId: isUgc ? null : seasonId,
          pgcType: isUgc ? null : pgcType,
          videoType: videoType,
        );
      } catch (_) {}
    }
  }

  /// 結束 App 心跳 session（頁面 dispose、切換分 P／選集時呼叫；
  /// 交給迷你播放器時不呼叫）
  void closeMobileHeartbeat() {
    try {
      plPlayerController.closeMobileHeartbeat();
    } catch (_) {}
  }

  @override
  void onClose() {
    _clearPendingTiming();
    cancelUpNext();
    cid.close();
    if (isFileSource) {
      cacheLocalProgress();
    }
    introScrollCtr?.dispose();
    introScrollCtr = null;
    tabCtr.dispose();
    _scrollCtr?.dispose();
    animController
      ?..removeListener(_animListener)
      ..dispose();
    subtitles.clear();
    vttSubtitles.clear();
    super.onClose();
  }

  void onReset({bool isStein = false}) {
    if (isFileSource) {
      cacheLocalProgress();
    }

    playedTime = null;
    defaultST = null;
    videoUrl = null;
    audioUrl = null;

    // danmaku
    savedDanmaku = null;

    // subtitle
    subtitles.clear();
    vttSubtitlesIndex.value = -1;
    vttSubtitles.clear();

    // sponsor block
    if (blockConfig.enableBlock) {
      resetBlock();
    }

    if (!isFileSource) {
      // language
      languages.value = null;
      currLang.value = null;

      // dm trend
      if (plPlayerController.showDmChart) {
        dmTrend.value = null;
      }

      // view point
      if (plPlayerController.showViewPoints) {
        viewPointList.clear();
      }

      // interactive video
      if (!isStein) {
        graphVersion = null;
      }
      steinEdgeInfo = null;
      showSteinEdgeInfo.value = false;
    }
  }

  late final Rx<LoadingState<List<double>>?> dmTrend =
      Rx<LoadingState<List<double>>?>(null);
  late final RxBool showDmTrendChart = true.obs;

  Future<void> _getDmTrend() async {
    dmTrend.value = LoadingState<List<double>>.loading();
    try {
      final res = await Request().get(
        'https://bvc.bilivideo.com/pbp/data',
        queryParameters: {
          'aid': aid,
          'bvid': bvid,
          'cid': cid.value,
          'r': 'loader',
        },
        options: Options(
          headers: {
            'user-agent': BrowserUa.pc,
            'origin': 'https://www.bilibili.com',
            'referer': 'https://www.bilibili.com/video/$bvid',
          },
        ),
      );
      dynamic json;
      try {
        json = (res.data['modules'] as List).first['params']['data'];
      } catch (_) {
        json = res.data;
      }
      final data = PbpData.fromJson(json);
      final stepSec = data.stepSec ?? 0;
      if (stepSec != 0 && data.events?.eDefault?.isNotEmpty == true) {
        dmTrend.value = Success(data.events!.eDefault!);
        return;
      }
      dmTrend.value = const Error(null);
    } catch (e) {
      dmTrend.value = const Error(null);
      if (kDebugMode) debugPrint('_getDmTrend: $e');
    }
  }

  void showNoteList(BuildContext context) {
    String? title;
    try {
      title = ugcIntroCtr.videoDetail.value.title;
    } catch (_) {}
    if (plPlayerController.isFullScreen.value || showVideoSheet) {
      final child = NoteListPage(
        oid: aid,
        enableSlide: false,
        heroTag: heroTag,
        isStein: graphVersion != null,
        title: title,
      );
      PageUtils.showVideoBottomSheet(
        context,
        child: plPlayerController.darkVideoPage
            ? Theme(data: ThemeUtils.darkTheme, child: child)
            : child,
      );
    } else {
      childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => NoteListPage(
          oid: aid,
          heroTag: heroTag,
          isStein: graphVersion != null,
          title: title,
        ),
      );
    }
  }

  @pragma('vm:notify-debugger-on-exception')
  bool onSkipSegment() {
    try {
      if (plPlayerController.enableBlock) {
        if (listData.lastOrNull case final SegmentModel item) {
          onSkip(item, isSeek: false);
          onRemoveItem(listData.indexOf(item), item);
          return true;
        }
      }
    } catch (e, s) {
      Utils.reportError(e, s);
    }
    return false;
  }

  void toAudioPage() {
    int? id;
    int? extraId;
    PlaylistSource from = PlaylistSource.UP_ARCHIVE;
    if (isPlayAll) {
      id = args['mediaId'];
      extraId = sourceType.extraId;
      from = sourceType.playlistSource!;
    } else if (isUgc) {
      try {
        id = ugcIntroCtr.videoDetail.value.ugcSeason?.id;
        if (id != null) {
          extraId = 8;
          from = PlaylistSource.MEDIA_LIST;
        }
      } catch (_) {}
    }
    AudioPage.toAudioPage(
      itemType: 1,
      id: id,
      oid: aid,
      subId: [cid.value],
      from: from,
      heroTag: _autoPlay.value ? heroTag : null,
      start: playedTime,
      audioUrl: audioUrl,
      extraId: extraId,
    );
  }

  Future<void> onDownload(BuildContext context) async {
    VideoDetailData? videoDetail;
    List<ugc.BaseEpisodeItem>? episodes;
    PgcInfoModel? pgcItem;
    if (isUgc) {
      try {
        videoDetail = ugcIntroCtr.videoDetail.value;
        if (videoDetail.ugcSeason?.sections case final sections?) {
          episodes = <ugc.BaseEpisodeItem>[];
          for (final i in sections) {
            if (i.episodes case final e?) {
              episodes.addAll(e);
            }
          }
        } else {
          episodes = videoDetail.pages;
        }
      } catch (e, s) {
        if (kDebugMode) {
          debugPrint('download ugc: $e\n\n$s');
        }
      }
    } else {
      try {
        pgcItem = pgcIntroCtr.pgcItem;
        episodes = pgcItem.episodes;
      } catch (e, s) {
        if (kDebugMode) {
          debugPrint('download pgc: $e\n\n$s');
        }
      }
    }
    if (episodes != null && episodes.isNotEmpty) {
      final downloadService = Get.find<DownloadService>();
      await downloadService.waitForInitialization;
      if (!context.mounted) {
        return;
      }
      final Set<int> cidSet = downloadService.downloadList
          .followedBy(downloadService.waitDownloadQueue)
          .map((e) => e.cid)
          .toSet();
      final targetCid = isUgc ? ugcIntroCtr.seasonCid ?? cid.value : cid.value;
      final index = episodes.indexWhere((e) => e.cid == targetCid);

      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxWidth: min(640, context.mediaQueryShortestSide),
        ),
        builder: (context) {
          final maxChildSize =
              PlatformUtils.isMobile && !context.mediaQuerySize.isPortrait
              ? 1.0
              : 0.7;
          return DraggableScrollableSheet(
            snap: true,
            expand: false,
            minChildSize: 0,
            snapSizes: [maxChildSize],
            maxChildSize: maxChildSize,
            initialChildSize: maxChildSize,
            builder: (context, scrollController) => DownloadPanel(
              index: index,
              videoDetail: videoDetail,
              pgcItem: pgcItem,
              episodes: episodes!,
              scrollController: scrollController,
              videoDetailController: this,
              heroTag: heroTag,
              ugcIntroController: isUgc ? ugcIntroCtr : null,
              cidSet: cidSet,
            ),
          );
        },
      );
    }
  }

  void editPlayUrl() {
    String videoUrl = this.videoUrl ?? '';
    String audioUrl = this.audioUrl ?? '';
    Widget textField({
      required String label,
      required String initialValue,
      required ValueChanged<String> onChanged,
    }) => TextFormField(
      minLines: 1,
      maxLines: 3,
      onChanged: onChanged,
      initialValue: initialValue,
      decoration: InputDecoration(
        label: Text(label),
        border: const OutlineInputBorder(),
      ),
    );
    showDialog(
      context: Get.context!,
      builder: (context) => AlertDialog(
        constraints: Style.dialogFixedConstraints,
        title: const Text('播放地址'),
        content: Column(
          spacing: 20,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            textField(
              label: 'Video Url',
              initialValue: videoUrl,
              onChanged: (value) => videoUrl = value,
            ),
            textField(
              label: 'Audio Url',
              initialValue: audioUrl,
              onChanged: (value) => audioUrl = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              this.videoUrl = videoUrl;
              this.audioUrl = audioUrl;
              playerInit();
            },
            child: const Text('確定'),
          ),
        ],
      ),
    );
  }

  String? _currentTitle() {
    try {
      if (isUgc) {
        return Get.find<UgcIntroController>(
          tag: heroTag,
        ).videoDetail.value.title;
      } else {
        return Get.find<PgcIntroController>(
          tag: heroTag,
        ).videoDetail.value.title;
      }
    } catch (_) {
      return null;
    }
  }

  /// 投放：先選 PiliBTRTV 電視，也可改走 DLNA。
  /// [context] 要在 Navigator 之下（例如按鈕的 context）；`Get.context` 是
  /// Navigator 本身的 context，用它開 bottom sheet 會找不到 Navigator。
  void onCast([BuildContext? context]) {
    context ??= Get.overlayContext;
    if (context == null) return;
    CastSheet.show(
      context,
      capture: () => CastPayload(
        bvid: bvid,
        aid: aid,
        cid: cid.value,
        epId: isUgc ? null : epId,
        seasonId: isUgc ? null : seasonId,
        positionMs: plPlayerController.positionInMilliseconds,
        title: _currentTitle(),
      ),
      onDlna: _castDlna,
      onCasted: plPlayerController.pause,
    );
  }

  @pragma('vm:notify-debugger-on-exception')
  Future<void> _castDlna() async {
    SmartDialog.showLoading();
    final res = await VideoHttp.tvPlayUrl(
      cid: cid.value,
      objectId: epId ?? aid,
      playurlType: epId != null ? 2 : 1,
      qn: currentVideoQa.value?.code,
    );
    SmartDialog.dismiss();
    if (res case Success(:final response)) {
      final first = response.durl?.firstOrNull;
      if (first == null || first.playUrls.isEmpty) {
        SmartDialog.showToast('不支援投放');
        return;
      }
      final url = VideoUtils.getCdnUrl(first.playUrls);

      String? title;
      try {
        if (isUgc) {
          title = Get.find<UgcIntroController>(
            tag: heroTag,
          ).videoDetail.value.title;
        } else {
          title = Get.find<PgcIntroController>(
            tag: heroTag,
          ).videoDetail.value.title;
        }
      } catch (_) {}
      if (kDebugMode) {
        debugPrint(title);
      }
      Get.toNamed(
        '/dlna',
        parameters: {
          'url': url,
          'title': ?title,
        },
      );
    } else {
      res.toast();
    }
  }
}
