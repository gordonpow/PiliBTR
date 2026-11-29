# 任務 T-121：動態（關注）頁依關注分組篩選

專案：Flutter App PiliBTR（PiliPlus 的 fork），工作目錄就是專案根目錄。

## 規則
- 只改下列檔案（必要時可新增一個 widget 檔於 `lib/pages/dynamics/widgets/`）：
  `lib/pages/dynamics/controller.dart`、`lib/pages/dynamics/view.dart`、`lib/http/dynamics.dart`、`lib/models/dynamics/result.dart`、`lib/pages/dynamics_tab/controller.dart`。
- **完全不要使用 shell／終端機工具**（包含 grep、cat、ls、find、flutter、dart、git），否則會被拒絕並中止任務。讀檔、搜尋只用檔案讀取與搜尋工具，改檔只用編輯工具。不要 commit。不要改其他檔案的格式。
- UI 文字、註解只用繁體中文（台灣用語）或英文，不可用簡體中文。
- UI 檔案 import `package:PiliPlus/common/widgets/zh_material.dart`，**絕對不要** import `package:flutter/material.dart`（App 只提供 material_ui 的 MaterialLocalizations，用錯會在執行時崩潰）。
- 完成後回報：改了哪些檔案、每個檔案改了什麼（簡述）、你不確定的地方。用繁體中文。

## 需求
動態頁目前有分頁 全部／投稿／番劇／專欄／UP（`lib/models/common/dynamic/dynamics_type.dart`）。使用者要能選一個關注分組，讓「全部」「投稿」「番劇」「專欄」分頁只顯示該分組 UP 主的動態；選「全部關注」回到原本行為。

驗收條件：
- AC-1：分頁列右側（`lib/pages/dynamics/view.dart` 約 183–206 行的 TabBar 所在 Row，`actions` 前面）有一個下拉按鈕，顯示目前分組名稱（預設「全部關注」）。點開列出「全部關注」與使用者的所有關注分組（分組名稱與人數）。
- AC-2：選擇分組後，全部／投稿／番劇／專欄分頁重新載入，只顯示該分組成員（以 `item.modules.moduleAuthor?.mid` 判斷）的動態。UP 分頁（`DynamicsTabType.up`）不受影響。
- AC-3：選「全部關注」恢復顯示全部動態。
- AC-4：分組成員正在載入時顯示 toast「載入分組中…」，載入失敗 toast 錯誤訊息並維持原分組。
- AC-5：分組成員很少時，不可無限遞迴請求：過濾後該頁為空時會自動抓下一頁（現有 `loadNext` 機制），但每次 `followDynamic` 呼叫最多連續自動翻 10 頁；超過就回傳目前結果（空列表也可，`hasMore` 保持 API 值，讓使用者往下捲再載入）。
- AC-6：未登入時不顯示下拉按鈕。選擇的分組不需要持久化（重開 App 回到全部關注）。

## 已知的程式碼位置
- 分組清單 API：`MemberHttp.followUpTags()`（`lib/http/member.dart:510-521`），回傳分組列表（看 model 的欄位：tagid、name、count）。使用範例：`lib/pages/follow/controller.dart:64`。
- 分組成員 API：`MemberHttp.followUpGroup(mid, tagid, pn, ps, orderType)`（`lib/http/member.dart:566-596`），一次一頁。使用範例：`lib/pages/follow/child/child_controller.dart:65`。要用迴圈抓完全部成員 mid（ps 用 50，抓到空頁或不足 ps 為止，最多 40 頁）。目前登入者 mid 參考 `Accounts.main.mid` 或專案中其他取得自己 mid 的寫法。
  - 注意「預設分組」（tagid 0）與「特別關注」（tagid -10）等特殊分組，照 API 回傳處理即可。
- 動態 API：`DynamicsHttp.followDynamic`（`lib/http/dynamics.dart:36-71`）：`type == up` 時送 `host_mid`，其他送 `type`。API 不支援依分組篩選，只能本機過濾。過濾後全空時 `data.loadNext == true` 會遞迴抓下一頁（:56-63）。
- 本機過濾：`DynamicsDataModel.fromJson`（`lib/models/dynamics/result.dart:50-91`）已用 `tempBannedList` 排除 mid。新增參數 `Set<int>? allowMids`：非 null 且 `type != DynamicsTabType.up` 時，mid 不在集合內就 `continue`。
- 分頁 controller：`lib/pages/dynamics_tab/controller.dart:47-53` 的 `customGetData` 傳入 `dynamicsController.hostMid`、`tempBannedList`；加傳 `allowMids: dynamicsController.groupMids`（UP 分頁時傳 null）。
- 外層 controller：`lib/pages/dynamics/controller.dart`。加入：
  - `final Rx<({int tagid, String name})?> selectedGroup`（null = 全部關注）或等效狀態。
  - `Set<int>? groupMids`。
  - `Future<void> selectGroup(tagid, name)`：抓成員 → 設定 `groupMids` → 對 all／video／pgc／article 四個分頁的 `DynamicsTabController`（`Get.find<DynamicsTabController>(tag: DynamicsTabType.x.name)`，找不到就略過，見 `controller` getter 的 try/catch 寫法）呼叫 `onReload()`。
  - 分組清單可在第一次點開下拉時才抓，抓到後快取。
- 下拉 UI 用 `PopupMenuButton`（從 zh_material 取得）即可；按鈕顯示分組名稱＋向下箭頭，字型大小 13 與 TabBar 一致，名稱過長用 ellipsis（最大寬度約 120）。
