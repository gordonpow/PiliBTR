import 'package:PiliPlus/common/widgets/zh_material.dart';
import 'package:PiliPlus/services/feedback_history.dart';
import 'package:PiliPlus/services/feedback_replies.dart';
import 'package:PiliPlus/services/feedback_status.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/utils.dart';

class FeedbackHistoryPage extends StatefulWidget {
  const FeedbackHistoryPage({super.key});

  @override
  State<FeedbackHistoryPage> createState() => _FeedbackHistoryPageState();
}

class _FeedbackHistoryPageState extends State<FeedbackHistoryPage> {
  late final List<FeedbackRecord> _records = FeedbackHistory.load();
  late Map<String, FeedbackStatus> _statuses = FeedbackStatusService.cached();

  /// issue 編號 → 留言（null 表示還沒載入或載入失敗且無快取）。
  final Map<int, List<FeedbackReply>?> _replies = {};

  /// 這次打開頁面時還沒看過的 issue，標「新」。
  final Set<int> _newIssues = {};

  @override
  void initState() {
    super.initState();
    for (final issue in FeedbackReplies.issuesOf(_records, _statuses)) {
      _replies[issue] = FeedbackReplies.cached(issue);
    }
    _refresh(force: false);
  }

  Future<void> _refresh({bool force = true}) async {
    final statuses = await FeedbackStatusService.load();
    if (!mounted) return;
    setState(() => _statuses = statuses);
    final issues = FeedbackReplies.issuesOf(_records, statuses);
    await Future.wait(
      issues.map((issue) async {
        final replies = await FeedbackReplies.fetch(issue, force: force);
        if (!mounted) return;
        setState(() {
          _replies[issue] = replies;
          if (replies != null) {
            if (FeedbackReplies.hasUnread(issue, replies)) {
              _newIssues.add(issue);
            }
            FeedbackReplies.markSeen(issue, replies);
          }
        });
      }),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _formatTime(DateTime t) =>
      '${t.year}-${_two(t.month)}-${_two(t.day)} '
      '${_two(t.hour)}:${_two(t.minute)}';

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    final theme = Theme.of(context);
    final outline = theme.colorScheme.outline;
    return Scaffold(
      appBar: AppBar(title: const Text('回報紀錄')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _records.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: 240,
                    child: Center(
                      child: Text('還沒有送出過回報', style: TextStyle(color: outline)),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  left: padding.left + 16,
                  right: padding.right + 16,
                  top: 8,
                  bottom: padding.bottom + 24,
                ),
                itemCount: _records.length,
                separatorBuilder: (_, _) => const Divider(height: 24),
                itemBuilder: (context, index) =>
                    _buildItem(theme, _records[index]),
              ),
      ),
    );
  }

  Widget _buildItem(ThemeData theme, FeedbackRecord record) {
    final outline = theme.colorScheme.outline;
    final status = _statuses[record.id.toUpperCase()];
    final note = status?.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InkWell(
              onTap: () => Utils.copyText(record.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      record.id,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.copy, size: 14, color: outline),
                  ],
                ),
              ),
            ),
            const Spacer(),
            Chip(
              label: Text(status?.kind.label ?? '已送出'),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${_formatTime(record.time)}　${record.category}',
          style: TextStyle(color: outline, fontSize: 13),
        ),
        if (record.summary.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(record.summary),
        ],
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(
            note,
            style: TextStyle(color: theme.colorScheme.primary, fontSize: 13),
          ),
        ],
        // 同一個 issue 對應多筆回報時，只在最新那筆顯示留言。
        if (status?.issue case final issue?
            when _firstRecordOf(issue) == record)
          _buildReplies(theme, issue),
      ],
    );
  }

  FeedbackRecord? _firstRecordOf(int issue) {
    for (final r in _records) {
      if (_statuses[r.id.toUpperCase()]?.issue == issue) return r;
    }
    return null;
  }

  Widget _buildReplies(ThemeData theme, int issue) {
    final colorScheme = theme.colorScheme;
    final outline = colorScheme.outline;
    final replies = _replies[issue];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '開發者回覆',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              if (_newIssues.contains(issue)) ...[
                const SizedBox(width: 6),
                Badge(
                  label: const Text('新'),
                  backgroundColor: colorScheme.error,
                ),
              ],
              const Spacer(),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(fontSize: 13),
                ),
                onPressed: () =>
                    PageUtils.launchURL(FeedbackReplies.issueUrl(issue)),
                child: Text('在 GitHub 開啟 #$issue'),
              ),
            ],
          ),
          if (replies == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '載入中或無法連線，下拉重新整理',
                style: TextStyle(color: outline, fontSize: 13),
              ),
            )
          else if (replies.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '還沒有回覆',
                style: TextStyle(color: outline, fontSize: 13),
              ),
            )
          else
            for (final r in replies)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.isDeveloper ? '開發者' : r.author}'
                      '${r.time == null ? '' : '　${_formatTime(r.time!)}'}',
                      style: TextStyle(
                        color: r.isDeveloper ? colorScheme.primary : outline,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(r.body),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
