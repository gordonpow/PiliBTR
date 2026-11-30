import 'dart:async';
import 'dart:convert';

import 'package:PiliPlus/common/constants.dart';
import 'package:PiliPlus/services/feedback_history.dart';
import 'package:PiliPlus/services/feedback_status.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// GitHub issue 上的一則留言。
class FeedbackReply {
  final int id;
  final String author;
  final DateTime? time;
  final String body;

  /// 留言者是 repo 擁有者或協作者（開發者的回覆）。
  final bool isDeveloper;

  const FeedbackReply({
    required this.id,
    required this.author,
    required this.time,
    required this.body,
    required this.isDeveloper,
  });
}

const _kRepoApi = 'https://api.github.com/repos/gordonpow/PiliBTR';
const _kDeveloperAssociations = {'OWNER', 'MEMBER', 'COLLABORATOR'};

/// 解析 GitHub `issues/{n}/comments` 的回應；格式錯誤回 null。
List<FeedbackReply>? tryDecodeFeedbackReplies(String raw) {
  try {
    final list = jsonDecode(raw);
    if (list is! List) return null;
    final out = <FeedbackReply>[];
    for (final e in list) {
      if (e is! Map) continue;
      final id = e['id'];
      final body = e['body'];
      if (id is! int || body is! String) continue;
      final user = e['user'];
      final author = user is Map && user['login'] is String
          ? user['login'] as String
          : '';
      out.add(
        FeedbackReply(
          id: id,
          author: author,
          time: DateTime.tryParse('${e['created_at']}')?.toLocal(),
          body: body.trim(),
          isDeveloper: _kDeveloperAssociations.contains(
            e['author_association'],
          ),
        ),
      );
    }
    return out;
  } catch (_) {
    return null;
  }
}

/// 回報對應的 GitHub issue 留言：下載、快取、未讀紅點。
abstract final class FeedbackReplies {
  /// 有未讀開發者回覆的 issue 編號；「我的」頁與回報紀錄用它顯示紅點。
  static final RxSet<int> unreadIssues = <int>{}.obs;

  static DateTime? _lastCheck;
  static const _checkInterval = Duration(minutes: 30);

  static String issueUrl(int issue) =>
      '${Constants.sourceCodeUrl}/issues/$issue';

  /// 啟動時呼叫：有回報紀錄且狀態檔有對應 issue 時，檢查有沒有新回覆。
  /// 任何失敗都不拋例外。
  static Future<void> check({bool force = false}) async {
    try {
      final now = DateTime.now();
      if (!force &&
          _lastCheck != null &&
          now.difference(_lastCheck!) < _checkInterval) {
        return;
      }
      _lastCheck = now;
      final records = FeedbackHistory.load();
      if (records.isEmpty) {
        unreadIssues.clear();
        return;
      }
      final statuses = await FeedbackStatusService.load();
      final issues = issuesOf(records, statuses);
      unreadIssues.removeWhere((i) => !issues.contains(i));
      _prune(issues);
      if (issues.isEmpty) return;
      // 先用快取算紅點，網路失敗或額度用完時仍正確。
      for (final issue in issues) {
        if (cached(issue) case final replies?) _updateUnread(issue, replies);
      }
      var anyOk = false;
      for (final issue in issues) {
        if (_rateLimitedUntil case final until? when now.isBefore(until)) {
          break;
        }
        if (await _download(issue) != null) anyOk = true;
      }
      // 全部失敗時不鎖 30 分鐘，下次回前景再試。
      if (!anyOk) _lastCheck = null;
    } catch (e) {
      debugPrint('回報回覆：檢查失敗 ${e.runtimeType}');
    }
  }

  /// 本機回報紀錄對應的 issue 編號（去重）。
  static Set<int> issuesOf(
    List<FeedbackRecord> records,
    Map<String, FeedbackStatus> statuses,
  ) => {
    for (final r in records) ?statuses[r.id.toUpperCase()]?.issue,
  };

  /// 取得 issue 留言：[force] 為 false 且 5 分鐘內抓過時直接用快取；
  /// 下載失敗時回快取（沒有快取回 null）。
  static Future<List<FeedbackReply>?> fetch(
    int issue, {
    bool force = false,
  }) async {
    final last = _fetchedAt[issue];
    final limited =
        _rateLimitedUntil != null &&
        DateTime.now().isBefore(_rateLimitedUntil!);
    if (limited ||
        (!force &&
            last != null &&
            DateTime.now().difference(last) < _pageCacheTtl)) {
      if (cached(issue) case final replies?) return replies;
      if (limited) return null;
    }
    return await _download(issue) ?? cached(issue);
  }

