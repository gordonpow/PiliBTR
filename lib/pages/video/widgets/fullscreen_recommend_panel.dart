import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:PiliPlus/pages/common/publish/publish_route.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/pages/video/related/view.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:get/get.dart';

/// Shows the related videos of the video page [heroTag] in a panel that
/// slides up from the bottom of the fullscreen player (swipe up on the
/// center zone). The video keeps playing above it. Swipe the panel down,
/// or tap the video above it, to close it.
///
/// The panel follows the finger: call [FullscreenRecommendDrag.update]
/// while the finger moves and [FullscreenRecommendDrag.end] when it lifts.
///
/// A tapped video closes the panel and opens a new video page above. The
/// player is shared, so the new page is in fullscreen too.
///
/// An up-next countdown stops while the panel is open and starts again from
/// 5 when the panel closes and the finished video page is current again.
FullscreenRecommendDrag? startFullscreenRecommendDrag(
  BuildContext context, {
  required String heroTag,
}) {
  final navigator = Get.key.currentState;
  if (navigator == null || !context.mounted) return null;
  final videoCtr = _videoCtr(heroTag);
  videoCtr?.pauseUpNextByScroll();
  // The video page route: the panel route is popped when the panel closes,
  // and the main player resumes only while the video page is current.
  final pageRoute = Get.routing.route;
  // A card was tapped: another video page opens, the old page must not
  // count down again.
  var openedVideo = false;
  final route = _RecommendRoute(
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondaryAnimation) => _RecommendPanel(
      heroTag: heroTag,
      pageRoute: pageRoute,
      onOpenVideo: () => openedVideo = true,
    ),
    // Linear: the panel must stay under the finger. The release animation
    // adds its own curve.
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        SlideTransition(
          position: animation.drive(
            // The offset is a part of the whole route height, the panel is
            // [_RecommendPanel._heightFactor] of it: 1:1 with the finger.
            Tween<Offset>(
              begin: const Offset(0.0, _RecommendPanel._heightFactor),
              end: Offset.zero,
            ),
          ),
          child: child,
        ),
    settings: RouteSettings(arguments: Get.arguments),
  );
  navigator.push(route).whenComplete(() {
    if (videoCtr == null || openedVideo) return;
    // A tapped card opens another video page: the old page must not count
    // down. Look again after that page was pushed.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (videoCtr.isClosed || !(pageRoute?.isCurrent ?? false)) return;
      final player = videoCtr.plPlayerController;
      if (!player.playerStatus.isCompleted ||
          player.isPipMode ||
          player.playRepeat != PlayRepeat.autoPlayRelated) {
        return;
      }
      videoCtr.resumeUpNextIfPaused();
    });
  });
  // push() started the open animation: stop it, the finger drives it now.
  route.dragController?.value = 0;
  return FullscreenRecommendDrag._(
    route,
    MediaQuery.sizeOf(context).height * _RecommendPanel._heightFactor,
  );
}

/// The open gesture of the panel of [startFullscreenRecommendDrag].
class FullscreenRecommendDrag {
  FullscreenRecommendDrag._(this._route, this._panelHeight);

  final _RecommendRoute _route;
  final double _panelHeight;
  bool _ended = false;

  /// Opens the panel by [dyUp], the distance the finger moved up since the
  /// swipe started.
  void update(double dyUp) {
    if (_ended || !_route.isActive) return;
    _route.dragController?.value = (dyUp / _panelHeight).clamp(0.0, 1.0);
  }

  /// The finger lifted with [velocityDy] (negative: moving up). A fast
  /// swipe up, or a panel open more than a third, opens fully; otherwise the
  /// panel closes.
  void end(double velocityDy) {
    if (_ended) return;
    _ended = true;
    final controller = _route.dragController;
    if (controller == null || !_route.isActive) return;
    final open =
        velocityDy < -300 || (velocityDy <= 300 && controller.value > 0.33);
    if (open) {
      controller.animateTo(
        1,
        duration: Duration(
          milliseconds: (300 * (1 - controller.value)).round().clamp(80, 300),
        ),
        curve: Curves.easeOutCubic,
      );
    } else if (_route.isCurrent) {
      _route.navigator?.pop();
    } else {
      _route.navigator?.removeRoute(_route);
    }
  }
}

class _RecommendRoute<T> extends PublishRoute<T> {
  _RecommendRoute({
    required super.pageBuilder,
    super.barrierColor,
    super.transitionDuration,
    super.transitionBuilder,
    super.settings,
  });

  /// The route animation, driven by the finger while the panel opens.
  AnimationController? get dragController => controller;
}

VideoDetailController? _videoCtr(String heroTag) =>
    Get.isRegistered<VideoDetailController>(tag: heroTag)
    ? Get.find<VideoDetailController>(tag: heroTag)
    : null;

class _RecommendPanel extends StatelessWidget {
  const _RecommendPanel({
    required this.heroTag,
    this.pageRoute,
    this.onOpenVideo,
  });

  final String heroTag;
  final Route<dynamic>? pageRoute;
  final VoidCallback? onOpenVideo;

  /// Height of the panel as a part of the screen height.
  static const double _heightFactor = 0.6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: _heightFactor,
        widthFactor: 1,
        child: GestureDetector(
          // Swipe down on the handle area closes the panel.
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 200) {
              Navigator.of(context).pop();
            }
          },
          child: Material(
            color: theme.colorScheme.surface.withValues(alpha: 0.97),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Text('相關推薦', style: theme.textTheme.titleMedium),
                        const Spacer(),
                        IconButton(
                          tooltip: '關閉',
                          icon: const Icon(Icons.keyboard_arrow_down),
                          onPressed: Navigator.of(context).pop,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is ScrollUpdateNotification &&
                            notification.dragDetails != null) {
                          _videoCtr(heroTag)?.pauseUpNextByScroll();
                        }
                        return false;
                      },
                      child: CustomScrollView(
                        slivers: [
                          RelatedVideoPanel(
                            heroTag: heroTag,
                            resumeRoute: pageRoute,
                            // Close the panel first: the new page opens in
                            // fullscreen and the panel must not stay on the
                            // old page.
                            beforeOpen: () {
                              onOpenVideo?.call();
                              Navigator.of(context).pop();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
