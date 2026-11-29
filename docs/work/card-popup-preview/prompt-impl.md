# 任務 T-118／T-119：影片卡長按彈窗——下載影片、彈窗內播放預覽

專案：Flutter App PiliBTR（PiliPlus 的 fork），`C:\presonal_project\bilibili_bata\PiliPlus`。

## 規則
- 不要 commit。不要對整個 lib 跑 `dart format`（只可 format 你改的檔案）。
- 靜態分析只能用 `C:\src\flutter\bin\flutter analyze <你改的檔案...>`（不要用 PATH 上的 flutter）。
- UI 文字、註解只用繁體中文（台灣用語）或英文，不可用簡體中文。
- UI 檔案 import `package:PiliPlus/common/widgets/zh_material.dart`，**絕對不要** import `package:flutter/material.dart`（App 只提供 material_ui 的 MaterialLocalizations）。
- 完成後回報：改了哪些檔案、每項 AC 由哪段程式達成、analyze 結果、不確定的地方。用繁體中文，簡短。

## 背景
長按影片卡會開 `imageSaveDialog()`（`lib/common/widgets/image/image_save.dart:30`）：放大封面＋標題＋按鈕（稍後再看、分享、下載箭頭）。下載箭頭目前是「儲存封面圖」（`image_save.dart:121-133`，`ImageUtils.downloadImg`），使用者以為是下載影片，結果「快取與下載 → 下載」分頁沒有東西。

卡片預覽：手指碰到卡片就在封面上播放預覽（`CardPreview`，`lib/common/widgets/video_card/card_preview.dart`；`VideoPreview`／`InlineVideoPreview` 在 `lib/common/widgets/video_card/video_preview.dart`，全部預覽共用一個播放器，`VideoPreview.active` 是目前播放的卡片 item）。長按時 `CardPreview.longPress`（:41-44）先 `VideoPreview.stop(item)` 再開彈窗，所以彈窗只有靜態封面。

## 需求
- AC-1（#118）：彈窗的下載箭頭改為「下載影片」（tooltip「下載影片」），按下後關閉彈窗並開始 MP4 下載；下載出現在「快取與下載 → 下載」分頁（和影片詳情頁「下載」按鈕同一套 `VideoExport`）。「儲存封面圖」功能移除（使用者決定）。下載按鈕只在 `aid != null || bvid != null` 時顯示（番劇等只有封面的呼叫照舊不顯示）。分享／複製連結按鈕不變。
- AC-2（#118）：`VideoExport` 新增入口，例如 `static Future<void> startFromCard({int? aid, String? bvid, int? cid, String? title, String? cover})`：
  - 沿用 `start()` 的檢查（`current.value != null` 時 toast；`_requestPermission()`）。
  - 沒有 cid 時用 `SearchHttp.ab2cWithDimension(aid:, bvid:)` 取得（寫法參考 `video_preview.dart:246-272` 的 `_fetchSource`）。
  - 用 `PlayUrlCache.get(bvid:, cid:, params: await PlayUrlCache.defaultParams())` 取 dash；影片選 **使用者預設畫質**以內最高的（找專案的預設畫質設定，例如 `Pref.defaultVideoQa` 或影片頁選畫質的邏輯；找不到就選最高 id），音訊選最高 bandwidth。網址用 `VideoUtils.getCdnUrl(x.playUrls)`／`VideoUtils.getCdnUrl(x.playUrls, isAudio: true)`（同 `lib/pages/video/controller.dart:797,805`）。
  - 取得過程 toast「正在取得影片…」，失敗 toast 原因。
  - 把 `start()`（`lib/services/download/video_export.dart:160-201`）從建立 `ExportTask` 之後的部分抽成共用私有函式，兩個入口共用；`start()` 行為不可改變。
- AC-3（#119）：長按卡片開彈窗時，彈窗的封面位置播放該影片預覽（和卡片上的預覽同一套 `InlineVideoPreview`，可用它原本的靜音／進度等控制），彈窗關閉時預覽停止。預覽設定關閉（`VideoPreview.enabled == false`）或卡片 `canPreview == false` 時維持靜態封面。
  - 做法：`imageSaveDialog` 新增可選參數 `CardPreview? preview`；`CardPreview.longPress` 不再先 stop（改由彈窗接手）；呼叫端 `lib/common/widgets/video_card/video_card_h.dart:44`、`lib/common/widgets/video_card/video_card_v.dart:100`（以及 `video_card_h.dart` 其他 `longPress` 用法、`vertical_video_card_frame.dart`）把 `preview` 傳進彈窗。用 grep 找其他 `preview.longPress(`／`longPressOr(` 的呼叫端，同樣處理；只開彈窗、沒有 CardPreview 的卡片不用改。
  - 彈窗的封面區域：`Stack(NetworkImgLayer, preview.overlay(radius: 上方圓角))`；`_ImageDecoration.hitTest`（`image_save.dart:186-188`）目前只接受圖片下方的點擊，有預覽時要讓預覽區也能點（控制列可操作）。
  - **生命週期陷阱（必須處理）**：
    1. 卡片本身的 `preview.overlay()` 也在聽 `VideoPreview.active == item`。若彈窗用同一個 item，卡片與彈窗會同時掛兩個 `InlineVideoPreview`，共用一個播放器會互搶。先讀 `InlineVideoPreview` 的 initState／dispose（`video_preview.dart:302` 起，dispose 約 398-409 會 stop）確認行為，再選擇解法，例如：新增 `static final popupItem = ValueNotifier<Object?>(null)`，卡片 overlay 在 `popupItem == item` 時不顯示；或其他能保證同時只掛一個的方式。
    2. 相關影片頁 `lib/pages/video/related/view.dart:68-83` 依「`VideoPreview.active` 是否為本列表的 item」決定暫停／恢復主播放器。彈窗播放時主播放器仍要暫停、關閉後恢復，所以 `active` 必須仍是卡片原本的 item（不要換成新的 key）。
    3. 彈窗關閉（返回鍵、點外面、按按鈕後 `Get.back()`）都要停止預覽，且只停自己的 item（`VideoPreview.stop(item)`），不可誤停別張卡。
    4. 長按當下預覽可能已經在卡片上播放（碰到即預覽）：交給彈窗時，最好接續目前位置不要重新開始（看 `VideoPreview.progressOf`／`_progress` 機制，若太複雜可重新開始，在回報說明）。
