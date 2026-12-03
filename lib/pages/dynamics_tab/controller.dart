import 'package:PiliPlus/http/dynamics.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/msg.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/dynamics/result.dart';
import 'package:PiliPlus/pages/common/common_list_controller.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

class DynamicsTabController
    extends CommonListController<DynamicsDataModel, DynamicItemModel>
    with AccountMixin {
  DynamicsTabController({required this.dynamicsType});

  bool _hasMore = false;

  /// Group filter: a page can be empty after filtering while the feed still
  /// has more, so an empty page does not end the list then.
  @override
  bool get endIfNullOrEmpty =>
      dynamicsType == .up || dynamicsController.groupMids == null || !_hasMore;
  final DynamicsTabType dynamicsType;

  String? offset;

  late final mainController = Get.find<MainController>();
  final dynamicsController = Get.find<DynamicsController>();

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    if (dynamicsType == .all) {
      mainController.setDynCount();
    }
    offset = null;
    return super.onRefresh();
  }

  @override
  List<DynamicItemModel>? getDataList(DynamicsDataModel response) {
    offset = response.offset;
    _hasMore = response.hasMore == true;
    return response.items;
  }

  /// Bumped on every reload. A request started under an older value is
  /// stale: its result is dropped and its page scan stops early.
  int _gen = 0;
  int? _responseGen;
  Future<void>? _inflight;

  /// Groups up to this size are read from each member's space feed in
  /// parallel and merged by time, instead of scanning the whole follow feed
  /// (a small group such as 特別關注 may need dozens of pages to fill one).
  static const int _mergeMaxMembers = 20;
  _GroupMerge? _merge;

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (isLoading) return _inflight ?? Future.value();
    return _inflight = super.queryData(isRefresh);
  }

  @override
  Future<LoadingState<DynamicsDataModel>> customGetData() async {
    final gen = _gen;
    final mids = dynamicsType == .up ? null : dynamicsController.groupMids;
    final LoadingState<DynamicsDataModel> res;
    if (mids != null &&
        mids.length <= _mergeMaxMembers &&
        dynamicsType != .pgc) {
      if (offset == null || _merge == null || !identical(_merge!.mids, mids)) {
        _merge = _GroupMerge(mids, dynamicsController.tempBannedList);
      }
      res = await _merge!.next(dynamicsType, () => gen != _gen);
    } else {
      _merge = null;
      res = await DynamicsHttp.followDynamic(
        offset: offset,
        type: dynamicsType,
        hostMid: dynamicsController.hostMid,
        tempBannedList: dynamicsController.tempBannedList,
        allowMids: mids,
        isCancelled: () => gen != _gen,
      );
    }
    _responseGen = gen;
    return res;
  }

  /// Drop a result that belongs to a group or list the user already left.
  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<DynamicsDataModel> response,
  ) => _responseGen != _gen;

  Future<void> onRemove(int index, dynamic dynamicId) async {
    final res = await MsgHttp.removeDynamic(dynIdStr: dynamicId);
    if (res.isSuccess) {
      loadingState
        ..value.data!.removeAt(index)
        ..refresh();
      SmartDialog.showToast('刪除成功');
    } else {
      res.toast();
    }
  }

  @override
  Future<void> onReload() async {
    _gen++;
    scrollController.jumpToTop();
    loadingState.value = LoadingState<List<DynamicItemModel>?>.loading();
    // Let the stale request end first (it stops early and its result is
    // dropped), otherwise queryData would return at the isLoading check.
    if (isLoading) {
      try {
        await _inflight;
      } catch (_) {}
    }
    return super.onReload();
  }

  void onBlock(int index) {
    if (dynamicsType != .up) {
      loadingState
        ..value.data!.removeAt(index)
        ..refresh();
    }
  }

  void onUnfold(DynamicItemModel item, int index) {
    try {
      final list = loadingState.value.data!;
      final ids = item.modules.moduleFold!.ids!;
      final flag = index + ids.length + 1;
      for (int i = index + 1; i < flag; i++) {
        list[i].visible = true;
      }
      item.modules.moduleFold = null;
      loadingState.refresh();
    } catch (_) {}
  }

  @override
  void onChangeAccount(bool isLogin) => onReload();
}

