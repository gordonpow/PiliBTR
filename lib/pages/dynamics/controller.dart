import 'dart:async';

import 'package:PiliPlus/http/dynamics.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/member.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/dynamics/up.dart';
import 'package:PiliPlus/models/member/tags.dart';
import 'package:PiliPlus/pages/common/common_data_controller.dart';
import 'package:PiliPlus/pages/dynamics_tab/controller.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/extension/scroll_controller_ext.dart';
import 'package:PiliPlus/utils/extension/string_ext.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:PiliPlus/common/widgets/zh_material.dart' show TabController;

class DynamicsController
    extends CommonDataController<FollowUpModel, FollowUpModel>
    with GetSingleTickerProviderStateMixin, AccountMixin {
  late final TabController tabController;

  final Set<int> tempBannedList = <int>{};

  final Rx<({int tagid, String name})?> selectedGroup = Rx(null);
  Set<int>? groupMids;
  List<MemberTagItemModel>? followTagsCache;
  // Latest selection wins; a member list still loading for an older pick is
  // dropped.
  int _groupReq = 0;
  Future<List<MemberTagItemModel>?>? _queryTagsFuture;

  String? _offset;
  late int _page = 1;
  late bool _isEnd = false;
  Set<UpItem>? _cacheUpList;
  late int hostMid = -1, currentMid = -1;
  late bool showLiveUp = Pref.expandDynLivePanel;
  late final _showAllUp = Pref.dynamicsShowAllFollowedUp;

  final upPanelPosition = Pref.upPanelPosition;

  @override
  final AccountService accountService = Get.find<AccountService>();

  DynamicsTabController? get controller {
    try {
      return Get.find<DynamicsTabController>(
        tag: DynamicsTabType.values[tabController.index].name,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(
      vsync: this,
      length: DynamicsTabType.values.length,
      initialIndex: Pref.defaultDynamicTypeIndex,
    );
    queryData();
  }

  void _jumpToTab(int mid) {
    tabController.index = mid == -1 ? 0 : 4;
  }

  void onSelectUp(int mid) {
    if (currentMid == mid) {
      _jumpToTab(mid);
      if (mid == -1) {
        singleRefresh();
      }
      controller?.onReload();
      return;
    }

    if (mid != -1) {
      hostMid = mid;
      try {
        Get.find<DynamicsTabController>(
          tag: DynamicsTabType.up.name,
        ).onReload();
      } catch (_) {}
    }

    currentMid = mid;
    _jumpToTab(mid);
  }

  Future<void> singleRefresh() {
    if (_showAllUp) {
      _page = 1;
      _cacheUpList = null;
    }
    _offset = null;
    _isEnd = false;
    return super.onRefresh();
  }

  @override
  Future<void> onRefresh() {
    final controller = this.controller;
    if (controller != null) {
      singleRefresh();
      return controller.onRefresh();
    }
    return singleRefresh();
  }

  @override
  void animateToTop() {
    controller?.animateToTop();
    scrollController.animToTop();
  }

  @override
  void toTopOrRefresh() {
    final ctr = controller;
    if (ctr?.scrollController.hasClients == true) {
      if (ctr!.scrollController.position.pixels == 0) {
        if (scrollController.hasClients &&
            scrollController.position.pixels != 0) {
          scrollController.animToTop();
        }
        EasyThrottle.throttle(
          'topOrRefresh',
          const Duration(milliseconds: 500),
          onRefresh,
        );
      } else {
        animateToTop();
      }
    } else {
      super.toTopOrRefresh();
    }
  }

  @override
  void onClose() {
    tabController.dispose();
    super.onClose();
  }

  @override
  void onChangeAccount(bool isLogin) {
    followTagsCache = null;
    selectedGroup.value = null;
    groupMids = null;
    onReload();
  }

  /// 某位 UP 主的分組被改了（動態卡片選單、頭像長按）：分組人數重讀，
  /// 正在篩選某個分組時重新載入它的成員。
  static void onUserGroupsChanged() {
    if (!Get.isRegistered<DynamicsController>()) return;
    final ctr = Get.find<DynamicsController>()..followTagsCache = null;
    if (ctr.selectedGroup.value case final group?) {
      ctr.selectGroup(group.tagid, group.name);
    }
  }

  // Fetch follow tag groups and cache them
  Future<List<MemberTagItemModel>?> queryFollowTags() {
    if (followTagsCache != null) {
      return Future.value(followTagsCache);
    }
    if (_queryTagsFuture != null) {
      return _queryTagsFuture!;
    }
    return _queryTagsFuture = MemberHttp.followUpTags().then((res) {
      _queryTagsFuture = null;
      if (res case Success(:final response)) {
        followTagsCache = response;
        return response;
      } else {
        res.toast();
        return null;
      }
    }).catchError((e) {
      _queryTagsFuture = null;
      SmartDialog.showToast(e.toString());
      return null;
    });
  }

  // Select a follow tag group and filter dynamics
  Future<void> selectGroup([int? tagid, String? name]) async {
    final req = ++_groupReq;
    if (tagid == null || name == null) {
      if (selectedGroup.value == null) return;
      selectedGroup.value = null;
      groupMids = null;
      _reloadDynamicTabs();
      return;
    }

    try {
      SmartDialog.showToast('載入分組中…');
      final Set<int> mids = <int>{};
      int page = 1;
      const int ps = 50;
      const int maxPages = 40;
      while (page <= maxPages) {
        final res = await MemberHttp.followUpGroup(
          mid: Accounts.main.mid,
          tagid: tagid,
          pn: page,
          ps: ps,
        );
        if (req != _groupReq) return;
        if (res case Success(:final response)) {
          final list = response.list ?? const [];
          for (final item in list) {
            mids.add(item.mid);
          }
          if (list.length < ps) {
            break;
          }
          page++;
        } else {
          res.toast();
          return;
        }
      }

      selectedGroup.value = (tagid: tagid, name: name);
      groupMids = mids;
      _reloadDynamicTabs();
    } catch (e) {
      if (req == _groupReq) SmartDialog.showToast(e.toString());
    }
  }

  void _reloadDynamicTabs() {
    const types = [
      DynamicsTabType.all,
      DynamicsTabType.video,
      DynamicsTabType.pgc,
      DynamicsTabType.article,
    ];
    for (final type in types) {
      try {
        Get.find<DynamicsTabController>(tag: type.name).onReload();
      } catch (_) {}
    }
  }

  @override
  Future<LoadingState<FollowUpModel>> customGetData() {
    if (_offset == null) {
      return DynamicsHttp.followUp();
    }
    if (_showAllUp) {
      return DynamicsHttp.followings(
        vmid: Accounts.main.mid,
        pn: _page,
        orderType: 'attention',
        ps: 50,
      );
    } else {
      return DynamicsHttp.dynUpList(_offset);
    }
  }

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (!isRefresh && _isEnd) return Future.value();
    return super.queryData(isRefresh);
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<FollowUpModel> response) {
    final res = response.response;

    if (_showAllUp) {
      if (res.upList?.isNotEmpty != true) {
        _isEnd = true;
      }
    } else {
      _offset = res.offset;
      if (res.hasMore != true || _offset.isNullOrEmpty) {
        _isEnd = true;
      }
    }

    if (isRefresh) {
      if (_showAllUp) {
        _offset = '';
        _cacheUpList = res.upList?.toSet();
      }
      loadingState.value = response;
    } else {
      if (_showAllUp) {
        _page++;
      }

      if (res.upList case final upList? when upList.isNotEmpty) {
        if (_showAllUp && _cacheUpList != null) {
          upList.removeWhere(_cacheUpList!.contains);
        }
        loadingState
          ..value.data.addAllUpList(upList)
          ..refresh();
      }
    }

    return true;
  }
}
