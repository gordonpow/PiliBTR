import 'package:PiliPlus/common/widgets/scroll_physics.dart' show tabBarView;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/common/dynamic/up_panel_position.dart';
import 'package:PiliPlus/models/dynamics/up.dart';
import 'package:PiliPlus/models/member/tags.dart';
import 'package:PiliPlus/pages/common/common_page.dart';
import 'package:PiliPlus/pages/dynamics/controller.dart';
import 'package:PiliPlus/pages/dynamics/widgets/group_manage.dart';
import 'package:PiliPlus/pages/dynamics/widgets/up_panel.dart';
import 'package:PiliPlus/pages/dynamics_create/view.dart';
import 'package:PiliPlus/pages/dynamics_tab/view.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:PiliPlus/common/widgets/zh_material.dart' hide DraggableScrollableSheet;

class DynamicsPage extends StatefulWidget {
  const DynamicsPage({super.key});

  @override
  State<DynamicsPage> createState() => _DynamicsPageState();
}

class _DynamicsPageState extends CommonPageState<DynamicsPage>
    with AutomaticKeepAliveClientMixin {
  final _dynamicsController = Get.putOrFind(DynamicsController.new);
  UpPanelPosition get upPanelPosition => _dynamicsController.upPanelPosition;
  late final MainController _mainController = Get.find<MainController>();

  @override
  bool get wantKeepAlive => true;

  Widget _createDynamicBtn(ColorScheme colorScheme, {bool isRight = true}) =>
      Container(
        width: 34,
        height: 34,
        margin: isRight ? const .only(right: 16) : const .only(left: 16),
        child: IconButton(
          tooltip: '釋出動態',
          style: ButtonStyle(
            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
            backgroundColor: WidgetStatePropertyAll(
              colorScheme.secondaryContainer,
            ),
          ),
          onPressed: () => CreateDynPanel.onCreateDyn(context),
          icon: Icon(
            Icons.add,
            size: 18,
            color: colorScheme.onSecondaryContainer,
          ),
        ),
      );

  Widget upPanelPart(ColorScheme colorScheme) {
    final isTop = upPanelPosition == .top;
    final needBg = upPanelPosition.index > 2;
    return Material(
      type: needBg ? .canvas : .transparency,
      color: needBg ? colorScheme.surface : null,
      child: SizedBox(
        width: isTop ? null : 64,
        height: isTop ? 76 : null,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (notification) {
            final metrics = notification.metrics;
            if (metrics.pixels >= metrics.maxScrollExtent - 300) {
              _dynamicsController.onLoadMore();
            }
            return false;
          },
          child: Obx(
            () => _buildUpPanel(_dynamicsController.loadingState.value),
          ),
        ),
      ),
    );
  }

  Widget _buildUpPanel(LoadingState<FollowUpModel> upState) {
    return switch (upState) {
      Loading() => const SizedBox.shrink(),
      Success(:final response) => UpPanel(
        upData: response,
        dynamicsController: _dynamicsController,
      ),
      Error() => Center(
        child: IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _dynamicsController.onReload,
        ),
      ),
    };
  }

  bool get checkPage =>
      _mainController.navigationBars[0] != .dynamics &&
      _mainController.selectedIndex.value == 0;

  @override
  bool onNotificationType1(UserScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType1(notification);
  }

  @override
  bool onNotificationType2(ScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType2(notification);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = ColorScheme.of(context);

    Widget? drawer;
    Widget? endDrawer;

    Widget? leading;
    Widget actions;

    Widget child = tabBarView(
      controller: _dynamicsController.tabController,
      children: DynamicsTabType.values
          .map((e) => DynamicsTabPage(dynamicsType: e))
          .toList(),
    );

    switch (upPanelPosition) {
      case .top:
        child = Column(
          children: [
            // Without login there are no followed UP: hide the row.
            Obx(
              () => _mainController.accountService.isLogin.value
                  ? upPanelPart(colorScheme)
                  : const SizedBox.shrink(),
            ),
            Expanded(child: child),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .leftFixed:
        child = Row(
          children: [
            upPanelPart(colorScheme),
            Expanded(child: child),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .rightFixed:
        child = Row(
          children: [
            Expanded(child: child),
            upPanelPart(colorScheme),
          ],
        );
        actions = _createDynamicBtn(colorScheme);
      case .leftDrawer:
        drawer = upPanelPart(colorScheme);
        actions = _createDynamicBtn(colorScheme);
        leading = const DrawerButton();
      case .rightDrawer:
        endDrawer = upPanelPart(colorScheme);
        leading = _createDynamicBtn(colorScheme, isRight: false);
        actions = const EndDrawerButton();
    }

    return Scaffold(
      primary: false,
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      appBar: PreferredSize(
        preferredSize: const .fromHeight(50),
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: TabBar(
                dividerHeight: 0,
                isScrollable: true,
                tabAlignment: .start,
                dividerColor: Colors.transparent,
                labelColor: colorScheme.primary,
                indicatorColor: colorScheme.primary,
                controller: _dynamicsController.tabController,
                unselectedLabelColor: colorScheme.onSurface,
                labelStyle:
                    TabBarTheme.of(context).labelStyle
                        ?.copyWith(fontSize: 13) ??
                    const TextStyle(fontSize: 13),
                tabs: DynamicsTabType.values
                    .map((e) => Tab(text: e.label))
                    .toList(),
                onTap: (index) {
                  if (!_dynamicsController.tabController.indexIsChanging) {
                    _dynamicsController.animateToTop();
                  }
                },
              ),
            ),
            Obx(
              () => _mainController.accountService.isLogin.value
                  ? _GroupFilterButton(
                      dynamicsController: _dynamicsController,
                      colorScheme: colorScheme,
                    )
                  : const SizedBox.shrink(),
            ),
            actions,
          ],
        ),
      ),
      drawer: drawer,
      endDrawer: endDrawer,
      body: onBuild(child),
    );
  }
}

