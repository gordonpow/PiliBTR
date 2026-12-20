# PiliBTR 專案紀錄

最後更新：2026-11-06

本檔記錄專案介紹、新增功能與開發對話紀錄。每次對話結束或功能完成時更新。

## 1. 專案介紹

- **名稱**：PiliBTR
- **性質**：第三方 Bilibili Android 用戶端，基於 [PiliPlus](https://github.com/bggRGjQaUbCoE/PiliPlus)（Flutter，GPL v3）修改。
- **Repo**：https://github.com/gordonpow/PiliBTR（remote 名稱 `pilibtr`，分支 `main`）
- **核心目標**：把「線程撕裂者」（Bilibili Thread Ripper，BTR）的多 CDN 並行下載移植到手機。Bilibili 一次只從一個 CDN 節點用一條連線抓資料，節點慢時影片會卡頓（海外更明顯）。BTR 把資料切成小塊，同時交給多個 CDN 節點下載。
- **參考**：[Bilibili-thread-ripper-desktop](https://github.com/MrTangLuyao/Bilibili-thread-ripper-desktop)（MIT，只支援 Windows）
- **技術**：Flutter 3.47.9、Dart、GetX、Hive、mpv（media_kit）
- **本機路徑**：`C:\presonal_project\bilibili_bata\PiliPlus`
- **版本**：目前發布到 `v2.2.0-btr.9`；下一版為 `btr.10`

### 架構重點

| 模組 | 檔案 | 說明 |
|---|---|---|
| 播放加速 | `lib/services/download/btr_proxy.dart` | 127.0.0.1 本機 HTTP 代理，把播放器的 Range 請求切塊，多節點並行下載後依序交回 |
| 下載加速 | `lib/services/download/download_manager.dart` | 離線快取分塊並行下載，`.btr` 進度檔支援續傳 |
| 節點池 | `lib/services/download/btr_cdn.dart` | 測速、停用壞節點、依「速度 ÷ 進行中請求數」選節點 |
| 設定 | `lib/services/download/btr_config.dart` | CDN 模式（大陸、海外、自訂）、線程數 |
| 繁簡轉換 | `lib/utils/zh_convert.dart` | 顯示時轉換文字（OpenCC 字典），不改資料 |

## 2. 新增功能

### 已發布（已 commit 並推送）

| Commit | 功能 |
|---|---|
| `370c05388` | 掃描 QR code 偶爾黑屏：自行排隊停止／啟動相機，點畫面可重新啟動 |
| `a7e8338d4` | 錯誤／建議回報，經 Apps Script 寄到開發者信箱 |
| `ee58a912d` | 快取與下載彈窗播放器可播放、全螢幕與全螢幕手勢（同主播放器） |
| `365c23c56` | BTR 多 CDN 加速：播放與下載 |
| `2247ef887` | App 改名 PiliBTR、新圖示、介面改繁體中文 |
| `1b67ba74e` | 離開影片頁時的 App 內迷你播放器；修正台灣用語與卡片溢出 |
| `2eb38f372` | 往左下或右下斜滑把影片縮成迷你播放器；預設開啟自動播放 |
| `c822d21f9` | 迷你播放器飛入動畫、邊緣吸附、大小設定（大、中、小） |
| `d6a0d2aa9` | 斜滑時視窗跟著手指縮小 |
| `5cfc01bb9` | 修正登入後首頁推薦仍為遊客內容 |
| `0a6b14aa3` | 首頁影片卡片長按預覽（進度條、CC 字幕開關、點進去接著播） |
| `5d6ff0445` | 迷你播放器改為吸附四個角落，旋轉後保持同一角落 |
| `e307f8c07` | 修正預覽與影片頁載入時的黑畫面 |
| `18355d26a` | 預設關閉首頁「上次看到這裡」提示 |
| `cdb84d2b2` | 首頁與底欄改為 bilibili App 風格（首頁、關注、訊息、我的） |
| `87602878e` | 改善斜滑縮小手勢（依速度判定）與迷你播放器放大時沿用快取 |
| `7b525b328` | 修正關注頁排版 |
| `14eed55f4` | 更新設定與 App 內安裝更新（自動或手動檢查、紅點提示） |
| `5cdad3184` | 影片「下載」按鈕，直接存成 MP4（可設定路徑，預設 Download） |
| `d97751deb` | 「我的」頁在收藏上方顯示觀看紀錄 |
| `19cbe1053` | 首頁滑動時預覽手指下的影片 |
| `7083fbca4` | 修正迷你播放器與底欄之間的空隙 |
| `1772e6b4a` | 斜滑縮小後回到第一個影片頁之前的頁面 |
| `df933f262` | 自動檢查更新的間隔設定（預設 24 小時，開啟 App 時也檢查） |
| `eb9722c5c` | README 只保留 PiliBTR 說明並加入網速比較 |
| `5490e777b` | 影片列表統一使用直式卡片 |
| `bf85b4d00` | 影片卡片排數設定（直向、橫向分開設定） |
| `545c2cc78` | 繁簡切換、速度滑桿、CDN 設定改版、重啟提示、登入地區碼 |
| `0c3a91d74` | 全螢幕三區手勢、子母畫面、小視窗雙指縮放、背景播放預設開、橫向頁面、旋轉偵測、「屏」改「螢幕」 |
| `84740e6b4` | 設定改為樹狀分類、設定搜尋紀錄 |

發布：v2.2.0-btr.10（2026-11-07）包含以上三項。

| `b460a435d` | 快取與下載管理器、播放彈窗、MP4 暫停續傳、全域網速單位、自動連播倒數、CDN 狀態、CDN 依系統語言、倍速 ± 按鈕、選單精簡、載入相關預設開啟、相關推薦直式卡片與橫向排數、橫向退出全螢幕分欄、多項修正 |

發布：v2.2.0-btr.11（2026-11-07）。

| `6871e45f2` | 豎屏模式、全部影片卡片預覽、直播預覽與直播小視窗、直播／番劇／影視排數依設定 |

發布：v2.2.0-btr.12（2026-11-07）。

| `333d62559` | 豎屏模式預載下一部（雙播放器、使用 story feed 播放網址）；出錯重試從原位置繼續（F-1） |
| `6c6e27f1e` | 關閉縮小視窗時，全螢幕往下滑改為退出全螢幕 |

發布：v2.2.0-btr.13（2026-11-07）。功能待使用者實機測試。

| `436547e3c` | 豎屏預載 3 部（4 個播放器）、預取網址、畫質依 Wi-Fi／行動網路設定、AVC 退路、網址過期重取 |

發布：v2.2.0-btr.14（2026-11-07）。尚未驗證，待使用者實機測試。

| `b4a917e3d` | 推薦卡片 `track_id` 點擊歸因、App 版心跳 `/x/report/heartbeat/mobile`、推薦請求統一 HD 身分與 fp／session_id |

發布：v2.2.0-btr.15（2026-11-07）。模擬器實測 App 心跳 START／END 皆 code 0；推薦是否變準待使用者長期觀察。

| `9460b0b51` | 「我的」頁掃描 QR code：電視／盒子登入確認、網頁版登入（WebView）、相簿選圖、其他網址開啟 |
| `69936f5bd` | 冷啟動開場動畫（可在設定關閉、點擊跳過） |

| `a865920a5` | 還原被版本號腳本清空的 `lib/btr_version.dart` |

發布：v2.2.0-btr.16（2026-11-08，tag 指向 `a865920a5`）。尚未驗證，待使用者實機測試。

| `58f3c8744` | 啟動畫面與開場動畫一律黑底 |
| `8323c992e` | 預覽聲音開關在所有預覽間同步 |
| `b59b9b9a1` | 快速開播：BTR 平行試連／開頭串流／hedge／全域節點統計、BTR 失敗改原始網址重試、可見卡片預取 playurl、tap-down 預熱開頭、首播 1080P |

發布：v2.2.1（2026-11-08，版本命名改為不加 btr 序號；pubspec 2.2.1+2）。模擬器開播中位數 698 ms；待使用者實機測試。

| `a613de0fc` | 預載入畫面上所有影片卡（設定可選，預設一律）、預熱保留上限依畫面卡片數 |

發布：v2.2.2（2026-11-08，pubspec 2.2.2+3）。待使用者實機測試。

| `1eedfcb15` | CDN 狀態面板改標「目前下載」並說明節點速度為歷史平均 |
| `74cfe53bd` | 捲動中持續預載畫面上的影片、設定「同時預載影片數」（預設不限制） |

發布：v2.2.3（2026-11-08，pubspec 2.2.3+4）。待使用者實機測試。

| `71abd606c` | 掃描 QR code 後相機黑屏且沒反應（不在 onDetect 中 await stop、攔截例外） |
| `6f374fec5` | 英文介面（語言包 i18n/en.json，切換時下載）、字幕翻譯（B 站英文字幕優先，ML Kit 離線／DeepL／Google Cloud）、彈幕翻譯（離線） |
| `e7819d529` | README 改為英文版，中文版改名 README.zh-TW.md |

發布：v2.2.4（2026-11-08，pubspec 2.2.4+5）。功能待使用者實機測試；flutter test 因本機缺 MSVC 無法執行。

| `31def5b5f` | 英文模式翻譯影片內容（卡片／影片頁標題、推薦理由、分類標籤直接替換；簡介、評論、動態下方附譯文；K／M／B 數字單位；設定「翻譯影片內容」） |

發布：v2.2.5（2026-11-08，pubspec 2.2.5+6）。待使用者實機測試。

| `642533a2a` | 掃描電視 QR code 出現 Null check 錯誤（掃描頁缺 MaterialLocalizations，showDialog 失敗）；以 Localizations.override 補上 |


| `d75d58857` | 長按播放器 CC 按鈕複製字幕（純文字／含時間文字／SRT，合併所有字幕軌，已翻譯的用譯文）；設定「長按字幕按鈕複製字幕」預設關閉 |

發布：v2.2.6（2026-11-08，pubspec 2.2.6+7，tag 在 `5fd1cce46`）。待使用者實機確認電視登入與字幕複製。

| `9c05811ba` | 彈幕分段請求失敗不跳提示、10 秒內不重送、離開頁面取消；被蓋住的影片頁不再請求彈幕 |
| `acbdcedc8` | 開啟長按複製時 CC 按鈕移除 tooltip，長按選單可正常跳出 |
| `5dbd51228` | 子母畫面設定即時生效；Android 12 自動進入 PiP 的旗標不再被覆蓋 |
| `c3c3ce3a5` | issue #79：極驗驗證碼載入中提示、載入失敗／逾時顯示錯誤與重試、JS 改 ES5、關閉只關一次 |
| `9df8d3b15` | 縮小視窗殘留並與影片頁同畫面（OverlayEntry 已插入未 build 時未 remove） |

發布：v2.2.7（2026-11-08，pubspec 2.2.7+8）。模擬器已驗證極驗與縮小視窗；子母畫面、單點 CC 待使用者實機測試。

| `3c85ca8ad` | 登入 cookie 被清空後 App 卡在啟動畫面：忽略清空登入 cookie 的 Set-Cookie、啟動時移除失效帳號 |
| `64be68251` | 掃描電視 QR code 確認後沒有提示：改顯示登入中與結果對話框 |

發布：v2.2.8（2026-11-09，pubspec 2.2.8+9）。結果對話框未在模擬器驗證（記憶體不足，使用者選擇跳過），待使用者實機測試。

| `cc601757b` | 掃描網頁版登入 QR code 直接確認（web/qrcode/check、scene、confirm，access_key 簽名）；電視確認改用 access_key 簽名 |
| `890923534` | 掃描頁可重複掃同一個 QR code |

發布：v2.2.9（2026-11-09，pubspec 2.2.9+10）。使用者以手機測試版確認電視與網頁登入可用。

| `cd19f53fa` | 掃描 http／區網網址改用瀏覽器開啟（PiliBTRTV 手機登入頁說明），非 bilibili 網址不再開兩個 WebView |
| `fde9dd688` | 回報紀錄與處理狀態（`report_status.json`） |
| `8a90929ea` | 豎屏影片頁彈幕開關長按開啟彈幕設定 |
| `4b65042b3` | 語言新增「原文（不轉換）」選項（值 4，同 TV 版） |

發布：v2.2.12（2026-11-12，pubspec 2.2.12+13）。

| `b7ea58edd` | 橫向影片頁捲回相關影片頂端時重新倒數（#133） |
| `322dcb48f` | 全螢幕按「豎屏」先退出全螢幕再開豎屏頁（#58） |
| `a040d4bcc` | 全螢幕相關推薦面板跟手拉出，關閉後恢復倒數（#134、#135） |
| `943efa746` | 自動旋轉關閉時退出全螢幕回到直向（#136） |
| `60e4f46fb` | 從影片頁開 UP 主頁時縮小為小視窗（設定 `miniPlayerOnMember`，預設開）（#149） |
| `9c030448c` | UP 主頻道影片列表用觀看紀錄補上觀看進度（`HistoryProgressCache`）（#122） |

發布：v2.2.33（2026-12-10，pubspec 2.2.33+34，tag at `89a171b18`）。

- 藍芽音畫延遲（回報 G33Q8V，#150）：設定 → 播放「藍芽音畫延遲」（ms，-5000～5000，正值延後畫面），對應 mpv `audio-delay` 取負值，播放中修改立即套用（`3d0e9c708`）。發布：v2.2.34（2026-12-13，pubspec 2.2.34+35，tag at `be0204001`）。延遲測試畫面（閃光＋嗶聲）待辦

### 已實作、尚未 commit



- 碰到即預覽：手指按下影片／直播卡片立即預覽，滑動時跟著手指換卡（無等待），橫滑停止，長按恢復原動作，移除「滑動時預覽」開關（`swipe_preview.dart`、`card_preview.dart`、`video_preview.dart`、`recommend_settings.dart`）
- 開影片計時：CDN 狀態面板顯示最近一次首幀與 playurl／開檔／首 byte 分段，及最近 20 次平均（`lib/services/open_timing.dart` 等）
- 快速起播設定（預設開）：mpv `demuxer-lavf-probe-info=nostreams`（設定 → 播放「緩衝時長」下方）

- 全螢幕畫面邊界：全螢幕橫向時影片四邊各自內縮 0–20%，播放器設定選單（即時預覽）與 設定 → 播放 都可調，永久保存（`screen_margin_panel.dart`、`view.dart`、`Pref.fullScreenMargin`）
- 音調：播放器設定選單 -12～+12 半音，不改速度，換影片回到原調。mpv `af`＝`format=srate=48000:out-srate=N`＋`scaletempo=scale`（這版 libmpv 沒有 asetrate／atempo／rubberband）（`controller.dart` `setPitch`）
- `f4967cb3d`（v2.2.20 已發布）預設音訊輸出改為 `opensles,audiotrack,aaudio`（舊預設值視為未自訂），設定說明加註 AAudio 問題，回報內容加上 `current-ao`／`hwdec-current`（回報 LJHE6A，issue #112）
- 小視窗點回去開目前播放的影片：清單接續播放到下一部後縮小，展開時不再跳回第一部（`VideoDetailController.currentArgs`，回報 TTWRU4，issue #113）`1a94d47a3`（v2.2.21）
- 快取／下載影片彈出播放器：控制列加倍速按鈕（選項為 設定 → 倍速 的清單）、開啟時套用預設倍速、觀看進度記憶（存 `GStorage.watchProgress`，以 cid 為 key，和影片頁互通；每 5 秒、暫停、播完、關閉時保存，看完的從頭播）（`video_popup_player.dart`、`download/detail/widgets/item.dart`、`download/export/view.dart`，issue #114）`d7a4ed2f1`（v2.2.22）
- 快取／下載影片彈出播放器：播放時保持螢幕常亮（`WakelockPlus`，暫停與關閉時解除），修正全螢幕看一陣子後螢幕自動變暗（`video_popup_player.dart`，issue #115）`3a7d85ce9`（v2.2.23）
- BTR proxy 播放中的 source 不再被擠掉：source 改為最近最少使用淘汰、正在服務播放器的不淘汰；id↔URL 另存（上限 2048），source 被移除或 `reset()` 後舊 proxy URL 仍會重建 source，不再回 404（修拖動後畫面停住、看到一半載入不出來，回報 9RMK5Y、KS4RCQ，issue #116）（`btr_proxy.dart`）`4d1ea86b4`（v2.2.24）
- 進度條拖動預覽：觸控拖動（進度條或影片上左右滑）時預覽圖跟著拖動位置左右移動，不再固定在影片中間；縮圖格子大小改用解碼後的實際尺寸（新版縮圖 4800×2700 可能被縮小到 GPU 貼圖上限，造成錯格）；修正列計算用 `imgXLen`；videoshot 回傳空 index 時下次拖動重抓（`view/widgets.dart`、`controller.dart`）。尚未 commit、未實機驗證
- 長按影片卡彈窗：下載箭頭改為「下載影片」（MP4，出現在 快取與下載 → 下載；新入口 `VideoExport.startFromCard`，畫質取預設畫質以內最高），移除儲存封面圖（#118）；彈窗封面位置播放預覽，彈窗關閉時停止（`VideoPreview.popupItem`、`CardPreview.takePending`）（#119）（`image_save.dart`、`card_preview.dart`、`video_preview.dart`、`video_export.dart`）。尚未 commit、未實機驗證
- 自動連播倒數：往下捲動時中止但保留下一部，捲回播放器完整可見（外層 `scrollCtr.offset <= 0`）且影片仍在結束狀態時從 5 重新倒數（#120）（`video/controller.dart`、`video/view.dart`）。尚未 commit、未實機驗證
- 動態頁依關注分組篩選：分頁列右側下拉選分組，全部／投稿／番劇／專欄只顯示該分組 UP 主動態（本機過濾，空頁自動翻頁最多 30 頁）（#121）（`dynamics/controller.dart`、`dynamics/view.dart`、`http/dynamics.dart`、`models/dynamics/result.dart`、`dynamics_tab/controller.dart`）。尚未 commit、未實機驗證
- 下載進度改為右上角圓形按鈕（外圈進度、暫停時灰色、合併時轉圈），點按開「快取與下載 → 下載」，下載結束自動隱藏（取代底部進度卡）（`video_export.dart` `_showPanel`）。尚未 commit
- 彈窗內預覽可左右滑快進／快退（拖滿寬度 = 影片 1/3，至少 60 秒），預覽顯示彈幕（新設定 `videoPreviewDanmaku` 預設開，預覽上與 設定 → 首頁推薦 可切換；`preview_danmaku.dart` 只抓目前 6 分鐘分段，字型 0.6 倍，不套關鍵字過濾）（Claude Sonnet 實作）。尚未 commit、未實機驗證
- 影片頁收合列移除「立即／繼續／重新播放」按鈕（點收合列仍會展開播放）（`video/view.dart`）。尚未 commit
- 拖動預覽：`getVideoShot` 請求丟例外時改為 Error（原本永遠停在 Loading，整部影片沒有預覽），換影片後丟棄舊結果。模擬器 debug 版確認拖動時預覽出現並跟著進度左右移動
- 動態頁預設單欄：「動態頁啟用瀑布流」預設改為關閉，`migrateBtrDefaultsV2` 對既有使用者一次性關閉（`storage_pref.dart`、`storage_key.dart`、`main.dart`、`style_settings.dart`）。尚未 commit、未實機驗證
- 手勢修正（v2.2.29 回報）：直式等非 16:9 影片在頁面頂端時，往下拖一律交給播放器（斜滑縮小視窗、音量、亮度不再被頁面捲動吃掉）；斜滑縮小視窗需離垂直至少約 35°，較陡的往下滑歸為音量／亮度（回報 FB5H7H）；從 Android 系統手勢區（返回、主畫面邊緣）開始的拖動不觸發播放器手勢（回報 9VY5VG）（`player_gesture_recognizer.dart`、`pl_player/view/view.dart`，issue #138–#140）`4d491ec58`（v2.2.30）
- BTR proxy 直連時 CDN 回傳錯誤（例如 403 的 478 bytes 網頁）只回狀態碼、不轉送內容，避免 mpv 把錯誤頁當影片讀取而畫面停住、聲音繼續（回報 MHFDZT，日誌 `Seek failed (to 50089455, size 478)`）（`btr_proxy.dart` `_passthrough`，issue #141）`217927ba6`（v2.2.30）
- 預設緩衝改為 32 MB／30 秒（原 4 MB／16 秒，1080P 以上只夠幾秒，CDN 一波動就重新緩衝；已自訂的使用者不受影響）（回報 MM33ET）（`storage_pref.dart`，issue #144）`43f0baaec`（v2.2.31）
- 投放選單開著時每 5 秒自動重新搜尋電視，這一輪沒找到的移除（手動輸入 IP 的保留）（回報 SC5Z9X）（`cast_sheet.dart`，issue #143）`31381b665`（v2.2.31）
- 關注頁（底欄「關注」＝動態頁）分組設定（回報 9LC9FL）：分組下拉最下方「管理分組…」開分組管理面板（新建、改名、刪除；點分組看成員、點成員調整分組、「加入成員」從全部關注挑人，保留原本其他分組），關閉後有變動就重讀分組並重新載入目前篩選；動態卡片「⋮」選單加「設定分組」；上方 UP 主頭像長按改為選單（進入空間、設定分組）。共用 `RequestUtils.showGroupPanel`／`setUserGroups`（`group_manage.dart`、`dynamics/view.dart`、`author_panel.dart`、`up_panel.dart`、`dynamics/controller.dart`、`request_utils.dart`，issue #142）`d827af557`（v2.2.31）
- 直向影片頁中間直下滑縮小成小視窗（反轉全螢幕手勢時維持進全螢幕）（`pl_player/view/view.dart`，issue #145）`8f5ecc76b`（v2.2.31），實機自動測試通過
- CDN 狀態面板顯示本次 BTR 流量（`BtrTraffic`：下載／給播放器／未使用／預熱與用到，不含離線下載）（issue #146）`cfad3fab0`（v2.2.31），實機與 Android uid 流量相差 0.4–2%
- 「預熱程度」設定（只取播放網址／夠用約 1 秒（預設）／完整約 3 秒），行動網路未設定解碼格式時預設 HEVC → AVC（issue #147）`0ce88973f`（v2.2.31）；實機量測 1080P 每分鐘約 27 MB → 13–15 MB

- 小視窗拖到底部中央「✕」關閉（漸層、「✕」彈出、吸入、紅色、震動用 HapticFeedback）（`mini_player.dart`，issue #148）`ed2404898`（v2.2.32），實機自動測試通過

### 待辦

- 功能建議：UP 主頻道影片列表、影片清單顯示觀看進度條（回報 72BWA3，issue #122）
- 決定：豎屏快速連滑可能錯片（F-3，未重現）是否修。
- 決定：橫向全螢幕時是否隱藏播放器的「豎屏」按鈕（目前會以橫向開啟豎屏頁）。


- 實機確認：小視窗雙指縮放、背景播放、全螢幕手勢手感、自動連播卡片的「取消／立即播放」、快取分頁的暫停與停止、CDN 依系統語言預設（模擬器無法或尚未驗證）。
- 直向 4 排時卡片溢出的處理方式（限制最多 3 排，或隱藏統計資訊）待決定。
- 「倍速設定」自訂清單頁是否保留待決定（速度選單已固定 4 個選項）。
- 模擬器設定已改動：關閉硬解（模擬器 MediaCodec 失敗）、CDN 改為 CDN 節點。

## 3. 對話紀錄

時間為台灣時間（UTC+8）。只列使用者的請求與結果；貼上的長 log 省略。

### 2026-11-04：建立專案與 BTR 加速

| 時間 | 請求 | 結果 |
|---|---|---|
| 14:39 | 讀 `對話摘要.md`，描述要做的事 | 說明移植 BTR 到 PiliPlus 的計畫 |
| 15:09 | Android Studio 要選哪個 API 相容性最好 | 說明 minSdk 與 compileSdk 選擇 |
| 15:16–15:22 | 專案建好後的下一步；更新摘要為 PiliPlus；「幫我做」 | 設定開發環境 |
| 15:42–15:46 | Android SDK 授權、開發人員模式、cmdline-tools | 引導使用者執行 `flutter doctor --android-licenses` |
| 15:57–16:25 | 接上手機、USB 偵錯；`flutter run -d R5CY136L62J` 並自動除錯 | 在實機上跑起 App |
| 16:33 | 開始做多線程下載（附參考選項截圖） | 開始實作 |
| 17:16 | 參考 BTR Desktop：把快取交給多個 CDN 同步下載，減少卡頓 | 實作播放代理與分塊下載（`365c23c56`） |
| 17:45–17:51 | 寫 README（更新內容、架構、需求），匯出 APK 放到 GitHub Releases；repo 為 gordonpow/PiliBTR | 寫 README、發 Release |
| 00:41（11-05） | Releases 頁面是空的 | 修正發布 |
| 00:45 | App 改名 PiliBTR、設計圖示、介面全部繁體中文 | 完成（`2247ef887`） |
| 01:13 | 直接 push | 已推送 |

### 2026-11-05：迷你播放器、預覽、底欄、更新

| 時間 | 請求 | 結果 |
|---|---|---|
| 14:04 | 像 YouTube 一樣下拉縮成小視窗；推薦內容與官方 App 差異很大 | 迷你播放器（`1b67ba74e`） |
| 14:30 | 左下或右下滑縮成小視窗，新增選項預設開；自動播放預設開 | 完成（`2eb38f372`） |
| 14:42 | 斜滑有漸變動畫、邊緣吸附、大中小尺寸設定 | 完成（`c822d21f9`） |
| 15:03 | 視窗動畫跟隨滑動距離 | 完成（`d6a0d2aa9`） |
| 15:17–15:21 | 推上去；刪除協作者 Claude 並發新版本 | 已推送、發 Release |
| 15:32 | 安裝 herdr skill | 已安裝 |
| 15:35–15:39 | 如何讓 repo 被更多人看見；寫 Threads 推廣文案 | 提供建議與文案 |
| 15:53 | 登入後首頁仍是遊客推薦；首頁長按預覽（可關閉）；新增 git commit 規範全域 skill | 完成（`5cfc01bb9`、`0a6b14aa3`），建立 `git-commit-message` skill |
| 16:11–17:13 | 長按沒反應；改為在原介面預覽；加 CC 字幕開關（預設開）；預覽進度條、減少開始延遲；預覽走 BTR，點進去接著播 | 完成 |
| 17:46–18:01 | 小視窗不吸附上下；旋轉後位置跑掉；底欄收起時不貼底 | 完成（`5d6ff0445`） |
| 18:09 | README 與 commit 只能用繁體中文或英文，加入全域規則，發 Release | 完成（`9eaa63a68`），寫入全域 CLAUDE.md |
| 18:28–18:33 | 預覽與點進影片有短暫黑畫面；commit 並發 Release | 修正（`e307f8c07`） |
| 18:45 | 不要「上次看到這裡」 | 預設關閉（`18355d26a`） |
| 20:13 | 首頁與底欄做成和官方 App 一樣（首頁、關注、訊息、我的），底欄常駐、變扁 | 完成（`cdb84d2b2`） |
| 21:14 | 斜滑依速度判定；誤判為上下滑；放大後不要重新緩衝；關注頁排版 | 完成（`87602878e`、`7b525b328`） |
| 21:56–22:26 | 開 App 不彈更新；設定可選自動或手動更新，有紅點提示；不要彈出某介面；發 Release | 完成（`14eed55f4`） |
| 22:34 | 快取旁新增「下載」，存到 Download，可自訂路徑 | 完成（`5cdad3184`） |
| 23:42 | 收藏上方加觀看紀錄（可左右滑）；首頁滑動時預覽手指下的影片 | 完成（`d97751deb`、`19cbe1053`） |
| 00:02（11-06） | 建立 Agent 工作流 skill（需求 → 規格 → 實作 → 驗證） | 建立 `dev-workflow` skill |
| 00:08–00:16 | 底欄變扁後小視窗下方有空隙；發 Release | 修正（`7083fbca4`） |
| 00:33–00:52 | 工作流有沒有跑；回覆用中文；用 herdr 開 tab；實作用 Sonnet 省 token | 更新全域規則與 skill |
| 00:58 | 影片卡片大小統一並可自訂；滑動時預覽造成卡頓 | 開始（`docs/work/video-card-unify/`） |
| 01:22 | 工作流移除 Google 模型，只用 Claude | 更新 skill，重新執行 |

### 2026-11-06：返回邏輯、README、排數、語言、CDN

| 時間 | 請求 | 結果 |
|---|---|---|
| 02:09 | 從推薦影片點進影片 2 後斜滑，小窗應播影片 2，主畫面回首頁；按返回則回影片 1 | 完成 |
| 02:28 | 主畫面回到第一個影片頁之前的頁面（搜尋、觀看紀錄等）；README 移除 PiliPlus 說明，加入有無 BTR 的網速比較 | 完成（`1772e6b4a`、`eb9722c5c`） |
| 02:44 | 自訂檢查更新間隔（預設 24 小時），開 App 時也檢查 | 完成（`df933f262`） |
| 02:48–16:43 | 用模擬器測播放順暢度；使用者認為卡頓是模擬器問題，實機很順；照此改 README；commit 並推送 | 完成 |
| 18:27–18:33 | 自訂影片卡片排數，直向與橫向分開；commit 並推送 | 完成（`5490e777b`、`bf85b4d00`） |
| 20:10 | 裝到模擬器看功能 | 已安裝 |
| 20:32 | 4 項需求：改排數後提示重啟；BTR 與 CDN 擇一；繁簡切換（預設跟隨系統）；播放速度滑桿 | 已實作，未 commit |
| 21:14 | CDN 設定改為兩個項目加互斥開關，點項目展開設定，移除外層線程撕裂者 | 已實作，未 commit |
| 21:34 | 排數對話框第一層不要圓圈 | 已改 |
| 21:46 | 速度滑桿改窄，固定選項只留 1.0、1.25、1.5、2.0 | 已改 |
| 22:04 | 簡訊登入沒有地區碼，台灣手機驗證失敗 | 新增地區碼選擇 |
| 22:09 | 繁體模式下「中國台灣」改成「台灣」 | 已改 |
| 22:34 | 6 項需求（見下方） | 尚未開始 |
| 22:40 | 輸出對話紀錄、新增功能、專案介紹為 .md，並把此規則寫入全域規則 | 本檔；全域 CLAUDE.md 新增「專案紀錄」規則 |

2026-11-06 22:34 的 6 項需求：

1. 全螢幕播放畫面分成橫向三區塊，可在外觀設定調整中間區塊寬度（左右等寬），有即時預覽。全螢幕時上滑中間區塊顯示推薦影片；下滑中間區塊，或在任何地方往左下或右下滑，縮成小視窗並有動畫（同 YouTube App）。左右區塊上下滑維持控制亮度與音量。
2. 子母畫面（PiP）：回到手機主畫面時以小視窗繼續播放，設定中可開關。
3. 迷你播放器可用兩指縮放大小，尺寸選項新增「自訂」，記住上次大小。
4. 設定切到背景時是否暫停。
5. 首頁等頁面支援橫向版面，依手機自動旋轉。
6. 持續偵測手機方向：先轉橫再點開影片時，影片應直接橫向。

### 2026-11-06（續）：GitHub issue、播放器與設定需求

| 時間 | 請求 | 結果 |
|---|---|---|
| 15:00 | 6 項播放器需求進入 dev-workflow | 盤點現有功能（autoPiP、背景繼續播放、橫屏適配已存在），確認做法 |
| 15:05 | 把之前的修正全寫成 issue | 28 個 BTR commit 建成 gordonpow/PiliBTR #1–#28，附 commit 說明並關閉 |
| 15:10 | 子母畫面改名預設關閉、背景播放預設開啟、橫屏適配預設開啟、上滑顯示相關推薦（番劇選集） | 寫入第一批需求 |
| 15:15 | 追加：預設全螢幕方向為「不改變當前方向」、「屏」全改「螢幕」（屏蔽改封鎖）、設定搜尋紀錄、設定介面樹狀分類（多層頁面） | 分兩批，需求已確認 |
| 15:25 | 第一批規格 | 完成初稿，送審查 |
| 15:30–16:30 | 第一批實作 T-1～T-9 | 完成，未 commit；尚未在模擬器或實機驗證 |
| 16:40–17:05 | 第一批丟模擬器測試，之後做第二批 | 測試中修正 3 個問題（面板未關閉、面板太透明、返回時方向被重設），見 3-verification.md |
| 17:05–17:20 | 第二批：設定樹狀分類、搜尋紀錄 | 規格審查 10 點全部採用；實作後在模擬器測試，修正子分類無法開啟（GetX preventDuplicates） |
| 17:30 | 分三個 commit 並推送，發布新版本 | `545c2cc78`、`0c3a91d74`、`84740e6b4`；版本號 btr.10，發布 v2.2.0-btr.10 |
| 17:40–18:10 | 6 項問題：預覽載入圈、推薦卡片尺寸、全螢幕縮小先轉直、橫向退出全螢幕變直向、CDN 依系統語言、CDN 即時狀態 | 已修正，模擬器驗證 AC-1～4、6 通過，AC-5 未驗證；未 commit |
| 17:55 | 追加 3 項：速度滑桿 ± 微調、橫向小視窗未貼齊底部、「我的」新增快取與下載管理器（暫停、停止、繼續、即時網速、全域網速單位） | 小視窗貼底已修正；其餘待處理 |
| 18:15–18:30 | 快取與下載管理器、網速單位、速度 ± 按鈕 | 規格審查 7 點與其他小問題全部採用；模擬器驗證 AC-1、2、4、6、7、9 通過，AC-3 部分通過，AC-5、8 未驗證；未 commit |
| 18:40 | 分工改為 Opus 規劃、Sonnet 實作與驗證，寫入全域 dev-workflow skill | 已更新 skill、全域 CLAUDE.md、記憶 |
| 18:45 | 7 項：長按快取／下載開管理器、橫向推薦排數、YouTube 式自動連播倒數、選單移除 5 項、提前初始化預設開、載入相關設定開、下載進度條變細 | Sonnet 實作與模擬器驗證；驗證子代理自行改的「自動連播一律播相關影片」依使用者決定還原；彈幕列表改由彈幕設定面板進入 |
| 19:30 | commit、發布 btr.11、加上 issue | `b460a435d`；版本號 btr.11 |
| 19:50 | 4 項：豎屏模式、番劇／影視／直播排數同步、直播預覽與小視窗、全部卡片可預覽 | 分兩批；第一批完成實作與程式碼驗證（analyze、建置、diff 審查），功能由使用者測試；第二批豎屏模式待開始 |
| 20:00 | 驗證只做程式碼，功能由使用者測試 | 寫入 dev-workflow skill 與記憶 |
| 20:10 | 豎屏模式直接開始；模擬器刪除舊版重灌最新版 | 實測 story API 可用（免登入、台灣可用）；Opus 審查規格後改用專屬播放器；Sonnet 實作與程式碼驗證；release 版已裝到模擬器 |
| 20:40 | 使用者直接在子代理要求豎屏分頁改為卡片格線、播完自動下一部 | 已完成並重新安裝 |
| 20:50 | commit、發布 btr.12、加上 issue | `6871e45f2`；版本號 btr.12 |
| 21:00 | 豎屏向上滑下一部載入很慢 | 選做 A（雙播放器預載）與 D（使用 player_preload）；Sonnet 實作，Haiku 驗證並安裝到模擬器 |
| 21:05 | 驗證與檢查改用最小的模型 | dev-workflow、CLAUDE.md、記憶改為 Haiku 驗證 |
| 21:10 | agy（Gemini）改為 auto mode、不再詢問 | settings.json：agentMode auto、toolPermission always-proceed、enableTerminalSandbox true |
| 05:27 | 改用 Claude 與 agy 模型分工 | Opus 規劃、Sonnet 實作、Haiku 檢查、agy `gemini-3.8-flash-high` 審查；更新 dev-workflow、CLAUDE.md、記憶 |
| 05:27 | 修正 F-1（預載影片出錯重試從 0 秒播放） | `_onSlotError` 重試前把目前位置存入 `_startAt`；analyze 通過，待使用者測試 |
| 05:32 | 關閉縮小視窗功能時，全螢幕往下滑沒反應 | `pl_player/view/view.dart`：不能縮成小視窗時改為退出全螢幕回影片詳細頁；analyze 通過，待使用者測試 |
| 05:41 | 推送、發布 btr.13 | `333d62559`、`6c6e27f1e`；版本號 btr.13 |
| 06:43 | 豎屏往下滑仍慢、畫質差 | 原因：feed 固定 qn 32（480P）、只預載 1 部。改為預載 3 部、畫質跟一般設定；agy 規格審查逾時改 Haiku，採用 9／10 條；Sonnet 實作，analyze 通過，尚未驗證 |
| 06:48 | commit、開 issue、發布 btr.14 | `436547e3c`；版本號 btr.14 |
| 13:00 | 加上 SponsorBlock 自動跳過廣告、贊助、片頭片尾，可自訂開關 | 查到 PiliPlus 已內建「空降助手」（設定 → 其他設定，bsbsb.top，每種片段可設跳過方式），使用者選擇不修改 |
| 13:10 | 官方 App 推薦為何比較準 | 說明差異：缺曝光／點擊回傳、裝置身分不一致、推薦帳號角色、地區與 App 端過濾 |
| 13:20 | 實作 B-1 點擊歸因、B-2 統一裝置身分、B-3 App 版心跳 | 需求與規格寫入 `docs/work/rcmd-signal/`；agy 規格審查 4 條全採用；Sonnet 兩個子代理平行實作；HD 身分推薦 API 實測 code 0；flutter analyze 0 error、0 warning |
| 13:10 | 開模擬器驗證 | 第一次模擬器因記憶體不足被關，改 `-memory 2048` 重開；debug 版實測 App 心跳 START／END 皆 code 0，推薦入口帶 track_id、其他入口為空；結果見 `docs/work/rcmd-signal/3-verification.md` |
| 13:20 | commit 並發布新版 | `b4a917e3d`；版本號 btr.15 |
| 23:10 | 「我的」右上角新增掃描 QR code，用來登入其他裝置 | 使用者選 mobile_scanner、支援電視／網頁版登入、相簿、其他網址；網頁版確認 API 查無文件，改用 WebView 帶 cookie 開確認頁；agy 規格審查 4 條全採用；Sonnet 實作，analyze 通過 |
| 23:30 | 新增開啟 App 動畫 | 使用者選 Flutter 開場動畫、可關閉、點擊跳過、只冷啟動；agy 審查採用 3 條、部分採用 1 條（不改 OverlayEntry，避免首頁先閃一幀）；Sonnet 實作，analyze 0 error、0 warning |
| 23:40 | 發布 | `9460b0b51`、`69936f5bd`；版本號 btr.16 |
| 23:55 | 發布 btr.16 出錯與修正 | 版本號腳本清空 `btr_version.dart`，建置失敗卻上傳了舊 APK；先改草稿、還原檔案（`a865920a5`）、重新建置上傳、經使用者同意重建 tag 後正式發布 |

### 2026-11-08

| 時間 | 請求 | 結果 |
|---|---|---|
| 00:10 | 深色模式開機動畫背景是白色，要一律黑色 | `splash_overlay.dart` 背景固定 `#000000`、文字白色；`flutter_native_splash` 顏色全改 `#000000` 並重新產生 Android 資源（iOS 變動還原）；analyze 通過 |
| 00:20 | 預覽聲音開關要同步：一個開聲音後面都開，一個關後面都關 | `video_preview.dart` 新增共用 `PreviewAudio.muted`，影片與直播預覽開始時套用、切換時寫回；analyze 通過 |
| 00:40 | 原版點開即播，PiliBTR 要載入 1～3 秒甚至卡住 | 調查：BTR 等完整開頭片段、依序試連、重試只認 https、mpv 5 秒逾時、playurl 多打一次、預設 8K；使用者選修卡住、快速開播、少一次 API、1080P；agy 規格審查 4 條採用；實作審查 agy 兩次逾時改 Sonnet／Haiku，共 11 條問題已修；analyze 通過 |
| 01:30 | 開播要控制在 0.5 秒內；給 Sonnet 驗證 | 第一階段模擬器中位數 999 ms；使用者選可見卡片預取、tap-down 預熱、CDN 預連線、0.8 秒 hedge；第二階段中位數 698 ms（重開同片 238 ms），head first byte 仍 1.5～2.3 秒、hedge 0 次勝出、預熱常被取消、OPEN-TIME 早於實際畫面 |
| 02:00 | token 分流：哪些交給 agy | dev-workflow、CLAUDE.md、記憶改為只讀工作（探索、查資料、審查、文件草稿）交給 agy，analyze／建置由 Opus 用 Bash；新增 `scripts/run-agy.sh`（自動開 log 視窗、結束自動關閉），不設 `--print-timeout` |
| 07:50 | 查出預先下載的開頭為什麼常被取消 | agy 調查並經抽查確認：預熱共用開頭片段的 2 秒首 byte 逾時，模擬器 CDN 首 byte 1.5～2.3 秒；改用獨立 5 秒逾時，analyze 通過；手機測試用 release APK 放在下載資料夾 |
| 08:00 | 直接發布新版 +0.0.1 | 使用者選版本號 v2.2.1；`58f3c8744`、`8323c992e`、`b59b9b9a1` |
| 08:30 | 畫面中的影片卡全部預載入；不要固定上限；推送發布 | 設定「預載入畫面上的影片」預設一律；agy 規格審查 5 條、實作審查 5 條全採用；保留上限改依畫面卡片數；`a613de0fc`，版本 v2.2.2 |
| 09:10 | 捲動時不要停止預載、同時 2 部太少、可自訂（預設不限制）；網速偵測怪怪的 | 第二輪實作，agy 審查 4 條：3 條照建議修、1 條（請求風暴）改由「佇列只留畫面卡片」處理，保留不限制預設；網速：總網速是當下交給播放器的量、節點速度是歷史平均，改面板文字 |
| 09:30 | 發布 | `1eedfcb15`、`74cfe53bd`；版本 v2.2.3 |
| 09:40 | 新增英文語言；字幕也要翻譯；彈幕也翻譯 | 介面用對照表語言包、字幕／彈幕用 ML Kit 離線模型（可填 DeepL／Google 金鑰）；agy 探索、規格審查 7 條、2,448 筆字串分 10 批由 agy 翻譯、實作審查 12 條全修；三個 Sonnet 平行實作 |
| 10:30 | 掃描 QR code 後相機黑屏、電視沒登入 | onDetect 中 await stop() 不返回；改為不停止相機並攔截例外 |
| 11:00 | README 全部換成英文並列出功能 | agy 起草、Opus 核對事實（刪除未證實的 sub-second 描述） |
| 11:20 | 發布 | `71abd606c`、`6f374fec5`、`e7819d529`；版本 v2.2.4 |
| 13:50 | 英文模式下影片卡、標題、評論等仍是中文 | 使用者選翻譯卡片／影片頁標題、簡介、評論、動態、分區名稱，加開關預設開；agy 探索、規格審查；Sonnet 實作；agy 實作審查 4 條 |
| 15:15 | 確認階段、完成工作並發布 | 審查 4 條（ML Kit 併發、重複訂閱、失敗冷卻、譯文跑繁簡轉換）由 Sonnet 修正；補 25 筆英文字串；analyze 0 error、0 warning；`31def5b5f`，版本 v2.2.5 |
| 15:55 | 掃描電視 QR code 顯示「Null check operator used on a null value」，電視沒反應 | 解碼截圖確認是 TV auth_code 網址；Sonnet 在模擬器取得 stack：掃描頁取不到 MaterialLocalizations，showDialog 失敗；以 Localizations.override 修正，模擬器確認對話框出現；`642533a2a`，版本號 v2.2.6；release 經使用者同意後發布 |
| 16:30 | 流程全數改用 Claude | dev-workflow、全域 CLAUDE.md、記憶移除 agy：探索用 Explore、查資料與草稿用 Haiku、審查用全新 Sonnet／Haiku 子代理、實作與裝置操作用 Sonnet |
| 16:40 | 使用者回報：長按 CC 字幕按鈕直接複製字幕檔 | 使用者選：跳出選單選格式、複製所有字幕軌、已翻譯的複製譯文；追加「預設關閉，可在設定開啟」；Sonnet 實作，analyze 0 error、0 warning；`d75d58857` 已推送 |
| 17:00 | 推送、發布 | 重新建置含字幕複製的 APK，發布 v2.2.6；issue #77、#78 |
| 21:50 | 快速連點影片時一直跳 DmSegMobile 響應超時；長按 CC 沒反應；開了子母畫面回桌面沒有 PiP | 原因：彈幕失敗後立即重送且每次跳提示、被蓋住的頁面仍依共用播放器請求彈幕；PopupMenuButton 的 Tooltip 搶走長按；autoPiP 只在播放器建立時讀一次設定、Android 12 updatePipActions 覆蓋 autoEnter。修正後 analyze 無 issue、release 建置成功；兩次 Sonnet diff 審查無確認錯誤，採用 3 條建議；功能待使用者實機測試，APK 放在下載資料夾 |
| 22:20 | 修復 issue #79（手機登入時驗證碼頁全黑無法操作），連同之前問題做模擬器驗證 | Sonnet 模擬器重現：深色模式載入中全黑只剩 X；加載入提示、錯誤／逾時、ES5、關閉只關一次。測試版（極驗網址不可達）確認錯誤與重試；之前修正中長按 CC 通過，子母畫面、彈幕顯示未驗到 |
| 23:00 | 為何影片與縮小視窗同畫面 | 子代理重現並取得 log：`_removeEntry` 依 mounted 判斷，entry 已插入未 build 時只 dispose 不 remove；改記錄是否已插入；模擬器 3 輪通過 |
| 23:30 | 修完 commit、推送並發布新版 | 5 個 Fix commit；Sonnet diff 審查採用 1 條（Object.assign 非 ES5）；版本 v2.2.7 |

### 2026-11-09

| 時間 | 請求 | 結果 |
|---|---|---|
| 00:10 | 掃描電視 QR code 按確認登入後電視沒反應，手機只是對話框消失 | 模擬器重現：confirm 回應的 Set-Cookie 把 SESSDATA、DedeUserID 清空並存進主帳號，下次冷啟動 int.parse 失敗卡在啟動畫面；掃描頁 toast 看不到。修正 cookie 防護、啟動移除失效帳號、結果改用對話框；使用者協助模擬器重新登入後 confirm 回 code 0、電視端 poll 0、重開仍登入 |
| 02:20 | 跳過驗證直接發布 | `3c85ca8ad`、`64be68251`；版本 v2.2.8 |
| 02:50 | 掃網頁版登入 QR code 後確認按鈕無法按、叫我下載 APK | h5 確認頁只能在官方 App 內使用；參考上游 PiliPlus #2933 與 BiliPai，改呼叫 web/qrcode/check → scene → confirm（access_key + 簽名）；Sonnet 實作，analyze 通過；測試版 APK 放下載資料夾 |
| 03:15 | 測試版顯示「登入失敗（-101）：账号未登录」，相機掃過就無法再掃 | 電視確認改用 access_key 簽名；掃描器 noDuplicates 改 normal 並略過 2 秒內同一個 QR code；第二版測試 APK |
| 03:30 | 可以了，推送 | `cc601757b`、`890923534`；版本 v2.2.9 |
| 22:40 | PiliBTRTV 最新版網頁版掃碼，用 PiliBTR 掃描後手機全黑；開模擬器用截圖測試 | 模擬器 v2.2.9 debug 從相簿選電視截圖：check → scene → confirm 都回 code 0，顯示「登入成功」，返回掃描頁正常，無法重現黑屏。推測手機版本舊於 v2.2.9（舊版用 WebView 開 h5 頁面）或相機掃描路徑的問題，請使用者確認版本或改用相簿測試。另發現確認框未顯示登入位置（API 欄位為 `qrcode_location`），尚未修改。模擬器因記憶體不足被系統停止 |
| 16:20（11-10） | 打包專案、簽章、對話紀錄，要在另一台電腦繼續修 | 產生 `C:\presonal_project\PiliBTR_transfer_20261110.zip`：原始碼（含 .git、未 commit 檔，排除 build 類資料夾）、`~/.android/debug.keystore`（APK 簽章）、Claude 對話紀錄與 memory、CLAUDE.md、dev-workflow／git-commit-message skill，附還原說明 |

### 2026-11-10（新電腦還原）

| 時間 | 請求 | 結果 |
| --- | --- | --- |
| 18:25 | 從搬移包還原專案並在模擬器安裝 | 解壓到 `C:\presonal_project\bilibili_bata`；`debug.keystore` 覆蓋（舊的備份為 `debug.keystore.bak-20261110`）。Flutter 另複製一份到 `C:\src\flutter` 並執行 `patch.ps1 android`（`C:\flutter` 給 PiliBTRTV 用，未修改）。注意：`C:\Users\abcz0` 本身是 git repo，在 pub cache 執行 `git apply` 會顯示成功但實際跳過；需設 `GIT_CEILING_DIRECTORIES` 為 pub cache 的 `hosted\pub.dev` 再套 `material_ui` patch。Platform 37 由 Gradle 自動下載（`android-37.0`），第二次建置可找到。debug APK（x64）已安裝到 Pixel_9_Pro_XL 模擬器並正常開啟首頁。Claude 對話紀錄合併被權限擋下，未還原 |
| 19:20 | 快取與下載的彈窗播放器無法播放、無法全螢幕、進度條難看 | 原因：彈窗用 media_kit 預設 `VideoController`，Android 要等影片參數才掛 surface，本機檔一直黑畫面停在 00:00。`lib/common/widgets/video_popup_player.dart` 改用和主播放器相同的設定（`androidAttachSurfaceAfterVideoParameters: false`、`hwdec`、`ao`、`force-window=no`）；全螢幕改為 `Dialog.fullscreen`、橫向影片轉橫向、點畫面顯示／隱藏控制列、返回鍵先退出全螢幕並還原方向；進度條改用主播放器的 `ProgressBar`，控制列改深色；`showDialog` 設 `useSafeArea: false` 讓全螢幕蓋過瀏海區。模擬器實測：快取（EDL 影音分離）與下載 MP4 都能播放、拖曳跳轉、全螢幕與退出正常。`useSafeArea` 修正因模擬器空間不足未重裝實測。為騰空間已從 emulator-5556 移除 PiliBTRTV（使用者同意）。尚未 commit |
| 19:45 | 模擬器靜音；用戶回報直式影片右側綠色區塊、畫面被壓窄；快取與下載全螢幕手勢與一般影片相同 | 兩個 AVD 的 `config.ini` 設 `hw.audioOutput = no`（下次啟動生效）。截圖確認是 PiliBTRTV 播放器（platformView／SurfaceView，硬體解碼輸出的空白區），需要 BV 號與裝置型號才能重現，使用者去問用戶，尚未修改。手勢：Sonnet 在 `video_popup_player.dart` 全螢幕時加入雙擊快退／快進／播放暫停、水平拖動調進度、左側亮度／右側音量、長按倍速，依主播放器同一組 Pref 設定；analyze 無 issue，尚未實機測試、未 commit |
| 20:10 | 開模擬器、建置並安裝 | Pixel_9_Pro_XL 以 `-no-audio` 啟動；debug APK（x64）建置成功，但 /data 只剩 400MB 裝不下。擴大 `disk.dataPartition.size` 無效（資料在 qcow2 覆蓋檔，需 wipe 才套用），設定已還原。經使用者同意移除 Firefox，並把 `sys_storage_threshold_percentage` 設 1、`sys_storage_threshold_max_bytes` 設 50MB 後安裝成功並啟動 |
| 20:20 | 推送 | `ee58a912d`（彈窗播放器修正與全螢幕手勢）推送到 pilibtr main，未發布新版 |
| 20:40 | 發布 | `6a5c7aa57` 版本 v2.2.10（2.2.10+11），release 附 3 個 APK 與 SHA256SUMS（Latest）；issue #88、#89 已關閉。手勢未實機測試 |
| 20:55 | 新增錯誤／建議回報，傳送日誌或日誌加描述到我的信箱，區分 PiliBTR 與 PiliBTRTV | 使用者選擇沿用 PiliBTRTV 的 Google Apps Script 代寄（App 不放密碼或金鑰）。需求與規格在 `docs/work/feedback-report/`。Sonnet 實作回報頁（類型、描述、附日誌開關、成功顯示編號）、`/feedback` 路由、關於頁與日誌頁入口；新檔 analyze 0 issue（全專案 39 個 info 皆為原有）。PiliBTRTV 的 `docs/report-gmail/apps_script.gs` 改為依 `app` 欄位寫標題（預設 PiliBTRTV），`doGet` 回 `PiliBTR report` 以便確認重新部署；待使用者重新部署。未 commit、未實機測試 |
| 21:10 | 推送 | `a7e8338d4` 推送到 pilibtr main；PiliBTRTV 的腳本與 README 另推到 PiliBTRTV。Apps Script 尚未重新部署（仍回 PiliBTRTV report） |
| 21:30 | 掃 QR code 後有時還是黑屏，要重開掃描頁；改完發布 | 原因：mobile_scanner 7.5.0 生命週期處理 unawaited stop／start，快速 inactive→resumed 時平台 start 與未完成的 stop 交錯，相機停掉但狀態仍為運作中。Sonnet 改為掃描頁自行排隊停止／啟動（各 3 秒逾時）、處理完自動重啟、點畫面重新啟動；analyze 0 issue，未實機測試。`370c05388`；發布 v2.2.11（2.2.11+12），含回報功能 |
| 00:10（11-11） | 重新部署 Apps Script | 使用者重新部署；curl 確認網址回 `{"ok":true,"service":"PiliBTR report"}`，新版腳本已生效（未寄測試信） |
| 02:50（11-12） | 修正回報 8N3Y3M（v2.2.11、SM-S9380、Android 17：掃 PiliBTR 登入頁 QR code 後整個畫面全黑）；新增錯誤回報紀錄（使用者選紀錄加處理狀態） | 報告日誌只有 mpv 訊息、無 Dart 例外；相簿路徑正常、相機路徑黑，判斷為相機預覽 Texture 問題。Sonnet 改為偵測到 QR code 即移除 MobileScanner、處理完丟棄並以新 key 重建 controller（模擬重開頁面），點畫面重建，`[Scan]` 診斷日誌。另一 Sonnet 做回報紀錄（本機 20 筆）與狀態（`raw.githubusercontent.com/gordonpow/PiliBTR/main/report_status.json`，同 TV 格式），關於頁與回報頁入口；新增 `report_status.json`（8N3Y3M 處理中）。analyze 0 issue；未實機測試、未 commit |
| 03:20（11-12） | 使用者手機（SM-S9380，即回報者）開偵錯，用 v2.2.11 重現 | logcat：掃描後相機關閉、同時建立兩個 InAppWebView，畫面全黑（截圖確認連 AppBar 都沒有）。QR code 是 PiliBTRTV 登入頁「手機登入」的區網網址 `http://<電視IP>:3322/login?t=…`：PiliBTR 當一般網址，`routePushFromUrl` 對非 bilibili 網址開一次 WebView 又回 false，掃描頁再開一次；且 Android 預設禁止明文 http，WebView 全黑。先前「相機 Texture」推測錯誤，`scan/view.dart` 的重建修改已還原。修正 `handler.dart`：非 bilibili 的 http 或區網網址顯示對話框（PiliBTRTV 手機登入有專屬說明，建議改用 TV 掃碼），可複製或用瀏覽器開啟；其他網址用 `selfHandle: true` 只開一個 WebView。analyze 0 issue；arm64 release 測試 APK 放下載資料夾，手機已斷線未安裝 |
| 2026-11-12 | 豎屏長按彈幕開關可開啟彈幕設定 | `lib/pages/video/view.dart` tab 列彈幕開關 `IconButton` 加 `onLongPress`，經 `headerCtrKey` 呼叫 `HeaderControlState.showSetDanmaku()`；短按仍切換開關。analyze 0 issue；未實機測試、未 commit |
| 2026-11-12 | 語言新增與 TV 版相同的「原生」選項，不經過翻譯 | 參照 PiliBTRTV（值 4「原文」）：`ZhConvert.resolve` 把 4 視為繁體，`init` 在值 4 時設 `original` 並不載入繁簡表（`convert` 無表即回傳原字串）；設定 → 語言對話框加第 5 項「原文（不轉換）」。analyze 0 issue；未實機測試、未 commit |
| 2026-11-12 | 推送並發布 | 拆成 4 個 commit，`report_status.json` 8N3Y3M 改為已解決；升版 v2.2.12（2.2.12+13），推到 pilibtr main 並發布 |
| 2026-11-13 | 1. 載入速度能否像原版 100~300 ms；2. 手指碰到影片卡就預覽，不影響上下滑動 | 1：目前只有 debug 計時，無實測；原版快在 feed 內嵌 playurl、自家播放器、大陸邊緣節點，台灣只能用海外 CDN，估計快取＋預熱可到 300~600 ms，不保證 100~300。使用者選擇：計時＋mpv 起播參數、滑動直接跟手指換卡、長按恢復原動作、直接取代現有方式。完整流程（`docs/work/touch-preview-open-time/`），Sonnet 規格審查 10 條（採用 8、不採用 2）。agy 額度用完，改由 Sonnet 子代理實作；Opus 修正 BTR 首 byte 計時時機。analyze 無新 issue；未實機測試、未 commit |
| 2026-11-13 | 驗證載入速度，盡量做到 100~300 ms | 另開模擬器 PiliBTR_Test（emulator-5560，未登入）用 `--dart-define=btr.timing=true` 建置分段計時與 mpv log。修正：預熱量依位元率抓約 3 秒（影片 0.5~2MB、音訊 128~512KB，原固定 512KB 不夠起播）、預熱保留 30 秒改 3 分鐘、Wi-Fi 狀態 5 秒快取。修正後預熱完整命中，App＋網路部分約 100 ms；首幀仍 600~900 ms，mpv log 顯示主要是模擬器 goldfish 解碼器啟動約 320 ms＋首幀解碼約 210 ms，需真機量測確認。計時只在測試建置開啟 |
| 2026-11-13 | 先推上去 | 補英文語言包字串（版本 202611131200），推送到 pilibtr main，未發布新版；真機量測待做 |
| 2026-11-13 | 發佈新版 | `45e696a7f` 版本 v2.2.13（2.2.13+14），release 附 3 個 APK 與 SHA256SUMS（Latest）；issue #96、#97 已關閉。真機首幀尚未量測 |
| 2026-11-13 | 按「下載並安裝」直接跳到 GitHub 頁面 | 原因：發布流程先建 release 再上傳 APK，App 在中間的空檔檢查到 v2.2.13，當時附件清單是空的，於是顯示「找不到適用此裝置的安裝檔」並開啟 release 頁。`lib/utils/update.dart` 找不到安裝檔時先重新檢查一次、取得最新附件清單再找，仍找不到才開網頁。release notes 的 `~` 被 GitHub 當成刪除線，改用 `–`。analyze 0 issue；未 commit |
| 2026-11-14 | 首頁預覽剛好開始播放又在往下滑時介面頓一下 | 推測：預覽用 media_kit 預設 `vo=gpu`，每換一張卡拿到影片尺寸時會在 UI 執行緒同步重設 `vo=gpu`、mpv 重建 GL 輸出。預覽改用 `vo=mediacodec_embed`＋`hwdec=mediacodec`（解碼器直接畫到 surface，預覽固定 H.264）；測試建置加 `UI-LAG`、`FRAME-SLOW`、`TOUCH-LAG` 偵測。模擬器上新舊設定都量不到卡頓（無法重現），預覽畫面正常；需真機確認。未 commit |
| 2026-11-14 | 首頁推薦影片載入很快，相關影片很慢；全域測試 | 模擬器量測：相關影片 playurl 沒有預取，點下後等 1.1~2.0 秒（`cache completed=false`）。可見卡片預取原本只有首頁推薦有，改為全域：新增 `lib/utils/visible_prefetch.dart`，所有影片卡片（`SwipePreviewTarget`，有 cid 者）登記，捲動停止或每 500 ms 收集畫面內、頁面在最上層、分頁可見的卡片交給 `PlayUrlCache.prefetchVisible`；移除 `rcmd/view.dart` 自己的預取。Wi-Fi 狀態改由 connectivity 變化事件維持。修正後相關影片 playurl 40 ms（快取命中）、首幀 442 ms。搜尋結果等沒有 cid 的卡片仍只在觸碰時預取。analyze 無新 issue；未 commit |
| 2026-11-14 | 想法：手機一鍵連到 PiliBTRTV（選擇投放影片；找電視自動搜尋＋QR／IP；第一次要在電視允許；投放後手機暫停） | 完整流程，文件在 `docs/work/cast-to-tv/`。規格審查 10 條全採用（改用子網掃描、202＋輪詢、Content-Type、IP 頻率限制等）。Sonnet 實作電視端（`cast_service.dart`、`cast_playback.dart`、投放配對設定頁、起播／選集覆寫、MPD token）與手機端（`tv_cast.dart`、`cast_sheet.dart`、掃描 `pilibtrtv://cast`）；兩份 diff 審查共確認 11 項並修正。電視模擬器以 curl 驗證配對、拒絕、逾時、忙碌、頻率限制、起播位置、播放中切換、移除配對皆通過。手機投放選單在模擬器無法用 adb 點開，未驗證；番劇、分 P、自動探索、掃 QR 待真機。兩個 repo 都未 commit |
| 2026-11-14 | 發布（TV 版先不要，其他 agent 還在改） | 手機：`68d76d2e5`（更新安裝檔）、`9b899d0a6`（預覽 mediacodec_embed）、`97dc7d71f`（全域可見卡片預取）、`234f5e99d`（投放）、`552384d82`（文件）、`c29d5a78e` 版本 v2.2.14（2.2.14+15），推送並發布 Release（3 APK＋SHA256SUMS，Latest），issue #98～#101 已關閉。電視：`7cc8a54`（投放）、`95fdc73`（版本 1.2.2-btr.26+30）只在本地 main，未推送、未發布，交由另一個 agent（pilibtrtv-43，已在其後 commit `a60a807`）與使用者決定；`docs/work/cast/release-notes-btr.26.md` 未 commit。手機投放需等電視版發布才能用；手機投放選單、番劇／分 P 投放未經實機驗證 |
| 2026-11-14 | 看回報 PLNPFR（v2.2.13、SM-M346B2、Android 16、cookie 登入）並修 1、3、4、5 | 日誌 25 次 `Invalid NAL unit size`（11-05 起就有）。1：推測 BTR 分段從不同 CDN 節點拼接時，節點可能是另一個編碼版本（檔案大小不同），新增 `_rangeOk` 核對 content-range 總大小，不符的節點標記 `sizeMismatch`，此檔不再使用（未經實機確認）。3：新增「左右滑動調整進度」開關（`Pref.enableSlideSeek`，預設開，`pl_player/view/view.dart` 兩處判斷）。4：「影片卡片預覽」移到 設定 → 播放 → 播放行為，說明寫明關閉後所有清單都不預覽。5：cookie-only 登入時空間頁 app API 視為未登入，關注狀態改由 web `/x/relation` 校正（`member/controller.dart` `_syncWebRelation`）。2（全螢幕上方被切）待使用者確認畫面比例與「移除安全邊距」設定。語言包版本 202611141500。analyze 39（無新增）；未 commit、未實機測試。另：PiliBTRTV btr.26（含投放）已由另一個 agent 發布，v2.2.14 說明改為需要 btr.26 以上 |
| 2026-11-14 | 發布 | `46ab6fcd1`（BTR 檔案大小核對）、`f6bc9d1de`（空間頁關注）、`d75337502`（左右滑動開關、預覽設定位置）、`ac290b36f` 版本 v2.2.15（2.2.15+16），推送並發布 Release（Latest），issue #102～#104 已關閉。未經實機驗證 |
| 2026-11-14 | 做介紹 App 的影片發 B 站（剪好成片、只有字幕、只介紹手機版） | 模擬器 PiliBTR_Test 裝 v2.2.15 錄 6 段（首頁、觸碰預覽、開影片、小視窗、快取下載、設定），ffmpeg 合成 1920×1080、63 秒、字幕＋靜音音軌：`C:\Users\abcz0\Downloads\PiliBTR_intro\PiliBTR_intro.mp4`；腳本與投稿標題、簡介、標籤在同資料夾 `script.md`，重剪用 `build.py`。投放與 CDN 面板未入鏡（模擬器點不到播放器上方按鈕） |
| 2026-11-14 | 直式長影片無法縮小視窗 | 原因：直式影片標頭高於 pinned 高度，外層 ExtendedNestedScrollView 的垂直拖曳 18 px 先贏，播放器（36 px）的斜向下滑判定不到。`PlayerScaleGestureRecognizer` 在可縮小時斜向往下 12 px 就 accept。模擬器驗證：直式影片斜向下滑成功縮成小視窗，往上滑仍進全螢幕。`4af0cc7e3` |
| 2026-11-14 | 發布 | `348ac905c` 版本 v2.2.16（2.2.16+17），推送並發布 Release（Latest），issue 105 已關閉 |
| 2026-11-14 | 一鍵投放怎麼用；掃 QR 顯示「已加入電視」但按投放沒反應、電視沒跳允許 | 電視模擬器（btr.26）用 curl 送投放請求，電視正常跳出允許，電視端沒問題；手機是投放選單沒開、請求沒送出。推測：選單用播放器控制列按鈕的 context 開，控制列隱藏時 context 失效、例外被吞。`5bb847b41` 改用 GetX 根 Navigator 的 overlay context（同播放器其他選單），失敗時 toast 錯誤。手機模擬器影片卡載入、叫不出控制列，未驗證 |
| 2026-11-14 | 發布 | `79c63a8a1` 版本 v2.2.17（2.2.17+18），先建草稿、上傳 APK 後再公開 |
| 2026-11-15 | v2.2.17 按投放仍然什麼都沒顯示 | debug 版 log：`No MaterialLocalizations found`。真正原因：`cast_sheet.dart` 直接 import `flutter/material`，App 其餘 525 個檔案用 `zh_material`（material_ui），只提供 material_ui 的 MaterialLocalizations（掃描頁以前同一原因）。v2.2.17 的推測錯誤。`deeebb690` 改 import `zh_material`。模擬器驗證：投放選單出現、輸入 IP 找到電視模擬器、手機顯示「請在電視上按允許」、電視跳出允許、允許後電視播放同一集。另：先前模擬器「點不到上方按鈕」是因為截圖到點擊之間控制列已自動隱藏、點到彈幕 |
| 2026-11-15 | 發布 | `3bd3eb7ae` 版本 v2.2.18（2.2.18+19） |
| 2026-11-16 | 看回報 EEBAPR（功能建議）並實作：全螢幕橫向畫面邊界、音調調整 | 使用者選四邊各自調、半音 ±12、邊界永久／音調每部影片重設、播放器選單＋設定頁。音調改用 mpv 內建 `format` out-srate＋`scaletempo`（ffmpeg 只編了 aresample／dynaudnorm／loudnorm／equalizer／alimiter）。Sonnet diff 審查採用：讀回比對取樣率、失敗後強制重設、開新影片前先清濾鏡、拖動放開才套用、scale 用 48000/rate、面板可捲動、邊界 clamp；未採用：cid 為 null 時也重設（本地檔案無換畫質需求）。analyze 0 issue；未 commit、未實機測試（音調的 A/V 同步與音量標準化同時開啟的情況待驗證） |
| 2026-11-16 | 推送並發布 | `e847115d3`（畫面邊界、音調）、`bfcc690a2`（文件）、`560ad8dba` 版本 v2.2.19（2.2.19+20），先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest），issue #108、#109 已關閉。未經實機驗證 |
| 2026-11-17 | 修回報 LJHE6A（v2.2.19、SM-S9470、Android 17）：拖動進度後畫面卡住 | 使用者補充：畫面永久停住、聲音繼續；開發者手機正常。模擬器（API 36）seek 只有網路造成的 3–10 秒緩衝，強制 AAudio 也未重現。v2.2.19 的改動（音調、畫面邊界）與此無關。推測同上游 PiliPlus #2544（三星 S 系列 AAudio 跳轉後畫面卡死）：`f4967cb3d` 預設 ao 改 `opensles,audiotrack,aaudio`、舊預設值視為未自訂、設定說明加註、回報加上 current-ao／hwdec-current。analyze 通過；未推送、未實機驗證。GitHub issue #112（開著，等驗證）。另一份 3HNRD3（v2.2.18，續播未記憶位置）本次未處理 |
| 2026-11-17 | 發布並回覆回報者 | `767b827cf` 版本 v2.2.20（2.2.20+21），`report_status.json` LJHE6A 標為已解決；推到 pilibtr main，先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest），issue #112 已關閉。未實機驗證 |
| 2026-11-17 | 修回報 TTWRU4（v2.2.19、SM-M346B2、Android 16）：清單播 A 接續到 B，在 B 縮小成小視窗再點回去會跳回 A | 原因：`MiniPlayer.show` 存的是頁面路由參數 `videoDetailController.args`（開頁時 A 的 bvid／cid），切換分 P、選集、清單項目只改 controller 欄位不改 args，`MiniPlayer.expand` 用舊 args 開頁。新增 `VideoDetailController.currentArgs()`：以目前的 bvid、aid、cid、epId、seasonId（番劇取 `pgcIntroController.seasonId`）、cover、isVertical、本地檔案 entry 覆寫，接續播放清單的 `oid` 改為目前 aid；`video/view.dart` 縮小時改傳它。日誌中的 `Invalid NAL unit size` 與本問題無關。analyze 通過；未做獨立審查（低風險）；`1a94d47a3`，未實機驗證 |
| 2026-11-17 | 發布 | `ebeaa4ab1` 版本 v2.2.21（2.2.21+22），推送並發布 Release（Latest，3 APK＋SHA256SUMS），issue #113 已關閉，`report_status.json` TTWRU4 標為已解決。未實機驗證 |
| 2026-11-18 | 回報（v2.2.21）：快取與下載的影片沒有倍速按鈕、預設 2.0 倍速無效、沒有進度記憶 | 原因：快取與 MP4 下載都用 `showVideoPopup` 彈出播放器，它沒有倍速功能，也不讀預設倍速與 `watchProgress`。加倍速選單、套用 `Pref.playSpeedDefault`、以 cid 存取 `watchProgress`（和影片頁的快取進度相同格式，卡片進度標籤會更新）。analyze 通過；未做獨立審查；`d7a4ed2f1`，未實機驗證 |
| 2026-11-18 | commit 並發布 v2.2.22 | `f450b544c` 版本 v2.2.22（2.2.22+23），推到 pilibtr main，先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest），issue #114 已關閉。未實機驗證 |
| 2026-11-22 | 回報（v2.2.22）：快取／下載影片全螢幕看一陣子後亮度自動大降 | 原因：彈出播放器 `video_popup_player.dart` 沒有啟用 wakelock（主播放器在 `controller.dart` 有），系統依螢幕逾時先調暗再關螢幕。播放時 `WakelockPlus.enable()`，暫停與 dispose 時 `disable()`（開啟彈出播放器時主播放器已暫停，不會互相影響）。analyze 通過；未做獨立審查（低風險）；`3a7d85ce9`，未實機驗證 |
| 2026-11-22 | 發布 | `09d1c071e` 版本 v2.2.23（2.2.23+24），推到 pilibtr main，先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest），issue #115 已關閉。未實機驗證 |
| 2026-11-25 | 分析回報 9RMK5Y、KS4RCQ（v2.2.22／v2.2.23、SM-S9380、Android 17）、JRFCPH（TV 版 v1.2.2-btr.28）並修正 | 原因：`btr_proxy.dart` 的 `_sources` 上限 32、依建立順序淘汰，卡片預熱／預載不斷建立新 source，播放中影片的 source 被移除，之後 seek／重連都拿到 404，mpv 記錄 `Seek failed (to …, size 0)`。改為 LRU、服務中不淘汰、id↔URL 另存可重建。Sonnet 獨立審查無高風險，採用「id 順序也要刷新」「服務中不淘汰」兩項。analyze 通過；`4d1ea86b4`，未實機驗證。CastSheet null check 為 v2.2.18 前的舊紀錄；TabBar RangeError 無 app 堆疊未處理；JRFCPH 無錯誤，只有換片時 UI 卡頓，屬 TV 專案 |
| 2026-11-25 | 發布 | `01ccbd505` 版本 v2.2.24（2.2.24+25），推到 pilibtr main，先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest），issue #116 已關閉，`report_status.json` 9RMK5Y、KS4RCQ 標為已解決（`e514c2d0d`）。未實機驗證 |
| 2026-11-29 | 修進度條拖動預覽（預覽固定在中間、不隨進度變動）；回報 K84ZEP、72BWA3 寫成 GitHub issue | 預覽改依 `seekPosition / duration` 定位在拖動點上方；格子大小改用解碼後的圖片尺寸、修正列計算、空 index 下次拖動重抓。實測 videoshot API：新影片縮圖 480×270×100 格（4800×2700），部分影片偶爾回傳空 index。「畫面固定不變」的確切原因未在實機確認。analyze 通過；未做獨立審查（低風險）；未 commit、未實機驗證。新增 issue #121（關注分組篩選）、#122（頻道／清單觀看進度條） |
| 2026-11-29 | 使用者回報 #118 #119 #120 #121 未修，另要求動態頁影片卡單欄 | Explore 查原因：#118 彈窗下載箭頭其實是存封面圖；#119 長按會先停預覽再開靜態彈窗；#120 捲動直接 `cancelUpNext` 丟掉下一部；動態頁兩欄是因瀑布流預設跟隨橫屏設定（Android 手機為開）。使用者選擇：下載改為只下載影片、彈窗內播預覽、動態頁全部分頁單欄、分組用分頁列右側下拉。實作：#118／#119 Claude Sonnet（生命週期）、#121 agy gemini-3.8-flash-high（第一次因執行 shell 被拒、補規則後完成；主對話修 3 個 null 錯誤、翻頁上限 10→30、空頁不結束列表）、#120 與單欄主對話。analyze 無新問題；未做獨立審查；未 commit、未實機驗證 |
| 2026-11-29 | 實機回饋：下載提示太大、彈窗預覽要能左右滑、預覽要有彈幕、主播放器拖動仍無預覽、取消「繼續播放」按鈕 | 下載改右上角圓形進度按鈕、移除收合列播放按鈕、修 videoshot 卡在 Loading（主對話）；彈窗左右滑＋預覽彈幕（Sonnet）。模擬器 debug 版確認主播放器拖動預覽出現且跟著進度移動。改動檔案 analyze 0 issue；未做獨立審查；未 commit |
| 2026-11-29 | 使用者：拖動不要縮圖卡，主畫面直接即時顯示拖到的位置 | `PlPlayerController.scrubTo`／`endScrub`：拖動中每 150 ms 以 mpv `seek <秒> absolute+keyframes` 即時跳轉，放開後 `seekTo` 精確跳轉；畫面左右滑與進度條觸控拖動都改用它，桌面滑鼠懸停仍用縮圖預覽。analyze 通過；未 commit、待實機測試 |
| 2026-11-30 | 使用者回報：左右滑主影片時手指停住，畫面重複播 0.幾秒循環並閃緩衝圖示 | 原因：拖動中影片仍在播放，每次關鍵影格 seek 都跳回同一個關鍵影格再播一小段。修正：拖動中直接暫停 mpv（`set pause yes`），放開後恢復原播放狀態；目標與上次 seek 差距小於 200 ms 時不再 seek。analyze 通過；未 commit、待實機測試 |
| 2026-11-30 | 使用者：拖動預覽影格間隔很大、不跟手 | 改成精確 seek（`absolute+exact`，暫停中解碼到目標影格），節流 150→100 ms，略過差距 200→80 ms。未 commit、待實機測試 |
| 2026-11-30 | 使用者：commit 並發布 | 拆成 5 個 commit＋版本號 v2.2.25（b22fa79e1），推送 pilibtr main，發布 v2.2.25（Latest，3 個 APK＋SHA256SUMS）；#118–#121 已關閉，新增已關閉 issue #123–#125 |
| 2026-11-30 | 使用者回報：詳細頁播放中往下滑相關影片，主影片縮小並暫停 | 原因：觸控相關影片卡開始預覽，相關清單在預覽時暫停主影片，暫停後標頭不再固定播放器。修正：新增 `SwipePreviewBlock`，主影片播放中相關清單不觸發觸控／滑動預覽（長按預覽不受影響）。analyze 通過；未 commit、待實機測試 |
| 2026-11-30 | 使用者：commit 並發布 | 修正 58e27a9fb＋版本號 v2.2.26（569fadbfc），發布 v2.2.26（Latest）；新增已關閉 issue #126 |
| 2026-11-30 | 回報 F53LEB（v2.2.26、SM-M346B2、Android 16）：切換分組後切回「全部關注」沒反應；另回報控制列隱藏時底部細進度條無法直接拖動 | 分組原因：「全部關注」選項的 value 是 null，`PopupMenuButton` 把 null 當成取消，不呼叫 `onSelected`；改用 `PopupMenuItem.onTap`（`dynamics/view.dart`）。進度條原因：控制列隱藏時的細進度條只顯示、沒有拖動回呼。在播放器底部加 48 px 觸控帶（實機回饋 24 px 太窄），最底部 16 px 點一下直接跳轉、往上點一下照舊叫出控制列。實機回饋進度條下方（分頁列）無法操作：手指有一半落在播放器外，改為共用元件 `BtmProgressTouchStrip`（`pl_player/widgets/btm_progress_touch.dart`），播放器內一條、影片頁分頁列頂端 16 px 再一條（直向、非全螢幕、未收合時；點擊限最上 12 px）；顯示判斷移到 `PlPlayerController.btmProgressOffstage`（只在行動裝置、細進度條顯示中、未鎖定時），左右拖動依手指位置即時 `scrubTo`，放開 `seekTo`；顯示判斷抽成 `_btmProgressOffstage`（`pl_player/view/view.dart`）。日誌中的 `Invalid NAL unit size`／`Immediate exit requested` 與本次無關。analyze 通過；未做獨立審查（低風險）；未 commit、待實機測試 |
| 2026-11-30 | 使用者：commit 並發布 | `8abd5798d`（分組修正）、`f9840e7fa`（細進度條拖動／點擊）、版本號 v2.2.27（2.2.27+28，`9e7161022`）推到 pilibtr main；先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest）；新增已關閉 issue #127、#128；`report_status.json` F53LEB 標為已解決 |
| 2026-11-30 | 使用者：GitHub issue 的回覆要讓回報者直接在 App 內看到 | 使用者選擇：`report_status.json` 每筆可填 `"issue": N` 對應；App 只顯示＋「在 GitHub 開啟」；「我的」頁與「關於 → 回報紀錄」紅點。新增 `services/feedback_replies.dart`（未登入 GitHub API 讀 issue 留言、精簡快取、已讀 id、啟動／回前景 30 分鐘節流、403/429 依 x-ratelimit-reset 暫停、回報頁 5 分鐘內用快取、下拉強制），回報紀錄頁顯示留言（開發者標示、「新」標、同 issue 只顯示一次）。Sonnet 獨立審查採用：快取算紅點、失敗不鎖節流、精簡快取與清除、已讀取最大值、限額處理、issue 接受字串；不採用：超過 100 則留言分頁（有開啟 GitHub 按鈕）、頁面開著時回前景不刷新。analyze 通過；未 commit、待實機測試 |
| 2026-11-30 | 使用者：做 GitHub Action 同步（選擇 issue → report_status.json） | 新增 `.github/workflows/report_status_sync.yml`：issues opened／edited／closed／reopened／labeled／unlabeled（另可手動指定 issue）時，從標題與內文找「回報 XXXXXX」「Report: XXXXXX」形式的代碼（字元集同 `kReportIdChars`），寫入 `issue`、`status`（開啟 → in_progress、關閉 → resolved、關閉＋`cannot-reproduce` 標籤 → cannot_reproduce）、`updated`（台灣日期），沒有 note 時用 issue 標題；有變化才由 github-actions[bot] commit 到 main。build 類 workflow 只有 workflow_dispatch，不會被觸發。本機測過正規式；未 commit、未推送 |
| 2026-11-30 | 使用者：改 Apps Script，App 回報自動開 GitHub issue | Apps Script 在 PiliBTRTV repo `docs/report-gmail/apps_script.gs`：新增 `createIssue`，只對 `app == PiliBTR` 且 `publicIssue == true` 的回報開 issue（標題 `[回報 ID] 類型：描述前 50 字`，內文只有編號、類型、版本、裝置、Android 與放在 `~~~~text` 區塊的描述；日誌與安裝 ID 只寄信），token 放指令碼屬性 `GITHUB_TOKEN`，失敗不影響寄信，信件加 issue 網址；README 加部署步驟。App 送出時加 `publicIssue: true` 與 `description`，回報頁說明描述會公開。workflow 略過 TEST 開頭編號。node 模擬測試 createIssue 通過、App analyze 通過；未 commit，Apps Script 需使用者自行設定 token 並重新部署 |
| 2026-11-30 | 使用者：commit 並發布 | `456fea366`（App 內看 issue 回覆）、`6d5eff477`（回報標記可公開）、`8cad2934a`（同步 workflow）、版本號 v2.2.28（2.2.28+29，`f24b38427`）推到 pilibtr main。手動對 #127 跑 workflow：bot commit `9d412cf7b` 把 F53LEB 寫入 `"issue": 127`。建 issue #129、#130 時發現共用 concurrency group 會取消排隊中的執行（兩個 issue 前後幾秒內會丟掉一個），改為依 issue 分組（`3e2df6cd4`）。使用者另要求關於頁回報入口只留「回報問題與建議」與「回報紀錄」：移除「問題反饋」、改名（`7156702fa`），併入 v2.2.28 重新建置並取代草稿檔案。發布 v2.2.28（Latest，3 APK＋SHA256SUMS，tag 在 `7156702fa`）。PiliBTRTV 的 Apps Script 改動未 commit，需使用者設定 `GITHUB_TOKEN` 並重新部署 |
| 2026-12-03 | 使用者回報：動態頁選「特別關注」一直顯示骨架，切到其他分組畫面仍停在特別關注 | 原因：分組篩選逐頁掃整個關注動態（最多串行 30 頁），成員少時要掃很久；切換分組時舊請求仍在跑，`queryData` 因 `isLoading` 直接 return，新分組的 reload 被擋掉；`selectGroup` 載入成員中再點其他分組也會被忽略。修正（`dynamics_tab/controller.dart`）：成員 ≤20 的分組改為並行抓每位成員的空間動態，依 `pub_ts` 合併（`_GroupMerge`，每頁 20 筆、每頁最多 5 輪請求、依 id 去重、投稿／專欄依類型過濾，番劇與大分組維持舊掃描）；`_gen` 世代號讓舊請求提早停止、結果丟棄，`onReload` 等舊請求結束再重載；`selectGroup` 改為最後一次選擇為準。Sonnet 獨立審查採用：合併到底時重複載入、無輪數上限、例外使 isLoading 卡住、空頁誤判結束、onReload 例外、分組載入中切換被丟棄；不採用：單一成員失敗靜默略過、下拉重整在載入中被忽略（原有行為）。analyze 通過；未 commit、待實機測試 |
| 2026-12-03 | 回報 UAVLTF（v2.2.28、SM-S9380、Android 17）：影片緩衝很慢 | 日誌只有 `Immediate exit requested`（停止播放時的正常訊息）、`Invalid NAL unit size`（seek 後短暫解碼錯誤）與 `simple_scaffold.dart:73` 的 null check 例外，看不出緩衝慢的原因。`report_status.json` 回覆 in_progress，請改海外 CDN 並附 CDN 狀態截圖（`0dffab84b`，已推送）。另修 `SimpleScaffold` 在 body 暫時沒有 render child 時不再 null check 例外。未 commit |
| 2026-12-03 | 使用者：回報仍無法同步到 GitHub | UAVLTF（12-03）沒有對應 issue。App 已送 `publicIssue: true`，問題在 Apps Script 端（未部署新版、沒有 `GITHUB_TOKEN`、或 token 權限不足）；請使用者看 UAVLTF 信件中「GitHub issue：（未建立：原因）」那行確認 |
| 2026-12-04 | 使用者：發布 v2.2.29 | 版本號 v2.2.29（2.2.29+30，`a21d4766d`）推到 pilibtr main；新增已關閉 issue #131（特別關注載入／切換分組，`551a76a8f`）、#132（SimpleScaffold null check，`fba7c5848`）；先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest，tag 在 `a21d4766d`） |
| 2026-12-07 | 使用者回報：影片比例不同時無法斜滑縮小視窗；另有 6 份回報（MM33ET、SC5Z9X、9VY5VG、9LC9FL、MHFDZT、FB5H7H），使用者選擇這次先修手勢相關 | 原因：直式影片的標頭比固定高度高，頁面捲動在 18 px 先贏手勢，只有夠斜（>22°）的拖動會被播放器提早搶下；斜滑區（22°–68°）緊鄰音量區（<18°）；邊緣只排除固定 25 px，小於系統返回手勢區；直連路徑把 CDN 錯誤頁當資料轉給 mpv。修正見「已實作、尚未 commit」。analyze 通過；未做獨立審查（低風險，3 檔約 90 行）；未 commit、未實機驗證 |
| 2026-12-07 | 使用者：發布 | 發布前 Haiku 審查 diff：無錯誤；採用「所有往下手勢關閉時不搶拖動」並修過時註解。`4d491ec58`（手勢）、`217927ba6`（proxy）、版本號 v2.2.30（2.2.30+31，`109929ada`）推到 pilibtr main；新增已關閉 issue #138–#141（#139、#140 由 workflow 把 FB5H7H、9VY5VG 標為 resolved）；MHFDZT 原因未確認，`report_status.json` 標 in_progress；先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest）。未實機驗證 |
| 2026-12-07 | 使用者：處理剩下的回報（緩衝、投放刷新、自訂分組） | MM33ET：日誌顯示 `demuxer-max-bytes: 4194304`（上游預設 4 MB），1080P 以上只夠幾秒，推測是一直緩衝的主因（無法確認是否為「變得比以前差」的原因），預設改 32 MB／30 秒。SC5Z9X：投放選單只搜尋一次 3 秒、沒有重新整理，改為每 5 秒自動重搜。9LC9FL：自訂分組功能已存在（我的關注、設定分組），但入口難找，在動態頁分組下拉加「管理分組…」。analyze 通過；未做獨立審查，主對話自我檢查（3 檔約 70 行）；未 commit、未實機驗證 |
| 2026-12-08 | 使用者：分組要去哪裡設定；希望底欄「關注」也能設定分組（選擇：動態卡片選單、頭像長按、分組下拉內直接管理） | 說明既有入口（我的 → 關注 → 我的關注；已關注 → 設定分組）。實作三個入口與分組管理面板（重用 `GroupPanel`、`FollowChildPage` 選擇模式、`userRelation` 讀目前分組）。Sonnet 獨立審查採用：只在真的有變動時才重刷動態頁、先關 loading 再提示、`setUserGroups` 例外時關 loading、成員頁 controller tag 每頁唯一、投放掃描 QR 時停止背景搜尋、電視連續兩輪沒找到才移除；不採用：請求期間卡片被卸載時不開面板（機率低、無害）。analyze 無新問題；未 commit、未實機驗證 |
| 2026-12-08 | 使用者：直向影片頁中間往下滑也要能變成縮小視窗；另回報很耗電（22 分鐘、CPU 11 分鐘、約 300 萬個行動數據封包） | 手勢：非全螢幕時中間區域直下滑原本只在「全螢幕手勢反轉」開啟時進全螢幕，否則無作用；改為小視窗滑動開啟且未反轉時，中間直下滑也進入小視窗（`pl_player/view/view.dart`）。analyze 通過；未做獨立審查（低風險，1 檔約 10 行）；未 commit、待實機測試。耗電：每張卡片預熱最多約 2.5 MB、mpv 緩衝 32 MB／30 秒，推算不足以造成 GB 級流量；使用者不想關預載（起播變慢）。數據用量 12/1–12/8 共 24.12 GB（前景 23.49 GB、背景 629 MB），當天螢幕時間 1 小時 8 分，推估約為播放所需的 2–3 倍。新增 `BtrTraffic` 流量統計（`btr_cdn.dart`：節點池 report 累計下載，離線下載的池 `playback: false` 不計；`btr_proxy.dart`：`served` setter 累計給播放器的量、直連路徑下載、預熱下載與被讀取量），CDN 狀態面板顯示本次啟動的下載／給播放器／未使用／預熱（用到）。analyze 通過；未做獨立審查（低風險，只加計數）；未 commit、待使用者用 4G 量測 |
| 2026-12-08 | 使用者：在手機上自動測試 | Sonnet 子代理用 adb 操作實機（R5CY136L62J，行動網路 LTE/5G）。中間直下滑：400 ms 一次成功開小窗，點小窗回影片頁；左側下滑仍是調亮度。流量（1080P AVC，約 4.5 分鐘）：本次下載 214.4 MB、給播放器 173.5 MB、未使用 40.9 MB、預熱 35.0 MB（用到 1.3 MB）；Android uid rx 差 213.6 MiB，與面板下載量吻合（差 0.4%），代表流量幾乎都經過 BTR。結論：主要用量是影片本身（給播放器每分鐘約 27 MB，約 3.6 Mbps、每小時約 1.6 GB）；可見卡片預熱約佔 16%，幾乎沒被用到；重複下載／取消片段約 7 MB（3%） |
| 2026-12-08 | 使用者：省流量做法（選擇：預熱程度讓使用者選、預設折衷；行動網路優先 HEVC） | 新增設定「預熱程度」（設定 → 首頁推薦；`Pref.visibleWarmLevel`：0 只取播放網址、1 夠用約 1 秒（預設）、2 完整約 3 秒），只影響畫面上卡片的預熱，手指碰卡片的預覽預熱維持 3 秒；`warmBytes` 加 `seconds`，上下限依秒數縮放（1080P 每張約 0.5 MB，原本約 1.2–2 MB）。行動網路解碼格式未設定時：使用者自訂過全域格式就照全域，否則預設 HEVC → AVC（不放 AV1，避免沒硬體解碼時改用軟體解碼更耗電）。analyze 通過；未做獨立審查（低風險，5 檔約 60 行）；release APK 已安裝到手機，未 commit、待實機量測 |
| 2026-12-08 | 使用者：自動測試流量（新版） | Sonnet 子代理實機重測（LTE/5G）。原影片搜不到，改用同作者「F1賽車工作原理」（1080P，解碼格式 HEVC）。約 5.3 分鐘：下載 121.3 MB、給播放器 110.1 MB、未使用 11.2 MB、預熱 7.5 MB（用到 0.4 MB）；給播放器每分鐘約 13–15 MB（上次 AVC 約 27 MB）；未使用佔比 19% → 9%；uid rx 與面板差約 2%。影片不同，無法嚴格歸因，但方向一致：行動網路改用 HEVC、預熱縮小後流量約減半。未 commit |
| 2026-12-08 | 使用者：commit 並發布 v2.2.31（選擇：連同先前未 commit 的分組管理、投放重搜、緩衝預設一起發布） | `d827af557`（分組管理）、`31381b665`（投放重搜）、`43f0baaec`（緩衝 32 MB／30 秒，storage_pref 只暫存該段）、`8f5ecc76b`（中間下滑小視窗）、`cfad3fab0`（流量統計）、`0ce88973f`（預熱程度＋行動網路 HEVC）、版本號 v2.2.31（2.2.31+32，`2ef8d59d1`）推到 pilibtr main；新增已關閉 issue #142–#147（#142、#143 含回報 9LC9FL、SC5Z9X 代碼）；先建草稿、上傳 3 APK＋SHA256SUMS 後公開 |
| 2026-12-09 | 使用者：小視窗拖到螢幕中下方要跳出關閉選項，拖到上面就關閉 | `mini_player.dart`：單指拖動超過 32 px 且手指在螢幕下方 55% 時，底部中央（底欄上方）淡入圓形「✕」；手指離「✕」56 px 內時變大變紅、震動、小視窗半透明，放開即 `MiniPlayer.close()`，否則照常吸附角落；雙指縮放時不顯示。overlay 改回傳全螢幕 Stack（只有子元件接收觸控，「✕」IgnorePointer 畫在視窗上層）。analyze 通過；未做獨立審查（低風險，1 檔約 95 行）；release APK 已安裝到手機，未 commit、待實機測試 |
| 2026-12-09 | 使用者：「✕」很醜、沒有動畫、沒有震動 | 沒震動原因：`feedBack()` 受「觸覺回饋」設定控制（預設關），改直接用 `HapticFeedback`（吸上 medium、關閉 heavy）。重新設計：底部漸層淡入；「✕」改半透明白圓＋白框＋陰影、下方「拖到這裡關閉」，從下方彈上（easeOutBack）；吸上時視窗縮到寬 112 並吸到「✕」中心（`AnimatedPositioned` 200 ms），「✕」放大 1.25 變紅、提示字淡出；放開時視窗縮進「✕」並淡出再關閉。analyze 通過；未做獨立審查（低風險）；已安裝到手機，未 commit、待實機測試 |
| 2026-12-09 | 使用者：幫我測試；測試完發布 | 實機測試（Sonnet 子代理 run3、run4，主對話 run5）：漸層、「✕」、吸附、移開恢復、放開角落、放開關閉都正常，`dumpsys vibrator_manager` 有吸附（constant=3）與關閉（constant=6）兩筆震動。修正：提示字加深色膠囊底、漸層加深；吸附時視窗依對角線縮進紅圈、紅圈改用 Stack 對準吸附點（原本 Column 讓紅圈偏高，視窗底部露出）。`ed2404898`（功能）、版本號 v2.2.32（2.2.32+33，`2bd109e2b`）推到 pilibtr main；新增已關閉 issue #148；先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest） |
| 2026-12-10 | 使用者：解決全部 open issue；把回報 CBJNCM 日誌同步到 issue；完成就直接關閉 issue | 實作 #133（橫向版面清單捲回頂端重新倒數）、#134／#135（全螢幕推薦面板暫停／恢復倒數、跟手拉出）、#136（自動旋轉關閉時退出全螢幕回直向）、#58（豎屏先退出全螢幕）、#149（點作者轉小視窗，新設定預設開；多影片同時播放不做）、#122（觀看紀錄 API 補頻道進度，最多 4 頁、3 秒逾時、綁帳號）。Sonnet 子代理審查 diff，採用：面板位移改以面板高度為單位、dispose 延後關面板、點卡片旗標、controlsLock 檢查、豎屏不鎖直向於橫向版面、快取失敗冷卻與帳號綁定；不採用：桌面右鍵入口（非行動）、橫向頂端拖動立即恢復（符合需求）。dart format 造成的無關改動已還原。analyze 0 錯誤；未實機測試、未 commit。關閉 #117（已由 #126 修正）、#111（說明）、其餘 7 個已實作 issue。CBJNCM 日誌檔不在 Downloads，未同步 |
| 2026-12-10 | 使用者：發布 | 拆成 6 個功能 commit＋版本號 v2.2.33（`89a171b18`），ff 同步 bot commit 後推到 pilibtr main；release 先建草稿、上傳 3 APK＋SHA256SUMS 後公開（Latest）。issue 已在前一步關閉，未另開 issue |
| 2026-12-13 | 使用者：看回報 G33Q8V（藍芽耳機畫面延遲建議）；先做延遲設定 | 日誌 75 筆為 demuxer／本機代理警告，與建議無關。新增「藍芽音畫延遲」設定（mpv `audio-delay`），S 級精簡流程，主對話實作；analyze 0 問題；未做獨立審查（低風險）；未實機測試、未 commit。延遲測試畫面（閃光＋嗶聲）待辦 |
| 2026-12-13 | 使用者：發布 | commit `3d0e9c708`（Closes #150）＋版本號 v2.2.34（`be0204001`），推到 pilibtr main；release 草稿上傳 3 APK＋SHA256SUMS 後公開（Latest）。#150 自動關閉，bot 同步 G33Q8V 為 resolved（`77189cdfb`） |
| 2026-12-21 | 使用者：分析回報 G99Z7Q、YRT2LK、MVW7Y2（#151～#153） | 在這台主機 clone repo 到 `C:\private_project\PiliBTR`，建立 CodeGraph 索引（1,482 個檔案），`.gitignore` 加 `.codegraph/`（未 commit）。G99Z7Q（#151）：作者頁影片列表用 `HistoryProgressCache.ensureLoaded()`／`fill()`（`lib/pages/member_video/controller.dart:144`）補上觀看進度並在 `video_card_h_member_video.dart:147` 畫進度條；「我的訂閱」播放清單頁 `SubDetailController.customGetData()` 只呼叫 `FavHttp.favSeasonList`，`sub_video_card.dart` 也沒有進度條，所以看不到進度。修法：`SubDetailController` 同樣先 `ensureLoaded()`，再依 `SubDetailItemModel.bvid` 查快取，`SubVideoCard` 加 `VideoProgressIndicator`（快取只含最近 100 筆歷史）。YRT2LK（#152）與 MVW7Y2（#153）是同一台 SM-S9380 的兩次回報，日誌內容完全相同，只有錯誤等級：最新一筆是 12-16 的 `Immediate exit requested`（切換影片時 mpv 中斷連線，屬正常），回報時間 12-18 沒有任何紀錄，無法判斷變慢原因。「響應超時，請稍後重試！」來自 `AccountManager.dioError` 的 `receiveTimeout`（API 請求 10 秒，`lib/http/init.dart:208`），是 B 站 API 回應慢，不是影片串流。需要請使用者提供網路環境、出現訊息的頁面，以及播放器選單「CDN 狀態」面板截圖。未修改程式碼 |
| 2026-12-21 | 使用者：先修 G99Z7Q 再擬回覆；將所有錯誤都修正；修正完並發布 | G99Z7Q（#151）：`SubDetailItemModel` 新增 `history`；`HistoryProgressCache` 新增 `lookup(bvid)`（`fill()` 改用它）；`SubDetailController.customGetData()` 與 `ensureLoaded()` 並行，再依 bvid 補進度；`SubVideoCardH` 封面有進度時畫 `VideoProgressIndicator`，標籤顯示「已看/總長」或「已看完」（同作者頁）。`dart analyze` 無問題（這台未開開發人員模式，`flutter analyze`／`flutter build` 因 symlink 無法執行）。日誌其他錯誤：投放選單 `MaterialLocalizations` null（已由 `deeebb690` 修正）、`simple_scaffold.dart:73` null check（已由 `fba7c5848` 修正）、`TabBar` `RangeError (length): Only valid value is 0: 5`（11-17，堆疊沒有 App 內位置，無法定位）、其餘為 mpv 解碼／串流層警告（`Invalid NAL unit size`、`releaseOutputBuffer() is valid only at Executing states`、`Immediate exit requested`、`Seek failed`），不是 App 程式錯誤。這台沒有簽章金鑰與 `gh`，未發布；未實機驗證 |
