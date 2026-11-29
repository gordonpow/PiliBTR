import 'dart:collection';

import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:PiliPlus/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:PiliPlus/grpc/dm.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/plugin/pl_player/utils/danmaku_options.dart';
import 'package:PiliPlus/utils/danmaku_utils.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/zh_convert.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' show ValueListenable;

/// 預覽上的彈幕層：依目前播放位置顯示對應時間的彈幕。
///
/// 只抓目前位置所在的那一段（6 分鐘一段）；位置倒退或大幅跳動（seek）時
/// 清空畫面，從新位置重新開始。dispose 時取消請求並釋放彈幕 controller。
class PreviewDanmaku extends StatefulWidget {
  const PreviewDanmaku({
    super.key,
    required this.cid,
    required this.position,
    required this.playing,
  });

  final int cid;

  /// 播放位置（預覽播放器會頻繁更新，所以用 listenable，不重建整個預覽）。
  final ValueListenable<Duration> position;
  final bool playing;

  @override
  State<PreviewDanmaku> createState() => _PreviewDanmakuState();
}

class _PreviewDanmakuState extends State<PreviewDanmaku> {
  /// 預覽畫面小，字型為主播放器的 0.6 倍。
  static const _fontFactor = 0.6;

  /// 每 0.1 秒最多加入的彈幕數，避免小畫面太擁擠、也減少繪製負擔。
  static const _maxPerBin = 4;

  /// 位置前進超過這個值就當作跳動（seek）。
  static const _jumpMs = 1500;
  static const _retryDelay = Duration(seconds: 10);

  DanmakuController<Object>? _controller;
  final Map<int, List<DanmakuElem>> _bins = HashMap();
  int? _segment;
  CancelToken? _cancelToken;
  DateTime? _retryAfter;
  int _lastBin = -1;
  int _lastMs = -1;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    widget.position.addListener(_onPosition);
  }

  @override
  void didUpdateWidget(PreviewDanmaku oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position) {
      oldWidget.position.removeListener(_onPosition);
      widget.position.addListener(_onPosition);
    }
    if (oldWidget.playing != widget.playing) {
      if (widget.playing) {
        _controller?.resume();
      } else {
        _controller?.pause();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    widget.position.removeListener(_onPosition);
    _cancelToken?.cancel();
    _bins.clear();
    _controller = null;
    super.dispose();
  }

  void _reset() {
    _controller?.clear();
    _lastBin = -1;
  }

  Future<void> _fetch(int segment) async {
    _cancelToken?.cancel();
    final token = _cancelToken = CancelToken();
    _segment = segment;
    _bins.clear();
    final res = await DmGrpc.dmSegMobile(
      cid: widget.cid,
      segmentIndex: segment + 1,
      cancelToken: token,
    );
    // 已換段落、換卡或關閉：忽略舊請求的結果。
    if (_disposed || _segment != segment || token.isCancelled) return;
    if (res case Success(:final response)) {
      _retryAfter = null;
      for (final e in response.elems) {
        (_bins[e.progress ~/ 100] ??= []).add(e);
      }
    } else {
      _segment = null;
      _retryAfter = DateTime.now().add(_retryDelay);
    }
  }

  void _onPosition() {
    final controller = _controller;
    if (controller == null) return;
    final ms = widget.position.value.inMilliseconds;
    final jumped = _lastMs >= 0 && (ms < _lastMs || ms - _lastMs > _jumpMs);
    _lastMs = ms;
    if (jumped) _reset();

    final segment = DmUtils.calcSegment(ms);
    if (_segment != segment) {
      if (_retryAfter case final retry? when DateTime.now().isBefore(retry)) {
        return;
      }
      _fetch(segment);
      return;
    }
    if (!widget.playing || _bins.isEmpty) return;

    final bin = ms ~/ 100;
    final from = _lastBin < 0 || bin - _lastBin > 5 ? bin : _lastBin + 1;
    if (bin < from) return;
    _lastBin = bin;
    final danmakuWeight = DanmakuOptions.danmakuWeight;
    final blockColorful = DanmakuOptions.blockColorful;
    for (var i = from; i <= bin; i++) {
      final list = _bins[i];
      if (list == null) continue;
      var count = 0;
      for (final e in list) {
        // 高級彈幕在小畫面上沒有意義，略過。
        if (e.mode == 7 || e.weight < danmakuWeight) continue;
        if (count++ >= _maxPerBin) break;
        controller.addDanmaku(
          DanmakuContentItem<Object>(
            ZhConvert.convert(e.content),
            color: blockColorful
                ? Colors.white
                : DmUtils.decimalToColor(e.color),
            type: DmUtils.getPosition(e.mode),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final option = DanmakuOptions.get(notFullscreen: true);
    return IgnorePointer(
      child: Opacity(
        opacity: Pref.danmakuOpacity,
        child: LayoutBuilder(
          builder: (context, constraints) => DanmakuScreen<Object>(
            createdController: (e) {
              _controller = e;
              if (!widget.playing) e.pause();
            },
            option: option.copyWith(fontSize: option.fontSize * _fontFactor),
            size: constraints.biggest,
          ),
        ),
      ),
    );
  }
}
