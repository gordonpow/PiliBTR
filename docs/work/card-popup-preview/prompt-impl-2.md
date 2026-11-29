# 任務：影片卡預覽——彈窗內左右滑快進、預覽顯示彈幕

專案：Flutter App PiliBTR（PiliPlus 的 fork），`C:\presonal_project\bilibili_bata\PiliPlus`。

## 規則
- 不要 commit。只可 `dart format` 你改的檔案。
- 靜態分析只能用 `C:\src\flutter\bin\flutter analyze <你改的檔案...>`（不要用 PATH 上的 flutter）。
- UI 文字、註解只用繁體中文（台灣用語）或英文，不可用簡體中文。
- UI 檔案 import `package:PiliPlus/common/widgets/zh_material.dart`，**絕對不要** import `package:flutter/material.dart`。
- 其他人同時在改：`lib/services/download/video_export.dart`、`lib/plugin/pl_player/controller.dart`、`lib/pages/video/view.dart`。不要動這些檔案。
- 完成後回報：改了哪些檔案、每項 AC 由哪段程式達成、analyze 結果、不確定的地方。繁體中文，簡短。

## 背景
影片卡預覽：`lib/common/widgets/video_card/video_preview.dart`（`VideoPreview`、`InlineVideoPreview`，全部預覽共用一個 mpv 播放器；已有靜音、CC 字幕按鈕、進度條，`VideoPreview.subtitle` 是字幕設定的範例）與 `card_preview.dart`（`CardPreview.overlay(inPopup:)`）。剛完成的改動：長按卡片開 `imageSaveDialog`（`lib/common/widgets/image/image_save.dart`），彈窗封面位置用 `pv.overlay(inPopup: true)` 播放預覽；`VideoPreview.popupItem` 讓卡片本身不同時掛第二個預覽。請先讀這三個檔案。

清單中的卡片預覽：手指在列表上滑動會切換預覽的卡片（`swipe_preview.dart` 的 `SwipePreviewDetector`），所以卡片上的預覽**不能**加水平拖動手勢，會和列表滑動、換卡衝突。

## 需求
- AC-1：彈窗內的預覽（`inPopup == true`）可以左右滑動快進／快退，操作方式和主播放器一樣：
  - 水平拖動時暫停更新、顯示目標時間（例如畫面中央「01:23 / 05:40」膠囊），放開後 seek 到該位置繼續播放。
  - 位移比例參考主播放器 `lib/plugin/pl_player/view/view.dart` 的 `_onHorizontalDragUpdate`（約 1046-1065 行，`sliderScale * dx / maxWidth`；讀 `PlPlayerController.sliderScale` 的定義，預覽可直接用「拖滿預覽寬度 = 影片長度的 1/3（至少 60 秒、最多 影片長度）」之類的簡單規則，選一個並在回報說明）。
  - 垂直方向的拖動不攔截（彈窗本身沒有垂直手勢需求，但不要吃掉點擊：點一下仍可切換靜音等原有按鈕）。
  - 卡片上（非彈窗）的預覽行為完全不變。
- AC-2：預覽預設顯示彈幕，使用者可關閉：
  - 新增設定 `SettingBoxKey.videoPreviewDanmaku`（預設 true），在預覽上加一個彈幕開關按鈕（放在靜音／CC 按鈕旁，圖示參考主播放器彈幕開關），切換即時生效並寫回設定；設定頁「首頁推薦」中預覽相關設定旁（`lib/pages/setting/models/recommend_settings.dart:88` 附近）也加一個開關「預覽顯示彈幕」。
  - 彈幕來源與繪製沿用主播放器的實作：找出主播放器怎麼取彈幕分段（protobuf `seg.so`，例如 `lib/http/danmaku.dart`、`lib/pages/danmaku/controller.dart` 的 `PlDanmakuController`）與怎麼繪製（`canvas_danmaku` 的 `DanmakuScreen`，見 `lib/pages/danmaku/view.dart`）。預覽只需依目前播放位置顯示對應時間的彈幕；位置跳動（seek、換卡）時清空畫面重新開始。彈幕字型與透明度用主播放器的使用者設定即可，字型可縮小（預覽畫面小，例如主播放器字型的 0.6 倍）。
  - 卡片上與彈窗內的預覽都顯示（都依同一個設定）。
  - 效能：清單捲動時不可明顯掉幀；彈幕分段只抓目前播放位置所在的那一段（6 分鐘一段），換卡時取消或忽略舊請求的結果；預覽 dispose 時釋放彈幕 controller。
- AC-3：analyze 你改的檔案無 error／warning。
