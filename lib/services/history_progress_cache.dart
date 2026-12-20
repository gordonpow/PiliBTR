import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/user.dart';
import 'package:PiliPlus/models_new/history/data.dart';
import 'package:PiliPlus/models_new/space/space_archive/history.dart';
import 'package:PiliPlus/models_new/space/space_archive/item.dart';
import 'package:PiliPlus/utils/accounts.dart';

/// Watch progress of the recently watched videos, by bvid, from the watch
/// history (`x/web-interface/history/cursor`, works with a cookie login).
///
/// The space archive API returns `history` only for an access_key login.
/// The space video lists use this cache to show the progress bar for the
/// other logins too. Videos watched before the newest [_maxItems] history
/// entries show no progress.
abstract final class HistoryProgressCache {
  /// History entries read per load.
  static const int _maxItems = 100;
  static const int _pageSize = 30;

  /// A load older than this is read again.
  static const Duration _maxAge = Duration(minutes: 2);

  static final Map<String, ({int progress, int duration})> _byBvid = {};
  static DateTime? _loadedAt;

  /// The account the cache was loaded for.
  static int? _mid;

  static int? get _currentMid {
    final account = Accounts.history;
    if (!account.isLogin) return null;
    try {
      return account.mid;
    } catch (_) {
      return null;
    }
  }

  /// Longest wait for a load, so the list does not wait long for it.
  static const Duration _timeout = Duration(seconds: 3);
  static Future<void>? _loading;

  /// Loads the history when the cache is empty, old, or of another
  /// account. Waits at most [_timeout]; the load goes on after it. Never
  /// throws.
  static Future<void> ensureLoaded() {
    final mid = _currentMid;
    if (mid != _mid) {
      _byBvid.clear();
      _loadedAt = null;
      _mid = mid;
    }
    if (mid == null) return Future.value();
    final loadedAt = _loadedAt;
    if (loadedAt != null && DateTime.now().difference(loadedAt) < _maxAge) {
      return Future.value();
    }
    final loading = _loading ??= _load(mid).whenComplete(() => _loading = null);
    return loading.timeout(_timeout, onTimeout: () {});
  }

  static Future<void> _load(int mid) async {
    final result = <String, ({int progress, int duration})>{};
    int? max;
    int? viewAt;
    try {
      // Pages, not found items: entries without progress must not make it
      // read the whole history.
      for (var page = 0; page * _pageSize < _maxItems; page++) {
        final res = await UserHttp.historyList(
          type: 'archive',
          max: max,
          viewAt: viewAt,
          ps: _pageSize,
        );
        if (res is! Success<HistoryData>) break;
        final list = res.response.list;
        if (list == null || list.isEmpty) break;
        for (final item in list) {
          final bvid = item.history.bvid;
          final progress = item.progress;
          final duration = item.duration;
          if (bvid == null ||
              bvid.isEmpty ||
              progress == null ||
              progress == 0 ||
              duration == null ||
              duration <= 0) {
            continue;
          }
          // -1: watched to the end.
          result.putIfAbsent(
            bvid,
            () => (
              progress: progress == -1 ? duration : progress,
              duration: duration,
            ),
          );
        }
        if (list.length < _pageSize) break;
        final last = list.last;
        max = last.history.oid;
        viewAt = last.viewAt;
        if (max == null || viewAt == null) break;
      }
    } catch (_) {
      // Failed: do not ask again at once.
      if (_mid == mid) _loadedAt = DateTime.now();
      return;
    }
    if (_mid != mid) return;
    _byBvid
      ..clear()
      ..addAll(result);
    _loadedAt = DateTime.now();
  }

  /// Sets [SpaceArchiveItem.history] from the cache on the items that have
  /// none.
  static void fill(Iterable<SpaceArchiveItem>? items) {
    if (items == null || _byBvid.isEmpty || _currentMid != _mid) return;
    for (final item in items) {
      item.history ??= lookup(item.bvid);
    }
  }

  /// The cached progress of [bvid], or null when it is not in the cache or
  /// the cache is of another account.
  static History? lookup(String? bvid) {
    if (bvid == null || _currentMid != _mid) return null;
    final cached = _byBvid[bvid];
    if (cached == null) return null;
    return History(progress: cached.progress, duration: cached.duration);
  }
}