  static final Map<int, DateTime> _fetchedAt = {};
  static const _pageCacheTtl = Duration(minutes: 5);

  /// 收到 403/429（未登入額度用完）後到這個時間前不再打 API。
  static DateTime? _rateLimitedUntil;

  /// 下載成功回留言並更新快取與紅點；失敗回 null。
  static Future<List<FeedbackReply>?> _download(int issue) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        validateStatus: (_) => true,
        responseType: ResponseType.plain,
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'PiliBTR',
        },
      ),
    );
    try {
      final res = await dio
          .get<String>('$_kRepoApi/issues/$issue/comments?per_page=100')
          .timeout(const Duration(seconds: 10));
      final code = res.statusCode ?? 0;
      if (code == 200) {
        final replies = tryDecodeFeedbackReplies(res.data ?? '');
        if (replies != null) {
          _fetchedAt[issue] = DateTime.now();
          _putCache(issue, replies);
          _updateUnread(issue, replies);
          return replies;
        }
      } else {
        if (code == 403 || code == 429) {
          final reset = int.tryParse(
            res.headers.value('x-ratelimit-reset') ?? '',
          );
          _rateLimitedUntil = reset != null
              ? DateTime.fromMillisecondsSinceEpoch(reset * 1000)
              : DateTime.now().add(const Duration(minutes: 30));
        }
        debugPrint('回報回覆：HTTP $code，改用快取');
      }
    } catch (e) {
      debugPrint('回報回覆：下載失敗 ${e.runtimeType}，改用快取');
    } finally {
      dio.close();
    }
    return null;
  }

  static List<FeedbackReply>? cached(int issue) {
    final raw = _readMap(SettingBoxKey.feedbackReplyCache)['$issue'];
    return raw is String ? tryDecodeFeedbackReplies(raw) : null;
  }

  /// 使用者已看過 [issue] 目前的回覆。
  static void markSeen(int issue, List<FeedbackReply> replies) {
    final latest = _latestDeveloperId(replies);
    if (latest != null) {
      final seen = _readMap(SettingBoxKey.feedbackReplySeen);
      final old = seen['$issue'];
      if (old is! int || latest > old) {
        seen['$issue'] = latest;
        _writeMap(SettingBoxKey.feedbackReplySeen, seen);
      }
    }
    unreadIssues.remove(issue);
  }

  static bool hasUnread(int issue, List<FeedbackReply> replies) {
    final latest = _latestDeveloperId(replies);
    if (latest == null) return false;
    final seen = _readMap(SettingBoxKey.feedbackReplySeen)['$issue'];
    return seen is! int || latest > seen;
  }

  static int? _latestDeveloperId(List<FeedbackReply> replies) {
    int? latest;
    for (final r in replies) {
      if (r.isDeveloper && (latest == null || r.id > latest)) latest = r.id;
    }
    return latest;
  }

  static void _updateUnread(int issue, List<FeedbackReply> replies) {
    if (hasUnread(issue, replies)) {
      unreadIssues.add(issue);
    } else {
      unreadIssues.remove(issue);
    }
  }

  /// 只存需要的欄位（格式與 GitHub 回應相容，可用同一個解析器讀回）。
  static void _putCache(int issue, List<FeedbackReply> replies) {
    final slim = jsonEncode([
      for (final r in replies)
        {
          'id': r.id,
          'user': {'login': r.author},
          'author_association': r.isDeveloper ? 'OWNER' : 'NONE',
          'created_at': r.time?.toUtc().toIso8601String(),
          'body': r.body,
        },
    ]);
    final map = _readMap(SettingBoxKey.feedbackReplyCache)..['$issue'] = slim;
    _writeMap(SettingBoxKey.feedbackReplyCache, map);
  }

  /// 移除已不在回報紀錄中的 issue 的快取與已讀紀錄。
  static void _prune(Set<int> issues) {
    for (final key in [
      SettingBoxKey.feedbackReplyCache,
      SettingBoxKey.feedbackReplySeen,
    ]) {
      final map = _readMap(key);
      final before = map.length;
      map.removeWhere((k, _) => !issues.contains(int.tryParse(k)));
      if (map.length != before) _writeMap(key, map);
    }
  }

  static Map<String, dynamic> _readMap(String key) {
    try {
      final raw = GStorage.setting.get(key);
      if (raw is String) {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) return map;
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  static void _writeMap(String key, Map<String, dynamic> map) {
    try {
      GStorage.setting.put(key, jsonEncode(map));
    } catch (e) {
      debugPrint('回報回覆：寫入失敗 ${e.runtimeType}');
    }
  }
}