class _GroupFilterButton extends StatefulWidget {
  const _GroupFilterButton({
    required this.dynamicsController,
    required this.colorScheme,
  });

  final DynamicsController dynamicsController;
  final ColorScheme colorScheme;

  @override
  State<_GroupFilterButton> createState() => _GroupFilterButtonState();
}

class _GroupFilterButtonState extends State<_GroupFilterButton> {
  final GlobalKey<PopupMenuButtonState<MemberTagItemModel?>> _popupKey =
      GlobalKey();

  DynamicsController get _controller => widget.dynamicsController;

  @override
  void initState() {
    super.initState();
    if (_controller.followTagsCache == null) {
      _controller.queryFollowTags();
    }
  }

  Future<void> _showMenu() async {
    if (_controller.followTagsCache == null) {
      SmartDialog.showLoading(msg: '載入分組中…');
      await _controller.queryFollowTags();
      SmartDialog.dismiss();
    }
    if (!mounted || _controller.followTagsCache == null) return;
    _popupKey.currentState?.showButtonMenu();
  }

  /// 開分組管理面板；有變動時重新讀分組，目前選的分組也重新載入成員
  /// （可能剛加入或移除了人）。
  Future<void> _manageGroups() async {
    final changed = await GroupManage.show(context);
    if (!mounted || !changed) return;
    _controller.followTagsCache = null;
    final tags = await _controller.queryFollowTags();
    if (!mounted) return;
    final selected = _controller.selectedGroup.value;
    if (selected == null) return;
    final tag = tags?.where((e) => e.tagid == selected.tagid).firstOrNull;
    if (tag != null) {
      _controller.selectGroup(tag.tagid, tag.name);
    } else if (tags != null) {
      // 選中的分組被刪除了：回到全部關注。
      _controller.selectGroup();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: _showMenu,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: AbsorbPointer(
          child: Obx(() {
            final selected = _controller.selectedGroup.value;
            final groupName = selected?.name ?? '全部關注';
            final isSelected = selected != null;
            final color = isSelected
                ? widget.colorScheme.primary
                : widget.colorScheme.onSurface;

            return PopupMenuButton<MemberTagItemModel?>(
              key: _popupKey,
              tooltip: '',
              padding: EdgeInsets.zero,
              onSelected: (tag) {
                if (tag == null) {
                  _controller.selectGroup();
                } else {
                  _controller.selectGroup(tag.tagid, tag.name);
                }
              },
              itemBuilder: (context) {
                final tags = _controller.followTagsCache ?? [];
                return [
                  // value 為 null 時 PopupMenuButton 視為取消、不會呼叫
                  // onSelected，所以「全部關注」改用 onTap 處理。
                  PopupMenuItem<MemberTagItemModel?>(
                    value: null,
                    onTap: _controller.selectGroup,
                    child: Text(
                      '全部關注',
                      style: TextStyle(
                        color: _controller.selectedGroup.value == null
                            ? widget.colorScheme.primary
                            : null,
                      ),
                    ),
                  ),
                  ...tags.map(
                    (tag) => PopupMenuItem<MemberTagItemModel?>(
                      value: tag,
                      child: Text(
                        '${tag.name}${tag.count != null ? ' (${tag.count})' : ''}',
                        style: TextStyle(
                          color: _controller.selectedGroup.value?.tagid ==
                                  tag.tagid
                              ? widget.colorScheme.primary
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const PopupMenuDivider(),
                  // 自訂分組：新建、改名、刪除，加入或移出成員
                  // （回報 9LC9FL）。value 為 null，用 onTap 處理。
                  PopupMenuItem<MemberTagItemModel?>(
                    value: null,
                    // 等選單關閉後再開新頁，避免選單的 pop 關掉新頁。
                    onTap: () => Future.microtask(_manageGroups),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: widget.colorScheme.outline,
                        ),
                        const SizedBox(width: 8),
                        const Text('管理分組…'),
                      ],
                    ),
                  ),
                ];
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (TabBarTheme.of(context).labelStyle ??
                              const TextStyle())
                          .copyWith(
                        fontSize: 13,
                        color: color,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: color,
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
