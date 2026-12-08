import 'package:PiliPlus/http/video.dart';
import 'package:PiliPlus/pages/rcmd/controller.dart';
import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/setting/widgets/select_dialog.dart';
import 'package:PiliPlus/utils/recommend_filter.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:PiliPlus/common/widgets/zh_material.dart' hide StatefulBuilder;

const _visiblePreloadLabels = ['關閉', '僅 Wi-Fi', '一律'];

Future<void> _showVisiblePreloadDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: '預載入畫面上的影片',
      value: Pref.visiblePreloadMode,
      values: [
        for (var i = 0; i < _visiblePreloadLabels.length; i++)
          (i, _visiblePreloadLabels[i]),
      ],
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.visiblePreloadMode, res);
    setState();
  }
}

const _warmLevelLabels = ['只取播放網址', '夠用（約 1 秒）', '完整（約 3 秒）'];

Future<void> _showWarmLevelDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: '預熱程度',
      value: Pref.visibleWarmLevel,
      values: [
        for (var i = 0; i < _warmLevelLabels.length; i++)
          (i, _warmLevelLabels[i]),
      ],
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.visibleWarmLevel, res);
    setState();
  }
}

const _preloadConcurrencyValues = [0, 2, 4, 6, 8];

String _preloadConcurrencyLabel(int v) => v == 0 ? '不限制' : '$v';

Future<void> _showPreloadConcurrencyDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<int>(
    context: context,
    builder: (context) => SelectDialog<int>(
      title: '同時預載影片數',
      value: Pref.visiblePreloadConcurrency,
      values: [
        for (final v in _preloadConcurrencyValues)
          (v, _preloadConcurrencyLabel(v)),
      ],
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.visiblePreloadConcurrency, res);
    setState();
  }
}

List<SettingsModel> get recommendSettings => [
  NormalModel(
    title: '預載入畫面上的影片',
    leading: const Icon(Icons.downloading_outlined),
    getSubtitle: () =>
        '當前：${_visiblePreloadLabels[Pref.visiblePreloadMode.clamp(0, 2)]}（停止捲動後預先準備畫面上所有影片，會多用流量）',
    onTap: _showVisiblePreloadDialog,
  ),
  NormalModel(
    title: '預熱程度',
    leading: const Icon(Icons.tune_outlined),
    getSubtitle: () =>
        '當前：${_warmLevelLabels[Pref.visibleWarmLevel.clamp(0, 2)]}（預先下載畫面上影片的開頭；越多起播越快、越耗流量。只取播放網址最省，完整最快）',
    onTap: _showWarmLevelDialog,
  ),
  NormalModel(
    title: '同時預載影片數',
    leading: const Icon(Icons.speed_outlined),
    getSubtitle: () =>
        '當前：${_preloadConcurrencyLabel(Pref.visiblePreloadConcurrency)}（同時預先準備的影片數；數字越小越省流量與請求）',
    onTap: _showPreloadConcurrencyDialog,
  ),
  const SwitchModel(
    title: '首頁使用app端推薦',
    subtitle: '若web端推薦不太符合預期，可嘗試切換至app端推薦',
    leading: Icon(Icons.model_training_outlined),
    setKey: SettingBoxKey.appRcmd,
    defaultVal: true,
    needReboot: true,
  ),
  const SwitchModel(
    title: '影片卡片預覽',
    subtitle: '手指碰到影片或直播卡片就直接在卡片上預覽（預設靜音），滑動時跟著手指換卡；關閉後所有清單都不預覽',
    leading: Icon(Icons.preview_outlined),
    setKey: SettingBoxKey.videoCardPreview,
    defaultVal: true,
  ),
  const SwitchModel(
    title: '預覽顯示彈幕',
    subtitle: '影片預覽（卡片與長按彈窗）依播放位置顯示彈幕；預覽上的彈幕按鈕也能切換',
    leading: Icon(Icons.comment_outlined),
    setKey: SettingBoxKey.videoPreviewDanmaku,
    defaultVal: true,
  ),
  SwitchModel(
    title: '保留首頁推薦重新整理',
    subtitle: '下拉重新整理時保留上次內容',
    leading: const Icon(Icons.refresh),
    setKey: SettingBoxKey.enableSaveLastData,
    defaultVal: true,
    onChanged: (value) {
      try {
        Get.find<RcmdController>()
          ..enableSaveLastData = value
          ..lastRefreshAt = null;
      } catch (e) {
        if (kDebugMode) debugPrint('$e');
      }
    },
  ),
  SwitchModel(
    title: '顯示上次看到位置提示',
    subtitle: '保留上次推薦時，在上次重新整理位置顯示提示',
    leading: const Icon(Icons.tips_and_updates_outlined),
    setKey: SettingBoxKey.savedRcmdTip,
    defaultVal: false,
    onChanged: (value) {
      try {
        Get.find<RcmdController>()
          ..savedRcmdTip = value
          ..lastRefreshAt = null;
      } catch (e) {
        if (kDebugMode) debugPrint('$e');
      }
    },
  ),
  getVideoFilterSelectModel(
    title: '點贊率',
    suffix: '%',
    key: SettingBoxKey.minLikeRatioForRecommend,
    values: [0, 1, 2, 3, 4],
    onChanged: (value) => RecommendFilter.minLikeRatioForRecommend = value,
    filterScope: 'Web推薦、熱門、分區',
  ),
  getBanWordModel(
    title: '標題關鍵詞過濾',
    key: SettingBoxKey.banWordForRecommend,
    onChanged: (value) {
      RecommendFilter.rcmdRegExp = value;
      RecommendFilter.enableFilter = value.pattern.isNotEmpty;
    },
    banScope: '推薦、熱門、分區、相關影片',
  ),
  getBanWordModel(
    title: '分區關鍵詞過濾',
    key: SettingBoxKey.banWordForZone,
    onChanged: (value) {
      VideoHttp.zoneRegExp = value;
      VideoHttp.enableFilter = value.pattern.isNotEmpty;
    },
    banScope: 'App推薦、熱門、分區',
  ),
  getVideoFilterSelectModel(
    title: '影片時長',
    suffix: 's',
    key: SettingBoxKey.minDurationForRcmd,
    values: [0, 30, 60, 90, 120],
    onChanged: (value) => RecommendFilter.minDurationForRcmd = value,
    filterScope: '推薦、相關影片',
  ),
  getVideoFilterSelectModel(
    title: '播放量',
    key: SettingBoxKey.minPlayForRcmd,
    values: [0, 50, 100, 500, 1000],
    onChanged: (value) => RecommendFilter.minPlayForRcmd = value,
    filterScope: '推薦、熱門、分區、相關影片',
  ),
  SwitchModel(
    title: '已關注UP豁免推薦過濾',
    subtitle: '推薦中已關注使用者釋出的內容不會被過濾',
    leading: const Icon(Icons.favorite_border_outlined),
    setKey: SettingBoxKey.exemptFilterForFollowed,
    defaultVal: true,
    onChanged: (value) => RecommendFilter.exemptFilterForFollowed = value,
  ),
  SwitchModel(
    title: '過濾器也應用於詳情頁相關影片',
    subtitle: '其它（如熱門影片、搜尋等）均不受過濾器影響，無法豁免相關影片中的已關注UP',
    leading: const Icon(Icons.explore_outlined),
    setKey: SettingBoxKey.applyFilterToRelatedVideos,
    defaultVal: true,
    onChanged: (value) => RecommendFilter.applyFilterToRelatedVideos = value,
  ),
];
