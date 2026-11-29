任務 T-121「動態（關注）頁依關注分組篩選」已完成，以下為修改內容回報：

---

### 修改的檔案與內容簡述

1. **[lib/models/dynamics/result.dart](file:///C:/presonal_project/bilibili_bata/PiliPlus/lib/models/dynamics/result.dart#L50-L97)**
   - 在 `DynamicsDataModel.fromJson` 建構式中加入 `Set<int>? allowMids` 選擇性參數。
   - 當 `allowMids != null` 且分頁非 `DynamicsTabType.up` 時，若 item 的 `item.modules.moduleAuthor?.mid` 不在集合內，則略過（`continue`），實作本機分組成員動態過濾。

2. **[lib/http/dynamics.dart](file:///C:/presonal_project/bilibili_bata/PiliPlus/lib/http/dynamics.dart#L36-L72)**
   - 在 `DynamicsHttp.followDynamic` 方法中加入 `Set<int>? allowMids` 與 `int retryCount = 0` 參數，並將 `allowMids` 傳遞至 `DynamicsDataModel.fromJson`。
   - 限制當本機過濾導致整頁為空觸發 `loadNext` 時，自動連續翻頁遞迴次數最多為 10 頁（`retryCount >= 10`），超過時直接回傳目前結果，保留原有的 `hasMore` 與最後一頁的 `offset`，供使用者下拉滾動載入更多。

3. **[lib/pages/dynamics_tab/controller.dart](file:///C:/presonal_project/bilibili_bata/PiliPlus/lib/pages/dynamics_tab/controller.dart#L47-L54)**
   - 在 `DynamicsTabController.customGetData` 中呼叫 `DynamicsHttp.followDynamic` 時，加入傳遞 `allowMids: dynamicsType == .up ? null : dynamicsController.groupMids`，確保 UP 分頁不受分組過濾影響，其餘分頁依選定分組過濾。

4. **[lib/pages/dynamics/controller.dart](file:///C:/presonal_project/bilibili_bata/PiliPlus/lib/pages/dynamics/controller.dart#L28-L243)**
   - 新增狀態變數：`selectedGroup`（Rx，選中的分組）、`groupMids`（目前分組成員 mid 集合）、`followTagsCache`（關注分組清單快取）。
   - 新增 `queryFollowTags()`：非同步請求使用者所有關注分組並快取結果。
   - 新增 `selectGroup([int? tagid, String? name])`：
     - 若為「全部關注」（tagid 為 null），將 `selectedGroup` 與 `groupMids` 清空並重載動態分頁。
     - 若為指定分組，顯示 toast「載入分組中…」，透過 `MemberHttp.followUpGroup` 以每頁 50 筆分頁迴圈抓取該分組所有成員 mid（最多 40 頁）。若失敗則 toast 錯誤訊息並維持原分組；成功後更新 `selectedGroup` 與 `groupMids`，並通知全部／投稿／番劇／專欄四個分頁呼叫 `onReload()`。
   - 在 `onChangeAccount` 中重設快取與選中分組。

5. **[lib/pages/dynamics/view.dart](file:///C:/presonal_project/bilibili_bata/PiliPlus/lib/pages/dynamics/view.dart#L208-L350)**
   - 在 TabBar 所在 Row 的右側（`actions` 前面），以 `Obx` 依登入狀態渲染 `_GroupFilterButton`，未登入時顯示 `SizedBox.shrink()`。
   - 下拉按鈕使用 `PopupMenuButton`（來自 `zh_material.dart`），顯示分組名稱（預設「全部關注」）與向下箭頭，字型大小為 13，限制名稱最大寬度 120 且過長時顯示省略符號（ellipsis）。
   - 點開選單列出「全部關注」以及各關注分組名稱與人數（格式如 `名稱 (人數)`）。

---

### 不確定的地方
- 關注分組若無人（count 為 0）時，API 回傳的成員列表為空，此時點選該分組會顯示「載入分組中…」後過濾出空動態列表，此為符合規格的正常表現。
