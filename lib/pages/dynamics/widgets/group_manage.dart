import 'package:PiliPlus/common/widgets/dialog/dialog.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/member.dart';
import 'package:PiliPlus/http/user.dart';
import 'package:PiliPlus/models/member/tags.dart';
import 'package:PiliPlus/pages/follow/child/child_controller.dart';
import 'package:PiliPlus/pages/follow/child/child_view.dart';
import 'package:PiliPlus/pages/share/view.dart' show UserModel;
import 'package:PiliPlus/utils/accounts.dart';
import 'package:PiliPlus/utils/request_utils.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:PiliPlus/common/widgets/zh_material.dart';

/// 關注分組管理：動態頁（底欄「關注」）分組下拉的「管理分組…」。
/// 新建、改名、刪除分組；點分組看成員，可調整成員的分組或加入新成員
/// （回報 9LC9FL）。
abstract final class GroupManage {
  /// 開管理面板。回傳 true 表示分組或成員可能有變動。
  static Future<bool> show(BuildContext context) async {
    final flag = _ChangeFlag();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _GroupManageSheet(flag: flag),
    );
    return flag.changed;
  }
}

class _ChangeFlag {
  bool changed = false;
}

/// 特別關注（-10）與預設分組（0）由系統管理：不能改名、刪除。
bool _isSystemTag(int? tagid) => tagid == null || tagid <= 0;

class _GroupManageSheet extends StatefulWidget {
  const _GroupManageSheet({required this.flag});

  final _ChangeFlag flag;

  @override
  State<_GroupManageSheet> createState() => _GroupManageSheetState();
}

class _GroupManageSheetState extends State<_GroupManageSheet> {
  LoadingState<List<MemberTagItemModel>> _state = LoadingState.loading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await MemberHttp.followUpTags();
    if (mounted) setState(() => _state = res);
  }

  void _onChanged() {
    widget.flag.changed = true;
    _load();
  }

  Future<void> _create() =>
      RequestUtils.createFavTag(context, (_) => _onChanged());

  Future<void> _rename(MemberTagItemModel tag) async {
    String name = tag.name ?? '';
    final ok = await showConfirmDialog(
      context: context,
      title: const Text('分組改名'),
      content: TextFormField(
        autofocus: true,
        initialValue: name,
        onChanged: (value) => name = value,
        inputFormatters: [LengthLimitingTextInputFormatter(16)],
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
    );
    name = name.trim();
    if (!ok || name.isEmpty || name == tag.name) return;
    final res = await MemberHttp.updateFollowTag(tag.tagid!, name);
    if (res.isSuccess) {
      SmartDialog.showToast('修改成功');
      _onChanged();
    } else {
      res.toast();
    }
  }

  Future<void> _delete(MemberTagItemModel tag) async {
    final ok = await showConfirmDialog(
      context: context,
      title: Text('刪除分組「${tag.name}」？'),
      content: const Text('分組內的 UP 主不會被取消關注。'),
    );
    if (!ok) return;
    final res = await MemberHttp.delFollowTag(tag.tagid!);
    if (res.isSuccess) {
      SmartDialog.showToast('刪除成功');
      _onChanged();
    } else {
      res.toast();
    }
  }

  Future<void> _open(MemberTagItemModel tag) async {
    final before = widget.flag.changed;
    widget.flag.changed = false;
    await Get.to(() => _GroupMembersPage(tag: tag, flag: widget.flag));
    // 成員有移出或加入時才重讀人數（動態頁也才重新篩選）。
    final changed = widget.flag.changed;
    widget.flag.changed = before || changed;
    if (mounted && changed) _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Widget body = switch (_state) {
      Loading() => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      Success(:final response) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tag in response)
            ListTile(
              title: Text(tag.name ?? ''),
              subtitle: tag.count == null ? null : Text('${tag.count} 位'),
              onTap: () => _open(tag),
              trailing: _isSystemTag(tag.tagid)
                  ? const Icon(Icons.chevron_right)
                  : PopupMenuButton<int>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (v) => v == 0 ? _rename(tag) : _delete(tag),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 0, child: Text('改名')),
                        PopupMenuItem(
                          value: 1,
                          child: Text(
                            '刪除',
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                    ),
            ),
        ],
      ),
      Error(:final errMsg) => ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text(errMsg ?? '載入失敗'),
        trailing: TextButton(
          onPressed: () {
            setState(() => _state = LoadingState.loading());
            _load();
          },
          child: const Text('重試'),
        ),
      ),
    };
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Text('分組管理', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _create,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('新建分組'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                '點分組可查看成員、加入成員；點成員可調整他所在的分組',
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
            body,
          ],
        ),
      ),
    );
  }
}

