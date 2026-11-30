import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/utils/feed_back.dart';
import 'package:get/get.dart';

/// 控制列隱藏時，讓底部細進度條可以直接拖動或點擊跳轉的透明觸控區。
///
/// 細進度條貼在播放器最底部，手指按在進度條上時有一半落在播放器外面
/// （影片頁的分頁列），所以播放器內與播放器下方各放一條。
class BtmProgressTouchStrip extends StatefulWidget {
  const BtmProgressTouchStrip({
    super.key,
    required this.controller,
    required this.enabled,
    this.tapHeight,
    this.tapAtBottom = true,
  });

  final PlPlayerController controller;

  /// 在 [Obx] 內呼叫，可讀取 Rx 值。
  final ValueGetter<bool> enabled;

  /// 可點擊跳轉的高度；null 表示整條都可以點。
  final double? tapHeight;

  /// 點擊區貼在觸控區的底部（true）或頂部（false）。
  final bool tapAtBottom;

  @override
  State<BtmProgressTouchStrip> createState() => _BtmProgressTouchStripState();
}

class _BtmProgressTouchStripState extends State<BtmProgressTouchStrip> {
  bool _dragging = false;

  PlPlayerController get _ctr => widget.controller;

  Duration _pos(double dx, double width) {
    final total = _ctr.durationInMilliseconds;
    if (width <= 0 || total <= 0) return Duration.zero;
    return Duration(
      milliseconds: ((dx / width).clamp(0.0, 1.0) * total).round(),
    );
  }

  void _onDragStart(double dx, double width) {
    if (_ctr.durationInMilliseconds <= 0) return;
    _dragging = true;
    feedBack();
    final pos = _pos(dx, width);
    _ctr
      ..onSeekStart(pos.inSeconds)
      ..seekToPos = pos
      ..scrubTo(pos);
  }

  void _onDragUpdate(double dx, double width) {
    if (!_dragging) return;
    final pos = _pos(dx, width);
    _ctr
      ..seekToPos = pos
      ..seekPosition.value = pos.inSeconds
      ..scrubTo(pos);
  }

  void _onDragEnd() {
    if (!_dragging) return;
    _dragging = false;
    _ctr.endScrub();
    if (_ctr.seekToPos case final seekToPos?) {
      feedBack();
      _ctr
        ..position.value = seekToPos.inSeconds
        ..seekTo(seekToPos, isSeek: false)
        ..seekToPos = null;
    } else {
      _ctr.position.value =
          _ctr.videoPlayerController?.state.position.inSeconds ?? 0;
    }
    _ctr.onSeekEnd();
  }

  void _onTap(double dx, double width) {
    if (_ctr.durationInMilliseconds <= 0) return;
    feedBack();
    final pos = _pos(dx, width);
    _ctr
      ..position.value = pos.inSeconds
      ..seekTo(pos, isSeek: false);
  }

  @override
  void dispose() {
    // 拖動中被移除（例如切全螢幕）時恢復播放狀態。
    _onDragEnd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!widget.enabled() && !_dragging) return const SizedBox.shrink();
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final tapHeight = widget.tapHeight;
          final tap = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: (details) => _onTap(details.localPosition.dx, width),
          );
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (details) =>
                _onDragStart(details.localPosition.dx, width),
            onHorizontalDragUpdate: (details) =>
                _onDragUpdate(details.localPosition.dx, width),
            onHorizontalDragEnd: (_) => _onDragEnd(),
            onHorizontalDragCancel: _onDragEnd,
            child: tapHeight != null
                ? Stack(
                    children: [
                      const SizedBox.expand(),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: widget.tapAtBottom ? null : 0,
                        bottom: widget.tapAtBottom ? 0 : null,
                        height: tapHeight,
                        child: tap,
                      ),
                    ],
                  )
                : SizedBox.expand(child: tap),
          );
        },
      );
    });
  }
}