/// Merges the space feeds of a small follow group, newest first.
class _GroupMerge {
  _GroupMerge(this.mids, this.tempBannedList)
    : _sources = [for (final mid in mids) _Source(mid)];

  final Set<int> mids;
  final Set<int> tempBannedList;
  final List<_Source> _sources;
  final Set<String> _seen = <String>{};
  int _round = 0;

  static const int _pageSize = 20;
  static const int _maxFetchRounds = 5;

  static bool _matchType(DynamicsTabType type, DynamicItemModel item) =>
      switch (type) {
        .video => item.type == 'DYNAMIC_TYPE_AV',
        .article => item.type == 'DYNAMIC_TYPE_ARTICLE',
        _ => true,
      };

  Future<LoadingState<DynamicsDataModel>> next(
    DynamicsTabType type,
    bool Function() isCancelled,
  ) async {
    final items = <DynamicItemModel>[];
    String? error;
    // Cap the requests per page: a tab such as 投稿 may match few items, and
    // reading every space to the end would keep the skeleton up for long.
    int fetchRounds = 0;
    while (items.length < _pageSize && !isCancelled()) {
      final empty = _sources.where((e) => e.buffer.isEmpty && !e.done);
      if (empty.isNotEmpty) {
        if (fetchRounds++ >= _maxFetchRounds) break;
        final results = await Future.wait(empty.map((e) => e.fetch()));
        error ??= results.firstWhere((e) => e != null, orElse: () => null);
        continue;
      }
      // Every source still running has a buffered head, so the newest head
      // is the newest item left overall.
      _Source? best;
      for (final e in _sources) {
        if (e.buffer.isEmpty) continue;
        if (best == null ||
            (e.buffer.first.modules.moduleAuthor?.pubTs ?? 0) >
                (best.buffer.first.modules.moduleAuthor?.pubTs ?? 0)) {
          best = e;
        }
      }
      if (best == null) break;
      final item = best.buffer.removeAt(0);
      final id = item.idStr?.toString();
      if (id != null && !_seen.add(id)) continue;
      if (tempBannedList.contains(item.modules.moduleAuthor?.mid)) continue;
      if (_matchType(type, item)) items.add(item);
    }
    final hasMore = _sources.any((e) => e.buffer.isNotEmpty || !e.done);
    if (items.isEmpty && error != null && _round == 0) {
      return Error(error);
    }
    _round++;
    return Success(
      DynamicsDataModel.merged(
        hasMore: hasMore,
        items: items,
        // Always non-null so the next scroll continues this merge (null
        // means a refresh); once exhausted it returns an empty page, which
        // ends the list.
        offset: 'group:$_round',
      ),
    );
  }
}

class _Source {
  _Source(this.mid);

  final int mid;
  final List<DynamicItemModel> buffer = <DynamicItemModel>[];
  String? _offset;
  bool done = false;
  int _failures = 0;

  /// Loads the next page; returns an error message on failure.
  Future<String?> fetch() async {
    final LoadingState<DynamicsDataModel> res;
    try {
      res = await DynamicsHttp.followDynamic(
        type: .up,
        hostMid: mid,
        offset: _offset,
      );
    } catch (e) {
      if (++_failures >= 2) done = true;
      return e.toString();
    }
    switch (res) {
      case Success(:final response):
        final list = response.items ?? const <DynamicItemModel>[];
        buffer
          ..addAll(list)
          ..sort(
            (a, b) => (b.modules.moduleAuthor?.pubTs ?? 0).compareTo(
              a.modules.moduleAuthor?.pubTs ?? 0,
            ),
          );
        _offset = response.offset;
        done =
            response.hasMore != true || _offset == null || _offset!.isEmpty;
        return null;
      case Error(:final errMsg):
        // One bad space should not block the whole group.
        if (++_failures >= 2) done = true;
        return errMsg;
      case Loading():
        done = true;
        return null;
    }
  }
}