/// 一個分組的成員。點成員開「設定分組」（可移出或加入其他分組），
/// 右上角「加入成員」從全部關注中挑人加入。
class _GroupMembersPage extends StatefulWidget {
  const _GroupMembersPage({required this.tag, required this.flag});

  final MemberTagItemModel tag;
  final _ChangeFlag flag;

  @override
  State<_GroupMembersPage> createState() => _GroupMembersPageState();
}

class _GroupMembersPageState extends State<_GroupMembersPage> {
  /// [FollowChildPage] 以 `'$tag$tagid'` 註冊 controller。每個頁面用不同
  /// 的 tag：快速返回又重開同一分組時，舊頁面的 dispose 不會刪掉新頁面的
  /// controller。
  static int _seq = 0;
  final _listTag = 'groupManageMembers${_seq++}_';
  String get _ctrTag => '$_listTag${widget.tag.tagid}';

  @override
  void dispose() {
    Get.delete<FollowChildController>(tag: _ctrTag);
    super.dispose();
  }

  void _reload() {
    if (Get.isRegistered<FollowChildController>(tag: _ctrTag)) {
      Get.find<FollowChildController>(tag: _ctrTag).onReload();
    }
  }

  Future<void> _onTapMember(UserModel user) async {
    final result = await RequestUtils.setUserGroups(context, user.mid);
    if (result != null) {
      widget.flag.changed = true;
      _reload();
    }
  }

  Future<void> _addMembers() async {
    var added = false;
    await Get.to(
      () => _AddMembersPage(tag: widget.tag, onAdded: () => added = true),
    );
    if (mounted && added) {
      widget.flag.changed = true;
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 預設分組（0）是沒有分組的人，不能直接加入。
    final canAdd = (widget.tag.tagid ?? 0) != 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tag.name ?? ''),
        actions: [
          if (canAdd)
            TextButton.icon(
              onPressed: _addMembers,
              icon: const Icon(Icons.person_add_alt, size: 20),
              label: const Text('加入成員'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              '點 UP 主可調整他所在的分組（取消勾選即移出此分組）',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
            ),
          ),
          Expanded(
            child: FollowChildPage(
              tag: _listTag,
              mid: Accounts.main.mid,
              tagid: widget.tag.tagid,
              onSelect: _onTapMember,
            ),
          ),
        ],
      ),
    );
  }
}

/// 從全部關注挑 UP 主加入 [tag]：保留他原本所在的其他分組。
class _AddMembersPage extends StatefulWidget {
  const _AddMembersPage({required this.tag, required this.onAdded});

  final MemberTagItemModel tag;

  /// 有人成功加入時呼叫。
  final VoidCallback onAdded;

  @override
  State<_AddMembersPage> createState() => _AddMembersPageState();
}

class _AddMembersPageState extends State<_AddMembersPage> {
  /// 全部關注：tagid 為 null，controller tag 為 `'${_listTag}null'`。
  static int _seq = 0;
  final _listTag = 'groupManageAdd${_seq++}_';

  final Set<int> _added = {};
  bool _busy = false;

  @override
  void dispose() {
    Get.delete<FollowChildController>(tag: '${_listTag}null');
    super.dispose();
  }

  Future<void> _onTap(UserModel user) async {
    final name = widget.tag.name ?? '';
    if (_added.contains(user.mid)) {
      SmartDialog.showToast('${user.name} 已在「$name」');
      return;
    }
    if (_busy) return;
    _busy = true;
    SmartDialog.showLoading();
    LoadingState<void>? result;
    try {
      final rel = await UserHttp.userRelation(user.mid);
      if (rel case Success(:final response)) {
        final tags = <int>{...?response.tag}
          ..remove(0)
          ..add(widget.tag.tagid!);
        result = await MemberHttp.addUsers('${user.mid}', tags.join(','));
      } else {
        result = rel;
      }
    } catch (e) {
      result = Error(e.toString());
    } finally {
      // 先關 loading 再提示，避免 dismiss 把提示一起關掉。
      await SmartDialog.dismiss();
      _busy = false;
    }
    if (result.isSuccess) {
      _added.add(user.mid);
      widget.onAdded();
      SmartDialog.showToast('已將 ${user.name} 加入「$name」');
    } else {
      result.toast();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('加入到「${widget.tag.name ?? ''}」')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              '點 UP 主即加入此分組（原本的其他分組會保留）',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
            ),
          ),
          Expanded(
            child: FollowChildPage(
              tag: _listTag,
              mid: Accounts.main.mid,
              onSelect: _onTap,
            ),
          ),
        ],
      ),
    );
  }
}
