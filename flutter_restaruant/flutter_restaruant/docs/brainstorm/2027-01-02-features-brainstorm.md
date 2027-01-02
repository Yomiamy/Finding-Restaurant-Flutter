# 餐廳探索與訂位 Flutter App 專案審計、競品對標與全方位創新功能提案報告
# (Restaurant Exploration Flutter App Audit, Benchmarking & Feature Ideation Master Report)

---

## 摘要 (Executive Summary)

本報告針對 `Finding-Restaurant-Flutter/flutter_restaruant` 專案進行深度的程式碼稽核 (Codebase Audit)、架構缺陷評估 (Linus Taste Rating)、全球與區域頂尖競品對標 (Competitor Benchmarking)，並提出涵蓋**空間地圖互動 (Spatial UX)**、**情境化社群 (Community & Context)**、**微訂位閉環 (Micro-Booking Engine)** 以及 **AI 個人化決策 (AI Taste & Multimodal Vision)** 的全方位創新功能與既有缺陷修復方案。

本報告整合了架構審計與競品探索報告之事實與推理鏈，產出符合產業界最高標準的產品與技術發展路線圖 (Strategic Product Roadmap) 及 RICE / ICE 雙優先級評估矩陣。

> **2026-09-30 新增第 9 章**：桌面版 (macOS) 與網頁版 (Web) 平台擴展評估。核心結論：Web 版受 Yelp API 不支援 CORS 所限，**以 P0「Server-side Broker」為硬性前置**；同日決議採 **Web 精簡版 (W-B) + 原生 macOS (M-B)**，深層連結以內建 `onGenerateRoute` 實作（不導入 `go_router`）、首版無廣告、升級 Firebase Blaze（見 §9.8）。檔名日期前綴同步更新為 `2026-09-30`（以 `git mv` 改名保留歷史；其他文件內引用的舊檔名屬史實紀錄，不隨之更動）。**2026-10-22 補記**：檔名前綴其後已再更新為 `2026-10-22`，上述 `2026-09-30` 為當時狀態。**2026-10-25 補記**：檔名前綴再更新為 `2026-10-25`。**2026-10-26 補記**：檔名前綴再更新為 `2026-10-26`。**2026-11-01 補記**：檔名前綴再更新為 `2026-11-01`。A-8.7 解除 GPS 強制綁定與價格字串過濾已完成 (Issue #169 / PR #170)。**2026-11-02 補記**：檔名前綴再更新為 `2026-11-02`。A-8.6 根治 Yelp 關鍵字假搜尋缺陷：廢除本地記憶體 50 筆過濾，直通遠端 `term` 查詢已完成 (Issue #171 / PR #172)。**2026-11-04 補記**：A-8.10 擴充 Yelp 搜尋進階篩選（`categories`、`radius`、`open_now` 與 1,000 筆分頁邊界防護）已完成底層 API／Repository／`FilterConfigs` 管線 (Issue #173 / PR #174)；`FilterPage` 僅完成菜系 UI (#178)，尚缺 `radius` 與 `open_now` 控制項（列為 🟡 部分完成）。**2026-11-04 補記 (二)**：E-8.6 BLoC 測試統一改用 `blocTest` 宣告式結構已完成 (Issue #175 / PR #176)。**2026-11-10 補記**：A-8.12 菜系分類篩選與四列橫向滾動已合入主幹 (Issue #177 / PR #178)。**2026-11-11 補記**：檔名前綴更新為 `2026-11-11`。A-8.9 串接 Yelp Autocomplete API 實現搜尋即時補全與聯想已完成 (Issue #180 / PR #181)，落地於 `AutocompleteBloc`、`RestaurantSearchDelegate` 與 `MainPage` AppBar 常駐搜尋按鈕整合。**2026-11-14 補記**：檔名前綴更新為 `2026-11-14`。F-2.3 雙排瀑布流 UGC 食記與 15 秒探店短影片已完成 (Issue #182 / PR #183)，落地於 `UgcNoteDataSource`、`NotesFeedBloc`、`NotesFeedPage`、`NoteDetailPage` 及 `DrawerWidget` 探店筆記入口。**2026-11-15 補記**：檔名前綴更新為 `2026-11-15`；全面校對文件與 `main` 實況：更正 `A-8.10` 為 🟡 部分完成、同步 `F-0.2`／`F-3.3`／`MapWidget`／`§3` `fluster` 狀態標記、修正 `F-3.2`／`F-3.3` 編號對照與 Phase 1 計數（`23/24`）、並更新 `UI-8.3`（48 處）／`UI-8.4`（30 處／15 檔）／`UI-9.3`（8 檔 `MediaQuery`）實查數據與過時路徑說明。**2026-11-19 補記**：檔名前綴更新為 `2026-11-19`。F-2.4 筆記地點打卡 Tag 點擊彈出輕量餐廳摘要 BottomSheet 已完成 (Issue #184 / PR #185)，落地於 `UgcNoteDto`／`UgcNoteEntity`（新增可選標準化 `restaurantId`）、`NoteRestaurantSheetBloc`、`NoteRestaurantSummarySheet`、`NoteDetailPage` 與 `NotesFeedPage` 雙入口串接，以及 `FavorRepository.isFavor`、Yelp 商家 ID 格式校驗與 `RestaurantDetailPage` 空 `hours` 防護；並同步訂定 `BLoC` vs `StatefulWidget`（`setState`）硬性邊界，將 `FilterPage` 菜系載入重構遷入 `FilterCuisineBloc`。**2026-11-21 補記**：檔名前綴更新為 `2026-11-21`。A-8.10 `FilterPage` 搜尋半徑（`radius`）與僅看營業中（`open_now`）UI 控制項已補齊完成 (Issue #186 / PR #187)，落地於 `RadiusChipsWidget`、`FilterPage`（`SwitchListTile` 連動收合 `CupertinoDatePicker` 並保留原 `_openAtDateTime`）、`FilterConfigs.fromUI` 不變量正規化（`_maxRadiusMeters = 40000`）及 `SortBy` 枚舉窮盡式顯示對照；另將除錯工具套件 `flutter_inspector_kit` 由 `^2.9.0` 升級至 `^3.1.0` (Issue #188 / PR #189)。**2026-11-23 補記**：檔名前綴更新為 `2026-11-23`。雙語（`en` `/` 與 `zh-tw` `/zh-tw/`）Astro 靜態產品展示官網（`website/`）與 Firebase Hosting 專屬 CI/CD 工作流（`.github/workflows/website.yml`）已完成 (Issue #190 / PR #191)，於不動更 Flutter App 既有程式碼的前提下提供零後端、符合 Spark 免費方案容量預算（`dist/` 合計約 517 KB）的對外產品與架構展示頁。**2026-11-30 補記**：檔名前綴更新為 `2026-11-30`。E-9.1 移除 4 個零使用相依套件（`camera`、`sqflite`、`path_provider`、`firebase_storage`）已完成 (Issue #192 / PR #193)，自 `pubspec.yaml` 移除直接宣告並透過 `flutter pub get` 同步 `pubspec.lock`（`camera`、`sqflite`、`firebase_storage` 及其平台子套件全數移除，`path_provider` 轉為僅以 `transitive` 保留）。**2026-12-01 補記**：檔名前綴更新為 `2026-12-01`。F-2.2 自訂美食地圖社群共編已完成 (Issue #194 / PR #195)，落地於 Firestore `food_maps/{mapId}`（含 `items` 子集合與防枚舉索引 `food_map_invites/{inviteCode}`）、`FoodMapDataSource`／`FoodMapRepo`、`FoodMapsBloc`／`FoodMapDetailBloc`／`AddToFoodMapBloc`／`ImportFavoritesBloc`、`FoodMapsPage`／`FoodMapDetailPage`／`FoodMapMapView`（8 色成員 Marker 色相＋首字母徽章）、`AddToFoodMapSheet`、`ImportFavoritesSheet`，以及 `DrawerWidget` 與 `RestaurantDetailPage` 雙入口（含訪客登入閘道）。**2026-12-04 補記**：檔名前綴更新為 `2026-12-04`。§7.4 情境 4（M5）AI 一日美食巡禮與行程生成已完成 (Issue #196 / PR #197)，落地於 `FoodCrawlItineraryEntity`／`FoodCrawlStopEntity`／`FoodCrawlTransitEntity`、`foodCrawlSchema`、`FoodCrawlRepository`／`FoodCrawlRepo`、`AiModelConfig`（`food_crawl_*` 參數）、`FoodCrawlBloc`、`FoodCrawlUrlBuilder`（Google Maps 多停靠點路線＋Google Calendar 匯入）、`FoodCrawlSheet`／`ItineraryStopCard`／`FoodCrawlSkeleton`，並整合至 `FavorPage` AppBar 入口與 2～4 間多選模式（`FavorCrawlBottomBar`）。**2026-12-10 補記**：檔名前綴更新為 `2026-12-10`。A-8.1（含 A-8.3 併入結案）餐廳詳情頁錯誤分類與友善提示已完成 (Issue #198 / PR #199)，改以 `AppErrorCode` enum 與 `AppErrorCode.from` 純函式分類例外，搭配 `AppErrorCodeL10n` 多語系對照，落地於 `RestaurantDetailBloc`／`RestaurantDetailPage`（載入失敗顯示原因與重試、收藏失敗以 snackbar 提示並保留詳情）及 `YelpRestaurantDetailDto`／`YelpReviewDto` `checked: true`。**2026-12-19 補記**：檔名前綴更新為 `2026-12-19`。GitHub Actions 升級至 Node 24 runtime（`checkout@v7`／`setup-java@v6`／`upload-artifact@v7`）並將 `release.yml` 的 `track` 改為 `tracks` 已完成 (Issue #211 / PR #212)。**2026-12-20 補記**：檔名前綴更新為 `2026-12-20`。UI-9.3 響應式版面已完成 (Issue #202 / PR #203)，以視窗寬 ≥ 840 為唯一斷點，落地於 `MainNavRail`、`MasterDetailLayout`（主頁／收藏／探店筆記／美食地圖雙欄）、`showAdaptiveSheet`（sheet 改置中 Dialog）與 `mapCarouselFraction`（地圖卡片比例）；內容最大寬度經決議不做。**2026-12-26 補記**：檔名前綴更新為 `2026-12-26`。UI-8.3 `BuildContext` 主題語法糖已完成 (Issue #200 / PR #201)，新增 `ThemeContextExtension` 並將 `lib/` 既有的 `Theme.of(context)` 呼叫全數遷移。**2026-12-26 補記 (二)**：新增第 10 章「競品對標與實查增補待辦」，依修正、優化、待開發分類，並列出待決策事項與建議順序。**2026-12-28 補記**：檔名前綴更新為 `2026-12-28`。E-10.2 最低版本提示與公告已完成 (Issue #222 / PR #223)，以 `announcement_text`、`announcement_blocking` 兩個 Remote Config 參數控制，落地於 `AnnouncementRepo`、`AnnouncementBloc` 與 `AnnouncementGate`。**2027-01-01 補記**：檔名前綴更新為 `2027-01-01`。E-10.2 的公告與阻擋由全螢幕改為 Dialog (Issue #228 / PR #229)，只在主頁檢查與顯示；`AnnouncementGate` 已移除，改由 `MainPage` 以 `showDialog` 開啟 `AnnouncementDialog`。**2027-01-02 補記**：檔名前綴更新為 `2027-01-02`。A-10.1 Firestore 安全規則已納入版控 (Issue #224 / PR #225)，落地於 `firestore.rules`、`firestore_tests/` 與 PR CI 的 `Firestore Rules` job。F-2.2 多人同時加入地圖被拒絕的問題已修正 (Issue #226 / PR #227)。

---

## 📌 實查校正紀錄 (Codebase Re-verification — 2026-08-05)

本次以直接檢視 `lib/` 當前程式碼（branch `main` @ `f643502`）校正既有記載與實況的落差。驗證基準：`flutter analyze` → **`No issues found!`**（維持零警告）。

**新增一項待開發項目（依需求指定最高優先）**

| 項目 | 優先級 | 說明 |
| :--- | :---: | :--- |
| ✅ **整合 `flutter_inspector_kit`**（見 **§2.0 F-0.1**）— **已於 2026-08-05 完成** | **P-1（先於所有既有項目）** | pub.dev `1.9.0`，`dio ^5.2.0` 與本專案 `^5.6.0` 相容。⚠️ 需求原文為 `flutter_inspect_kit`，pub.dev 查無，**正確名為 `flutter_inspector_kit`**。必須以 `kDebugMode` 圍住，否則會把含 `authToken` 的請求 body 暴露給終端使用者。**落地補充**：安裝時需將 Dart SDK 下限由 `3.5.0` 上修至 `3.10.1`；實際接線 5 處／4 檔（原估 4 處）|

> 連帶調整：§3 RICE 表新增一列並將原排名 5～16 順延為 6～17；§4 Roadmap Phase 1 進度改記 9/13；§6.9 Phase 1.5 順序表新增 P-1 前置段。

**四項實查更正（未新增／未否決任何既有項目）**

**四項更正（已就地寫入各章節）**

| # | 章節 | 原記載 | 實查結果 |
| :--- | :--- | :--- | :--- |
| C-1 | §6.5 破壞性評估 | `RatingHelper` **2 處**呼叫 | **3 處** —— 漏計 `restaurant_comment_cell.dart`，S2 effort 上修 |
| C-2 | §S1 覆核 / §6.7 T-9 | 硬編 `appPrimary` **16 處／7 檔** | **19 處／8 檔** |
| C-3 | §6.6.3 列表頁 | `FilterTagsWidget` 待改 `colorScheme.primary` | ✅ **已完成**（`filter_tags_widget.dart:62`），S1 掛 theme 時順帶生效 |
| C-4 | §1.2 缺陷 2、5 | 路徑 `lib/utils/constants.dart`、`fcm_manager.dart:53` | 路徑改為 **`lib/features/foundation/constants/constants.dart`**（§6.4 A-1 已解散 `lib/utils/`）；行號更正為 `:51` |

**複測吻合、未漂移者**（毋須更正）

| 項目 | 記載 | 複測 |
| :--- | :--- | :--- |
| T-2 裸 `Colors.xxx` | 33 處／13 檔 | ✅ 一致 |
| T-3 `@Deprecated` 字級常數 | 10 個常數、29 處使用、14 檔 | ✅ 一致 |
| P0 三項（API Key／假延遲／`didUpdateWidget`） | 全未修 | ✅ 一致，全數仍未修 |
| §1.2 缺陷 4 Firestore 單 doc 覆寫 | 未修 | ✅ `favor_data_source.dart:23,81` 仍 `merge: false` 全量覆寫 |
| S2 產物 `RatingStars` / `RestaurantListSkeleton` | 未建立 | ✅ 全 `lib/` 查無 |
| Phase 1.5 三項（Carousel／fluster／情境標籤） | 未動工 | ✅ 無 `PageController`、`pubspec.yaml` 無 `fluster` |

> **教訓（供後續 effort 估計參考）**：本次兩處數字更正（C-1、C-2）**皆往低估方向偏**，且都偏在「動到的既有使用點數量」而非「要寫的新程式碼」。C-4 更是整批路徑過時 —— **照舊路徑 grep 會查無，容易誤判成「已修」**。往後標 trivial／low 的項目，動工前先重 grep 一次使用點。

---

## 📌 進度覆核摘要 (Progress Review — 2026-10-30 更新)

初版報告產出於 2026-07-26，歷經多次迭代覆核。本次依 2026-10-30 實際落地的變更（PR #160 Yelp Places API、PR #162 Detail Entity Yelp 欄位、PR #164 Mock 命名私有化、PR #168 Repo 建構子注入）覆核全文。**覆核方式為直接檢視當前程式碼，而非採信 commit 訊息**。

**✅ 已落地（21 項）**

| 項目 | 驗證依據 |
| :--- | :--- |
| 修復 `build()` 側邊效應 | Event 已移入 `initState()` / `BlocListener` |
| 修復 Yelp 分頁 `offset` | `main_repo.dart:56,70` 改為筆數累加 |
| 修復 `FilterPage` 狀態重置 | 改用 `didChangeDependencies` + `_isInit` |
| 目錄分層 (Domain / Data) | 新增 `domain/`、`data_layer/`、`di/` |
| 導入 DI | `get_it: ^8.0.0`（未用 `injectable`） |
| DTO 與 Domain Entity 分離 | `RestaurantEntity` / `UserEntity` 取代 legacy model；2026-09-07 (PR #112) 拆分 `AccountType` (Data) 與 `AccountTypeModel` (Domain) 解除 `AccountDto` 循環 import |
| 常數清理與 Lint 嚴格化 | `flutter analyze` → `No issues found!` |
| 側選單順序調整 | 設定已移至末位 |
| 訪客模式 Guest Mode | 規劃外新增，PR #56 |
| **Firestore Subcollection 口袋名單** | ✅ **已於 2026-08-19 完成 (PR #70)**，消除 1MB 限制與併發覆寫 |
| **Android Kotlin 版本升級 (2.2.20)** | ✅ **已於 2026-08-19 完成**，消除 Flutter 3.44.1 的 Kotlin 版本過舊警告 |
| **移除無謂假延遲 (2s / 8s)** | ✅ 實查程式碼確認已清理，僅保留啟動頁 3s |
| **MapWidget 實作 didUpdateWidget** | ✅ 實查 `map_widget.dart` 已實作 |
| **列表載入骨架屏 (Shimmer)** | ✅ 實查 `skeleton.dart` 已實作並廣泛使用 |
| **列表底部載入更多動畫** | ✅ 實查 `restaurant_info_list_widget.dart` 已實作 |
| **RatingStars 評分星等元件 (取代 11 張 PNG)** | ✅ 實查 `rating_stars.dart` 已實作並接線，PNG 與 `RatingHelper` 已移除 (PR #73 驗證) |
| **iOS UIScene Lifecycle 支援遷移** | ✅ **已於 2026-08-23 完成**，正確掛載 `FlutterSceneDelegate` 並保留原生推播委派 |
| **AI 多模態 Vision 菜單翻譯 (F-3.1)** | ✅ **已於 2026-09-12 完成 (Issue #115 / PR #116)**：以 `firebase_ai` + `gemini-3.5-flash-lite` 實現結構化 JSON 菜單辨識與過敏原標註，架構落地於 `lib/domain/`、`lib/data_layer/` 與 `lib/flow/menu_vision/`（34 測試全過零警告，獲 Linus 🟢 好品味與 Production-Ready 裁決；揭露 2 項架構微調 Action Items） |
| **AI 智能覓食助理與 GenUI 決策畫布 (§2.3 F-3.3 / §7.4 情境 1 / M4)** | ✅ **已於 2026-09-22 完成 (Issue #123 / PR #124)**：以 `firebase_ai` + `gemini-3.5-flash-lite` 實現自然語言覓食對話、候選店家 Grounding、動態卡片（`comparison_matrix`、`decision_roulette`、`action_chips`）與轉盤隨機挑選抽籤，架構落地於 `lib/domain/`、`lib/data_layer/` 與 `lib/flow/ai_foodie/`；連帶重構多語系 ARB 抽取與認證錯誤解耦（`AuthFailureReason`）。2026-12-23 補強 Grounding（Issue #215 / PR #216）：原本只靠 prompt 約束，模型仍會捏造店家並導向 404 詳情頁；改為以候選清單過濾卡片與轉盤選項、只有真實店家可點擊，並刪除寫死的假店，文案與輸出語言跟隨 App 語系。*（註：§2.3 `F-3.2` 實指 0-100% 個人味蕾配對度，尚未實作）* |
| **AI 餐廳評論智慧摘要與關鍵亮點 (§7.4 情境 3 部分 / M5-Review)** | ✅ **已於 2026-10-21 完成 (Issue #154 / PR #155)**：以 `firebase_ai` + `gemini-3.8-flash` 實現真實顧客短評之 Pros、Cons、Highlights 與 Summary 結構化提煉，架構落地於 `lib/domain/`、`lib/data_layer/` 與 `lib/flow/restaurant/`；包含防注入安全隔離標籤、零評論短路、獨立 ReviewSummaryBloc 狀態機、ReviewSummaryCard 骨架屏與重試機制（單元與 Widget 測試全數通過）。*（註：同情境下之 0-100% 味蕾相性度 `F-3.2` 仍待實作）* |
| **Detail 核心欄位補齊與廢棄端點刪除 (A-8.8)** | ✅ **已於 2026-10-27 完成 (Issue #161 / PR #162)**：`YelpRestaurantDetailDto` 補齊 `id`、`price`、`url`、`display_phone` 等；`RestaurantDetailEntity` 補齊對應屬性；UI 改用 `displayPhone` 並加入 Yelp 外跳連結；刪除已廢除之 `APIClz.fetchToken`。 |
| **測試 Mock 替身命名統一為 `_Mock` (E-8.7)** | ✅ **已於 2026-10-27 完成 (Issue #163 / PR #164)**：全專案單元測試檔內宣告之 mock 類別統一遵循 `_Mock` 前綴私有命名規範，與大型專案測試風格對齊。 |
| **Repository 建構子注入解除全域 GetIt 依賴 (A-8.14)** | ✅ **已於 2026-10-29 完成 (Issue #165 / PR #168)**：全面為 `MainRepo`、`RestaurantDetailRepo` 及 4 個 Yelp Repository 改用具名建構子注入 `APIClz` 與 `locale`，消滅 data 層對 `app/` 與全域 GetIt 的隱性反向依賴。 |
| **Yelp Autocomplete 與 Categories API 基礎建設 (A-8.9 / A-8.12 部分)** | ✅ **已於 2026-11-10 完成 (Issue #180 / PR #181)**：以 `AutocompleteBloc`（300ms 防抖 + switchMap）、`RestaurantSearchDelegate` 與 `MainPage` AppBar 常駐按鈕實現即時搜尋聯想與店家導航，Drawer 舊有重複入口已淘汰；Categories 菜系篩選 UI 亦已於 2026-11-07 完成 (Issue #177 / PR #178)；剩餘 Categories 本地長週期快取待辦。 |
| **雙排瀑布流 UGC 食記與 15 秒探店短影片 (F-2.3)** | ✅ **已於 2026-11-14 完成 (Issue #182 / PR #183)**：以 `flutter_staggered_grid_view`、`video_player` 與 Firestore `ugc_notes` 集合實現雙排瀑布流瀏覽（`NotesFeedPage`）、下拉重整與並發 Token 防護（`NotesFeedBloc`）、多圖輪播與 15 秒短影片播放/逾時及播中錯誤降級（`NoteDetailPage`），並於 `DrawerWidget` 整合「探店筆記」入口。 |
| **筆記地點打卡 Tag 點擊彈出餐廳摘要 (F-2.4) ＋ Filter BLoC 對齊** | ✅ **已於 2026-11-19 完成 (Issue #184 / PR #185)**：於 `UgcNoteDto`／`UgcNoteEntity` 擴充可選 `restaurantId`（含非字串容錯）、`FavorRepository.isFavor`、Yelp ID 允許字元集校驗與 `RestaurantDetailPage` 空 `hours` 防護；新增 `NoteRestaurantSheetBloc`（含 2 秒收藏查詢逾時降級）與 `NoteRestaurantSummarySheet`，串接 `NoteDetailPage` 與 `NotesFeedPage` 雙入口（支援查看詳情與 Google Maps 導航）；並同步於 `.claude/rules/flutter-styles.md` 及 `overview.md` 確立 `BLoC` vs `setState` 硬性邊界，將 `FilterPage` 菜系載入重構為 `FilterCuisineBloc`。 |
| **FilterPage 搜尋半徑與營業中 UI (A-8.10)** | ✅ **已於 2026-11-21 完成 (Issue #186 / PR #187)**：於 `FilterConfigs.fromUI` 正規化 `openNow`（`true` / `null`）、互斥清空 `openAt` 與收斂 `radius` 邊界（`<= 0` → `null`、上限 `_maxRadiusMeters = 40000`），`getSortingRuleDispStr` 改由 `SortBy` 枚舉窮盡式切換；新增 `RadiusChipsWidget`（不限、500 m～40 km 預設與非預設合法半徑自訂 Chip）及中英雙語單位標籤；整合至 `FilterPage`（`SwitchListTile` 收合 `CupertinoDatePicker` 並保留原時間、`RadiusChipsWidget` 置於菜系與排序之間、`didChangeDependencies` 回填狀態）。 |
| **Astro 雙語靜態產品展示官網與 Firebase Hosting 部署工作流** | ✅ **已於 2026-11-23 完成 (Issue #190 / PR #191)**：於 repo 根目錄建立獨立 `website/`（Astro 7 雙語 `/` 與 `/zh-tw/`、6 組 WAI-ARIA Scrollytelling 實測截圖鏡頭、Hero 2D `<canvas>` 雷達、Mobile/macOS 平台切換與 `website/firebase.json`）及專屬 `.github/workflows/website.yml`（綁定 `findrestaurant-c80ea` 與 `FIREBASE_SERVICE_ACCOUNT_JSON` secret），完整 `dist/` 僅約 517 KB，零侵入 Flutter App 程式碼。 |
| **移除 4 個零使用相依套件 (E-9.1)** | ✅ **已於 2026-11-30 完成 (Issue #192 / PR #193)**：移除 `pubspec.yaml` 中未被引用的 `sqflite`、`path_provider`、`camera` 與 `firebase_storage` 直接宣告並以 `flutter pub get` 同步 `pubspec.lock`（`camera`、`sqflite`、`firebase_storage` 及其平台子套件已自鎖定檔移除，`path_provider` 轉為 `transitive` 保留；保留 `image_picker` 原生相機權限與 `firebase_options.dart` `storageBucket`）。 |
| **自訂美食地圖社群共編 (F-2.2)** | ✅ **已於 2026-12-01 完成 (Issue #194 / PR #195)**：於 Firestore 建立頂層集合 `food_maps/{mapId}`、餐廳子集合 `food_maps/{mapId}/items/{restaurantId}` 與防枚舉索引 `food_map_invites/{inviteCode}`；實作 `FoodMapDataSource`／`FoodMapRepo`、`FoodMapsBloc`／`FoodMapDetailBloc`／`AddToFoodMapBloc`／`ImportFavoritesBloc`、`FoodMapsPage`（建立／輸入 8 碼邀請碼加入／複製邀請碼／刪除或離開）、`FoodMapDetailPage`（列表與 `FoodMapMapView` 地圖雙模式、成員色相 Marker＋首字母徽章、私房推薦語編輯與讚／倒讚投票）、`AddToFoodMapSheet`（從 `RestaurantDetailPage` 加入）及 `ImportFavoritesSheet`（自個人最愛批次匯入），並於 `DrawerWidget` 與 `RestaurantDetailPage` 加上未登入導向 `SignInPage` 閘道。**2027-01-02 修正**（Issue #226 / PR #227）：加入地圖改以 `arrayUnion` 只加上自己，不再寫回完整成員名單；多人同時加入時由交易自動重試，不會被 A-10.1 的規則拒絕。超過 5 人同時加入仍可能操作失敗，再按一次即可。 |
| **AI 一日美食巡禮與行程生成 (§7.4 情境 4 / M5-FoodCrawl)** | ✅ **已於 2026-12-04 完成 (Issue #196 / PR #197)**：以 `firebase_ai` + `AiModelConfig`（`food_crawl_model`／`food_crawl_temperature`／`food_crawl_system_instruction`）與 `foodCrawlSchema` 實現 2～4 間最愛餐廳時間軸排程，架構落地於 `lib/domain/`（`FoodCrawlItineraryEntity`、`FoodCrawlRepository`、`FoodCrawlConstraints`）、`lib/data_layer/`（`FoodCrawlRepo`，並行補拉 `RestaurantDetailRepository` 營業時間、XML 跳脫防注入、跨日營業時段與 60 秒逾時防護）、`lib/flow/food_crawl/`（`FoodCrawlBloc` 狀態機、`FoodCrawlUrlBuilder` Google Maps 多停靠點路線與 DST-safe Google Calendar 匯入、`FoodCrawlSheet`、`ItineraryStopCard`、`FoodCrawlSkeleton`）及 `lib/flow/favor/`（`FavorPage` AppBar 入口、多選模式與 `FavorCrawlBottomBar`）。 |
| **餐廳詳情頁錯誤分類與友善提示 (A-8.1 / A-8.3 併入結案)** | ✅ **已於 2026-12-10 合入完成 (Issue #198 / PR #199)**：改採 `AppErrorCode` enum（`timeout`／`network`／`unauthorized`／`notFound`／`server`／`unexpected`）與純函式 `AppErrorCode.from(Object)`（未採 Sealed `Result<T>` 亦不新增 Dio 攔截器），搭配 `AppErrorCodeL10n` 多語系映射，落地於 `RestaurantDetailBloc`（`Failure(code)`、`ToggleFavorFailure` 後還原 `Success`）、`RestaurantDetailPage`（`EmptyDataWidget` 顯示原因與重試按鈕、收藏失敗顯示 SnackBar 並保留詳情）及 `YelpRestaurantDetailDto`／`YelpReviewDto` 開啟 `checked: true`。 |

**🔴 仍未解決與新納入阻擋項（全數為 P0 最高優先，AdMob 合規為絕對最高阻擋項）**

| 項目 | 現況 | 風險 / 影響 |
| :--- | :--- | :--- |
| 🚨 **修復 AdMob 廣告刊登合規性 (防欺騙性點擊/防版面突跳)** | ✅ **已於 2026-09-04 完成 (Issue #107)**：移至底部常駐、預留 50dp 佔位消除 CLS、加上頂部分隔邊框；2026-12-15 再修「無發布商內容畫面」放送限制（Issue #207 / PR #209）：主頁橫幅只在有餐廳列表或地圖時顯示，詳情頁插頁改為預載、離開已載入內容時才顯示；2026-12-23 再修「網站行為：瀏覽」違規（Issue #215 / PR #216）：AI 覓食助理不再推薦或導向不存在的店家，待新版上架後申請複審 | **帳號與營收阻擋**：已徹底消除意外點擊與欺騙導入風險 |
| ✅ **自動化 CI/CD 發布流水線 (GitHub Actions)** | ✅ **已於 2026-09-08 完成 (Issue #113 / PR #114)**：基於 GitHub Actions 原生建構自動化發布工作流，支援 prod 雙平台/單平台 (Google Play / TestFlight) 與 dev (Firebase App Distribution) 自動化打包與分發 | **基礎設施地基完成**：徹底淘汰人工打包，多平台通道自動化分發 |
| ✅ **Flutter SDK 版本遷移 (≥ 3.44.1)** | ✅ **已於 2026-08-26 完成**；2026-12-13 下限再提升至 `>=3.47.8`（Issue #206 / PR #208） | 已更新 pubspec.yaml 及 CI 工作流程至 3.44.1；後因 Firestore Apple SDK 須移除已撤銷信任的 eMudhra 中繼 CA，FlutterFire 插件升至修補版、iOS／macOS 釘 `firebase-ios-sdk 12.19.3`，pubspec.yaml 與 CI 隨官方要求改為 3.47.8 |
| ✅ **iOS Swift Package Manager (SPM) 遷移** | ✅ **已於 2026-08-24 完成 (混合模式)** | 暫時保留 CocoaPods 回退相容，消除建置阻礙 |
| ✅ **Android Built-in Kotlin 遷移** | ✅ **已於 2026-09-13 完成 (Issue #117 / PR #118)**：移除 `app/build.gradle` 顯式 `id "kotlin-android"`，由 Flutter Gradle Plugin 內部自動管理套用 | **官方棄用警告消除**：建置 0 警告，消除未來工具鏈衝突隱患 |
| ✅ **GitHub Actions Node 24 遷移** | ✅ **已於 2026-12-18 完成 (Issue #211 / PR #212)**：`release.yml`／`android-tag-build.yml`／`pr-check.yml` 升級 `actions/checkout@v7`、`actions/setup-java@v6`、`actions/upload-artifact@v7`；`release.yml` 的 `upload-google-play` 參數由已棄用的 `track` 改為 `tracks` | **CI 棄用警告消除**：PR check 0 annotations；Play 上傳與 `rc/android-*` tag 建置待下次實跑確認 |
| **硬編碼 API Key** | 🟡 **2026-09-28 (PR #135) 已移出程式碼**：`constants.dart` 的兩個明碼刪除，改由 Remote Config `yelp_api_auth_token`／`static_map_api_key` 下發（必填、預設空字串） | 金鑰已入 git 歷史，仍須**撤銷並輪替**；Remote Config 值仍會下發到 client，長期仍須 Server-side Broker |
| ✅ **修復地圖模式定位按鈕遮擋與常數重構** | ✅ **已於 2026-09-06 完成 (Issue #110 / PR #111)**：關閉原生不可控控制項，右上角自訂 FAB 結合真實 GPS 定位，消除卡片遮擋與魔術數字 | **操作體驗與架構提升**：按鈕不再被底部卡片遮擋，全面收斂 ThemeSize 常數 |
| ✅ **修復地圖底部列表 UI 溢出 (RenderFlex overflow)** | ~~Android 地圖底部發生溢出~~ | **已於 PR #73 修復**（實際位置為 `restaurant_item_cell.dart`，非 `rating_stars.dart`） |

> **判斷**：架構地基已完成最關鍵的資料層重構（Subcollection）。當前 **🚨 AdMob 廣告刊登合規性** 攸關 App 營收與帳號存續，列為 **P0 絕對最高優先／阻擋級任務**；其餘底層遷移（Android Built-in Kotlin、CI/CD）與安全性（API Key）緊隨其後。

**📋 跨專案架構審查待微調項目（依據 2026-09-12 審查報告 `cross_repo_architecture_audit_menu_vision.md`）**

| 項目 | 優先級 | 現況與調整目標 | 風險 / 影響 |
| :--- | :---: | :--- | :--- |
| ✅ **消除例外偽裝，回歸 Sealed Result** — **已於 2026-09-25 完成 (Issue #126 / PR #127)** | **P1** | `MenuVisionRepo` 將底層解析/網路例外偽裝為 `FallbackMarkdownComponent`，BLoC 再解開強轉為 `MenuVisionFailure`（概念偷渡 Error Smuggling）。目標：重構為 Dart 3 `sealed class MenuVisionResult`（`MenuVisionSuccessResult` / `MenuVisionFailureResult`）或拋出語意化自訂例外。**落地**：採「拋出例外由 BLoC 收斂」—— Repo 不再包裝錯誤，空回應／非物件 JSON 拋 `FormatException`、欄位型別錯誤拋 `CheckedFromJsonException`，`MenuVisionBloc` 以 `on Exception catch` 轉為多語系 `MenuVisionFailure` 並保留 `failedImageBytes`；未引入自訂 `MenuVisionResult` 型別或自訂例外。 | **代碼品味與健壯性**：杜絕概念偷渡，避免未來 LLM 合法回傳 Markdown 遭誤殺為失敗。 |
| **抽離硬體 `MediaPickerService`** | **P2** | `MenuVisionRepo` 同時混雜 `ImagePicker` 硬體 I/O 與多模態推論。目標：抽離為獨立 Service 介面，依賴注入進 Repo 或 BLoC。 | **關注點分離**：資料層不再依賴硬體選圖細節，提升可測試性。 |
| **堅守 YAGNI（UseCase 邊界守衛）** | **架構守衛** | 在無跨多 Repo 業務編排（如使用者配額扣除 `QuotaRepo`）前，嚴禁引入純單行轉發的 `AnalyzeMenuUseCase`，維持 BLoC 直連 Repository 介面契約。 | **防範過度工程**：杜絕對照組的形式主義與無效轉發「儀式稅」。 |

---

## 1. 專案現狀審計與同類競品對標 (Codebase Audit & Competitor Analysis)

### 1.1 Flutter 專案現狀點評 (Project Architecture Review)

> **📌 2026-11-15 實查現況訂正**（下方目錄樹與描述為 `2026-07-30` 歷史快照，保留作重構基線參考）：
> - **版本與 SDK**：`pubspec.yaml` 已升級至 `2.4.0+40`，`sdk: '>=3.10.1 <4.0.0'`、`flutter: '>=3.44.1'`。
> - **目錄現況**：DI 位於 `lib/app/di/injection.dart`（原 `lib/di/`）、檢測器位於 `lib/features/utils/inspector/inspector.dart`、AI Remote Config 模型位於 `lib/api/dto/ai_model_config.dart`、基礎樣式與常數位於 `lib/app/constants/` 與 `lib/features/foundation/`；`lib/` 共 **266 個**非生成 `.dart` 檔（含 `.g.dart` 共 **297 個**）。
> - **Domain / Data 層**：`lib/domain/repositories/` 已擴增至 **13 個**介面；`lib/domain/entities/` 下計有 **12 檔**引入 DTO／model（見 §8.4 A-8.2 定案）。
> - **測試與相依**：`test/` 已達 **90 個** `*_test.dart` 檔（原記 13 個）；`camera`、`sqflite`、`path_provider`、`firebase_storage` 原列於 `pubspec.yaml` 但未實際使用於本地快取（**2026-11-30 已於 E-9.1 / PR #193 自 `pubspec.yaml` 移除**，詳見 §9.5 E-9.1）。

`flutter_restaruant` 專案（2026-07-30 快照：版本 v1.4.0+30，基於 Dart SDK `^3.5.0` 及 Flutter 3.x）為一款具備完整雛形的餐廳搜尋與瀏覽應用程式。經 2026-07-26 至 07-30 的 Clean Architecture 對齊重構後，目錄已從單純 Feature-First 演進為 **Feature-First + 分層 (Domain / Data)** 架構：

```
lib/
├── api/          # Retrofit (APIClz) + Dio (DioClient) 網路介面層，對接 Yelp Fusion API v3 & Google Static Maps
├── component/    # 跨頁面 UI 元件 (Ad, Restaurant Item Cell, Skeleton/Loading Widget, Platform Widgets)
├── data_layer/   # 【新增】資料層實作 (datasources/ 資料源、dto/ 網路模型、repositories/ Repo 實作)
├── di/           # 【新增】get_it 依賴注入容器註冊
├── domain/       # 【新增】業務層 (entities/ 領域實體、repositories/ 抽象介面契約)
├── extension/    # 【新增】Dart extension 工具擴充
├── flow/         # Feature-First 業務流 (8大 Flow: splash, signinup, main, restaurant, favor, filter, photo_viewer, settings)
├── gen/          # flutter_gen 自動生成顏色資源 (ColorName.appPrimaryColor 等)
├── generated/    # i18n 國際化生成程式碼 (ARB 檔: intl_en.arb, intl_zh_TW.arb)
├── l10n/         # 【新增】ARB 語系原始檔
├── manager/      # 核心門面元件 (SignInManager 整合 Firebase Auth/Third-party/Biometric; FcmManager 推播管理)
├── model/        # 殘餘資料模型 (FilterConfigs 等；legacy DTO 已遷出至 data_layer/dto)
├── routes/       # 靜態路由表 (搭配 flutter_platform_widgets，Bloc 改由 get_it 解析)
└── utils/        # 常數與工具庫 (constants.dart, dimens.dart, rating_helper.dart, utils.dart)
```

#### 關鍵依賴與技術棧 (Tech Stack & Dependencies)
* **狀態管理 (State Management)**: `flutter_bloc: ^9.1.1` + `bloc: ^9.2.1`，配合 `rxdart: ^0.28.0` 與 `event_bus: ^2.0.0`。
* **依賴注入 (DI)**: `get_it: ^8.0.0`（2026-07-27 導入，未採用 `injectable` 程式碼生成，改為手寫註冊）。
* **網路與 API**: `dio: ^5.6.0` + `retrofit: ^4.2.0`。
* **資料庫與持久化**: `sqflite: ^2.3.0` (SQLite 本地快取)、`cloud_firestore: ^6.10.2` (遠端資料)、`shared_preferences: ^2.2.0`。
* **身分驗證與雲端**: `firebase_auth: ^6.7.1` (支援 Google, Apple, Facebook, Email、生物辨識 Auto-login 及**訪客模式 Guest Mode**)。
* **地圖與廣告**: `google_maps_flutter: ^2.4.0` 與 `google_mobile_ads: ^9.0.0`。

---

### 1.2 重大架構缺陷與 Linus 模式品味評估 (Linus Taste Rating & Architecture Assessment)

#### 🐧 品味評級

| 時間點 | 評級 | 依據 |
| :--- | :--- | :--- |
| 2026-07-26（初次稽核） | 🔴 **垃圾 / 嚴重架構缺陷** | 7 大缺陷全數存在，無分層、無 DI |
| 2026-07-30（重構後覆核） | 🟡 **湊合 (Mediocre)** | 生命週期與分頁缺陷已清除，分層／DI 到位；但金鑰、Firestore 結構、假延遲三項未解 |

> **Linus Torvalds 式核心評語（2026-07-26 初次稽核）**：
> 「這程式碼缺乏對 Flutter 生命週期的基本尊重。在 `build()` 渲染方法裡發動非同步 Side-effects 和 API 請求，就像是在開車時把煞車當油門踩——每一次 UI 重新繪製都會觸發重複的 API 網路請求與狀態變動！好程式員關注資料結構與邊界情況；把整個最愛列表打包成 JSON 字串塞進單一 Firestore 文件，還用 `merge: false` 每次全量覆蓋，簡直是資料庫設計的災難。更別提在搜尋過濾裡硬塞 2 秒 `Future.delayed` 和在推播導航硬塞 8 秒延遲這種假裝程式很忙的神祕邏輯。這種爛程式碼必須被徹底撕掉重寫。」

> **重構後覆核評語（2026-07-30）**：
> 「生命週期的問題修對了——Event 回到 `initState()`，`FilterPage` 用 `didChangeDependencies` + 旗標只初始化一次，`build()` 終於是純函式。分頁的 `offset` 從『把筆數當頁碼』改成正確的累加，這是把錯誤的資料語意修正，不是加 if 打補丁，有品味。導入分層與 DI 讓依賴可以被 Mock，13 個測試檔與 `flutter analyze` 零警告是實打實的證據。
>
> 但別急著慶功。**金鑰還在版控裡明碼躺著**——把 `AUTH_TOKEN` 改名成 `authToken` 不叫修復，叫換個姿勢繼續裸奔，而且既然已經進過 git 歷史，光搬走也沒用，得撤銷重發。**Firestore 那坨 JSON 大字串還在單一 Document 裡用 `merge: false` 全量覆寫**——資料結構錯了就是錯了，包一層 `FavorDataSource` 只是把災難換了個資料夾放。還有那 2 秒和 8 秒的假延遲，程式碼沒事幹就別裝忙。
>
> 從垃圾爬到湊合是進步，但剩下這三項不是風格問題，是會噴錢和掉資料的問題。」

#### 7 大致命程式碼缺陷詳解 (Detailed Code Defects)

> **⚠️ 修復進度更新 (2026-07-30 覆核)**：下列缺陷經 07-27～07-30 重構後，**5 項已修復、2 項仍存在**。各項狀態已於標題標註，內文保留原始稽核紀錄以供追溯。覆核方式為直接檢視當前程式碼，非依賴 commit 訊息。
>
> **🔄 2026-09-25 覆核**：缺陷 5（假延遲）與缺陷 7（Marker 連動）已修復（見「進度覆核摘要」），**目前僅剩缺陷 2（硬編碼 API Key）未修**。

1. **✅ 已修復 — `build()` 方法中發動 Event / 非同步側邊效應 (Anti-pattern: Side-effects in build)**
   * **現況**：`sign_in_page.dart:37`、`main_page.dart:49-50`、`favor_page.dart:32`、`settings_page.dart:33` 的初始化 Event 皆已移入 `initState()`；`restaurant_detail_page.dart:38` 移入 `BlocListener` 回呼。原始缺陷紀錄如下：
   * `lib/flow/signinup/view/sign_in_page.dart:40`: `this._signInBloc.add(AutoSignInEvent());` 直接寫在 `build()` 頂層，每次重繪皆重新引發 AutoSignIn。
   * `lib/flow/main/view/main_page.dart:103`: 在 `BlocBuilder` 內部執行 `this._mainBloc.add(FetchSearchInfo(...));`。
   * `lib/flow/restaurant/view/restaurant_detail_page.dart:49, 83-84`: 在 `build()` 觸發 `FetchDetailInfo`，且當 `state is ToggleFavorSuccess` 時直接彈出 Toast 並重複觸發 `FetchDetailInfo`。
   * `lib/flow/favor/view/favor_page.dart:36`: `build()` 內直接呼叫 `this._favorBloc.add(FetchFavorInfoEvent(false));`。
   * `lib/flow/settings/view/settings_page.dart:36`: `build()` 內發動 `InitBioAuthSettingEvent()`。
   * `lib/flow/splash/view/splash_page.dart:16-20`: 在 `build()` 內寫入 `addPostFrameCallback` 搭配 `Future.delayed(Duration(seconds: 3))` 導航。

2. **🟡 部分修復 — 硬編碼 API 金鑰與敏感 Token (Hardcoded Secrets)**
   * **現況（2026-09-29 實查，PR #135）**：`constants.dart` 的 `staticMapApiKey`、`authToken` 已刪除；`api_clz.dart` 的 `Authorization` header 與 `google_api_util.dart` 的 `key=` 改讀 `AiModelConfig.yelpAuthToken`／`staticMapApiKey`（Remote Config，必填、預設空字串）。**未解部分**：金鑰仍在 git 歷史與舊版 APK，須撤銷並輪替；Remote Config 值會以明碼存在裝置上，要讓金鑰完全不出現在 client 仍須 Server-side Broker。
   * **現況（2026-08-05 複測，仍未修）**：金鑰僅隨常數改名為 `camelCase`，**明碼仍留在版控中**。⚠️ **路徑已變更** —— 因 §6.4 A-1 解散 `lib/utils/`，現位於 **`lib/features/foundation/constants/constants.dart:30`** 的 `staticMapApiKey` 與 `:40` 的 `authToken`，皆未移除。（照舊路徑 `lib/utils/constants.dart` grep 會查無，勿誤判為已修）此為當前**唯一未解的 P0 安全風險**，且既有金鑰已外洩於 git 歷史，修復時必須同步「撤銷並輪替 (revoke & rotate)」，僅搬移位置無效。
   * 原始稽核紀錄：`constants.dart:37` `AUTH_TOKEN` (Yelp Fusion Token)、`constants.dart:27` `STATIC_MAP_API_KEY` (Google Maps Key)。

3. **✅ 已修復 — Yelp 分頁邏輯錯誤 (`MainRepository` → `MainRepo`)**
   * **現況**：邏輯已遷至 `lib/data_layer/repositories/main_repo.dart`，改為 `offset: _offset`（`:56`）搭配成功後 `_offset += _maxItemsCountInList`（`:70`），偏移量語意正確。
   * 原始缺陷：舊 `main_repository.dart:52` 傳入 `offset: ++this._offset`，將筆數偏移量誤當頁碼，導致分頁幾乎完全重複。

4. **✅ 已修復 — Firestore 最愛店家單一 Document Map 覆寫 (Database Architecture Defect)**
   * **現況（2026-08-19 覆核）**：已重構為 Subcollection 結構（`favors/{uid}/items/{restaurant_id}`）。不再依賴全量下載與上傳，1MB 上限與併發寫入覆蓋風險已解除，並包含無痛向後相容遷移機制。

5. **✅ 已修復 — 硬編碼人工假延遲 (Hardcoded Fake Delays)**
   * **現況（2026-09-25 覆核）**：過濾 2 秒與推播導航 8 秒已清除，僅保留啟動頁 3 秒（品牌曝光的合理設計）。以下為 2026-08-05 的歷史紀錄。
   * **歷史（2026-08-05 複測，當時仍未修）**：三處延遲全數保留 —— `main_bloc.dart:56` 過濾 2 秒、`fcm_manager.dart:51`（行號更正，原記 `:53`）推播導航 8 秒、`splash_page.dart:22` 啟動頁 3 秒。啟動頁延遲屬品牌曝光的合理設計，但過濾與推播導航的延遲純屬無謂等待，應移除。

6. **✅ 已修復 — `FilterPage` UI 狀態被覆蓋重置 Bug (State Reset Bug)**
   * **現況**：`lib/flow/filter/view/filter_page.dart:27-36` 已改為在 `didChangeDependencies()` 搭配 `_isInit` 旗標僅初始化一次，`build()` 回歸純淨。使用者調整條件不再被舊參數覆寫。

7. **✅ 已修復 — `MapWidget` 標記未連動與常數品質 (Map & Code Quality Defects)**
   * **✅ Marker 連動已修（2026-09-25 覆核）**：`map_widget.dart` 已實作 `didUpdateWidget()`。
   * **✅ 常數錯字已修**：`CONNECTION_TIEMOUT` / `RECEIVE_TIEMOUT` / `EMAIL_SUBJEC` 已更正並改為 `connectionTimeout` / `receiveTimeout` / `emailSubject`。
   * **✅ 風險 `operator ==` 已移除**：`YelpRestaurantSummaryInfo` 已由 `RestaurantEntity` 取代，`id!.compareTo()` 的 null crash 風險消失。
   * ~~**🔴 Marker 未連動仍存在**：`lib/flow/main/view/map_widget.dart` 至今未實作 `didUpdateWidget()`，Marker 僅於 `initState()`（`:22-35`）建立。搜尋或過濾更新列表時，地圖標記仍停留在初始狀態。~~（歷史紀錄，已於 2026-09-25 覆核修復）

---

### 1.3 競品功能對標 (Competitor Feature Benchmarking)

針對四大類全球與區域頂尖產品進行深度解構：

#### 1. Google Maps (動態地圖探索與導航整合)
* **核心 UX 機制**:
  * **動態鏡頭加載 (Dynamic Viewport Bounds)**: 拖移地圖時觸發 `onCameraIdle` / 邊界非同步請求。
  * **圖標動態聚類 (Clustering)**: 高 Zoom 展示品牌 Icon/星級；低 Zoom 自動聚類為數字圈並伴隨平滑解散動畫。
  * **雙向連動 Snap Sheet**: `DraggableScrollableSheet` + `PageView` 卡片 Carousel 雙向同步（點 Pin 平移 Carousel；滑 Carousel 平移地圖相機）。
  * **即時人潮熱度 (Live Popular Times)**: 每小時熱門趨勢疊加「Live」紅色即時擁擠度。
* **參與度迴圈與轉化漏斗**:
  * **探索迴圈**: 地圖瀏覽 $\rightarrow$ 點 Pin/晶片 $\rightarrow$ 即時人潮/評價 $\rightarrow$ 一鍵導航/預訂 $\rightarrow$ 離店在地嚮導評分/上傳照片 $\rightarrow$ 點數徽章.
  * **轉化漏斗**: 區域展示 (100%) $\rightarrow$ 篩選晶片精準鎖定 (60%) $\rightarrow$ 地點卡片查看 (35%) $\rightarrow$ 路線/電話/訂位 (15% 高意圖轉化).

#### 2. OpenTable & Inline (線上訂位引擎與候位管理)
* **核心 UX 機制**:
  * **即時空位時段選擇器 (Real-time Availability Slot Picker)**: 「人數」+「日期」+「時間」三軸動態 Time Slot Chips (`18:00`, `18:30`, `19:15`)。
  * **訂金預扣 (Deposit Handling & Auth-Hold)**: 整合 Apple Pay / Google Pay / Stripe，熱門時段或高檔餐廳需預扣保證金，減少 No-show 損失。
  * **線上候位與動態隊列 (Real-time Queue Tracking)**: 遠端取號，顯示前方組數與預估時間，透過 FCM 推播與 SMS 提醒報到。
* **參與度迴圈與轉化漏斗**:
  * **預訂迴圈**: 搜尋餐廳 $\rightarrow$ 選擇時間人數 $\rightarrow$ 輸入資料/預付款 $\rightarrow$ 行事曆同步/導航提醒 $\rightarrow$ 用餐後評價 $\rightarrow$ 累積紅利點數.
  * **轉化漏斗**: 詳情頁 (100%) $\rightarrow$ 時間人數 (45%) $\rightarrow$ 鎖定 Time Slot (25%) $\rightarrow$ 完成個人資料 (18%) $\rightarrow$ 完成訂位/預訂金 (12%).

#### 3. 大眾點評 & 小紅書 (社群美食地圖與探店筆記)
* **核心 UX 機制**:
  * **情境化標籤 (Situational Scenarios)**: 拋棄傳統單一菜系，強調 `#一人食` `#約會餐廳` `#深夜食堂` `#寵物友善` `#帶爸媽吃` `#景觀酒吧`。
  * **雙排瀑布流 (Masonry Grid UGC)**: 圖文筆記與 15 秒探店短影片，內嵌點擊可展開導航與優惠券的「地點打卡 Tag」。
  * **權威排行榜與社群共編**: 「黑珍珠指南」、「必吃榜」；自訂「台北必吃拉麵地圖」點陣圖分享與共編。
* **參與度迴圈與轉化漏斗**:
  * **種草迴圈**: 滑動瀑布流筆記 (種草) $\rightarrow$ 收藏至美食地圖 $\rightarrow$ 到店消費打卡 (拔草) $\rightarrow$ 發布圖文短影音 $\rightarrow$ 獲得點贊/等級提升.
  * **轉化漏斗**: 筆記曝光 (100%) $\rightarrow$ 點擊筆記 (40%) $\rightarrow$ 點擊地點 Tag (20%) $\rightarrow$ 購買團購券/預訂 (10%) $\rightarrow$ 下單結帳 (4-6%).

#### 4. Niche AI Food Apps (Bready, TasteSeeker, DineAI)
* **核心 UX 機制**:
  * **AI 多模態菜單 Vision 翻譯 (AI Multimodal Menu Vision)**: 拍攝紙本菜單，自動翻譯並標註食材、過敏原 (Gluten-free, Vegan)、辣度與熱量。
  * **個人風味配對度 (Flavor Profile Matching)**: 建立味覺檔案，計算每家餐廳 「98% 味蕾配對度 (Match Score)」與個人化推薦理由。
  * **自然語言選店助手與轉盤 (AI Meal Decision Helper & Wheel)**: 支援模糊對話（例：「想找中山區 500 元以內、安靜可以聊天的日式串燒」）與輪盤抽籤/二選一 Swipe卡片。
* **參與度迴圈與轉化漏斗**:
  * **AI 輔助決策迴圈**: 輸入困境/上傳菜單 $\rightarrow$ AI 輸出對配理由 $\rightarrow$ 體驗反饋 $\rightarrow$ 微調 AI 味覺模型 $\rightarrow$ 下次決策更精準.
  * **轉化漏斗**: 啟動 AI 助手 (100%) $\rightarrow$ 產生 3 家精準推薦 (80%) $\rightarrow$ 查看解析與配對理由 (50%) $\rightarrow$ 前往訂位/導航 (25%).

---

### 1.4 白地機會矩陣 (White Space Matrix)

| 功能維度 | Google Maps | OpenTable / Inline | 大眾點評 / 小紅書 | Niche AI Food Apps | 典型 Flutter 模板 (`flutter_restaruant`) | **Flutter 升級白地機會 (White Space Opportunities)** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **地圖與空間探索** | ⭐⭐⭐⭐⭐ (動態叢集/連動) | ⭐⭐ (基本地圖) | ⭐⭐⭐⭐ (地圖打卡) | ⭐⭐⭐ (地圖探索) | ⭐⭐ (固定 Pin) | **地圖與 BottomSheet 雙向動態平滑連動 Carousel + fluster 高效能聚類** |
| **訂位與候位閉環** | ⭐⭐⭐ (第三方導流) | ⭐⭐⭐⭐⭐ (即時時段/預扣/排隊) | ⭐⭐⭐⭐ (團購/預約) | ⭐ (無) | ❌ (僅顯示電話) | **輕量化即時空位 Time-Slot 預訂選擇器 + FCM 動態隊列追蹤** |
| **社群與情境標籤** | ⭐⭐⭐ (收藏清單) | ⭐ (無) | ⭐⭐⭐⭐⭐ (UGC瀑布流/情境標籤) | ⭐⭐ (個人社群) | ⭐ (僅傳統分類) | **情境化標籤 (#一人食 #深夜食堂) + 社群共編美食地圖與打卡 Tag** |
| **AI 智慧決策** | ⭐⭐ (AI摘要) | ⭐ (無) | ⭐⭐ (內容推薦) | ⭐⭐⭐⭐⭐ (菜單Vision/配對度) | ❌ (無) | **AI Vision 多模態菜單翻譯 + 個人 0-100% 味蕾配對度 + 對話選店轉盤** |

---

## 2. 全方位創新功能提案與既有 UX 優化 (Comprehensive Feature Ideation & UX Optimization)

### 2.0 開發者工具地基：整合 `flutter_inspector_kit` (P-1，最高優先) — ✅ 已於 2026-08-05 完成

> **定位**：這**不是產品功能，是修其他所有項目時的量測工具**。排在最前面的理由不是它最有價值，而是**它讓後面每一項都更快、更有證據**——先裝溫度計，再治病。

#### F-0.1 整合 `flutter_inspector_kit` 除錯套件

* **套件**：[`flutter_inspector_kit`](https://pub.dev/packages/flutter_inspector_kit) — pub.dev 已發布，初版整合時為 `1.9.0`，**2026-11-21 已升級至 `^3.1.0` (Issue #188 / PR #189)**（支援圖片回應預覽、`multipart` body 遮罩摘要、真實 payload 長度與 Layout Inspect 落點取色），MIT 授權，支援 Android／iOS／Web／Windows／macOS／Linux 全平台。
* **⚠️ 名稱更正**：需求提及的 `flutter_inspect_kit` 於 pub.dev **不存在**；正確套件名為 **`flutter_inspector_kit`**（`inspector`，非 `inspect`）。

**相依相容性（2026-08-05 實查 `pubspec.yaml`）**

| 項目 | 套件需求 | 本專案現況 | 判定 |
| :--- | :--- | :--- | :---: |
| `dio` | `^5.2.0` | `^5.6.0` | 🟢 相容 |
| Dart SDK | Flutter 套件 | 原 `>=3.5.0 <4.0.0` | 🟡 **實際安裝時需上修至 `>=3.10.1`**（套件傳遞相依要求），已於本次一併調整 |
| 新增傳遞相依 | `flutter_local_notifications` `^22.0.0`、`share_plus` `^13.0.0`、`web` `^1.1.0` | 皆未安裝 | 🟡 新增 3 個傳遞相依 |

**接線點（實際落地為 5 處／4 檔，與原估的 4 處有出入）**

| # | 接線 | 規劃位置 | 實際落地 |
| :--- | :--- | :--- | :--- |
| 1 | 建立單一 `FlutterInspector` 實例 | `lib/di/`（沿用 GetIt 註冊） | `lib/features/utils/inspector/inspector.dart`（原規劃於 `lib/di/inspector.dart`）—— **改用頂層 `final FlutterInspector?`**，`kDebugMode ? ... : null`，未走 GetIt（release 恆為 `null`，引用點成為 dead code 被 tree-shaking 移除，比 GetIt 註冊更能保證 AC-9） |
| 2 | Dio 攔截器 | `lib/api/dio/dio_client.dart:24,29` | `lib/api/api_clz.dart` —— 掛載點實際在此檔，**排在既有 auth `InterceptorsWrapper` 之後**，確保攔得到已注入 header 的請求 |
| 3 | `navigatorObservers` | `lib/main.dart:51` `PlatformApp` | 同規劃，`PlatformApp` 頂層掛載 |
| 4 | 喚起手勢（5 連點） | `lib/main.dart:79` `builder:` | 同規劃包 `FlutterInspectorMagicalTap`；⚠️ 但 `onTap` **不可用 builder 的 `context`**（位於 Navigator 之上，`showGeneralDialog` 解析不到 `NavigatorState`），改由 `navigatorKey.currentContext` 取得 |
| 5 | **常駐 FAB（`attach()`）** | *（原未規劃）* | `lib/flow/splash/view/splash_page.dart` —— 套件另一進入點，與 5 連點並存。需用路由 widget 自身的 `context`（已在 Overlay 之下）才找得到 `Overlay` |

**🔴 必要防線：絕不可進 production build**

此為除錯工具，**必須以 `kDebugMode` 圍住**，否則等同把完整網路請求／回應 body（含 `authToken`）暴露給終端使用者——**會讓 §1.2 缺陷 2 的金鑰外洩風險從「git 歷史」擴大到「線上 App」**。

* 攔截器、observer、FAB 掛載一律包 `if (kDebugMode)`；
* 驗收時須確認 release build 的 bundle 不含 dashboard UI（tree-shaking 生效）。

**為什麼排 P-1（先於 P0 安全修復）**

不是因為它比洩漏金鑰更嚴重，而是**它是後續每一項的量測前提**，且 effort 極低（0.5）：

| 後續項目 | 裝了它之後 |
| :--- | :--- |
| §1.2 缺陷 5 移除假延遲 | Network tab 直接看出**真實 round-trip 時間**，證明 2 秒延遲純屬多餘；移除後若閃爍，timeline 能指出被掩蓋的 race condition（§6.6 破壞性評估正是要求驗這件事） |
| §1.2 缺陷 3 Yelp 分頁 | 逐筆檢視 `offset` 參數與回傳筆數，分頁重複與否一眼可見 |
| §1.2 缺陷 7 Marker 未連動 | Navigator tab + Console 對照，確認 rebuild 是否真的觸發 |
| §1.2 缺陷 2 API Key | 可實地確認 header 中的 `authToken` 是否已改由 broker 供給 |
| S2／S3 視覺改造 | 診斷報告一鍵導出，附網路與導航 timeline，回報視覺問題時附得上證據 |

* **Effort**: 0.5（實際 5 個接線點／4 檔，全部是既有掛載點加行，無重構——估計吻合）
* **破壞性評估**: 🟢 —— 全數包在 `kDebugMode` 內，release 行為零改變；套件本身設計為「絕不破壞宿主 App」（錯誤鉤子鏈接而非覆蓋）
* **驗收**: ✅ `flutter analyze` 維持 `No issues found!`；`flutter test` 54/54 通過
* **落地後補充（2026-08-05）**：
  * 啟用 `showNetworkNotification`／`captureUncaughtErrors`／`captureLifecycleEvents`，並設 `redactSensitiveData: false`（僅影響匯出／分享／複製路徑，畫面顯示本就不遮蔽）。全在 `kDebugMode` 分支內，不影響 release 零改變的結論。
  * ⚠️ **`captureUncaughtErrors` 會在建構子內即時改寫三個全域 error hook**（`FlutterError.onError`／`PlatformDispatcher.onError`／`ErrorWidget.builder`）。`test/app_theme_platform_test.dart` 是全專案唯一 mount 真實 App 的測試，`flutter_test` 會比對 `pumpWidget` 前後的 `ErrorWidget.builder`，故該測試需在 `try/finally` 內自行復原三個 hook——**`tearDown()` 太晚，救不了**。日後若有新測試 mount 真實 App，同樣要處理。

---

### 2.1 搜尋與地圖體驗 (Map & Spatial Search)

#### F-1.1 情境化探索標籤 (Situational Filter Chips)
* **設計理念**: 替代「拉麵」、「美式」等硬性菜系分類，頂部採用水平滾動情境 Chips：`#一人食` `#深夜食堂` `#約會不踩雷` `#寵物友善` `#景觀酒吧` `#帶爸媽吃` `#氣氛安靜好工作`。
* **技術實現**: 在 `FilterConfigs` 擴充 `situationalTags` List，與 BLoC 的 `FilterChangedEvent` 連動，動態過濾本地 SQLite 與 Yelp/Google API 結果。

#### F-1.2 地圖與 BottomSheet 雙向平滑連動卡片 (Bi-directional Map Carousel Sync)
* **設計理念**: MainPage 底層為全螢幕 `GoogleMap`，上層疊加可展開之 `DraggableScrollableSheet` 及橫向 `PageView` 餐廳卡片 Carousel。
* **雙向同步機制**:
  * **點擊地圖 Marker**: 地圖相機平移置中，下方 PageView 自動以動畫 `animateToPage()` 滾動至對應餐廳卡片。
  * **橫向滑動 PageView 卡片**: `onPageChanged` 回呼觸發 `GoogleMapController.animateCamera(CameraUpdate.newLatLngZoom(...))`，地圖自動滑動至當前選中餐廳。
* **效能優化**: 使用 `RepaintBoundary` 隔離 Native Map View 與 Flutter Carousel Widget 的繪製區域，防止拖移掉幀。

#### F-1.3 `fluster` 圖標動態聚類 (Dynamic Marker Clustering)
* **設計理念**: 解決地圖點位過多導致的 UI 卡頓與標記重疊問題。
* **技術實現**: 引入 `fluster` Dart 聚合套件。在 Dart 側將餐廳座標構建為 KD-Tree 索引，依據 `GoogleMap.onCameraMove` 的當前 `zoom` 層級動態計算可視區域內的 Cluster Points。高 Zoom 展示獨立餐廳 Custom Bitmap Marker（含星級評分），低 Zoom 展示聚類數量圈。

#### F-1.4 即時人潮熱度與時段預測 (Live Popular Density Indicator)
* **設計理念**: 於餐廳卡片與詳情頁展示柱狀圖熱門時段，並以動態閃爍之紅色 `Live` 標籤提示當前時間的人潮擁擠程度（例：「目前比平時擁擠」、「擁擠度 85%」）。

---

### 2.2 社群與內容生態 (Community & Content Ecosystem)

#### F-2.1 個人/好友口袋名單與 Firebase 結構重構 (Saved Lists & Subcollection Refactoring)
* **設計理念**: 廢除單一 Document Map 覆寫的舊結構。
* ** Firestore 資料結構重構**:
  ```
  users/{uid}/
    └── saved_lists/{listId}/ (Document: listName, isPublic, createdAt)
          └── items/{restaurantId}/ (Document: addedAt, note, restaurantSummaryJson)
  ```
* **好處**: 單一最愛項目原子化新增/刪除，解除 1MB 限制，支援多套名單（如「深夜私房名單」、「週五酒吧清單」）。

#### F-2.2 自訂美食地圖社群共編 (Collaborative Food Maps) — ✅ 已於 2026-12-01 完成 (Issue #194 / PR #195)
* **設計理念**: 使用者可將自己的口袋名單設定為「公開/共編」，產出專屬地圖 URL / QR Code。
* **協作機制**: 允許受邀好友新增/刪除餐廳、對特定餐廳點讚 (Thumbs Up/Down) 與留下私房推薦語，在地圖畫面上以不同頭像標記好友推薦點。
* **實際落地與提案落差**:
  - **Firestore 資料模型與防枚舉索引**: 採頂層集合 `food_maps/{mapId}`（含標題、描述、成員清單與 `invite_code`）、餐廳子集合 `food_maps/{mapId}/items/{restaurantId}`（餐廳快照、推薦人、`note`、`votes` 對應表）及獨立防枚舉索引 `food_map_invites/{inviteCode}`；落地於 `FoodMapDto`、`FoodMapItemDto`、`FoodMapEntity`、`FoodMapItemEntity`、`FoodMapVote`、`FoodMapException`、`FoodMapDataSource`、`FoodMapRepository`／`FoodMapRepo`，並註冊於 `lib/app/di/injection.dart`。
  - **表現層與雙入口**: `lib/flow/food_maps/` 新增 4 個 BLoC（`FoodMapsBloc`、`FoodMapDetailBloc`、`AddToFoodMapBloc`、`ImportFavoritesBloc`，均採 `sealed class` 狀態機）與 5 個視圖元件（`FoodMapsPage`、`FoodMapDetailPage`、`FoodMapMapView`、`AddToFoodMapSheet`、`ImportFavoritesSheet`）；於 `DrawerWidget` 新增「美食地圖」入口、於 `RestaurantDetailPage` AppBar 新增加入地圖按鈕，兩入口均設未登入／訪客導向 `SignInPage` 閘道。
  - **與原提案落差**: 分享協作以 **8 碼大寫英數邀請碼**（`Clipboard` 複製＋輸入加入）落地，未實作專屬地圖 URL Deep Link 或 QR Code 掃描；地圖標記以 `FoodMapMemberStyle` 依推薦人 UID 決定性產生的 **8 色 `BitmapDescriptor.defaultMarkerWithHue` Marker 色相與 `FoodMapMemberAvatar` 首字母圓形徽章**區分好友推薦點（搭配底部橫向卡片雙向聯動），而非自訂使用者相片頭像 Marker；另擴充自個人最愛分批匯入（`ImportFavoritesSheet`）。

#### F-2.3 雙排瀑布流 UGC 食記與短影片 (Masonry Grid UGC & Short Vlogs) — ✅ 已於 2026-11-14 完成 (Issue #182 / PR #183)
* **設計理念**: 於首頁整合「探店筆記」Tab，採用 `flutter_staggered_grid_view` 實現雙排瀑布流。
* **內容形態**: 支援多圖與 15 秒短影片 (使用 `video_player` / `chewie` 封裝)，展現極致餐飲視覺誘惑 (Food Porn)。
* **實際落地與提案落差**:
  - **入口位置**: 由原提案「首頁整合 Tab」調整為 `DrawerWidget` 側邊導航抽屜新增「探店筆記」入口（路由 `/notes_feed`），避免與首頁地圖／列表雙模式切換互相干擾。
  - **資料與領域層**: 新增 `UgcNoteDto`、`UgcNoteEntity`（含 `UgcNoteMediaType { photo, video }` 與 `hasValidMedia` 契約校驗）、`UgcNoteDataSource`（讀取 Firestore `ugc_notes` 集合，依 `created_at` 降序取前 30 筆，單筆損毀文件自動略過並記錄 `Logger().w`）及 `UgcNoteRepository` / `UgcNoteRepo`。
  - **表現層與影音封裝**: 新增 `NotesFeedBloc`（含請求版本 Token 防並發舊回應覆蓋與 `Completer` 下拉重整同步）、`NotesFeedPage`（`MasonryGridView.count` 雙排瀑布流，下拉重整期間透過 `buildWhen` 保留既有卡片）與 `NoteDetailPage`（直接使用 `video_player: ^2.9.2` 封裝 15 秒循環播放、10 秒初始化逾時與播中錯誤降級面板，未額外引入 `chewie`；多圖筆記以 `PageView` 輪播呈現）。

#### F-2.4 筆記地點打卡 Tag (Clickable Location Chips) — ✅ 已於 2026-11-19 完成 (Issue #184 / PR #185)
* **設計理念**: 每篇 UGC 筆記下方內嵌高亮「地點打卡 Tag」（例：「📍 隱家拉麵 中山店」）。
* **互動體驗**: 點擊 Tag 彈出輕量 BottomSheet 展示餐廳評分、地址、即時空位與「一鍵預訂/導航」按鈕，縮短導流鏈路。
* **實際落地與提案落差**:
  - **資料與安全性**: `UgcNoteDto`（以 `_stringOrNullFromJson` 容忍非字串舊值）與 `UgcNoteEntity` 擴充選填標準化 `restaurantId`；`FavorRepository.isFavor` 支援快速判斷收藏狀態；`NoteRestaurantSheetBloc.isValidRestaurantId` 與 `RestaurantDetailRepo._validateBusinessId` 以 `^[A-Za-z0-9_-]+$` 防護 API 路徑參數；`RestaurantDetailPage` 補齊空 `hours` 清單防護。
  - **表現層與雙入口**: 新增 `NoteRestaurantSheetBloc`（含 `_requestId` 逾期請求捨棄與 2 秒收藏查詢逾時降級 `isFavor: false`）與 `NoteRestaurantSummarySheet`（四主態：`Unlinked`／`Loading`／`Loaded`／`Failure`），於 `NoteDetailPage` 的 `NoteRestaurantTag` 與 `NotesFeedPage` 的 `NoteMasonryCard` 地點標籤點擊時彈出（且瀑布流點擊標籤不誤觸整卡導航）。
  - **與原提案落差**: BottomSheet 提供「查看餐廳詳情」（帶入持久化 `favor` 推入 `RestaurantDetailPage`）與「Google Maps 導航」（依座標或餐廳名開啟 `/maps?q=...`），不包含即時空位查詢與微訂位按鈕（屬 `F-4.1` 範圍）；無 `restaurantId` 之舊資料以降級提示文字＋Google Maps 店名搜尋承接。

---

### 2.3 AI 與個人化 (AI & Personalization)

#### F-3.1 AI 多模態 Vision 菜單翻譯與食材拆解 (AI Multimodal Menu Vision) — ✅ 已於 2026-09-12 完成 (Issue #115 / PR #116)
* **設計理念**: 解決外國旅客或看不懂特色菜單的用餐痛點。
* **技術實現**: 使用者拍照或選取紙本菜單圖片，傳送至 Gemini 3.5 Flash Lite (`gemini-3.5-flash-lite`) API，透過 `firebase_ai: ^3.7.1` 原生串接，支援相機/相簿選圖、本機 MIME 偵測與品質壓縮、App Check Debug/Safety 防護，並由 `MenuVisionBloc` 驅動 `DraggableScrollableSheet`。
* **結構化輸出**: 返回 JSON Schema 規範之 `DishCatalogComponent`，包含：原始菜名、繁體中文翻譯、食材解析（`AllergenInfo` 含過敏原等級與標籤）、辣度等級、估算價格，並自動計算虛擬點餐總額。
* **架構落地**:
  - **模組邊界**: 對主工程僅透過 DI 容器 (`lib/app/di/injection.dart`，原址 `lib/di/injection.dart`) 與 AppBar 相機按鈕 2 處銜接，具備極致模組隔離（貫徹 Never break userspace）。
  - **Domain**: `lib/domain/entities/dish_item_entity.dart`、`allergen_info.dart`、`a2ui_component.dart`（Sealed class 階層）、`lib/domain/repositories/menu_vision_repository.dart`
  - **Data**: `lib/data_layer/repositories/menu_vision_repo.dart`、`menu_analysis_schema.dart`
  - **Presentation / Flow**: `lib/flow/menu_vision/bloc/` (`menu_vision_bloc.dart`、`menu_vision_state.dart`（Sealed class 狀態機）)、`lib/flow/menu_vision/view/` (`menu_vision_sheet.dart`、`dish_card.dart`、`allergen_badge.dart`)
  - **進入點**: `RestaurantDetailPage` 右上角相機按鈕喚起。
* **跨專案架構審查評級 (2026-09-12 對標對照組大型專案)**:
  - **Linus 品味裁決**: 🟢 **好品味 (Good Taste)** / **Production-Ready**。全套 34 個單元與 Widget 測試在 3 秒內全數通過，靜態分析零警告。相較於對照組的偽善架構（DIP 破裂、三重模型重複反序列化、Single State 防禦性判空地獄），本分支以 Dart 3 Sealed Class 達成「非法狀態在編譯期無法表達」，並在失敗時攜帶 `failedImageBytes` 提供免重拍重試體驗。
* **後續架構微調 Action Items (依據架構審查報告)**:
  1. **[P1] 消除例外偽裝，回歸 Dart 3 Sealed Result**: 目前 Repository 將底層 `FormatException`、`TypeError` 與網路異常就地包裝為 `FallbackMarkdownComponent`，BLoC 再解開強轉為 `MenuVisionFailure`。此舉構成概念偷渡 (Error Smuggling)，且若未來 LLM 正常輸出純 Markdown 會被誤殺為失敗。後續應重構為 `sealed class MenuVisionResult`（`MenuVisionSuccessResult` 與 `MenuVisionFailureResult`），或拋出自訂語意化例外由 BLoC 收斂。— ✅ **已於 2026-09-25 完成 (Issue #126 / PR #127)**：採拋出例外方案（標準 `FormatException`／`CheckedFromJsonException`，非自訂語意化例外），由 `MenuVisionBloc` 收斂。
  2. **[P2] 職責分離：抽離硬體 MediaPicker**: 目前 `MenuVisionRepo` 混雜了 `ImagePicker`（相機/相簿硬體 I/O）與多模態推論。應將圖片選取抽離為獨立的 `MediaPickerService`，使 Repository 純粹聚焦於資料與推論。
  3. **[架構守衛] 堅守 YAGNI，維持 BLoC 直連 Repository**: 拒絕為了「形式上的 Clean Architecture」而加入純單行轉發的 `AnalyzeMenuUseCase`。保持精簡直接，待未來引入跨 Repository 業務編排（如使用者辨識額度扣除 `QuotaRepo`）時再提煉 UseCase。

#### F-3.2 個人味蕾配對度 (0-100% Personal Flavor Match Score)
* **設計理念**: 突破傳統星級評分，提供「針對使用者個人」的專屬相性評分。
* **演算法邏輯**:
  1. 使用者初次使用時勾選味覺偏好雷達（酸/甜/苦/辣/麻/重口味/偏好高蛋白/蔬食）。
  2. 系統分析餐廳歷史標籤與評論關鍵詞向量。
  3. 為每家餐廳計算 0-100% Match Score，並於 UI 呈現卡片標記（例：「🔥 96% 味蕾配對！理由：你喜歡大麻大辣且偏好牛肉」）。

#### F-3.3 自然語言決策轉盤與對話助手 (AI Meal Decision Helper) — ✅ 已於 2026-09-22 完成 (Issue #123 / PR #124)
* **設計理念**: 解決「今天吃什麼」聚餐選擇困難症。
* **雙模式對話介面**:
  * **對話模式**: 輸入「想找中山區 500 元以內、氣氛安靜可以聊天的日式串燒」，AI 輸出 3 家精準對配餐廳並說明推薦理由。
  * **命運轉盤 (Decision Wheel)**: 一鍵將當前篩選結果/口袋名單載入 3D 轉盤，轉動進行隨機抽籤，伴隨物理音效與慶祝粒子動畫。
* **實際落地**: 實作於 `lib/domain/`、`lib/data_layer/` 與 `lib/flow/ai_foodie/`（`AiFoodieSheet`、`DecisionRouletteDialog`、`ComparisonMatrixCard`、`ActionChipGroupWidget` 等元件；見 §2 Progress Review M4 與 §7.4 情境 1）。

---

### 2.4 轉化與預訂流程 (Conversion & Micro-Reservation)

#### F-4.1 輕量化線上微訂位 Time-Slot 選擇器 (In-App Micro-Booking Engine)
* **設計理念**: 無需跳出 App 即可完成 3 步極速預訂。
* **UX 流程**:
  1. 選擇人數 (`Party Size: 1, 2, 3, 4+`)。
  2. 選擇日期 (`DatePicker` 日曆控制)。
  3. 選擇可訂位時間晶片 (`Time Slot Chips`: `18:00` (熱門), `18:30`, `19:00`, `20:15`)。
  4. 確認送出並生成 App 內數位訂位憑證與 QR Code。

#### F-4.2 訂金預扣與第三方支付整合 (Deposit Guarantee & Payment Integration)
* **設計理念**: 針對高級餐廳或熱門時段，支援線上支付保證金。
* **技術實現**: 整合 `flutter_stripe` / Apple Pay / Google Pay SDK。執行 `PaymentIntent` 預授權扣款 (Auth-Hold)，無故 No-show 依政策處理，降低店家損失。

#### F-4.3 線上候位與動態隊列 FCM 追蹤 (Queue Tracking & Real-time Push)
* **設計理念**: 遠端領取號碼牌，無須現場排隊。
* **動態追蹤**: 顯示「目前前方還有 3 組」、「預計等待 15 分鐘」。當隊列更新時，透過 Firebase Cloud Messaging (FCM) 發送推播：「您的桌位已準備好！請於 5 分鐘內返回報到」，並提供「一鍵延後 10 分鐘」或「取消排隊」選項。

---

### 2.5 既有 UI/UX 重構與優化建議 (Refactoring & UX Repairs)

1. **徹底修復 `build()` 側邊效應**
   * 將所有 `bloc.add(Event)` 自 `build()` 清除。初始化請求移至 `initState()`，狀態變更引發的 UI 提示 (Toast/Dialog) 或頁面導向移至 `BlocListener` / `BlocConsumer` 的 `listener` 回呼中。

2. **修復 Yelp API 分頁與 `FilterPage` 狀態重置 Bug**
   * 將 `MainRepository` 的 `offset` 計算改為 `_offset * limit`。
   * 將 `FilterPage` 的初值讀取移至 `initState()` / BLoC 初始化，避免 `setState` 時被傳入引數重置。

3. **修復 `MapWidget` 標記連動**
   * 在 `MapWidgetState` 實作 `didUpdateWidget(MapWidget oldWidget)`，當傳入的餐廳列表發生改變時，自動重新計算並更新地圖 Marker。

4. **優化骨架屏載入 (Skeleton Shimmer Loading)**
   * 全面取代傳統 `CircularProgressIndicator`，導入 `shimmer` 套件，在列表與詳情頁顯示高質感骨架屏，顯著提升體感載入速度。

5. **離線與網路錯誤處理 (Offline & Graceful Error Recovery)**
   * 利用 `sqflite` 快取最近瀏覽的餐廳列表與詳情。斷網時自動降級顯示本地快取，並在 UI 頂部展示優雅的「離線模式」提示橫幅與一鍵重試按鈕。

6. **調整側選單功能項目順序 (Drawer Menu Reordering)**
   * **設計理念**: 側選單（Drawer）中的「設定 (Settings)」等非頻繁使用的功能通常不該放置於首位。應重新規劃順序，將「首頁 / 探索」、「口袋名單」等核心與高頻功能置頂，符合通用 UX 直覺與操作習慣。

7. **列表底部載入更多動畫 (Load-More Loading Indicator)**
   * **設計理念**: 在無限滾動 (Infinite Scroll) 觸發「加載更多」時，列表最底部應動態顯示一個 Loading Indicator (例如骨架屏的最後一個 item 或 `CircularProgressIndicator`)。這能讓使用者明確知道正在拉取下一頁資料，避免因網路延遲而產生「滑到底卡住」的錯覺。

8. **修復地圖模式定位按鈕遮擋問題 (Map Locate Button Obscured Bug)** — ✅ 已於 2026-09-06 完成（Issue #110 / PR #111）
   * **痛點**: 首頁切換到地圖模式時，右下角的「定位當前位置」按鈕會被底部的橫向店家列表卡片遮住，導致使用者無法點擊。
   * **實際落地方案**: 停用 GoogleMap 原生定位與縮放按鈕 (`myLocationButtonEnabled: false`、`zoomControlsEnabled: false`)，改於右上角以純 Flutter `FloatingActionButton.small` 獨立掛載；點擊時透過 `Utils.getCurrentPosition()` 獲取真實 GPS 座標並以平滑動畫移動視角；同時全面收斂 `MapWidget` 內部尺寸常數至 `ThemeSize.size130`、`space20`、`zero`、`space4`。

9. **修復地圖底部列表 UI 溢出問題 (RenderFlex Overflow Bug)** — ✅ 已於 2026-08-20 完成（Issue #72 / PR #73）
   * **痛點**: 在 Android 裝置上，地圖模式底部的橫向店家列表出現了右側溢出 14 pixels 的錯誤 (`A RenderFlex overflowed by 14 pixels on the right`)，導致畫面上出現黃黑警告條紋。
   * **實際根因與原先推測不同**: 溢出點不在 `rating_stars.dart`，而在 `restaurant_item_cell.dart` 的評分列 `Row`。`RatingStars` 被包在 `Expanded` 內參與 flex 分配，但它是 5 個固定 16px 的 Icon、寬度本就不可壓縮；在地圖 carousel 的窄卡片（`viewportFraction: 0.85`）下，分配到的寬度小於實際需求即溢出。
   * **實際解法與原先提案不同**: 未採用 `Wrap`（會讓星等換行，破壞單列版面）。改為把 `RatingStars` 移出 flex（不再包 `Expanded`），剩餘空間全部交給評論數與價格兩段文字，並為其加上 `overflow: TextOverflow.ellipsis` 與 `textAlign: TextAlign.right`——不可壓縮的元素不參與分配，可截斷的才參與。
   * **回歸測試**: `restaurant_item_cell_test.dart` 新增 298px 窄卡片測試，驗證無 layout exception 且 5 顆星維持完整寬度。

10. **修復 AdMob 廣告刊登位置違規與欺騙性點擊問題 (AdMob Placement & Accidental Click Compliance)** (P0 絕對最高優先 / 阻擋級) — ✅ 已於 2026-09-04 完成（Issue #107 / PR #108）
    * **痛點與違規警告**:
      * App 收到 Google AdMob 官方政策違規警告：「*發布商不得為了爭取點擊或觀看次數，而以欺騙的導入方式插入廣告，使人有可能誤以為廣告是選單、導覽列或下載連結...網頁將廣告放在直覺上適合瀏覽的版位*」。
      * 若未限期修正，廣告投放將遭即刻中斷，甚至導致 AdMob 帳號停權與收益凍結。
    * **當前程式碼四大致命根因**:
      1. **非同步載入版面突跳 (Layout Shift / CLS)**：[`BannerAD`](file:///Users/yomiry/StudioWorkspace/Finding-Restaurant-Flutter/flutter_restaruant/flutter_restaruant/lib/component/ad/banner_ad.dart) 初始未載入時高度為 0 (`SizedBox()`)，載入完成後突然撐開 50~90dp，將下方的篩選標籤與店家列表猛烈下推，導致使用者手指誤觸剛出現的廣告（教科書級別的引誘意外點擊）。
      2. **夾在導覽列與操作元件之間，無安全間距**：[`RestaurantInfoListWidget`](file:///Users/yomiry/StudioWorkspace/Finding-Restaurant-Flutter/flutter_restaruant/flutter_restaruant/lib/flow/main/view/restaurant_info_list_widget.dart) 將廣告直接頂在 `AppBar`（漢堡選單按鈕）與 `FilterTagsWidget`（篩選晶片）之間，極易誤觸且易被誤認為功能選單。
      3. **置於可滾動列表 Index 0 (滑動起點手勢衝突)**：廣告隨 ListView 滾動且置於首項，恰為使用者下拉滾動（Scroll / Pull-to-refresh）之大拇指慣性接觸區。
      4. **缺乏「廣告 (Ad)」標籤**：廣告未以文字明確標示，易與應用程式正常內容混淆。
    * **最高品味重構方向與落地實況**:
      1. **移出 ListView，改置於畫面底部 (業界標準最佳實踐)**：將 Banner 移出滑動列表，固定於 `Scaffold` 的 `bottomNavigationBar`（外層包覆 `SafeArea`），徹底杜絕手勢衝突與滾動誤觸。
      2. **預先佔位容器 (徹底消滅 Layout Shift)**：重構 `BannerAD`，在非同步加載前預留 50dp 固定高度容器與頂部分隔邊框，載入前後零高度突跳。
      3. **架構解耦拆分**：將 `MainPage` 拆解為 `MainPageContentWidget` 與 `DrawerWidget`，職責分明；消除 `RestaurantInfoListWidget` 內部索引偏移邏輯。

### 2.6 對照組架構與風格對齊重構 (Architecture Alignment) — ✅ 已於 2026-07-27～07-29 完成

依據對標對照組 Monorepo 的架構風格所規劃的 Clean Architecture 調整，**5 項全數落地**。以下記錄各項的最終實作與偏離規劃之處：

1. **✅ 目錄架構與層級分離重構 (Clean Directory Structure)**
   * **原問題**: `flow/{feature}/repository` 將資料層綁死在 UI 流程中。
   * **實作結果**: 已抽出 `domain/`（`entities/` + `repositories/` 抽象介面）與 `data_layer/`（`dto/` + `datasources/` + `repositories/` 實作）。legacy 的 `flow/*/repository/` 實作已全數移除。
2. **✅ 導入全域依賴注入 (Dependency Injection with GetIt)**
   * **實作結果**: 導入 `get_it: ^8.0.0`，初期於 `lib/di/` 集中註冊（現已遷至 `lib/app/di/injection.dart`），路由表改由 get_it 解析 Bloc。
   * **⚠️ 與原規劃偏離**: **未導入 `injectable` 程式碼生成**，改採手寫註冊。以當前規模而言，手寫註冊足夠且少一層 build_runner 相依，屬合理取捨。
3. **✅ 資料模型與職責分離 (DTO vs Domain Model 分離)**
   * **實作結果**: 建立 `RestaurantEntity` / `UserEntity` 等領域實體與 DTO mapping，legacy `YelpRestaurantSummaryInfo`、`AccountInfo` 已移除，連帶消滅了有 null crash 風險的 `operator ==`。
4. **✅ 全域常數與狀態管理修正 (Constants Cleanup)**
   * **實作結果**: `UIConstants` 改為 `camelCase`，可變狀態移出常數類，並新增 `RatingHelper` 收斂評分邏輯。工具檔名亦統一為 `lower_case_with_underscores`。
5. **✅ 程式碼風格與 Linting 嚴格化 (Coding Style & Linting)**
   * **實作結果**: 全專案清除冗餘 `this.`、統一單引號、現代化 `url_launcher` / `geolocator` API 用法。**`flutter analyze` 目前為 `No issues found!`**（原稽核時的 14 個 Warning 已全數清除）。

---

### 2.7 訪客模式 (Guest Mode) — ✅ 已於 2026-07-29～07-30 完成

規劃期間新增並已交付的功能（原報告未涵蓋，補記於此）：

* **設計理念**: 降低首次使用門檻 —— 使用者無須註冊或登入即可瀏覽餐廳搜尋、地圖與詳情，僅在觸及需身分的功能（如收藏最愛）時才引導登入。
* **實作要點**:
  * 登入頁提供與「註冊」並列的訪客入口，避免藏在次要位置。
  * 訪客旗標**以 `shared_preferences` 為單一事實來源**讀取，不在記憶體另外鏡射一份狀態 —— 消除了兩份狀態不同步的邊界情況。
  * 最愛寫入路徑加上訪客守衛 (write guard)，防止無 uid 情境下寫入 Firestore。
* **相關文件**: `docs/features/2026-07-29-guest-mode.md`、`docs/plans/2026-07-29-guest-mode.md`（PR #56, issue #55）。

---

### 2.8 基礎設施與平台生命週期遷移 (Platform & Infrastructure Migration) (P0，最高優先)

為確保 App 在最新行動作業系統上的相容性、建置效能與長期可維護性，以下幾項底層升級列為 **P0 阻擋級地基任務**：

#### F-0.1A 自動化 CI/CD 發布流水線 (Automated CI/CD Pipeline) (絕對最高優先) — ✅ 已於 2026-09-08 完成 (Issue #113 / PR #114)
* **背景與痛點**:
  * 目前專案缺乏自動化發布機制，人工打包既耗時又容易發生環境變數切換遺漏的錯誤。
* **改造要點**:
  * 參照外部專案之 `release.yml` 流程，為本專案建立專屬的 GitHub Actions CI/CD 工作流。
  * **觸發機制**：依賴 Git Tag 觸發。
  * **開發版 (dev) 發布路線**：
    * **觸發條件**: `dev-ios-{version}`, `dev-android-{version}`；2026-10-22 新增 `dev-v{version}`，可在單次執行中同時發布雙平台（PR #158）。tag 後綴需符合 `X.Y.Z+N` 才會進入建置，避免 tag 內容被插進 shell 執行。
    * **打包與分發**: 打包完成後，上傳至 **Firebase App Distribution** 供內部測試。
  * **正式版 (prd) 發布路線**：
    * **觸發條件**: `prd-ios-{version}`, `prd-android-{version}`
    * **打包與分發**: 打包完成後，上傳至 **Apple Store Connect (TestFlight)** 與 **Google Play Console (Internal Testing)**。

#### F-0.2 Flutter SDK 升級遷移至 3.44.1+ (Flutter SDK Version Migration) — ✅ 已於 2026-08-26 完成
* **背景與痛點** *（2026-08 歷史提案背景；現已升級完成，`pubspec.yaml` 為 `flutter: '>=3.44.1'` / `sdk: '>=3.10.1 <4.0.0'`，GitHub Actions 工作流亦鎖定 `'3.44.1'`）*:
  * 原專案運行於 Flutter `3.41.9` / Dart `3.11.5`，未能充分享受新版 Flutter 的 Dart 3.x 效能優化、WebAssembly/Impeller 渲染改進及安全性修補。
  * 許多現代套件相容性約束已逐漸向 Flutter 3.44+ 靠攏。
* **改造要點**:
  * 升級本機與 CI/CD 環境之 Flutter SDK 至 `3.44.1` 或最新穩定版。
  * 解決套件版本衝突與 deprecated API（如 `flutter_platform_widgets` 與 Swift Package Manager 相關配置）。
  * 執行全量單元測試、Widget 測試與靜態程式碼分析（確保 `flutter analyze` 零警告）。

#### F-0.3 iOS UIScene Lifecycle 支援遷移 (iOS UIScene Lifecycle Migration) — ✅ 已於 2026-08-23 完成
* **背景與痛點**:
  * Flutter 工具鏈明確發出強制性警告：
    > *“To ensure your app continues to launch on upcoming iOS versions, UIScene lifecycle support will soon be required. Please see https://flutter.dev/to/uiscene-migration for the migration guide.”*
  * 蘋果與 Flutter 官方預告未來 iOS 版本即將強制要求支援 UIScene lifecycle，若未及時遷移，App 將面臨在未來 iOS 系統上無法啟動 (Launch Crash) 的災難性風險。
* **改造要點**:
  * 依據 [Flutter 官方 UIScene 遷移指南](https://flutter.dev/to/uiscene-migration) 改造 `ios/Runner` 專案架構。
  * 調整 `AppDelegate.swift` 與新增 `SceneDelegate.swift`（或於 `Info.plist` 設定 `UIApplicationSceneManifest`）。
  * 確保原有之推播（FCM / APNs）、Deep Link（Universal Links）、生物辨識認證與第三方登入在 UIScene 生命週期下無縫運作。
  * 驗證 iOS 模擬器與實機冷啟動、背景喚醒、多工切換與情境恢復。

#### F-0.4 iOS Swift Package Manager (SPM) 遷移與 CocoaPods 淘汰 (iOS SPM Migration) — ✅ 已於 2026-08-24 完成 (混合模式)
* **背景與痛點**:
  * **CocoaPods 維護終止**：CocoaPods 官方已正式進入維護模式（預計 2026 年底註冊表唯讀），Firebase 官方亦已宣布 iOS SDK 的 CocoaPods 支援自 2026 年 10 月起停止發布新版。
  * **Flutter 強制轉向 SPM**：Flutter 官方明確警告未來版本將強制全面轉向 SPM，並移除 `enable-swift-package-manager: false` 的退出選項（*“Disabling Swift Package Manager will not be allowed in a future version of Flutter.”*）。
  * **現況說明** *（✅ 2026-08-24 已採混合模式完成遷移，見 §2 及 §4）*：原提案期間曾因 `google_maps_flutter_ios`、`flutter_inappwebview_ios` 與 `firebase-ios-sdk` 之 SPM 解析衝突暫退回 CocoaPods；目前 `flutter_inappwebview` 已於 `UI-9.1` 移除、`pubspec.yaml` 並無關閉 SPM 之設定、`flutter config` 啟用 `enable-swift-package-manager: true`，實務上採 SPM 混合模式並暫時保留 `ios/Podfile`／`Podfile.lock` 作回退相容。
* **改造要點**:
  * 待混合模式全面驗證且無相容依賴後，清理殘餘 CocoaPods 設定。
  * 遷移 iOS 原生依賴至 Swift Package Manager（`FlutterGeneratedPluginSwiftPackage`）。
  * 移除 `ios/Podfile`、`Podfile.lock` 與 `Pods/` 目錄，徹底消除 CocoaPods 技術債務，提升 iOS 建置效能。

#### F-0.5 Android Built-in Kotlin 遷移 (移除顯式 KGP 依賴) — ✅ 已於 2026-09-13 完成 (Issue #117 / PR #118)
* **背景與痛點**:
  * 專案原先使用顯式的 Kotlin Gradle Plugin (`org.jetbrains.kotlin.android`) 依賴，在 Flutter 3.27+ / 3.44.1 面臨官方棄用警告。
  * 若持續保留顯式的 KGP 宣告，在未來的 Flutter SDK 更新中將面臨 Android 建置失敗或工具鏈衝突的風險。
* **落地成果 (2026-09-13, PR #118)**:
  * 依據 Flutter 官方指南移除 `android/app/build.gradle` 內的 `id "kotlin-android"`，由 Flutter Gradle Plugin (FGP) 內部自動套用與管理 Kotlin 支援。
  * 根目錄 `android/settings.gradle` 保留 `org.jetbrains.kotlin.android: 2.2.20` 宣告，確保 Gradle buildscript classpath 能正確解析。
  * 驗證 `./gradlew assembleDebug`（BUILD SUCCESSFUL，0 警告）及 Flutter 測試（137 個測試全數通過），達成零破壞用戶空間並徹底消除官方棄用警告。
  * **規格與計畫文件**：見 [`2026-09-13-android-builtin-kotlin-migration.md`](../features/2026-09-13-android-builtin-kotlin-migration.md)。

---

## 3. 功能優先級評估矩陣 (ICE / RICE Prioritization Matrix)

為了客觀評估所有提案與修復項目，採用 **RICE** 與 **ICE** 雙模型評估體系：

* **RICE 模型**: $RICE Score = \frac{Reach \times Impact \times Confidence}{Effort}$
  * *Reach*: 覆蓋使用者比例 (1-10)
  * *Impact*: 對使用者體驗與商業目標的影響程度 (0.25=微小, 1=中度, 2=重大, 3=極大)
  * *Confidence*: 評估信心度 (50%=低, 80%=中, 100%=高)
  * *Effort*: 開發與測試人月/精力 (0.5=極少, 1=小, 2=中, 3=大, 4=極大)

* **ICE 模型**: $ICE Score = Impact \times Confidence \times Ease$ (Ease = 10 - Effort 相當之易用度)

### RICE / ICE 雙評估模型總表

| 功能/修復項目 | 類別 | Reach (1-10) | Impact (0.25-3) | Confidence (%) | Effort (0.5-4) | RICE 得分 | ICE 得分 | 綜合排名 | **優先級** |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 🚨 **修復 AdMob 廣告刊登合規性 (防欺騙點擊/防版面突跳)** | 合規阻擋 | 10 | 3.0 | 100% | 0.5 | **60.0** | 28.5 | **0** | **P0（合規阻擋級最高優先）** |
| ✅ **修復 `build()` 側邊效應反模式** | 既有修復 | 10 | 3.0 | 100% | 0.5 | **60.0** | 28.5 | 1 | **已完成** |
| ✅ **修復 Yelp API 分頁邏輯 Bug** | 既有修復 | 9 | 2.5 | 100% | 0.5 | **45.0** | 23.75 | 2 | **已完成** |
| ✅ **修復 `FilterPage` 狀態重置 Bug** | 既有修復 | 8 | 2.5 | 100% | 0.5 | **40.0** | 23.75 | 3 | **已完成** |
| ✅ **整合 `flutter_inspector_kit` 除錯套件** | 開發工具 | 10 | 2.0 | 100% | 0.5 | **40.0** | 19.0 | 4 | **已完成**（2026-08-05） |
| 🔴 **移除硬編碼 API Key (改用 Server-side Broker)** | 安全修復 | 10 | 2.0 | 100% | 0.5 | **40.0** | 19.0 | 5 | **P0（🟡 部分：已移出程式碼改由 Remote Config 下發；仍須輪替與 Broker）** |
| ✅ **對照組風格: 目錄架構與層級分離重構** | 架構重構 | 10 | 3.0 | 100% | 2.0 | **15.0** | 24.0 | - | **已完成** |
| ✅ **對照組風格: 導入全域依賴注入 (GetIt)** | 架構重構 | 10 | 2.5 | 100% | 1.5 | **16.6** | 21.2 | - | **已完成** |
| ✅ **對照組風格: DTO 與 Domain Entity 分離** | 架構重構 | 10 | 2.5 | 100% | 1.5 | **16.6** | 21.2 | - | **已完成**（2026-09-07, PR #112 解除 AccountDto 循環依賴） |
| ✅ **對照組風格: 全域常數與可變狀態清理** | 程式碼重構 | 10 | 2.0 | 100% | 1.0 | **20.0** | 18.0 | - | **已完成** |
| ✅ **對照組風格: 程式碼風格與 Lint 嚴格化** | 程式碼重構 | 10 | 1.0 | 100% | 1.0 | **10.0** | 9.0 | - | **已完成** |
| ✅ **訪客模式 (Guest Mode)** | 轉化優化 | 10 | 2.0 | 100% | 1.0 | **20.0** | 18.0 | - | **已完成** |
| ✅ **Firestore Subcollection 口袋名單** | 資料架構 | 10 | 2.5 | 100% | 1.0 | **25.0** | 22.5 | - | **已完成**（2026-08-19, PR #70） |
| ✅ **iOS UIScene Lifecycle 支援遷移 (強制性相容)** | 平台遷移 | 10 | 3.0 | 100% | 1.0 | **30.0** | 27.0 | - | **已完成**（2026-08-23） |
| ✅ **iOS Swift Package Manager (SPM) 遷移與 CocoaPods 淘汰 (混合模式)** | 平台遷移 | 10 | 2.5 | 90% | 1.5 | **15.0** | 19.12 | - | **已完成**（2026-08-24，以混合模式完工） |
| ✅ **Android Built-in Kotlin 遷移 (移除顯式 KGP)** | 平台遷移 | 10 | 2.5 | 100% | 0.5 | **50.0** | 23.75 | - | **已完成**（2026-09-13, PR #118） |
| ✅ **Flutter SDK 版本遷移 (≥ 3.44.1)** | 基礎設施 | 10 | 2.5 | 100% | 1.0 | **25.0** | 22.5 | - | **已完成**（2026-08-26） |
| ✅ **移除無謂假延遲 (過濾 2s / 推播 8s)** | 既有修復 | 9 | 1.5 | 100% | 0.5 | **27.0** | 14.25 | - | **已完成** |
| ✅ **`MapWidget` 實作 `didUpdateWidget` 連動 Marker** | 既有修復 | 8 | 2.0 | 100% | 0.5 | **32.0** | 19.0 | - | **已完成** |
| ✅ **修復地圖模式定位按鈕遮擋問題** | 既有修復 | 10 | 2.0 | 100% | 0.5 | **40.0** | 19.0 | - | **已完成**（2026-09-06, Issue #110 / PR #111） |
| ✅ **修復地圖底部列表 UI 溢出 (RenderFlex overflow)** | 既有修復 | 10 | 1.5 | 100% | 0.5 | **30.0** | 14.25 | - | **已完成**（PR #73） |
| ❌ **地圖與 BottomSheet 雙向連動 Carousel (已放棄)** | 空間 UX | 9 | 3.0 | 90% | 1.5 | **16.2** | 22.95 | 6 | **放棄 (無實質效益)** |
| ✅ **調整側選單功能項目順序** | UX 優化 | 10 | 1.0 | 100% | 0.5 | **20.0** | 10.0 | - | **已完成** |
| ✅ **列表底部載入更多動畫** | UX 優化 | 9 | 1.0 | 100% | 0.5 | **18.0** | 10.0 | - | **已完成** |
| **情境化探索標籤 (#一人食等)** | 搜尋優化 | 9 | 2.0 | 90% | 1.0 | **16.2** | 16.2 | 7 | **P1** |
| ❌ **`fluster` 圖標動態聚類** | 效能優化 | 8 | 2.0 | 90% | 1.0 | **14.4** | 16.2 | 8 | **已放棄 (Issue #76/#77)** |
| **骨架屏 Shimmer 載入與離線快取** | UX 優化 | 9 | 1.5 | 100% | 1.0 | **13.5** | 13.5 | 9 | **P1 (Shimmer✅ / 離線未做)** |
| **輕量化線上微訂位 Time-Slot 選擇器** | 商業轉化 | 7 | 3.0 | 80% | 2.0 | **8.4** | 19.2 | 11 | **P1** |
| ✅ **自訂美食地圖社群共編 (F-2.2)** | 社群生態 | 6 | 2.0 | 80% | 2.0 | **4.8** | 9.6 | 12 | **已完成**（2026-12-01, Issue #194 / PR #195） |
| **線上候位與動態隊列 FCM 追蹤** | 商業轉化 | 5 | 2.5 | 80% | 2.5 | **4.0** | 10.0 | 13 | **P2** |
| ✅ **AI 多模態 Vision 菜單翻譯 (F-3.1)** | AI 創新 | 6 | 2.5 | 80% | 2.5 | **4.8** | 12.0 | 14 | **已完成 (2026-09-12)** |
| **個人味蕾配對度 (0-100% Match)** | AI 創新 | 7 | 2.0 | 70% | 2.5 | **3.92** | 9.8 | 15 | **P2** |
| ✅ **自然語言選店助手與命運轉盤** | AI 創新 | 6 | 2.0 | 70% | 2.0 | **4.2** | 11.2 | 16 | **已完成**（2026-09-22, Issue #123 / PR #124，即 M4 AI 智能覓食助理） |
| ✅ **雙排瀑布流 UGC 食記與短影片 (F-2.3)** | 內容生態 | 5 | 2.0 | 70% | 3.0 | **2.33** | 9.8 | 17 | **已完成**（2026-11-14, Issue #182 / PR #183） |

---

## 4. 建議發展路線圖 (Strategic Product Roadmap)

基於上述 RICE / ICE 優先級與技術相依性，制定三階段落地發展路線圖：

> **2026-12-26 增補**：下圖未含第 10 章的新項目，其優先級與建議順序見 §10.6。

```
+-----------------------------------------------------------------------------------+
|                           STRATEGIC PRODUCT ROADMAP                               |
+-----------------------------------------------------------------------------------+
| Phase 1: 地基修復與架構對齊 (Foundation & Architecture)   ── 進度 23/24 🟡        |
|   • [x] P0 🚨 修復 AdMob 廣告刊登合規性 (防欺騙點擊/移至底部/消滅 Layout Shift) ✅ 2026-09-04 (Issue #107) |
|   • [x] P0 自動化 CI/CD 發布流水線 (GitHub Actions) ✅ 2026-09-08 (Issue #113 / PR #114) |
|   • [x] P-1 整合 flutter_inspector_kit ✅ 2026-08-05（量測地基就位）             |
|   • [x] P0 修復 `build()` 側邊效應反模式                                          |
|   • [x] P0 修復 Yelp API 分頁邏輯 Bug                                              |
|   • [x] P0 修復 `FilterPage` 狀態重置 Bug                                          |
|   • [x] P0 對照組風格對齊: 目錄架構與層級分離重構 (Domain / Data)                |
|   • [x] P0 對照組風格對齊: 導入全域依賴注入 (GetIt；未用 Injectable)             |
|   • [x] P0 對照組風格對齊: 資料模型與職責分離 (DTO vs Domain Entity)             |
|   • [x] P1 對照組風格對齊: 全域常數清理與 Lint 嚴格化 (analyze 零警告)           |
|   • [x] P1 調整側選單功能項目順序 (Drawer Menu Reordering)                        |
|   • [x] ── 訪客模式 Guest Mode (規劃外新增，PR #56)                               |
|   • [x] P1 Firestore Subcollection 最愛名單重構 ✅ 2026-08-19 (PR #70)            |
|   • [x] P0 ✅ iOS UIScene Lifecycle 支援遷移 ✅ 2026-08-23                               |
|   • [x] P0 ✅ iOS Swift Package Manager (SPM) 遷移與 CocoaPods 淘汰 (混合模式)               |
|   • [x] P0 ✅ Android Built-in Kotlin 遷移 (移除顯式 KGP) ✅ 2026-09-13 (Issue #117 / PR #118) |
|   • [x] P0 ✅ Flutter SDK 版本遷移至 3.44.1+                                       |
|   • [ ] P0 移除硬編碼 API Key 🟡 已移出程式碼改由 Remote Config (PR #135)；仍須撤銷輪替與 Broker |
|   • [x] P0 移除無謂假延遲 (過濾 2s / 推播導航 8s) ✅ 實查已清除                   |
|   • [x] P0 `MapWidget` 實作 `didUpdateWidget` 使 Marker 連動列表 ✅ 實查已實作    |
|   • [x] P0 修復地圖模式定位按鈕遮擋問題 (Map Locate Button Obscured Bug) ✅ 2026-09-06 (Issue #110) |
|   • [x] P0 修復地圖底部列表 UI 溢出 (Android RenderFlex overflow) ✅ PR #73        |
|   • [x] P0 補齊 GitHub Actions PR CI 門禁工作流 (E-8.1) ✅ 2026-09-17 (Issue #119 / PR #120) |
|   • [x] P1 Makefile 健全化 (E-8.3) ✅ 2026-09-17 (Issue #121 / PR #122)               |
+-----------------------------------------------------------------------------------+
                                         │
                                         ▼
+-----------------------------------------------------------------------------------+
| Phase 1.5: 空間與視覺體驗升級 (Spatial UX & Polish)                               |
|   • ❌ P1 地圖與 BottomSheet Carousel 雙向平滑連動 (含點擊至詳情頁) - 缺乏實質效益已放棄 |
|   • [x] P1 列表底部載入更多動畫 (Load-More Indicator) ✅ 實查已於列表實作             |
|   • [x] RatingStars 評分星等元件 (取代 11 張 PNG) ✅ 已實作並接線                     |
|   • ❌ P1 fluster 動態圖標聚類 (Clustering) - 使用者體驗不佳已暫緩/放棄 (Issue #76)    |
|   • [ ] P1 情境化探索標籤 (#一人食 #深夜食堂 #約會不踩雷)                             |
|   • [ ] P1 骨架屏 (Shimmer Loading) 與離線降級快取 (✅ 骨架屏已實作 / ❌ 離線未做)    |
+-----------------------------------------------------------------------------------+
                                         │
                                         ▼
+-----------------------------------------------------------------------------------+
| Phase 2: 社群生態與轉化閉環 (Engagement & Conversion)                             |
|   • [x] Firestore Subcollection 最愛口袋名單 (PR #70) 與社群共編美食地圖 (F-2.2) ✅ 2026-12-01 (Issue #194 / PR #195) |
|   • 輕量化線上微訂位 Time-Slot 選擇器                                               |
|   • 線上候位領號與 FCM 動態隊列推播追蹤                                             |
|   • [x] 筆記地點打卡 Tag 點擊彈出輕量餐廳摘要 BottomSheet (F-2.4) ✅ 2026-11-19 (Issue #184 / PR #185) |
+-----------------------------------------------------------------------------------+
                                         │
                                         ▼
+-----------------------------------------------------------------------------------+
| Phase 3: AI 差異化壁壘與白地探索 (AI Differentiators & White Space)                |
|   • [x] AI 多模態 Vision 菜單翻譯與食材過敏原拆解 ✅ 2026-09-12 (Issue #115 / PR #116) |
|   • 個人味蕾配對度 (0-100% Match Score & 味覺雷達)                                  |
|   • [x] 自然語言選店對話助手與命運轉盤 ✅ 2026-09-22 (Issue #123 / PR #124)          |
|   • [x] 雙排瀑布流 UGC 食記與 15 秒探店短影片 ✅ 2026-11-14 (Issue #182 / PR #183)    |
+-----------------------------------------------------------------------------------+
```

---

## 5. 驗證與落地規範 (Verification & Delivery Standards)

為確保開發品質與系統穩定度，團隊必須嚴格執行以下靜態驗證與動態 KPI 指標：

### 5.1 靜態程式碼與單元測試驗證 (Static Code Quality)

1. **`flutter analyze` 零警告要求 — ✅ 已達成**:
   * 原稽核的 14 個 Warning（`launchUrl` 替代廢棄 `launch`、`AndroidGoogleMapsFlutter` 配置等）已於 07-27 的 lint 現代化重構中全數清除。
   * 2026-07-30 覆核執行 `flutter analyze` → **`No issues found!`**。此為後續 PR 的最低門檻，不得回退。

2. **`flutter test` 測試覆蓋率 — 🟡 進行中**:
   * 現況：原 `2026-07-30` 快照僅 13 個 test 檔；**2026-11-21 實查 `test/` 已擴增至 96 個 `*_test.dart` 檔**，且 `E-8.2` (`mocktail`)、`E-8.3` (`Makefile` `test_coverage`)、`E-8.6` (全專案統一 `blocTest`，PR #176) 均已完成。
   * 待補：BLoC 測試已統一 `blocTest`（PR #176），現有缺口轉為 **CI 覆蓋率門檻強制執行** 與實測覆蓋率基準線紀錄；測試目標路徑為 `flow/*/bloc/`、`domain/` 與 `data_layer/repositories/`（舊路徑 `flow/*/repository/` 已不存在）。
   * 測試覆蓋率目標：核心業務邏輯單元測試覆蓋率 $\ge 80\%$（`Makefile` 已具 `test_coverage` 目標，尚缺 CI 門檻接入與基準紀錄，詳見 §8.3.2 E-8.4）。

---

### 5.2 效能與 UX 驗證 KPI 指標 (Performance Benchmarks)

1. **FPS 幀率預算 (FPS Budget - 60 FPS)**:
   * 在 Profile 模式下 (`flutter run --profile`)，拖移地圖與滑動 BottomSheet Carousel 時，UI 與 Raster 執行緒之每幀繪製時間必須 $< 16.6\text{ ms}$ (無掉幀)。

2. **地圖圖標聚類延遲 (Cluster Latency)**:
   * `fluster` 處理 500 個 Marker 之動態聚合計算，耗時需 $< 50\text{ ms}$。

3. **AI 回應延遲與體驗 (AI Response Latency)**:
   * 菜單 Vision 解析與自然語言推薦，端到端回應時間需控制在 $< 2.5\text{ s}$ 以內，並搭配打字機動畫 (Typewriter Effect) 消除等候焦慮。

4. **訂位轉化步數 (Booking Conversion Steps)**:
   * 使用者從點擊餐廳卡片到完成預訂，操作路徑不可超過 **3 次點擊**。

---

> **檔名日期慣例**：本檔前綴為**最後更新日**（隨每次覆核更新），非報告產出日。各章節的實際產出時間見下方時間軸與各章末註記。

*報告初版產出時間：2026-07-26*
*進度覆核更新時間：2026-07-30（對應版本 v1.4.0+30，commit `d4aa8f1`）*
*報告編寫團隊：Worker 1 (Report Author & Strategic Analyst)*

---
---

# 6. UI/UX 視覺重塑計畫 (Visual Redesign Initiative)

> **本章新增於 2026-07-31**，掛載於 Roadmap 的 **Phase 1.5（空間與視覺體驗升級）** 之下，為其前置地基。
> 產出方式：直接檢視當前 `lib/` 原始碼，非採信既有文件敘述。

## 📌 S1 交付覆核 (2026-08-03)

**S1 Design System 地基已完成**（分支 `refactor/202607/57-design-system-foundation`，13 個 commit，`ef2f4e7` ～ `9c2ec3f`）。本節依**實際檢視程式碼**覆核，非採信 commit 訊息。

**驗證實測（2026-08-03）**

| 項目 | 結果 |
| :--- | :--- |
| `flutter analyze` | ✅ `No issues found!` |
| `flutter test` | ✅ `All tests passed!`（54 tests / 14 檔） |

**實作與 §6.4 原規劃的四項偏離**（規格與實作計畫已同步，本章此前未更新）：

| # | 原規劃（§6.4） | 實際交付 | 原因 |
| :--- | :--- | :--- | :--- |
| A-1 | `lib/theme/` 四檔 | `lib/features/foundation/style/` 四檔，統一 `theme_` 前綴，走 `style_barrel.dart` | 改採 features-first；連帶 `lib/utils/` 整個解散並入 `lib/features/`（`utils/`、`constants/`、`extension/`） |
| A-2 | `app_colors.dart` 放語意化 ColorScheme | `theme_color.dart` 只放 2 個品牌原始色 | 語意色由 `ColorScheme` 自身提供，另建一份是第二個真相來源 |
| A-3 | `app_spacing.dart` 填實 `Dimens`，5 個 4 的倍數階梯 | `theme_size.dart` 的 `ThemeSize`，**10 個 5 的倍數階梯** + 圓角 + 圖片尺寸；`lib/utils/dimens.dart` 已刪除 | 階梯取自實測既有值，使既有使用點能一對一替換、零視覺變更 |
| A-4 | FlutterGen 生成 `ColorName` | **整套生成鏈移除**：刪 `assets/colors.xml`、`lib/gen/colors.gen.dart` 與 pubspec 的 `flutter_gen:` 區塊，改手寫 `ThemeColor` | 2 個顏色不值得維持 xml + build_runner 工具鏈 |

### 🔴 交付後才發現的事實：種子色映射不等於品牌色

§6.4 的「色票以 `#D84A20` 為種子」隱含一個未經驗證的假設：`colorScheme.primary` 會**是**品牌橘。**實測不成立** ——
`ColorScheme.fromSeed(seedColor: #D84A20)` 依 M3 tonal palette 將 primary 映射為 **`#8F4B38`（較濁的棕橘）**，非原色。

後果：`colorScheme.primary` 與原硬編 `ThemeColor.appPrimary` 的 **19 處使用點（8 個檔案）**（2026-08-05 複測更正；後續在 S2/S4 改名為 `ThemeColor.colord84a20`，**2026-11-15 實查已擴增至 30 處使用點／15 個檔案，含宣告共 31 處／16 檔**，見 UI-8.4）並存時有可見色差。這是零 `copyWith` 決策（D-4 額度用 0 個）的既定後果，非缺陷，但 §6.4 原文未預料到，於此更正。**S2 引入 `surface` 覆寫時須一併決定 primary 是否也要 `copyWith` 鎖回 `#D84A20`。**

### 另一項計畫外發現：跨平台 theme 解析

`PlatformApp` 在 iOS 走 `CupertinoApp` 分支，`material:` **不生效**。原計畫僅掛 `material:`，實測 iOS 端 Material widget 取不到 ThemeData。最終實作補了三層：`cupertino:`（`CupertinoThemeData`）、`builder:`（外包一層 `Theme`），並鎖 `themeMode: ThemeMode.light` + `darkTheme` 指向同一份 light，避免系統深色模式下狀態列與淺色內容相衝。

因此**新增了一個測試檔** `test/app_theme_platform_test.dart`（原計畫 §2.5 定「不新增任何測試」）—— 這是跨平台行為差異而非資料宣告，若 `builder:` 層被移除，iOS case 會紅。

---

## 6.1 觸發原因：這個 App 沒有 Theme

第 1～5 章的稽核聚焦於**架構**（分層、DI、生命週期），未檢視**視覺層**。本次針對 UI 的專項稽核發現一個前幾輪完全未被記錄的根本性缺陷：

### 🔴 致命發現：`PlatformApp` 未掛載任何 ThemeData

`lib/main.dart:52` 的 `PlatformApp` 僅設定 `navigatorKey`、`locale`、`localizationsDelegates`、`routes`，**不存在 `material:` 或 `cupertino:` 參數**。

這代表整個 App：
* 沒有 `ThemeData`
* 沒有 `ColorScheme`
* 沒有 Material 3
* 沒有 `TextTheme`

所有樣式皆為各 widget 內硬編碼。

### 缺陷證據表

| 症狀 | 證據位置 |
| :--- | :--- |
| 全 App 色票僅 2 色 | `gen/colors.gen.dart` 只有 `appPrimaryColor` (#D84A20) 與 `backBtnColor` (#FFFFFF) |
| 顏色硬編碼散落 | `Colors.grey` **共 12 處、分佈於 5 個檔案**（`restaurant_item_cell` ×4、`sign_in_page` ×4、`restaurant_info_cell` ×2、`restaurant_business_hour_cell` ×1、`banner_ad` ×1），另有 `Colors.white`、`Colors.blue`、`Colors.red` 散見各處 |
| 字級為 12 個無語意常數 | `UIConstants.xlFontSize` ～ `xxxxxxhFontSize`；`xxxxxxhFontSize` 無法從命名判讀實際大小 |
| 間距無系統 | `EdgeInsets.only(left: 10, right: 5, top: 10, bottom: 0)` 等手感值 |
| `Dimens` 是空類別 | `lib/utils/dimens.dart` 全檔內容為 `class Dimens {}` |
| **主題色取用失效** | `filter_tags_widget.dart:61` 使用 `Theme.of(context).primaryColor`，因無 theme 而取得 **Material 預設藍**，與 AppBar 橘色不一致 |

> **最後一項為實錘**：篩選標籤目前顯示藍色、AppBar 顯示橘色，同一畫面兩種主色。這不是設計選擇，是缺少 theme 的直接後果。

> **📐 上表三處數字經 S1 規格實測訂正**（`docs/features/2026-07-31-design-system-foundation.md` §6，本表保留原值以存證）：
> * 裸用 `Colors.xxx` 實為 **33 處、13 個檔案**（非 12 處 5 檔，規模低估近 3 倍）。**2026-08-03 複測仍為 33 處 13 檔** —— S1 依 §4.2 刻意不掃除，債務 T-2 完整留給 S2/S3/S4。
> * 字級常數實為 **10 個**（非 12 個），位於 `lib/utils/ui_constants.dart:25-34`（現已遷至 `lib/features/foundation/constants/ui_constants.dart`），被使用 **29 次、跨 14 個檔案**。S1 已全數標 `@Deprecated` 且未移除；2026-08-03 複測使用點仍為 29 處，待 S4 遷移。
> * `filter_tags_widget.dart` 位於 **`lib/flow/main/view/`**（非 `lib/flow/filter/`）。

### 🐧 Linus 式判斷

> 「在沒有 ThemeData 的情況下談美化，等於每個畫面各自貼一次膠帶。改一個顏色要動 20 個檔案 —— 這不是樣式問題，是**資料結構問題**。設計 token 就是 UI 的資料結構，它現在不存在。
>
> 先把資料結構建對，後面每個畫面的美化都變成『套用』而不是『手刻』。這是唯一有槓桿的順序。」

---

## 6.2 決策紀錄 (Design Decisions)

本計畫經逐項確認，決策與理由如下：

| # | 決策項 | 選定方案 | 理由 |
| :--- | :--- | :--- | :--- |
| D-1 | 範圍層級 | **視覺重塑**（地基 + 版面重設計） | 純地基使用者無感；加動效則是把裝飾釘在流沙上 |
| D-2 | 風格方向 | **暖食慾派 (Appetite Warm)** | 保留既有 `#D84A20` 品牌資產；暖色系符合餐飲場景與轉化目標 |
| D-3 | 深色模式 | **不做**，但顏色一律走 `ColorScheme` | 不交付 dark 色值；但禁止裸 `Colors.xxx`，確保「改一次顏色不動 20 個檔案」 |
| D-4 | 色票生成 | **`ColorScheme.fromSeed` + ≤3 個 `copyWith` 覆寫** | M3 演算法保證 30+ 色角色的和諧度與 WCAG 對比；手工指定必然遺漏且不一致 |
| D-5 | 星等呈現 | **改 Flutter 內建 Icon 繪製** | 免套件；解決記憶體、精度、無法連動 theme 三個問題 |
| D-6 | 載入體驗 | **骨架屏 (Skeleton)** | 體感效能手段；Yelp API 行動網路下常需 1-2 秒 |
| D-7 | 假延遲 | **併入本次移除** | 過濾硬等 2 秒是當前最傷體感的單一問題，3 行刪除卻最有感 |

### D-3 補充說明（重要）

「不做深色模式」與「顏色走 ColorScheme」是**兩件獨立的事**：

* **不交付**：dark 色值、跟隨系統切換 → `darkTheme` 留空
* **仍必須做**：程式碼中不再出現裸 `Colors.grey`，一律 `Theme.of(context).colorScheme.onSurfaceVariant`

後者並非為了未來的深色模式，而是**本次美化本身的前提** —— 沒有它，D-1 的「視覺重塑」就退回各頁貼膠帶。

---

## 6.3 改造範圍 (Scope)

| 分類 | 畫面 | 判斷依據 |
| :--- | :--- | :--- |
| **必做** | 餐廳列表 (`main`) | 使用者停留最久 |
| **必做** | 餐廳詳情 (`restaurant`) | 決策發生地 |
| **必做** | 登入頁 (`signinup`) | **主按鈕硬編碼藍與品牌色衝突，屬視覺識別錯誤** |
| **必做** | 共用元件 | ItemCell / RatingHelper / LoadingWidget / EmptyDataWidget |
| **順帶** | 最愛 (`favor`) | 共用 cell，改完自動生效 |
| **順帶** | 啟動頁 (`splash`) | `BoxFit.fill` → `cover`，一行 |
| **建議做** | 篩選頁 (`filter`) | 搜尋主流程一環 |
| **延後** | 設定 (`settings`)、看圖 (`photo_viewer`) | 停留時間短、權重低 |

> **登入頁提升為必做的原因**：初判為「可延後」，實際檢視 `sign_in_page.dart:180` 後修正 —— 主要登入按鈕為 `Color.fromARGB(255, 5, 97, 245)`（硬編碼藍），與 App 主色橘紅無關。這是新使用者的第一印象，且訪客模式入口（PR #56 新功能）目前是灰色小字，功能價值被 UI 埋沒。
>
> **📍 2026-08-03 更新**：該按鈕現位於 `sign_in_page.dart:183`（S1 的 token 遷移使行號位移），**顏色未改，仍是硬編碼藍**。S1 依規格 §4.3 定案不動它 —— 它不是 theme 缺失造成的（是明寫顏色，掛 theme 對它零影響），改它會讓 S1「除 FilterChip 外外觀不變」的驗收失去意義。列為債務 T-1，**S3 連同灰色訪客入口（T-5）整頁處理**。該檔的 `ThemeColor` / `ThemeSize` token 遷移則已於 S1 完成。
>
> **📍 2026-08-30 結案**：S3（PR #94）已重建登入頁，該硬編碼藍隨 `sign_in_page.dart` 拆分為 `sign_in_header_widget` / `sign_in_form_widget` / `sign_in_actions_widget` / `third_party_sign_in_widget` 一併消除。實查 grep `fromARGB(255, 5, 97, 245)` 全 `lib/` 無命中，T-1 結案。

---

## 6.4 架構設計：Design System 地基

> ⚠️ **本節為 2026-07-31 的規劃原文，路徑與識別字已不等於現況。** 實際交付見本章開頭的「S1 交付覆核 (2026-08-03)」，偏離四項（A-1～A-4）已列表說明。以下保留原樣以存證當時的推導。

### 目錄結構（規劃）

```
lib/theme/
├── app_theme.dart      # ThemeData 組裝，掛進 PlatformApp(material:)
├── app_colors.dart     # 語意化 ColorScheme（暖食慾派，light 一組）
├── app_typography.dart # TextTheme，取代 12 個 xxxhFontSize 常數
└── app_spacing.dart    # 間距 / 圓角 token，填滿現在空的 Dimens
```

### 目錄結構（實際交付）

```
lib/features/foundation/style/
├── style_barrel.dart      # 對外唯一入口
├── theme_data.dart        # AppThemeData：materialLight + cupertinoLight
├── theme_color.dart       # ThemeColor：2 個品牌原始色（手寫，非 FlutterGen）
├── theme_text_style.dart  # ThemeTextStyle（TextTheme）+ ThemeFontSize（原始值）
└── theme_size.dart        # ThemeSize：間距 / 圓角 / 圖片尺寸
```

### 關鍵實作點

1. **`PlatformApp` 掛載 theme**（整個改動的起點）
   ```dart
   PlatformApp(
     material: (_, __) => MaterialAppData(theme: AppTheme.light),
     // ...既有參數
   )
   ```

2. **色票以 `#D84A20` 為種子**
   ```dart
   ColorScheme.fromSeed(seedColor: const Color(0xFFD84A20)).copyWith(
     surface: const Color(0xFFFFFBF7), // 奶油白，取代 M3 預設中性白
   )
   ```
   * `fromSeed` 定調性，`copyWith` 修氛圍
   * **覆寫上限 3 個**，每個須於 PR 說明理由
   * 超過 3 個代表種子色選錯，應調種子色而非繼續補丁

   > **⚠️ 實作更正（2026-08-03）**：S1 定案零 `copyWith`（3 個額度完整保留給 S2），故奶油白 `surface` 未交付。
   > 更重要的是，**`fromSeed` 產出的 `primary` 是 `#8F4B38` 而非種子色 `#D84A20`** —— 上方寫法隱含「primary 即品牌橘」的假設並不成立。詳見本章開頭的交付覆核。

3. **字級改語意命名**
   * `UIConstants.xxxxhFontSize` → `Theme.of(context).textTheme.titleLarge`
   * 舊常數**保留並標 `@Deprecated`**，避免一次性編譯失敗

4. **`Dimens` 填實**
   * `space4 / space8 / space12 / space16 / space24`
   * `radiusCard = 16`、`radiusChip = 20`、`radiusImage = 12`

   > **⚠️ 實作更正（2026-08-03）**：改為 `ThemeSize`（`theme_size.dart`），階梯取**實測既有值的 5 的倍數**（`space3/4/5/10/15/20/25/30/50` + `zero`），非上列 4 的倍數 —— 目的是讓既有使用點一對一替換、零視覺變更。另含 `radiusTag = 15` 與 4 個圖片尺寸常數。空殼 `lib/utils/dimens.dart` 已刪除。

### 破壞性評估

| 風險 | 等級 | 說明 |
| :--- | :---: | :--- |
| 掛上 ThemeData 後現有畫面外觀改變 | 🟡 | `FilterChip` 等吃預設 theme 的元件將由藍轉橘 —— **此為修正而非破壞** |
| 舊常數保留 | 🟢 | 不會一次性編譯失敗 |
| `flutter_platform_widgets` 相容性 | 🟢 | `PlatformApp` 原生支援 `material:` 參數，無須更換套件 |

---

## 6.5 共用元件重塑 (Shared Components)

> 槓桿最大處：這 4 個元件被列表、詳情、最愛三畫面共用，改一次三處生效。

### 6.5.1 `RestaurantItemCell`（餐廳列表卡片）

**現況缺陷**：

| 問題 | 證據 |
| :--- | :--- |
| **圖片變形** | `BoxFit.fill` + 固定 110×110 |
| 資訊擠成一團 | 三個 `Expanded` 硬塞一行：星等、評論數、價格 |
| 無視覺容器 | 無 Card、無圓角、無陰影、無分隔 |
| **距離顯示為 bug** | `sprintf('%.2fm', [distance])` → 顯示「1523.47m」而非「1.5 km」 |
| 點擊無回饋 | 外層 `GestureDetector`，無 Material 漣漪 |

**目標版面**：

```
┌─────────────────────────────────────┐
│ ┌────────┐  店名             1.5 km │
│ │        │  ★★★★☆ 4.5 (128)        │
│ │  16px  │  $$ · 日式料理 · 拉麵     │
│ │  圓角  │  台北市中山區...          │
│ └────────┘                          │
└─────────────────────────────────────┘
```

**改造項**：
* 圖片 `BoxFit.cover` + `ClipRRect(radius: 12)`，尺寸 96×96
* 外層改 `Card` + `InkWell`（點擊漣漪）
* 資訊分層：主行（店名 + 距離）／次行（星等 + 評論數）／輔行（價格 · 分類）／末行（地址）
* 距離格式化：`< 1000m` → `xxx m`；`>= 1000m` → `x.x km`
* 分類分隔改用 `·`（現為空格串接）

### 6.5.2 `RatingHelper` → `RatingStars` widget — ✅ 已於 2026-08-20 完成 (PR #73 驗證)

> **實查確認**：`lib/component/rating_stars.dart` 已建立（使用 `Icons.star` / `star_half` / `star_border`），11 張 `Star_rating_X_of_5.png` 與 `RatingHelper` 已全數移除，並已在 `restaurant_item_cell.dart`、`restaurant_comment_cell.dart`、`restaurant_info_cell.dart` 完整接線使用。

### 6.5.3 `LoadingWidget` → 骨架屏 — ✅ Skeleton 已實作

> **實查確認**：`lib/component/skeleton.dart` 與 `restaurant_item_skeleton.dart`（搭配 `shimmer: ^3.0.0`）已建立並在餐廳列表廣泛使用；`LoadingWidget` 仍保留供部分小範圍使用。

### 6.5.4 `EmptyDataWidget`

**現況**：一行黑色粗體 `Text('目前無任何資料')`，**中文硬編碼未走 i18n**。

**改造**：
* 加入圖示（`Icons.restaurant_outlined`，`onSurfaceVariant` 色）
* 主文案 + 輔助說明（例：「試著調整篩選條件或擴大搜尋範圍」）
* 文案走 i18n
* 可選重試按鈕（傳入 `onRetry` callback 才顯示）

### 破壞性評估

| 項目 | 等級 | 說明 |
| :--- | :---: | :--- |
| 刪除 11 張星等 PNG | 🟢 | 僅 `RatingHelper` 引用，已確認 |
| `RatingHelper` API 變更 | 🟡 | **3 處**呼叫（item cell、info cell、**comment cell**）須同步改。⚠️ 2026-08-05 複測更正：原記「2 處」漏計 `restaurant_comment_cell.dart`，S2 effort 據此上修 |
| 卡片高度由 110 變動 | 🟢 | `RestaurantItemCell.itemH` 雖為 public static，但經 grep 確認**僅在自身檔案內引用**（`:23`、`:44`），無外部依賴 |
| 距離格式改變 | 🟢 | 純顯示層 |

---

## 6.6 頁面級改造 (Page-level Redesign)

### 6.6.1 餐廳詳情頁 (`restaurant`)

| 問題 | 證據 | 改造 |
| :--- | :--- | :--- |
| Head 圖變形 | `restaurant_head_cell.dart:36` `BoxFit.fill`，200px 固定高 | `BoxFit.cover`，高度 240，底部漸層遮罩使店名可疊圖上 |
| 收藏鍵為 PNG | `ic_favor_empty.png` / `ic_favor_fill.png` 塞於 `CircleAvatar` | 改 `Icons.favorite` / `favorite_border`，走 theme 色，**刪 2 張 PNG** |
| **OPEN/CLOSE 語意錯誤** | `restaurant_info_cell.dart` 紅底圓角，**營業中也顯示紅色** | 語意色：營業中綠系、已打烊 `outline` 灰；文案走 i18n |
| 電話為裸藍字 | `Colors.blue` 硬編碼，無 icon、點擊區域小 | `Icons.phone` + 文字，整列可點，走 `primary` 色 |
| 地圖縮圖變形 | 140×140 `BoxFit.fill` | `BoxFit.cover` + 圓角 12，加「點擊導航」提示 |
| 資訊無分組 | 地址/電話/分類/星等/評論/營業狀態擠於單一 Column | 分區塊：基本資訊 / 營業時間 / 評論，區塊間以 `Divider` 或間距分隔 |

### 6.6.2 登入頁 (`signinup`)

| 問題 | 證據 | 改造 |
| :--- | :--- | :--- |
| **主按鈕與品牌色衝突** | `sign_in_page.dart:180` `Color.fromARGB(255, 5, 97, 245)` | 改 `colorScheme.primary`（橘紅），**移除硬編碼藍** |
| 動作階級不明 | 註冊 / 訪客皆為 `Colors.grey` TextButton，視覺權重相同 | **三層階級**：主要=Email 登入 (filled)／次要=Google/Apple (outlined)／第三=註冊、訪客 (text，訪客加邊框提升可見度) |
| 輸入框無裝飾 | `Icon` + `TextFormField` 手拼 `Row`，無 `InputDecoration` | `InputDecoration(filled: true, prefixIcon:, border: OutlineInputBorder(radius: 12))` |
| 小螢幕表單被擠壓 | 上下各 `Expanded(flex: 1)` 平分螢幕 | 主體改 `SingleChildScrollView`；gif 改**固定最大高度**而非 `Expanded` |

### 6.6.3 餐廳列表頁 (`main`)

* 卡片間距與 padding 全數走 token
* **新增列表底部載入更多指示器** ← 現況完全無指示（`restaurant_info_list_widget.dart` 觸發 `FetchSearchInfo` 但 UI 無反應）
* 首次載入改用 `RestaurantListSkeleton`
* ~~`FilterTagsWidget` 的 `Theme.of(context).primaryColor` 修正為 `colorScheme.primary`~~ → ✅ **已完成**（2026-08-05 複測：`filter_tags_widget.dart:62` 已為 `Theme.of(context).colorScheme.primary`，S1 掛 theme 時順帶生效，S3 無須再做）

### 6.6.4 篩選頁 (`filter`) — 建議做

* Segment 控制項統一風格（現為 Cupertino / Material 混搭）
* `CupertinoDatePicker` 硬塞 200px → 以容器包裝並加標題分組
* 「套用」按鈕由 AppBar `actions` 移至**底部固定 filled 按鈕**（拇指可及區）

### 6.6.5 順帶項

| 項目 | 改動 | 備註 |
| :--- | :--- | :--- |
| Splash | `BoxFit.fill` → `cover` | 一行 |
| 最愛頁 | 共用 cell 自動生效 | 僅需確認空狀態文案 |
| **移除假延遲** | `main_bloc.dart:56` 過濾 2 秒 | **P0，最有感的單一改善**（見 §1.2 缺陷 5） |

### 破壞性評估

| 風險 | 等級 | 說明 |
| :--- | :---: | :--- |
| 登入頁版面重排 | 🟡 | 須於小螢幕（iPhone SE / 375pt）實機驗證 |
| **移除假延遲** | 🟡 | 須確認該 `Future.delayed` 非在掩蓋 race condition。**若移除後出現閃爍，代表有真問題被藏住，應修根因而非還原延遲** |
| 刪除 favor PNG | 🟢 | 僅 head cell 引用 |
| 詳情頁分組 | 🟢 | 純版面，無邏輯變更 |

---

## 6.7 交付策略 (Delivery Strategy)

### 分階段落地（每階段可獨立 PR、獨立驗證）

| 階段 | 內容 | 依賴 | 使用者可感知度 | 狀態 |
| :--- | :--- | :--- | :---: | :---: |
| **S1 地基** | `lib/features/foundation/style/` 建立、`PlatformApp` 掛 `material:`／`cupertino:`／`builder:`、token 定義 | 無 | 低（僅 FilterChip 藍→橘） | ✅ **已完成 (2026-08-03)** |
| **S2 共用元件** | ItemCell、RatingStars(✅)、Skeleton(✅)、EmptyDataWidget | S1 | **高**（列表與最愛同時改觀） | ✅ **已完成**（`RatingStars`、`Skeleton`、`ItemCell`（`c9adeb9`）、`EmptyDataWidget`（`d4ba8a9`）皆已落地；殘留的 `primary` Token 覆寫移交 [UI-8.4]，見 T-9） |
| **S3 頁面改造** | 詳情頁、登入頁、列表頁（實際另含設定頁、Splash 頁） | S2 | **高** | ✅ **已完成 (2026-08-29, PR #94)** |
| **S4 收尾** | 篩選頁、Splash、移除假延遲、清理舊常數 | S3 | 中 | ✅ **已完成 (2026-09-03, PR #106)** |

### S1 移交 S2 的債務清單

| # | 債務 | 承接 |
| :--- | :--- | :---: |
| T-1 | ~~`sign_in_page.dart:183` 硬編碼藍 `Color.fromARGB(255, 5, 97, 245)`，品牌識別錯誤~~ | ✅ **已於 S3 (PR #94) 消除**（2026-08-30 實查：全 `lib/` grep `fromARGB(255, 5, 97, 245)` 已無命中） |
| T-2 | ~~裸 `Colors.xxx` **25 處／16 檔**~~ | ✅ **已於 S4 (PR #106) 清理歸零**（全專案改用 `ThemeColor.color[hex]` 常數） |
| T-3 | 10 個 `@Deprecated` 字級常數、29 處使用、14 個檔案待遷移 | ✅ **已於 S1 (PR #66) 移除並由 ThemeFontSize 替換** |
| T-6 | ~~奶油白 `surface` (`#FFFBF7`) 覆寫~~ | ✅ **已於 S2 (PR #105) 定義 `ThemeColor.colorfffbf7` 並於 S4 全面落地** |
| **T-9（新增）** | `colorScheme.primary` = `#8F4B38` ≠ 品牌色 `#D84A20` | 🟡 **部分解決**：S2/S4 建立 `ThemeColor.colord84a20` 編譯期常數，呼叫端全面替換並移除 `appPrimary` 別名。**但 `theme_data.dart:19` 仍是純 `fromSeed`、未覆寫 `primary`**（`:13` 註解仍記「S2 待處理」），依賴 `colorScheme.primary` 的 M3 預設元件仍是濁橘 `#8F4B38`（2026-11-15 實查 `ThemeColor.colord84a20` 已達 **30 處使用點／15 個檔案**，含宣告共 31 處／16 檔）。殘留移交 [UI-8.4] |

> **順序理由**：S2 完成後列表與最愛兩畫面同時改觀，是最快看到成果的切點。S1 單獨看幾乎無變化，但為 S2/S3 的前提。

### 驗證方式

**靜態**
* `flutter analyze` 維持 **`No issues found!`**（現為零警告，**不得回退**）
* `dart format` 通過

**視覺**
* 以 `mobile-mcp` 於模擬器實跑，逐頁截圖比對改造前後
* **必驗小螢幕**（iPhone SE / 375pt 寬）—— 登入頁版面重排的主要風險點

**功能回歸**
* 現有 13 個測試檔須全綠
* 手動驗證：列表滾動載入、收藏切換、篩選套用、訪客模式流程

**效能**
* Profile 模式下列表滾動不掉幀（每幀 < 16.6ms）
* 刪除 11 張 PNG 後確認 app bundle 縮小

### 實作時待決事項

| # | 事項 | 判準 | 狀態 |
| :--- | :--- | :--- | :--- |
| 1 | 骨架屏自繪 vs `shimmer` 套件 | 先自繪；超過 40 行改用套件 | ✅ **已於 S2 引入 `shimmer` 套件並完成 `Skeleton`** |
| 2 | 舊 `UIConstants` 字級常數何時刪 | S4 標 `@Deprecated`；全數遷移後另開獨立 PR 移除 | ✅ **已於 S1 移除**（10 個常數全數移除並替換為 ThemeFontSize，PR #66 完成） |
| 3 | `Colors.grey` 全域掃除 | 各階段順手改；S4 做最後一次 grep 確認歸零 | ✅ **已於 S4 (PR #106) 全面替換為 ThemeColor.color9e9e9e** |
| **4（新增）** | `colorScheme.primary` 是否 `copyWith` 鎖回 `#D84A20` | 見 T-9。與 T-6 的 `surface` 覆寫一併決定，共用 D-4 的 3 個額度 | 🟡 **部分解決**：呼叫端改直連 `ThemeColor.colord84a20` 常數，不經 context 查表；但 `ColorScheme` 本身未 `copyWith` 鎖回 `#D84A20`，殘留移交 [UI-8.4]（見 T-9） |

---

## 6.8 明確排除範圍 (YAGNI — Out of Scope)

為避免範圍蔓延，本次**明確不做**：

| 排除項 | 理由 |
| :--- | :--- |
| ❌ 深色模式 | 見 D-3。`darkTheme` 留空，但 token 架構不阻擋未來補做 |
| ❌ 頁面轉場動畫、收藏彈跳動效 | 報酬遞減。**在還會硬等 2 秒的 App 上做轉場動畫，等於幫塞車的路口重鋪柏油** |
| ❌ 地圖 Carousel 雙向連動 | 屬 Phase 1.5 獨立功能，非美化範疇 |
| ❌ 情境化標籤 `#一人食` | 需 API 支援，是功能不是美化 |
| ❌ 設定頁、看圖頁改造 | 停留時間短、權重低 |
| ❌ 硬編碼 API Key、Firestore 重構 | 屬 P0 但非 UI 範疇，另案處理（見 §1.2 缺陷 2、4） |

---

## 6.9 與既有 Roadmap 的關係

本計畫為 **Phase 1.5 的前置地基**。原 Phase 1.5 的五項（地圖 Carousel、載入更多動畫、fluster 聚類、情境標籤、骨架屏）之中：

* **載入更多動畫** → 併入本計畫 §6.6.3
* **骨架屏 Shimmer** → 併入本計畫 §6.5.3
* 其餘三項（地圖 Carousel、fluster 聚類、情境標籤）維持原 Phase 1.5，**且應於本計畫 S1 完成後才動工** —— 它們都需要 theme 才能正確著色

### 更新後的 Phase 1.5 建議順序

```
+-----------------------------------------------------------------------------------+
| Phase 1.5: 空間與視覺體驗升級 (Spatial UX & Polish)                               |
|                                                                                   |
|  ── P-1 開發工具地基（先於一切，見 §2.0）──                                       |
|   • [x] 整合 flutter_inspector_kit (kDebugMode 圍住，release 零改變) ✅ 08-05     |
|                                                                                   |
|  ── 6.x UI 視覺重塑（本章，前置地基）──                                           |
|   • [x] S1 Design System 地基 (ThemeData / ColorScheme / token) ✅ 2026-08-03     |
|   • [x] S2 共用元件重塑 (ItemCell✅ / RatingStars✅ / Skeleton✅ / Empty✅)           |
|   • [x] S3 頁面改造 (詳情頁 / 登入頁 / 列表頁 / 設定 / Splash) ✅ 2026-08-29     |
|   • [x] S4 收尾 (篩選頁 / Splash / 移除假延遲 / 清理舊常數) ✅ 2026-09-03 (PR #106)|
|                                                                                   |
|  ── 原 Phase 1.5 剩餘項（依賴 S1 完成）──                                         |
|   • ❌ P1 地圖與 BottomSheet Carousel 雙向平滑連動 (含點擊至詳情頁) - 缺乏實質效益已放棄 |
|   • ❌ P1 fluster 動態圖標聚類 (Clustering) - 使用者體驗不佳已暫緩/放棄 (Issue #76) |
|   • [ ] P1 情境化探索標籤 (#一人食 #深夜食堂 #約會不踩雷)                             |
+-----------------------------------------------------------------------------------+
```

---

*第 6 章產出時間：2026-07-31*
*產出方式：直接檢視 `lib/` 當前原始碼（分支 `release/202607/release-1.4.0(30)`, commit `c8c40ae`）*
*S1 交付覆核：2026-08-03（分支 `refactor/202607/57-design-system-foundation`, commit `9c2ec3f`）—— 實測 `flutter analyze` 零警告、`flutter test` 54 tests 全綠*
*實查校正：2026-08-05（分支 `main`, commit `f643502`）—— 見文首「實查校正紀錄」，4 項更正、6 項複測吻合、新增 P-1 項目；`flutter analyze` 維持 `No issues found!`*
*檔名日期前綴同步更新為 `2026-08-16`（原 `2026-08-05`，以 `git mv` 改名保留檔案歷史）。內文各處的舊日期屬史實紀錄，不隨檔名更動。*

# 廢棄/暫緩功能紀錄：F-1.3 Fluster Dynamic Marker Clustering

**日期**：2026-08-22
**相關 Issue / PR**：#76, #77

## 決策
使用者覺得目前使用 Dart 層運算（`Fluster`）來做地圖標記聚合（Marker Clustering）的體驗不好，因此決定先不做此功能。

## 後續動作
- 已關閉 GitHub Issue #76 
- 已關閉 GitHub PR #77
- 已移除相關的 Git Worktree 隔離工作區

未來若要重啟此功能，建議重新評估以下方案：
1. 等待官方 `google_maps_flutter` 內建更成熟的原生聚合 (ClusterManager) 方案。
2. 評估其他原生封裝的第三方套件，將運算壓力交給底層 C++/Java/Objective-C 處理，以改善操作體驗。

---

# 7. Google AI Studio (Gemini API) 與 GenUI (A2UI) 全方位導入架構與功能規劃

> **本章新增於 2026-08-29**，針對專案既有之餐廳探索 (`flow/main`)、詳情展示 (`flow/restaurant`)、篩選過濾 (`flow/filter`) 與最愛清單 (`flow/favor`)，導入 **Google AI Studio (Gemini API) (Gemini 2.5 Flash)** 與 **Generative UI (GenUI / A2UI - Agent-to-UI)** 動態介面技術。

---

## 7.1 核心理念與 Linus 模式架構審查 (Linus Philosophy & Mindset)

### 🐧 Linus 式五層分析

1. **第 1 層：資料結構優先 (Data-First over Code)**
   - **核心資料**：`A2UIComponentSpec`（宣告式元件描述子）、`AiMessageEntity`（包含純文字與 GenUI 結構）、`MenuAnalysisEntity`（菜單多模態分析模型）。
   - **資料流向**：
     $$\text{User Prompt / Image} \xrightarrow{\text{BLoC Event}} \text{AiRepository} \xrightarrow{\text{Google AI Studio (Gemini API)}} \text{Structured JSON Stream} \xrightarrow{\text{A2UI Parser}} \text{Widget Tree (M3)} \xrightarrow{\text{User Action}} \text{App BLoC}$$
   - 拒絕在 UI 層寫一堆臨時的正則表達式 (Regex) 解析字串，嚴格透過 Gemini **Structured Output (JSON Schema)** 與 Dart **Sealed Classes** 達成編譯期型別安全。

2. **第 2 層：消除邊界情況 (Eliminating Edge Cases)**
   - **模型幻覺/非法 JSON**：定義 `A2UIParser` 搭配 `sealed class A2UIComponent`。任何未知或損毀的 JSON 結構一律安全回退為 `FallbackMarkdownCard`，絕不觸發執行期崩潰 (Never crash userspace)。
   - **多模態大圖問題**：上傳前本地自動等比例壓縮至長邊 $\le 1500\text{px}$、品質 $85\%$，杜絕 HTTP 413 Payload Too Large。
   - **網路中斷與 API Quota 耗盡**：提供本機重試機制與優雅降級提示，既有手動搜尋與地圖瀏覽完全不受影響。

3. **第 3 層：痴迷於簡潔 (Simplicity & YAGNI)**
   - 不引入重量級自製 JS/腳本解譯引擎，直接使用 Dart 原生 Widget 註冊表 (`A2UIWidgetRegistry`) 將宣告式 JSON 映射至既有 Material 3 元件（如 `RestaurantItemCell`、`Card`、`FilterChip`）。
   - 函式短小精悍，單一職責。

4. **第 4 層：絕不破壞用戶空間 (Backward Compatibility & Isolation)**
   - AI 與 GenUI 全數封裝於獨立模組（`lib/features/ai_assistant/`），以依賴注入 (GetIt) 掛載。
   - 即使 Google AI Studio (Gemini API) 離線或被停用，App 核心餐廳瀏覽、搜尋、最愛與地圖功能 $100\%$ 正常運作。

5. **第 5 層：實用主義 (Pragmatism)**
   - 解決真實痛點：
     - 解決「4 人聚餐選擇困難」$\rightarrow$ **對話生成對比決策卡 (Comparison Matrix)**。
     - 解決「看不懂外文菜單與過敏原隱患」$\rightarrow$ **拍照多模態拆解 (Dish Lens)**。
     - 解決「長篇評論看不完」$\rightarrow$ **AI 摘要 + 0-100% 個人味蕾相性度**。

---

## 7.2 系統架構與資料流 (System Architecture & Data Flow)

```mermaid
flowchart TB
    subgraph UI_Presentation ["Presentation Layer (Flutter)"]
        UserView["既有畫面 / AI 對話視窗<br/>(MainPage / RestaurantDetailPage)"]
        Bloc["AiAssistantBloc / MenuVisionBloc"]
        A2UIRegistry["A2UI Component Registry<br/>(Material 3 Native Widgets)"]
    end

    subgraph Domain_Layer ["Domain Layer"]
        AiUseCase["AiSearchUseCase / AnalyzeMenuUseCase"]
        Entities["A2UIComponent / RestaurantEntity / MenuEntity"]
        RepoInterface["AiRepository (Abstract)"]
    end

    subgraph Data_Layer ["Data Layer"]
        AiRepoImpl["AiRepositoryImpl"]
        FirebaseAILogic["Google AI SDK<br/>(google_generative_ai)"]
        YelpClient["Yelp Fusion API Client"]
        LocalCache["SQLite / Cache Storage"]
    end

    subgraph Cloud_Infrastructure ["Cloud & Security"]
        GeminiCloud["Google AI Studio (Gemini Developer API) - Free Tier"]
        AppCheck["Firebase App Check / Remote Config (Protect & Distribute Key)"]
    end

    UserView -->|發動 Prompt / 拍照 Event| Bloc
    Bloc -->|調用 UseCase| AiUseCase
    AiUseCase -->|介面契約| RepoInterface
    RepoInterface -.->|實作| AiRepoImpl
    AiRepoImpl -->|發動串流 / 多模態請求| FirebaseAILogic
    FirebaseAILogic -->|App Check 認證 & 動態 Model| GeminiCloud
    GeminiCloud -->|Structured JSON / Function Calling| FirebaseAILogic
    FirebaseAILogic -->|若觸發 Tool Use 查店| YelpClient
    FirebaseAILogic -->|串流 Typed Data| AiRepoImpl
    AiRepoImpl -->|DTO to Entity| Bloc
    Bloc -->|Emit A2UIRenderState| A2UIRegistry
    A2UIRegistry -->|動態組合 Widget Tree| UserView
    UserView -->|點擊 GenUI 卡片按鈕| Bloc
```

---

## 7.3 GenUI (A2UI) 宣告式元件協定規格 (A2UI Component Protocol Specification)

所有從 Google AI Studio (Gemini API) 回傳的動態介面，皆遵循統一的 `A2UIProtocol` JSON Schema：

### 1. 根結構 (Root Schema)
```json
{
  "type": "a2ui_response",
  "version": "1.0",
  "text": "為您找到 3 家符合『4人、中山站、預算 600、居酒屋』的推薦餐廳：",
  "components": [
    {
      "component_type": "comparison_matrix",
      "data": {
        "title": "推薦居酒屋決策對比",
        "items": [
          {
            "restaurant_id": "yabu-taipei",
            "name": "野武士居酒屋",
            "rating": 4.6,
            "avg_price": 550,
            "highlights": ["串燒極香", "梅酒種類多"],
            "distance": "350m",
            "available_slots": ["18:30", "19:00"]
          }
        ]
      }
    },
    {
      "component_type": "action_chip_group",
      "data": {
        "chips": [
          {"label": "📍 在地圖上查看全部", "action": "show_on_map", "payload": {"ids": ["yabu-taipei"]}},
          {"label": "🎲 幫我隨機抽一家", "action": "open_decision_wheel", "payload": {}}
        ]
      }
    }
  ]
}
```

### 2. Dart Sealed Class 型別體系 (Type-safe Domain Hierarchy)
```dart
sealed class A2UIComponent {
  const A2UIComponent();
  factory A2UIComponent.fromJson(Map<String, dynamic> json) => switch (json['component_type']) {
    'comparison_matrix' => ComparisonMatrixComponent.fromJson(json['data']),
    'dish_catalog' => DishCatalogComponent.fromJson(json['data']),
    'itinerary_timeline' => ItineraryTimelineComponent.fromJson(json['data']),
    'review_summary' => ReviewSummaryComponent.fromJson(json['data']),
    'action_chip_group' => ActionChipGroupComponent.fromJson(json['data']),
    _ => FallbackMarkdownComponent(text: json['text'] ?? ''),
  };
}

class ComparisonMatrixComponent extends A2UIComponent {
  final String title;
  final List<RestaurantComparisonItem> items;
  const ComparisonMatrixComponent({required this.title, required this.items});
}
```

---

## 7.4 四大核心業務情境與 GenUI 落地流程 (Four Core Scenarios)

### 情境 1：AI 智能覓食助理與 GenUI 決策畫布 (Conversational Foodie Canvas) — ✅ 已於 2026-09-22 完成 (Issue #123 / PR #124)

* **痛點**：多人聚餐或情境特殊時，傳統單維度篩選（價格/距離）無法處理複雜自然語言（「4 人、不吃牛、想喝酒聊天、好停車」）。
* **進入點**：
  - 首頁搜尋欄右側 **✨ AI 魔法棒**。
  - 點擊後由底部滑出 `DraggableScrollableSheet` 對話畫布。
* **互動流程**：
  1. **自然語言輸入**：語音或文字輸入情境需求。
  2. **AI Tool Calling**：Gemini 透過 Function Calling 呼叫 Yelp API 搜尋符合條件的候選店家。
  3. **GenUI 動態生成**：
     - **對比卡片 (Comparison Card Carousel)**：橫向滑動比較均消、星等、安靜度、招牌菜。
     - **地圖連動 (Map Sync)**：點擊「在地圖高亮」，主頁地圖相機自動 Zoom In 至候選餐廳邊界。
     - **命運轉盤 (Decision Roulette)**：若使用者仍猶豫，一鍵將候選名單帶入 3D 轉盤隨機挑選。

```
┌────────────────────────────────────────────────────────┐
│  🤖 AI 覓食助手                                     ✕  │
├────────────────────────────────────────────────────────┤
│  「已為您挑選 3 間中山站適合 4 人聊天的居酒屋：」      │
│                                                        │
│  ┌──────────────────┐  ┌──────────────────┐            │
│  │ 🍢 野武士居酒屋  │  │ 🍶 狸御殿居酒屋  │  ▶ 橫向    │
│  │ ★ 4.6 · $550/人  │  │ ★ 4.4 · $620/人  │    滑動    │
│  │ 理由: 串燒大推   │  │ 理由: 包廂安靜   │            │
│  │ [一鍵訂位 19:00] │  │ [一鍵訂位 18:30] │            │
│  └──────────────────┘  └──────────────────┘            │
│                                                        │
│  [📍 在地圖上看這 3 家]   [🎲 選擇困難？轉盤抽籤]       │
└────────────────────────────────────────────────────────┘
```
* **落地架構**：實作於 `lib/domain/`、`lib/data_layer/` 與 `lib/flow/ai_foodie/`（`AiFoodieSheet`、`DecisionRouletteDialog`、`ComparisonMatrixCard`、`ActionChipGroupWidget` 等；詳見 §2 Progress Review 與 §2.3 F-3.3）。

---

### 情境 2：多模態拍菜單 AI 助手 (Multimodal Menu & Dish Lens) — ✅ 已於 2026-09-12 完成 (Issue #115 / PR #116)

* **痛點**：到異國餐廳或特色小吃店，紙本菜單字體密密麻麻、無圖片、食材不明，過敏體質或外食族難以抉擇。
* **進入點**：
  - 餐廳詳情頁頂部 AppBar 右側「📸 **拍菜單 AI 拆解**」圖示按鈕。
* **互動流程**：
  1. 使用者點擊相機或相簿選取紙本菜單圖片。
  2. 圖片經本地偵測 MIME 類型與品質壓縮後，送入 Google AI (`FirebaseAI.googleAI().generativeModel(model: 'gemini-3.5-flash-lite')`)。
  3. **GenUI 動態生成【互動式菜單看板 (Interactive Dish Catalog)】**：
     - **分頁標籤**：自動歸類為「前菜」、「主食」、「湯品」、「甜點/飲品」等類別。
     - **過敏原與食材警示 Badge**：自動標註「⚠️ 含花生/堅果」、「🌱 純素」、「🌶️ 中辣」。
     - **招牌必點指數**：AI 標註顧客推薦亮點。
     - **虛擬點餐試算**：點擊加入/增減點餐數量，即時依餐廳貨幣符號計算總金額。
* **落地架構**：
  - 依循 Clean Architecture 慣例放置於 `lib/domain/`、`lib/data_layer/`、`lib/flow/menu_vision/`。
  - 整合 App Check debug provider、圖片重試快取與全面單元／元件測試。

---

### 情境 3：評論智慧總結與 0-100% 個人味蕾相性度 (Review Synthesis & Flavor Match) — 🟡 評論摘要已於 2026-10-21 完成 (Issue #154 / PR #155)；0-100% 相性度待實作

* **痛點**：每家餐廳動輒幾百則評論，正負評夾雜，難以迅速掌握真實避雷點。
* **進入點**：餐廳詳情頁「顧客評價」區塊頂部。
* **互動流程**：
  1. 進入詳情頁時，AI 後台異步串流生成評論摘要。
  2. **GenUI 動態生成【AI 評價情報卡 (Review Intelligence Widget)】**：
     - **🟢 值得一試 (Pros)**：條列 3 項核心優勢（如「炙燒鮭魚必點」、「出餐迅速」）。
     - **🔴 注意事項 (Cons / Watchouts)**：條列避雷提醒（如「尖峰需排隊 30 分鐘」、「冷氣較弱」）。
     - **🎯 0-100% 個人相性度**：比對使用者個人設定之口味偏好（如「愛吃辣、重口味、不吃香菜」），標註「🔥 94% 相性度：因為這家以川味麻辣見長」。

---

### 情境 4：一日美食巡禮與行程生成 (AI Food Crawl & Itinerary Builder) — ✅ 已於 2026-12-04 完成 (Issue #196 / PR #197)

* **痛點**：最愛名單存了幾十家店，週末想安排約會或半日遊，卻不知道如何串接交通與營業時間。
* **進入點**：最愛清單頁 (`flow/favor`) 頂部「✨ **AI 規劃美食巡禮**」按鈕。
* **互動流程**：
  1. 使用者於最愛清單勾選 2~4 間想去的店家。
  2. 點擊「生成巡禮行程」，Google AI Studio (Gemini API) 根據地理座標、營業時間與 Yelp 人潮時段排定時間軸。
  3. **GenUI 動態生成【時間軸行程卡片 (Itinerary Timeline Widget)】**：
     - `14:00` 甜點午茶 $\rightarrow$ `步行 8 分鐘 (550m)` $\rightarrow$ `16:30` 手沖咖啡館 $\rightarrow$ `搭捷運 2 站` $\rightarrow$ `18:30` 晚餐炭火燒肉。
     - 整合「一鍵匯入行事曆」與「在 Google Maps 開啟整條路線」。
* **實際落地與提案落差**：
  - **落地架構**：實作於 `lib/domain/`（`FoodCrawlItineraryEntity`、`FoodCrawlStopEntity`、`FoodCrawlTransitEntity`、`FoodCrawlRepository`、`FoodCrawlConstraints`）、`lib/data_layer/`（`foodCrawlSchema`、`FoodCrawlRepo`，透過 `firebase_ai` + `AiModelConfig` `food_crawl_*` 結構化 JSON 生成，並並行補拉 `RestaurantDetailRepository` 營業時間、XML 跳脫防注入、跨日營業時段處理、60 秒逾時與站點完整性校驗）、`lib/flow/food_crawl/`（`FoodCrawlBloc` `sealed class` 狀態機、`FoodCrawlUrlBuilder`、`FoodCrawlSheet`、`ItineraryStopCard`、`FoodCrawlSkeleton`）及 `lib/flow/favor/`（`FavorPage` AppBar 入口、2～4 間多選模式與 `FavorCrawlBottomBar`，站點點擊可與最愛同步導航至 `RestaurantDetailPage`）。
  - **與原提案落差**：採專屬 `FoodCrawlItineraryEntity` 與 `FoodCrawlSheet` 時間軸元件（未併入通用 `A2UIComponent` `itinerary_timeline`）；營業時間資料來源為 Yelp 詳情 API（不含 Yelp 人潮尖峰資料）；外部匯出以 `url_launcher` 開啟 Google Maps `maps/dir/?api=1` 多點路線（含完整站點檢查與 2,048 字元上限防護）與 Google Calendar Web Template URL（支援跨午夜與 DST-safe 時間計算），未引入原生裝置行事曆插件。

---

## 7.5 安全性、效能防護與成本治理 (Security, Quota & Resilience)

1. **Firebase App Check 嚴格保護** — ✅ 已接線（2026-09-25 實查：`lib/main.dart:45,50` 依 `kDebugMode` 分別啟用 Debug Provider 與 DeviceCheck／Play Integrity）
   - 透過 App Check (iOS DeviceCheck / App Attest; Android Play Integrity) 鎖定 API 請求來源，杜絕未經授權的惡意客戶端盜刷 Gemini 配額。
2. **Firebase Remote Config 動態模型控制** — ✅ 已於 2026-09-28 完成（Issue #134 / PR #135，即 [A-8.5]）：模型名、temperature、system instruction 由 `AiModelConfig` 讀 Remote Config，Prompt 模板暫未納入
   - 模型名稱（如 `gemini-3.5-flash-lite`）、Temperature、System Instructions 與 Prompt 模板全數由 Remote Config 遠端控制，無需發布新版本即可調整。
3. **優雅降級 (Graceful Fallback Policy)**
   - 當遇 HTTP 429 (Rate Limit)、網路離線或 JSON 語法破損時：
     - 降級為本地快取之推薦結果或標準搜尋列表。
     - UI 提供一鍵「重新整理 (Retry)」按鈕與友善說明，保證無白屏、無 unhandled exception。
4. **敏感資訊與個資保護 (Data Privacy)**
   - 嚴格過濾發送給 LLM 的請求內容，不傳送使用者的 Email、電話或精確帳號 ID，僅傳遞匿名化的偏好標籤與地理座標。

---

## 7.6 交付里程碑與 KPI 驗收指標 (Milestones & Verification KPIs)

| 階段 | 里程碑目標 | 核心產出 | 預估 Effort |
| :--- | :--- | :--- | :---: |
| **M1** | Google AI Studio 基礎設施與 A2UI Protocol 核心 | 引入 `google_generative_ai`，完成 GetIt 註冊、API Key 遠端派發與 Remote Config 接線 | 1.0 |
| **M2** | A2UI 動態元件解析引擎 | 實作 `A2UIParser`、`A2UIWidgetRegistry` 與 5 款基礎 M3 動態卡片元件 | 1.5 |
| **M3** | ✅ 拍菜單多模態視覺助手 (Dish Lens) — 已於 2026-09-12 完成 (PR #116) | 完成相機拍照/選圖、圖片壓縮、`gemini-3.5-flash-lite` 結構化食材/過敏原解析與互動點餐看板 UI | 2.0 |
| **M4** | ✅ AI 智能覓食助理與 GenUI 畫布 — 已於 2026-09-22 完成 (PR #124) | 完成對話式 BottomSheet、真實候選店家 Grounding、`gemini-3.5-flash-lite` 推論、對比卡片與命運轉盤抽籤 | 2.0 |
| **M5** | ✅ 評論智慧摘要 (Review Intelligence & Highlights，2026-10-21，Issue #154 / PR #155) ＋ ✅ 一日美食巡禮行程 (AI Food Crawl，2026-12-04，Issue #196 / PR #197) | 完成評價情報卡 (Pros/Cons/Highlights/Summary 結構化提煉)、最愛多選與 AI 時間軸排程 (`FoodCrawlSheet`／`ItineraryStopCard`)、Google Maps 多點路線與 Google Calendar 匯入、Prompt Injection 防護與失敗重試 UI | 1.5 |

### 驗收 KPI

- **首字響應時間 (TTFT - Time To First Token)**：串流對話模式下 $\le 800\text{ ms}$。
- **A2UI 解析穩定度**：結構化 JSON 解析錯誤率 $< 0.1\%$，且異常時 $100\%$ 安全降級。
- **程式碼品質**：`flutter analyze` 維持零警告 (`No issues found!`)；單元測試覆蓋率 $\ge 85\%$。

---

# 8. 對照組架構審查與借鏡優化提案 (Cross-Repo Architecture Audit & Actionable Proposals)

## 8.1 跨專案全方位架構對比總表 (Cross-Project Architecture Comparison Table)

本章節基於對照組大型商業 Monorepo 專案與當前專案 `/Users/yomiry/StudioWorkspace/Finding-Restaurant-Flutter` 的全方位白箱審計事實，從 9 大核心維度展開深層對比。

| # | 維度 / 架構特性 | 對照組專案 | 當前專案 (`Finding-Restaurant-Flutter`) | Linus 模式技術裁決與核心洞察 |
| :-: | :--- | :--- | :--- | :--- |
| **1** | **模組組織與套件架構** | 🔴 **Melos 15+ packages + 24+ overrides**<br>`pubspec.yaml:40-60` 劃分 15 個 workspace packages，但在 `pubspec.yaml:14-39` 被迫宣告 24+ 項 `dependency_overrides`（`intl`, `dio`, `retrofit`, `json_serializable` 等）壓制套件版本衝突。 | 🟢 **Single Package 目錄分層**<br>`pubspec.yaml` 單一 package (`flutter_restaruant` 快照當時 2.2.0+37；2026-11-15 `main` 為 `2.4.0+40`)，以目錄切分職責 (`domain/`, `data_layer/`, `flow/`, `features/foundation/`)。 | 🔴 **對照組陷入 Monorepo 泥淖**：未享受獨立部署好處，反承受多套件維護地獄。<br>🟢 **本專案勝在簡潔**：單一 Package 結構緊湊、全域一鍵建置 (`make gen`)，拒絕無謂拆分。 |
| **2** | **分層邊界與依賴方向** | 🔴 **依賴倒置徹底失靈**<br>`domain/pubspec.yaml:26-45` 竟然直接依賴 8 個底層 API packages（`goons_retrofit_api`, `krakend_retrofit_api`, `db` 等）；`domain_adapter.dart:50-60` 直接接 `DataSource` 與 `Dio`。 | 🟢 **單向依賴為主（「Infra <- Domain」務實例外見 A-8.2）**<br>`flow` -> `domain` <- `data_layer` -> `api`。抽象 Repository 介面定義於 Domain，Data 實作之。<br>註：原快照僅記 1 處實體反向引用；2026-11-15 實查 `lib/domain/entities/` 下計 12 檔引用 DTO／model，已依 §8.4 A-8.2 定案維持務實分層。 | 🔴 **對照組犯了架構虛偽罪**：嘴上說 Clean Architecture，核心 Domain 卻被底層 Infrastructure 綁架。<br>🟢 **本專案架構邊界更純粹**：維持單一 Package 分層與務實資料映射規範。 |
| **3** | **依賴注入機制與生命週期** | 🔴 **GetIt 全域 Singleton Bloc 狀態污染**<br>`main_app/lib/main.dart:240-286` 與 `member_center_bloc.dart:16-25` 將 80+ Blocs 全數註冊為 GetIt 全域單例，離開畫面不銷毀，靠人肉 Clear 事件清狀態。 | 🟢 **BlocProvider 路由生命週期託管**<br>`lib/app/di/injection.dart`（原址 `lib/di/injection.dart:1-37`）GetIt 只註冊無狀態 Repo/Client；`routes_table.dart` 由 `BlocProvider` 隨路由建立與銷毀。 | 🔴 **對照組致命破壞生命週期**：Bloc 淪為全域 Service Locator，引發記憶體洩漏與跨頁狀態污染。<br>🟢 **本專案完勝**：嚴守 Flutter 單向數據流與路由樹生命週期。 |
| **4** | **呼叫鏈深度與儀式稅** | 🔴 **5 層轉發儀式稅 (Ritual Tax)**<br>查會員資訊經歷：UI -> Bloc -> `MemberCenterFacade:44-46` -> `GetMemberInfoUC:18-29` -> `MemberRepo:23-27` -> `ClaimInvoiceService:21-47` -> API。單行轉發高達 80%。 | 🟢 **直球 2 層鏈接**<br>UI -> `RestaurantDetailBloc:12-61` -> `RestaurantDetailRepository:3-11` -> `RestaurantDetailRepo:12-41` -> Retrofit。直截了當，零廢話。 | 🔴 **對照組嚴重形式主義**：只會轉發的 UseCase 是在浪費 CPU 與增加 Call Stack。<br>🟢 **本專案保持好品味**：堅持 Bloc 直連 Repo，無複合業務邏輯絕不加層。 |
| **5** | **狀態管理架構** | 🟡 **80+ Blocs 巨大上帝狀態**<br>80+ Blocs 僅 1 個 Cubit，State 採巨大巢狀類別 + 手寫 `copyWith`（達 377 行），出現 God State 且遍布 `// TODO: 拆分` 註解。 | 🟡 **7 個高內聚 Bloc**<br>7 個高內聚 Bloc（`MainBloc`, `FavorBloc`, `RestaurantDetailBloc` 等），搭配 `part / part of`，但兩者皆尚未採用 Dart 3 sealed class 模式。 | 🟡 **平庸對平庸**：對照組的狀態過於臃腫；本專案規模適中，但雙方皆需現代化進化為 Dart 3 Sealed Class 窮盡比對。 |
| **6** | **網路層、攔截器與防護** | 🟢 **工業級防護鏈，但 9 個 Dio 爆炸**<br>`krakend_dio_provider.dart:25-41` 實作 `RefreshTokenInterceptor`（401 自動換約）、憑證釘選、RateLimit、聚合錯誤處理；但分立 9 個 Dio 實例。 | 🟡 **單一 DioClient，防護仍待補齊**<br>`lib/api/api_clz.dart` / `DioClient` 單一實例集中管理（Yelp API Token 現改由 Remote Config 提供），尚無統一錯誤對應攔截器與逾時重試。 | 🟢 **借鏡對照組攔截器**：移植其錯誤對應與重試攔截器（註：2026-10-22 已確認 Yelp 為固定 API Key、無刷新端點，不適用 401 自動換約）。<br>🔴 **拒絕對照組多 Dio 反模式**：維持本專案單一 `DioClient` 實例。 |
| **7** | **錯誤處理與 Result 模式** | 🟡 **Record 模式但具 (null, null) 缺陷**<br>`common_exception.dart:177-195` 提供完整列舉，但回傳 `(Entity?, CommonException?)`，在 `member_center_bloc.dart:57-69` 被迫雙重防禦檢查。 | 🔴 **錯誤黑洞與吞錯崩潰**<br>`restaurant_detail_bloc.dart:42-44, 56-58` 採用 `on Exception catch (_)` 吞掉所有例外，僅拋出 `emit(const Failure())`，UI 無法感知原因。 | 🟢 **超越兩者的好品味方案**：拒絕對照組允許 `(null, null)` 的寬鬆 Record，引入 Dart 3 `sealed class Result<T>`，消除特殊情況。 |
| **8** | **UI Token、元件與無障礙** | 🔴 **Sizes 廚房水槽 + 閹割無障礙**<br>`sizes.dart:1-248`（248 行 16 級 padding、刮刮卡高度）；`app.dart:272-286` 強行 `TextScaler.noScaling`；按鈕偽裝與 24x24 觸控違規。但有優雅的 `DialogQueueManager`。 | 🟢 **M3 現代化元件，但色票需微調**<br>`EmptyDataWidget`, `Skeleton`, `RatingStars` 現代化；無鎖死字體。但 `ThemeColor` 為十六進位命名 (`colord84a20`)，且存有未使用的 `PlatformWidget`。 | 🟢 **借鏡對照組對話框佇列**：移植 `DialogQueueManager` 消除彈窗併發重疊。<br>🔴 **嚴禁學對照組閹割無障礙**：堅決捍衛使用者字體縮放權利。 |
| **9** | **工程化與測試品質** | 🟢 **mocktail 零 Codegen + PR CI 門禁**<br>`mocktail: ^1.0.4`（`mock_auth.dart:1-5`）免代碼生成；`.github/workflows/analysis.yml` 與 `tests.yml` 提供完整的 PR CI 自動化門禁。 | 🔴 **手寫 47 行 Fake Repo + PR CI 缺失**<br>`menu_vision_bloc_test.dart:9-56` 手寫 47 行 Fake 類別；Makefile 缺乏 `test`；GitHub Actions 僅有 Tag 發布，PR 零自動檢查。 | 🟢 **全盤借鏡測試工具鏈**：引入 `mocktail` 淘汰手寫 Fake；重構 Makefile 補齊 `make test`；新增 PR CI 門禁工作流。 |

---

## 8.2 嚴格 Linus 模式品味裁決表 (Linus Torvalds Taste Verdict Table)

```
========================================================================================
                       LINUS TASTE VERDICT: ARCHITECTURAL ARBITRATION
========================================================================================
「爛程式員擔心程式碼，好程式員擔心資料結構。
 當你為了抽象而製造抽象，多寫了 4 層轉發卻連一行業務邏輯都沒有，那就是垃圾。
 當你為了解 Layout 溢位而閹割使用者的系統字體縮放，那就是破壞用戶空間的犯罪。」
========================================================================================
```

| 評級 | 標的項目 (專案 / 檔案路徑) | 致命問題 / 核心優勢深度剖析 | 裁決與落地指引 |
| :---: | :--- | :--- | :--- |
| 🟢 **好品味** | 對照組主 App<br>`features/message_manager/dialog_queue_manager/` | **佇列化消滅競態**：核心採用 `Queue<QueuedDialog>` 與 `DialogIdentity` 去重，解決多重 API 失敗彈窗重疊遮擋、多次點擊跳窗與 Navigator 路由黑屏死鎖。 | **全面借鏡 (P1 - UI-8.1)**<br>移植為輕量 Dialog 佇列管理器，保護網路錯誤通知與系統彈窗。 |
| 🟢 **好品味** | 對照組主 App<br>`pubspec.yaml:89-91`, `test/mock/mock_auth.dart` | **零 Codegen 現代化打樁**：採用 `mocktail` 基於 `noSuchMethod` 動態代理，擺脫 Mockito 沉重的 `build_runner` 儀式，具備優雅的 `when()` 與 `verify()`。 | **全面借鏡 (P1 - E-8.2)**<br>引入 `mocktail: ^1.0.4`，淘汰本專案手寫 47 行 Fake Repository 的低品味技術債。 |
| 🟢 **好品味** | 對照組主 App<br>`.github/workflows/analysis.yml`, `tests.yml` | **PR 門禁防線**：任何合併進主幹的 PR 自動觸發靜態分析與單元測試，嚴守「絕不破壞 main 分支」原則。 | **全面借鏡 (P0 - E-8.1)**<br>補齊本專案缺失的 PR CI 門禁，防止警告與崩潰代碼入侵主幹。 |
| 🟢 **好品味** | `Finding-Restaurant-Flutter`<br>`lib/features/foundation/extension/widget_extension.dart` | **平坦化非同步生命週期**：`runAfterFrame` 與 `waitForFrame` 簡化 `mounted` 判斷，消除深層回呼巢狀。 | **堅守並擴充 (P2 - UI-8.3)**<br>擴充 `context.colorScheme` 與 `context.textTheme` 語法糖。 |
| 🔴 **致命缺陷** | 對照組主 App<br>`lib/app.dart:272-286` (`_SystemTextScaler`) | **公然閹割無障礙 (Break Userspace)**：強加 `TextScaler.noScaling`，註解稱「維持設計稿大小」。直接摧毀系統字體放大功能，違反 WCAG 1.4.4，讓視障長輩無法閱讀。 | **絕對禁止！列為反面教材**<br>堅守本專案尊重系統縮放原則，透過 Flexible/Scroll 解決版面溢位。 |
| 🔴 **致命缺陷** | 對照組主 App<br>`lib/main.dart:240-286`, `member_center_bloc.dart:16-25` | **Bloc 淪為全域 Singleton**：將 80+ Blocs 全數註冊為 GetIt 單例，破壞 Flutter 生命週期，導致記憶體洩漏與跨頁狀態污染。 | **絕對禁止！堅守防線**<br>堅持本專案 `routes_table.dart` 的 `BlocProvider` 路由生命週期管理。 |
| 🔴 **垃圾** | `domain`<br>`lib/src/facades/`, `lib/src/domains/*/usecase/` | **形式主義 5 層轉發儀式稅**：超過 80% 的 UseCase 僅有一行 `await repo.fetch()`。為分層而分層，徒增 4 倍類別與維護負擔。 | **絕對禁止！堅守直球架構**<br>維持本專案 `Bloc -> Repository` 直連架構，無跨領域協同絕不加 UseCase。 |
| 🔴 **垃圾** | `domain`<br>`pubspec.yaml:26-45` (8 個 API 依賴) | **依賴反轉欺詐**：Monorepo 切了 15 個 package，核心 `domain` 卻反向依賴 8 個底層 API 與 DB 套件，既得 Monorepo 之害，又無分層之利。 | **絕對禁止！拒絕 Melos**<br>維持本專案單一 Package 目錄級嚴格分層，全域一鍵建置與測試。 |
| 🔴 **垃圾** | `domain`<br>`entities/get_member_profile_entity.dart:48-51` | **四層無效資料映射馬戲團**：built_value DTO -> 轉 Map -> 轉 json_serializable Entity -> 轉 UI Model。純屬對 CPU 與 GC 的犯罪。 | **絕對禁止！單一實體原則**<br>維持單一不可變資料模型，UI 直接消費 Entity，消滅重複拷貝。 |
| 🔴 **垃圾** | 對照組主 App<br>`features/foundation/style/sizes.dart:1-248` | **廚房水槽上帝常數**：248 行塞滿 16 級 padding、7 層 X 的圖示尺度、以及特定頁面的刮刮卡高度與按鈕寬度。 | **絕對禁止！收斂 Token**<br>全域 Token 庫只保留 8-pt 基準尺度，版面私有數值留在元件內部。 |
| 🟡 **平庸** | `Finding-Restaurant-Flutter`<br>`lib/flow/restaurant/bloc/restaurant_detail_bloc.dart` | **錯誤吞沒黑洞**：`on Exception catch (_)` 吞掉所有錯誤，僅發送無參數的 `const Failure()`，UI 盲目白屏無法引導重試。 | **✅ 已完成 (P0 - A-8.1，2026-12-05)**<br>改以 `AppErrorCode` enum ＋ `AppErrorCode.from` 純函式分類例外，詳情頁顯示原因與重試；未引入 `Result<T>`／`AppException`。 |
| 🟡 **平庸** | `Finding-Restaurant-Flutter`<br>`lib/features/foundation/style/theme_color.dart` | **十六進位無效抽象**：`colord84a20`, `size14` 屬於「數值即名稱」，失去語意價值，換色即需改名。 | **重構優化 (P2 - UI-8.4)**<br>重構為語意化命名並校正 Material 3 `primary` 色差。 |

### 8.2.1 🟢 好品味精華 (Good Taste to Adopt)

1. **Dart 3 Sealed Result 模式消除 (null, null) 與錯誤黑洞**
   - **痛點根治**：消滅本專案 `emit(const Failure())` 的錯誤黑洞，同時超越對照組 `(T?, CommonException?)` 寬鬆 Record 帶來的合法狀態漏洞。
   - **實作設計**：
     ```dart
     sealed class Result<T> {
       const Result();
     }
     final class Success<T> extends Result<T> {
       final T data;
       const Success(this.data);
     }
     final class Failure<T> extends Result<T> {
       final AppException error;
       const Failure(this.error);
     }
     ```
     搭配清晰的 `AppException` 階層（`NetworkException`, `AuthException`, `NotFoundException`, `UnexpectedException`），強制調用端使用 Dart 3 pattern matching 窮盡比對：
     ```dart
     switch (result) {
       case Success(:final data): emit(RestaurantDetailLoaded(data));
       case Failure(:final error): emit(RestaurantDetailError(error));
     }
     ```
     **好品味之處**：編譯期檢查、消除 `(null, null)` 邊界條件、零 defensive check。

2. **工業級 Dio Interceptor 套件**
   - **痛點根治**：解決本專案缺少統一網路錯誤轉換、無逾時重試與無網路離線統一捕獲的脆弱性。
   - **吸收精華**：借鏡對照組 `krakend_dio_provider.dart:25-41` 模式，在單一 `DioClient` 中串聯：
     - ~~`RefreshTokenInterceptor`：401 自動暫停佇列，換發 Token 後重放請求。~~ *(2026-10-22 已排除：Yelp 採固定 API Key、無刷新端點，詳細規劃見 §8.3.2 A-8.3)*
     - `NetworkExceptionInterceptor`：將 `DioException` 統一轉換為結構化 `AppException`。
     - `RetryInterceptor`：針對冪等 GET 請求提供指數退避重試。

3. **優雅對話框佇列 (`DialogQueueManager`) 去重與有序彈出**
   - **痛點根治**：商業環境中，網路不穩或多重 API 同時逾時會瞬間彈出 3~4 個錯誤彈窗互相覆蓋，點擊背景導致黑屏死鎖。
   - **吸收精華**：借鏡對照組 `dialog_queue_manager.dart:12-103`，使用 `Queue<QueuedDialog>` 與 `DialogIdentity` 去重，前一個彈窗 `await` 關閉後才處理下一個，以簡潔資料結構徹底消滅 UI 競態。

4. **`mocktail` 現代化測試框架**
   - **痛點根治**：淘汰 `menu_vision_bloc_test.dart:9-56` 手寫 47 行且充滿布林旗標的 `MockMenuVisionRepository`。
   - **吸收精華**：引入 `mocktail: ^1.0.4`，純 Dart 動態代理，零 Codegen，宣告式打樁 `when(() => repo.analyze(...)).thenAnswer(...)` 與精準次數驗證 `verify(...).called(1)`。

5. **GitHub Actions PR CI 門禁工作流 (`.github/workflows/pr-check.yml`)**
   - **痛點根治**：本專案發布流水線極為強大（545 行 release.yml），但 PR 環節竟然零檢查，存在 main 分支被污染的巨大風險。
   - **吸收精華**：借鏡對照組 `analysis.yml` 與 `tests.yml`，在 PR 開發階段加入急速門禁（< 3 分鐘），自動跑 `flutter analyze` 與 `flutter test`。

6. **Makefile 健全化 (`make test`, `make test_coverage`)**
   - **痛點根治**：補齊缺失的測試目標，修復 `analyze_custom` 懸掛目標，剔除複製貼上殘留的 `clean_architecture_feature_riverpod` 垃圾指令。

---

### 8.2.2 🔴 形式主義反模式 (Anti-patterns to Reject)

1. **堅決拒絕單行 UseCase / Facade 儀式稅 (Ritual Tax)**
   - **反模式事實**：對照組 `domain/lib/src/facades/member_center_facade.dart:44` 與 `get_member_info_uc.dart:18`，五層結構中三層純做參數轉發，新增一個欄位要改 8 個檔案。
   - **Linus 裁決**：這是典型的「為架構而架構」。本專案堅決維持 `Bloc -> Repository` 直連！只有當需要跨 2 個以上 Repository 協調複雜事務或計算時，才允許封裝 Coordinator。

2. **堅決拒絕 Melos Monorepo 虛偽分層**
   - **反模式事實**：對照組切成 15 個 package，根目錄寫滿 24+ 項 `dependency_overrides`；然而 `domain/pubspec.yaml:26-45` 卻直接依賴 8 個 API packages。
   - **Linus 裁決**：這不是解耦，這是自欺欺人。本專案堅決維持單一 Package 目錄分層，依賴關係純淨，建置速度快十倍。

3. **堅決拒絕四層無效資料映射 (DTO -> Map -> Entity -> UI Model)**
   - **反模式事實**：對照組 `get_member_profile_entity.dart:48-51` 將 built_value 序列化成 Map 再反序列化成 Entity，Bloc 裡再手動 new 一遍 Model。
   - **Linus 裁決**：記憶體與 CPU 的無謂浪費。本專案堅持單一不可變實體，UI 直接消費 Entity，消滅中間層。

4. **堅決拒絕 Bloc 全域單例 (GetIt Singleton)**
   - **反模式事實**：對照組 `main_app/lib/main.dart:240` 將所有 Bloc 註冊為全域單例，離開頁面狀態不釋放，靠手寫 Clear 事件補破網。
   - **Linus 裁決**：違背 Flutter 設計哲學。Bloc 是 UI 狀態控制器，必須綁定路由生命週期。本專案堅持 `BlocProvider`，頁面 Pop 即自動 Close。

5. **堅決拒絕破壞無障礙的 `TextScaler.noScaling`**
   - **反模式事實**：對照組 `main_app/lib/app.dart:272` 強制全域鎖死文字縮放，剝奪長輩與弱視用戶權利，嚴重違背 WCAG 1.4.4。
   - **Linus 裁決**：這是在用戶空間拉屎。我們寫軟體是給人用，不是給設計師當壁畫。本專案嚴格守護原生文字縮放。

6. **堅決拒絕 248 行 `Sizes` 廚房水槽與指鹿為馬的按鈕偽裝**
   - **反模式事實**：對照組 `sizes.dart` 充斥 7 層 X padding 與業務特定高度；`elevated_button_style.dart` 拿 `ElevatedButton` 改樣式假裝是 `OutlinedButton`。
   - **Linus 裁決**：全域命名空間污染，且摧毀 Flutter 原生元件語意。本專案全面使用原生 Material 3 按鈕與語意化 8-pt 間距。

---

## 8.3 分級待辦事項清單 (Actionable Backlog: P0 / P1 / P2)

依據專案編號規範：**A-8.x**（架構類）、**UI-8.x**（介面類）、**E-8.x**（工程測試類）。

> **2026-12-26 增補**：競品對標與實查產生的修正、優化、待開發項目見 [第 10 章](#10-競品對標與實查增補待辦-competitor-driven-backlog-2026-12-26)，排程時請與本節合併檢視；本節項目的補充與更正見 §10.5。

### 8.3.1 P0 阻擋級 (Blocking / Immediate Corrective Action)

#### [A-8.1] 引入 Dart 3 `sealed class Result<T>` 與 `AppException` 階層 — ✅ 已完成 (Issue #198 / PR #199, 2026-12-10，改採 `AppErrorCode`)
- **狀態**：✅ 已完成 (Issue #198 / PR #199)。落地差異：未採用下方原提案的 `Result<T>`／`AppException` 階層與 Repository 簽名變更，改以 `AppErrorCode` enum ＋ 純函式 `AppErrorCode.from(Object)`（`lib/domain/entities/app_error_code.dart`）在 bloc 的 catch 內分類，搭配 `AppErrorCodeL10n`（`lib/features/foundation/extension/app_error_code_l10n_extension.dart`）對應多語系文案，Repository 維持「失敗丟例外」。只改詳情流程：載入失敗顯示原因與重試，收藏失敗以 snackbar 提示並保留詳情；`YelpRestaurantDetailDto`、`YelpReviewDto` 開啟 `checked: true`，格式錯誤歸為 `unexpected`。其餘約 30 處 catch 日後各自套用。規格見 `docs/features/2026-12-05-a-8-1-app-error-code.md`。
- **優先級**：`P0`
- **預估 Effort**：`1.0d`
- **價值與收益**：徹底根除 `restaurant_detail_bloc.dart:43,57` 等處的 `emit(const Failure())` 錯誤黑洞，超越對照組 `(null, null)` 缺陷，實現強型別錯誤傳播與編譯期窮盡檢查。
- **影響檔案路徑**：
  - 新增：`lib/features/foundation/result/result.dart`
  - 新增：`lib/features/foundation/errors/app_exception.dart`
  - 修改：`lib/domain/repositories/restaurant_detail_repository.dart`
  - 修改：`lib/data_layer/repositories/restaurant_detail_repo.dart`
  - 修改：`lib/flow/restaurant/bloc/restaurant_detail_bloc.dart`
- **具體實作建議**：
  1. 定義 `sealed class Result<T>` 包含 `Success<T>(this.data)` 與 `Failure<T>(this.error)`。
  2. 定義 `AppException` 階層：`NetworkException`, `ServerException`, `AuthException`, `NotFoundException`, `UnexpectedException`。
  3. Repository 方法簽名全面改為 `Future<Result<RestaurantDetailEntity>>`。
  4. Bloc 以 `switch (result)` 精準發布載入成功或具體錯誤狀態。

#### [E-8.1] 補齊 GitHub Actions PR CI 門禁工作流 (`.github/workflows/pr-check.yml`) — ✅ 已完成 (Issue #119 / PR #120, 2026-09-17)
- **優先級**：`P0`
- **預估 Effort**：`0.5d`
- **價值與收益**：彌補當前專案僅有 Tag 發布工作流的致命死角，在每次 Pull Request 到 `main` 分支時自動執行 `flutter analyze` 與 `flutter test`，嚴格捍衛主幹穩定。
- **影響檔案路徑**：
  - 新增：`.github/workflows/pr-check.yml`
- **具體實作建議**：
  1. 監聽 `pull_request: branches: [ main ]` 與 `push: branches: [ main ]`。
  2. 使用 `subosito/flutter-action@v2` 配置 Flutter 環境（鎖定 channel stable, flutter-version 3.44.1）。
  3. 執行步驟：`flutter pub get` -> `flutter analyze .` -> `flutter test`。
  4. 設定 `concurrency: group: ${{ github.workflow }}-${{ github.ref }}, cancel-in-progress: true`，節省 GitHub Action runner 額度。
  5. 搭配 Branch Protection Rule 的 Required Status Check（`Analyze & Test`）使 CI 門禁真正生效。

#### [A-8.2] 修復 `RestaurantDetailEntity` 反向依賴 DTO 的分層邊界瑕疵 — ❌ 不需要調整 (As-Designed)
- **優先級**：`不排程 / 維持現狀`
- **架構裁決 (Linus 模式)**：依本專案「`Infra (DTO, API, DB) ← Domain (UseCase, Entity) ← Data Layer (Repository) ← BLoC ← Presentation`」之資料驅動分層設計，Domain 建立在底層 Infra 契約之上。`RestaurantDetailEntity.fromDto` 屬 Entity 自然且高內聚的構造方式，無須多引入一層無效的 Mapper 類別或轉發代碼，符合 YAGNI 與好品味原則，故自待辦清單中除名，維持既有實作。
- **影響檔案路徑**：無須調整

#### [A-8.5] 建置 Firebase Remote Config 動態設定存取層 — ✅ 已完成 (Issue #134 / PR #135, 2026-09-28)
- **落地**：新增 `lib/api/dto/ai_model_config.dart`（`AiModelConfig`；原提案草擬置於 `lib/data_layer/datasources/`），兩個 repo 以可選參數注入並每次請求讀值，`main.dart` 於 App Check 之後以 `unawaited` 觸發 `fetchAndActivate`（debug 間隔 0、release 12h、逾時 10 秒）。AI 參數保留程式預設值作為回退；非法值（空白、非數字、temperature 超出 [0, 2]）回退預設。未呼叫 `setDefaults`、未註冊 GetIt。範圍於 review 期間擴充：Yelp token 與 Static Map key 亦改由 Remote Config 提供（必填、無程式預設），並自 `constants.dart` 移除明碼。`AiModelConfig` 名稱已不足以涵蓋金鑰，改名留待後續。
- **優先級**：`P0`
- **預估 Effort**：`1.0d`
- **價值與收益**：目前 AI 模型參數全數寫死在程式碼中，換模型、調 prompt 或溫度都必須重新發版送審；一旦模型下架或配額異常，只能等新版上架才能止血。導入 Remote Config 後可遠端即時調整，並作為 §7.5-2「動態模型控制」的落地項。
- **現況（2026-09-27 實查）**：
  - `pubspec.yaml` 無 `firebase_remote_config`（已有 `firebase_core`、`firebase_ai`、`firebase_app_check`，可直接沿用同一 Firebase 專案）。
  - 模型名稱 `'gemini-3.5-flash-lite'` 重複寫死於 `ai_foodie_repo.dart:156` 與 `menu_vision_repo.dart:38`（同一設定兩份，遲早漂移）。
  - `temperature`、`systemInstruction` 分別以 `static const` 寫死於兩個 repo（`ai_foodie_repo.dart:28,159`、`menu_vision_repo.dart:28,40`）。
- **影響檔案路徑** *(歷史提案預期 vs 實際落地路徑附註)*：
  - 修改：`pubspec.yaml`（加入 `firebase_remote_config`）
  - 新增：`lib/api/dto/ai_model_config.dart`（原規劃於 `lib/data_layer/datasources/remote_config_data_source.dart`）
  - 修改：`lib/app/di/injection.dart`（原記 `lib/di/injection.dart`；實際未註冊 GetIt，採直接建構／注入）
  - 修改：`lib/main.dart`（`Firebase.initializeApp` 之後初始化）
  - 修改：`lib/data_layer/repositories/ai_foodie_repo.dart`、`lib/data_layer/repositories/menu_vision_repo.dart`
- **具體實作建議**：
  1. 以 `setDefaults` 帶入現行寫死值作為 in-app 預設，**確保首次啟動、離線或 fetch 失敗時行為與現況完全一致**（never break userspace）。
  2. 啟動時 `fetchAndActivate` 不阻塞首頁；逾時或失敗記 `Logger().e`。若已有已 activate 的值則沿用，否則由 getter 使用預設值。
  3. 對外只暴露型別化 getter（如 `aiModelName`、`aiTemperature`），不讓呼叫端散落字串 key。
  4. 第一批 key 只收已確認寫死的 AI 參數（模型名、temperature、system instruction）；§7.5-2 提到的 Prompt 模板暫緩納入本批次，留待有實際調整需求時再加。
- **🔴 邊界**：Remote Config 的值會下發到 client、以明碼存在裝置上，**不是機密儲存**。
  - PR #135 一併把 Yelp token 與 Static Map key 改由 Remote Config 的 `yelp_api_auth_token`、`static_map_api_key` 提供，並從 `constants.dart` 移除寫死字串。兩者為**必填**、預設空字串：Console 未設定時 Yelp 會回 401、地圖縮圖顯示佔位圖。收益是**金鑰輪替不必發版**，但不降低外洩面：值在裝置上照樣讀得出來。
  - 因此這只是過渡。兩把金鑰已進 git 歷史，仍須撤銷並輪替；要讓金鑰完全不出現在 client，長期仍須走 Server-side Broker（P0「移除硬編碼 API Key」）。

#### [A-8.6] 根治 Yelp 關鍵字假搜尋缺陷：廢除本地記憶體 50 筆過濾，直通遠端 `term` 查詢 — ✅ 已完成 (Issue #171 / PR #172, 2026-11-02)
- **狀態**：✅ 已於 2026-11-02 完成 (Issue #171 / PR #172)。
  1. `MainRepository.fetchYelpSearchInfo` 支援具名選填 `{String? term}` 參數，無輸入時回退至 `'Restaurants'`。
  2. `MainRepo` 廢除本地記憶體字串比對與已廢棄之 `filterByKeyword`，以遠端 Yelp API 的 `term` 查詢為唯一事實來源；維護當前生效關鍵字 `_keyword`，切換關鍵字時自動重置分頁（`_offset = 0`）並清空舊快取，支援分頁累計載入；引入 `_activeRequestId` 序號徹底解決過期請求覆蓋競態。
  3. `MainBloc` 中的 `FilterListByKeyword` 事件在取得定位（支援 GPS 異常時平滑回退至 `'Taipei'`）後直通遠端查詢；`FetchSearchInfo` 轉發 `term` 供分頁載入沿用。
  4. 補齊與更新相關單元測試與 Widget 測試，驗證參數轉發、關鍵字切換重置、分頁累積、GPS 權限被拒回退與狀態流轉換。
- **優先級**：`P0` (阻擋級 / 核心搜尋邏輯缺陷)
- **預估 Effort**：`0.5d`
- **價值與收益**：
  目前首頁搜尋存在「50 筆過濾假象」：`main_repo.dart:53` 將 `term` 硬編碼為 `'Restaurants'`，而 `main_repo.dart:87-104` 僅以 `summaryInfoSet.where(...)` 在手機記憶體做純字串過濾。當使用者搜尋的餐廳或菜色不在周邊前 50 筆內，將直接被判定為「查無結果」，且 Yelp 強大的全文檢索（菜單、招牌菜、短評）完全被閒置。修改為直通遠端查詢後，搜尋框可檢索 Yelp 全量資料庫，並支援換關鍵字時重置分頁。
- **影響檔案路徑**：
  - 修改：`lib/data_layer/repositories/main_repo.dart`（移除 `filterByKeyword` 的本地 `where`，將關鍵字傳入 `businessesSearch(term: keyword)`，重構分頁狀態重置）
  - 修改：`lib/domain/repositories/main_repository.dart`（調整介面契約）
  - 修改：`lib/flow/main/bloc/main_bloc.dart`（整合關鍵字變更與分頁查詢，加上 Debounce 防抖機制）
  - 修改：`test/main_bloc_load_more_test.dart`（更新搜尋與分頁單元測試）
- **具體實作建議**：
  1. `MainRepo.fetchYelpSearchInfo` 增加 `String? term` 參數，若使用者有輸入則帶入 `term: keyword`，無輸入時回退至 `'Restaurants'`。
  2. 搜尋框輸入時加入 300~500ms 的 Debounce 防抖，避免使用者每次鍵入字母都消耗 Yelp API 配額。
  3. 換關鍵字時重置 `_offset = 0` 與 `summaryInfoSet.clear()`，清空舊結果並重新分頁加載。
  4. 徹底刪除 `MainRepo.filterByKeyword` 中的本地記憶體比對邏輯，搜尋結果以遠端 API 為唯一事實來源。

#### [A-8.7] 解除 GPS 強制綁定：搜尋 API 支援 `location` 文字地名，修正 `price` 為逗號分隔字串 — ✅ 已完成 (Issue #169 / PR #170, 2026-11-01)
- **狀態**：✅ 已於 2026-11-01 完成 (Issue #169 / PR #170)。
  1. `APIClz.businessesSearch` 新增 `String? location` 支援城市/地名查詢，`price` 改為 `String? price`（支援逗號分隔字串 `"1,2"`）。
  2. `MainRepo.fetchYelpSearchInfo` 改造為 Named Parameters 介面，當無 GPS 座標時支援回退使用 `location`（預設台北市中心），解除 GPS 強制綁定。
  3. `FilterConfigs` 將價格陣列序列化為逗號分隔字串，並更新對應單元測試與 Mocktail 驗證。
- **優先級**：`P0` (阻擋級 / 核心可用性缺陷)
- **預估 Effort**：`0.5d`
- **價值與收益**：
  1. 目前專案在 `APIClz.businessesSearch` 未宣告 `location` 參數，強迫綁定手機 GPS 經緯度。一旦使用者關閉定位權限，App 直接癱瘓無法搜尋。官方支援 `location`（城市、地址、郵遞區號）與 `(latitude, longitude)` 二選一，補齊後可支援「輸入城市搜尋異地餐廳」。
  2. `APIClz.businessesSearch` 的 `price` 參數型別錯誤地宣告為 `int?`。官方規格為逗號分隔字串（例如 `"1,2"` 同時允許一級與二級價位），修正後可支援多重價格區間複選。
- **影響檔案路徑**：
  - 修改：`lib/api/api_clz.dart`（`businessesSearch` 新增 `@Query('location') String? location`，`price` 改為 `@Query('price') String? price`）
  - 生成：`lib/api/api_clz.g.dart`（透過 `build_runner` 重新生成）
  - 修改：`lib/domain/repositories/main_repository.dart`
  - 修改：`lib/data_layer/repositories/main_repo.dart`
  - 修改：`lib/flow/main/bloc/main_bloc.dart`、`lib/flow/filter/`
- **具體實作建議**：
  1. 修改 `APIClz.businessesSearch` 宣告：`String? location` 與 `String? price`。
  2. 在 `MainRepo` 建立回退策略：優先使用 GPS `(lat, lng)`；若 GPS 權限被拒或取不到定位，允許傳入預設或使用者輸入之 `location: "Taipei"`。
  3. 篩選頁 `FilterConfigs` 將多選價格轉換為 `"1,2,3"` 字串傳遞給 API。

#### [A-8.8] 補齊 `RestaurantDetailEntity` 與 DTO 核心缺失欄位（`id`、`price`、`url`、`display_phone`）並剔除廢棄端點 — ✅ 已完成 (Issue #161 / PR #162, 2026-10-27)
- **狀態**：✅ 已於 2026-10-27 完成 (Issue #161 / PR #162)。Summary 側先前已於 Issue #159 / PR #160 完成；本次完成 Detail 側：`YelpRestaurantDetailDto` 補上 `id`、`alias`、`price`、`url`、`display_phone`、`is_claimed`、`transactions`；`RestaurantDetailEntity` 補上 `id`、`price`、`url`、`displayPhone`；`RestaurantInfoCell` 電話改顯示 `displayPhone`（撥號仍用 `phone`）、價位併入分類列最前面；地址標題後新增 Yelp 外開 icon；刪除 `APIClz.fetchToken`。`isClaimed`／`transactions` 只在 DTO 解析、不進 Entity；`id` 尚未接上收藏或深層連結（A-9.4）。
- **優先級**：`P0` (阻擋級 / 實體完整性缺陷)
- **預估 Effort**：`0.5d`
- **價值與收益**：
  1. 致命實體缺陷：`YelpRestaurantDetailDto` 與 `RestaurantDetailEntity` 竟然都沒有宣告自身的 `id` 屬性，詳情頁實體模型無法識別自身，不利於跳轉、收藏與比對。（2026-10-22 實查：`YelpRestaurantSummaryDto` 已有 `id` 與 `price`（`yelp_restaurant_summary_dto.dart:13,18`），缺口僅在 Detail 側的 DTO 與 Entity。）
  2. 補齊官方已回傳但專案漏解析的欄位：`price`（價位字串）、`url`（Yelp 官方網頁跳轉連結）、`display_phone`（格式化可讀電話號碼）、`is_claimed`（已認領狀態）、`transactions`（支援外送/訂位）。
  3. 清理死碼：刪除 `APIClz.fetchToken` (`POST /oauth2/token`)，消滅多年前官方已全面廢除的 OAuth2 介面與生成代碼。
- **影響檔案路徑**：
  - 修改：`lib/api/api_clz.dart`（刪除 `fetchToken`）
  - 修改：`lib/api/dto/yelp_restaurant_detail_dto.dart`（新增 `id`, `alias`, `price`, `url`, `displayPhone`, `isClaimed`, `transactions`）
  - 修改：`lib/domain/entities/restaurant_detail_entity.dart`（補齊 `id`, `price`, `url`, `displayPhone`）
  - 修改：`lib/api/dto/yelp_restaurant_summary_dto.dart`（補齊 `isClosed`, `url`, `displayPhone`；`id`、`price` 已存在）
  - 修改：`lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart`（改用可讀性佳的 `displayPhone`，加入外部 Yelp 連結按鈕）
- **具體實作建議**：
  1. 在 DTO 與 Entity 補齊欄位，更新 `fromDto` 映射與 `@JsonSerializable`。
  2. 移除 `APIClz.fetchToken` 宣告並執行 `make build_runner` 重新生成代碼。

#### [A-8.11] 健全 Yelp 鑑權標頭安全：DioClient 攔截器加入 `Bearer ` 前綴容錯與安全檢查
- **優先級**：`P0`（2026-10-22 由 P1 升級並移入本節：effort 僅 0.2d，但它擋的是「Remote Config 後台少打 `Bearer ` 就全 App Yelp 請求 401」，與 A-8.5 將 token 改由 Remote Config 下發直接相關）
- **預估 Effort**：`0.2d`
- **價值與收益**：
  目前 `lib/api/api_clz.dart:61` 直接將 `AiModelConfig().yelpAuthToken` 賦值給 `options.headers['Authorization']`。Yelp 規範必須為 `Bearer <token>`，若 Remote Config 後台漏填 `Bearer `，全 App 所有 Yelp 呼叫將即刻全部 401 崩潰。
- **影響檔案路徑**：
  - 修改：`lib/api/api_clz.dart`（`DioClient` interceptor 宣告處）
- **具體實作建議**：
  ```dart
  final rawToken = AiModelConfig().yelpAuthToken.trim();
  if (rawToken.isNotEmpty) {
    options.headers['Authorization'] = rawToken.startsWith('Bearer ') ? rawToken : 'Bearer $rawToken';
  }
  ```

---

### 8.3.2 P1 核心改進 (Core Architecture & Testing Upgrades)

#### [E-8.2] 引入 `mocktail: ^1.0.4` 淘汰手寫 Fake Repository — ✅ 已完成 (Issue #130 / PR #131, 2026-09-27)
- **優先級**：`P1`
- **預估 Effort**：`0.5d`
- **價值與收益**：消滅 `menu_vision_bloc_test.dart:9-56` 手寫 47 行且充滿布林旗標的脆弱技術債，使後續新增 Repository 方法時測試不中斷。
- **影響檔案路徑**：
  - 修改：`pubspec.yaml`（`dev_dependencies` 加入 `mocktail: ^1.0.4`）
  - 修改：`test/flow/menu_vision/menu_vision_bloc_test.dart`
- **具體實作建議**：
  1. 執行 `flutter pub add --dev mocktail`。
  2. 宣告 `class MockMenuVisionRepository extends Mock implements MenuVisionRepository {}`。
  3. 替換既有手寫 flags，改為標準宣告式打樁：
     ```dart
     when(() => mockRepo.analyzeMenu(any())).thenAnswer((_) async => mockComponent);
     ```
  4. 使用 `verify(() => mockRepo.analyzeMenu(any())).called(1)` 驗證互動。
- **落地**：實際範圍擴大為 9 個測試檔的手寫 Repository 替身（不只 `menu_vision_bloc_test.dart`），`mocktail` 由 `bloc_test` 帶入的 transitive 依賴升為 direct dev（`^1.0.5`，版本不變）。刻意不建共用 `test/mock/` 檔；`_FakeMainBloc`（改 `MockBloc` 屬另一種遷移）與 `FakeImagePicker`（平台邊界替身）列為非目標。後續待辦見 E-8.6、E-8.7。

#### [E-8.3] Makefile 健全化（補齊 test/coverage，修復懸掛目標，清理殘留模板） — ✅ 已完成 (Issue #121 / PR #122, 2026-09-17)
- **優先級**：`P1`
- **預估 Effort**：`0.2d`
- **價值與收益**：提供本地開發與 CI 統一呼叫的乾淨契約，消滅認知負擔。
- **影響檔案路徑**：
  - 修改：`Makefile`
- **具體實作建議**：
  1. 補齊 `test` target: `@flutter test`。
  2. 補齊 `test_coverage` target: `@flutter test --coverage && lcov --summary coverage/lcov.info`。
  3. 移除 Line 1 與 Line 24 懸掛未實現的 `analyze_custom` 目標。
  4. 刪除 Line 118 複製貼上殘留的 `mason_feature: @mason make clean_architecture_feature_riverpod`。
  5. 修正 `help` 提示與 `analyze` target 對齊。

#### [UI-8.1] 移植優雅對話框佇列 (`DialogQueueManager`)
- **優先級**：`P1`
- **預估 Effort**：`0.5d`
- **價值與收益**：根治多重 API 同時失敗時彈窗重疊覆蓋、連點穿透與 Navigator 路由黑屏死鎖問題。
- **影響檔案路徑**：
  - 新增：`lib/features/component/dialog/dialog_queue_manager.dart`
  - 修改：各頁面調用 `showDialog` 或 `ScaffoldMessenger` 處
- **具體實作建議**：
  1. 移植基於 `Queue<QueuedDialog>` 的輕量對話框管理器。
  2. 實作 `DialogIdentity` 去重機制：若佇列中已有相同標識的彈窗則自動短路忽略。
  3. 透過 `unawaited(_processQueue())` 循序顯示，前一個關閉才彈出下一個。

#### [UI-8.2] 刪除 0 處調用的幽靈死代碼 `lib/component/platform_widget.dart` — ✅ 已完成 (Issue #128 / PR #129, 2026-09-26)
- **優先級**：`P1`
- **預估 Effort**：`0.1d`
- **價值與收益**：拔除 0 處引用的假跨平台抽象層，維護程式碼庫純淨度，遵循 YAGNI 原則。
- **影響檔案路徑**：
  - 刪除：`lib/component/platform_widget.dart`
- **落地**：除刪檔外，一併移除 `component_barrel.dart` 的匯出，以及 `docs/architecture/overview.md`、`file-reference.md`、`README-tw.md` 中對 `PlatformWidget` 的描述；`flutter_platform_widgets` 套件（`PlatformApp`）仍在使用，不受影響。

#### [A-8.3] 健全 Dio 錯誤對應攔截器 (逾時、錯誤對應) — ✅ 併入 A-8.1 結案 (Issue #198 / PR #199, 2026-12-10)
- **狀態**：✅ 已併入 A-8.1 結案 (Issue #198 / PR #199)：逾時、斷線、鑑權失敗、404、5xx 的對應改由 `AppErrorCode.from` 承擔，不新增 `ErrorHandlingInterceptor`，`dio_client.dart` 不動。下方原提案保留供追溯。
- **優先級**：`P1`
- **預估 Effort**：`0.3d`（原 0.5d，移除 token 刷新後下修）
- **🔴 範圍縮減（2026-10-22 實查）**：原提案含「401 自動刷新 Token」，但 Yelp 使用固定 API Key，**沒有刷新端點**；專案內唯一與換 token 相關的 `APIClz.fetchToken`（`POST /oauth2/token`）是官方已廢除的介面，且已排定於 A-8.8 刪除。`TokenRefreshInterceptor` 沒有 token 來源，故自本項移除，只保留錯誤對應。
- **價值與收益**：把網路層錯誤收斂為具體型別，讓 BLoC 能分辨逾時、伺服器錯誤與鑑權失敗。
- **依賴**：A-8.1（`AppException` 階層）
- **影響檔案路徑**：
  - 新增：`lib/api/interceptors/error_handling_interceptor.dart`
  - 修改：`lib/api/dio/dio_client.dart`
- **具體實作建議**：
  1. 實作 `ErrorHandlingInterceptor`：將 `DioExceptionType.connectionTimeout`, `badResponse` 對應為具體的 `AppException`。

#### [A-8.9] 串接 Yelp Autocomplete API (`GET /v3/autocomplete`) 實現搜尋即時補全與聯想 — ✅ 已完成 (Issue #180 / PR #181)
- **狀態**：✅ **已完成**（2026-11-10，Issue #180 / PR #181；底層 API 與 Repo 於 2026-10-25 Issue #159 / PR #160 完成）：落地於 `lib/flow/autocomplete/`（包含 300ms Debounce + switchMap 之 `AutocompleteBloc` 與多語系 ARB）及 Material 3 `RestaurantSearchDelegate`（分區展示熱門查詢詞 `terms`、符合店家 `businesses`、分類別名 `categories`），並於 `MainPage` AppBar 掛載常駐搜尋入口，淘汰 Drawer 中舊版重複項目。單元與 Widget 測試全數通過。
- **優先級**：`P1` (核心搜尋體驗增強)
- **預估 Effort**：`0.5d`（原 0.8d，底層 API 與 Repo 落地後下修）
- **價值與收益**：
  使用者在搜尋列打字時，即時調用官方 `/v3/autocomplete` 取得 3 大維度建議（熱門查詢詞 `terms`、符合條件店家 `businesses`、分類別名 `categories`），消除「盲搜」與打字錯誤，大幅提升搜尋流暢度。
- **影響檔案路徑**：
  - 新增：`lib/flow/autocomplete/bloc/autocomplete_bloc.dart`（及 Event / State / Barrel）
  - 新增：`lib/flow/autocomplete/view/restaurant_search_delegate.dart`
  - 修改：`lib/flow/main/view/main_page.dart`（AppBar 常駐按鈕與生命週期釋放）
  - 修改：`lib/flow/main/view/drawer_widget.dart`（移除重複搜尋項）
  - 修改：`lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`（多語系鍵值）
- **具體實作建議**：
  1. 定義 `autocomplete({@Query('text') required String text, @Query('latitude') double? latitude, @Query('longitude') double? longitude, @Query('locale') String? locale})`。
  2. 搭配 300ms Debounce，當搜尋列聚焦且輸入 $\ge 2$ 個字元時顯示 Overlay 建議清單。
  3. 點擊建議項目可直接填入關鍵字或直接跳轉該店家詳情。

#### [A-8.10] 擴充 Yelp 搜尋進階篩選（`categories` 分類別名、`radius` 半徑、`open_now` 營業中與 1,000 筆分頁邊界防護） — ✅ 已完成 (Issue #186 / PR #187, 2026-11-21)
- **優先級**：`P1` (篩選維度擴充)
- **預估 Effort**：`0.5d` *（已完成）*
- **狀態**：✅ **已完成**（2026-11-04 PR #174 已完成 `APIClz.businessesSearch`、`MainRepo` 1,000 筆邊界防禦與 `FilterConfigs` 管線串接；2026-11-10 PR #178 已補齊 `FilterPage` 菜系分類篩選；2026-11-21 Issue #186 / PR #187 已補齊 `FilterPage` 之 `open_now` 開關與 `RadiusChipsWidget` 搜尋半徑選擇、`FilterConfigs.fromUI` 互斥與邊界正規化及相關單元／Widget 測試）
- **價值與收益**：
  1. 篩選頁已完成菜系選擇（#178）、搜尋半徑 `radius`（不限、`500 m`～`40 km` 預設晶片與合法非預設半徑自訂晶片）與 `open_now`（僅看營業中開關）整合，對外釋出完整精準篩選體驗。
  2. `FilterConfigs.fromUI` 於模型邊界將 `openNow` 收斂為 `true` / `null`、啟用 `openNow` 時自動清空 `openAt` 避免與 Yelp API 互斥衝突，並透過 `_normalizeRadius` 將 `<= 0` 收斂為 `null`、超過 `_maxRadiusMeters`（`40000`）上限夾限。
  3. 邊界防禦已完成：官方規定 `offset + limit <= 1000`，`MainRepo` 已加入上限攔截避免滑動超過 20 頁時報錯 400。
- **影響檔案路徑**：
  - 已完成：`lib/api/api_clz.dart`、`lib/data_layer/repositories/main_repo.dart`、`lib/models/filter_configs.dart`、`lib/flow/filter/view/radius_chips_widget.dart`、`lib/flow/filter/view/filter_page.dart`、`lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`
- **具體實作與落地差異**：
  1. ~~`businessesSearch` 增加 `@Query('categories') String? categories`、`@Query('radius') int? radius`、`@Query('open_now') bool? openNow`。~~ ✅ *PR #174 已完成*
  2. ~~在 `MainRepo` 加入檢查：若 `_offset + 50 > 1000` 則停止繼續發送請求，標記到達底端。~~ ✅ *PR #174 已完成*
  3. ~~在 `FilterPage` 補齊 `radius` 與 `openNow` 控制項並回填 `FilterConfigs`。~~ ✅ *Issue #186 / PR #187 已完成（採「不限 + 7 個預設級距 + 自訂非預設半徑」`ChoiceChip` 元件 `RadiusChipsWidget`，未採連續滑桿；並將 `FilterConfigs.getSortingRuleDispStr` 收斂為 `SortBy` 枚舉窮盡式對照）*

> **[A-8.11]** 已於 2026-10-22 升為 P0，移至 §8.3.1。

---

### 8.3.3 P2 架構優化與體驗打磨 (Enhancements & Polish)

#### [UI-8.3] 新增 BuildContext 語法糖擴充 (`context.colorScheme`, `context.textTheme`) — ✅ 已完成 (Issue #200 / PR #201, 2026-12-26)
- **狀態**：✅ **已完成**：新增 `ThemeContextExtension`（`theme`／`colorScheme`／`textTheme`，後兩者經 `theme` 取得），由 `extension_barrel.dart` 匯出。原提案只新增擴充，實作另將 `lib/` 既有的 103 處 `Theme.of(context)` 呼叫（38 個檔案）全數遷移，避免兩種寫法並存；純機械替換，畫面與行為不變。`test/` 的 2 處刻意保留，作為驗證主題接線的獨立基準與測試外殼。
- **優先級**：`P2`
- **預估 Effort**：`0.2d` *（原依 13 處估算；2026-11-15 實查已擴增至 48 處，動工時為 103 處）*
- **價值與收益**：消除專案內頻繁出現的 `Theme.of(context)` 呼叫（**2026-11-15 實查全 `lib/` 共 48 處**，含 `NoteDetailPage` 等新頁面；2026-10-22 原記 13 處、最初記 18+）冗長的 `Theme.of(context).colorScheme` 與 `Theme.of(context).textTheme` 樣板程式碼。
- **影響檔案路徑**：
  - 新增：`lib/features/foundation/extension/theme_extension.dart`
- **具體實作建議**：
  ```dart
  extension ThemeContextExtension on BuildContext {
    ThemeData get theme => Theme.of(this);
    ColorScheme get colorScheme => Theme.of(this).colorScheme;
    TextTheme get textTheme => Theme.of(this).textTheme;
  }
  ```

#### [UI-8.4] 重構 ThemeColor 語意化命名與 M3 primary 濁橘色差校正
- **優先級**：`P2`
- **預估 Effort**：`0.5d` *（原依 T-9 19 處／8 檔估算；2026-11-15 實查擴增至 30 處使用點／15 檔，影響面高於原估，動工前建議重估）*
- **價值與收益**：淘汰 `colord84a20` 十六進位無效命名（**2026-11-15 實查全 `lib/` 計 30 處使用點／15 個檔案**，含宣告共 31 處／16 檔），消除 `ColorScheme.fromSeed` 將品牌橘 `#D84A20` 映射為 `#8F4B38` 的濁橘色差。
- **影響檔案路徑**：
  - 修改：`lib/features/foundation/style/theme_color.dart`
  - 修改：`lib/features/foundation/style/theme_data.dart`
  - 修改：受影響之 15 個呼叫端檔案（全域改名／引入語意化常數）
- **具體實作建議**：
  1. `ThemeColor` 命名改為 `brandPrimary`, `backgroundCream`, `textSecondary` 等語意化常數。
  2. 在 `theme_data.dart` 的 `ColorScheme.fromSeed(...)` 鏈後顯式覆寫 `primary: ThemeColor.brandPrimary`，徹底消除 AppBar 與按鈕色差。

#### [UI-8.5] 建立 8-pt 語意間距尺度，收斂 ThemeSize 數字命名
- **優先級**：`P2`
- **預估 Effort**：`0.5d`
- **價值與收益**：將 `space3` 至 `space64`、`size14` 至 `size320` 扁平數字命名收斂為標準 8-pt 設計標記尺度。
- **影響檔案路徑**：
  - 修改：`lib/features/foundation/style/theme_size.dart`
- **具體實作建議**：
  1. 建立 `AppSpacing`: `xxs=2`, `xs=4`, `sm=8`, `md=16`, `lg=24`, `xl=32`。
  2. 將業務畫面特有的尺寸數字回歸元件內部，避免全域命名空間膨脹。

#### [A-8.4] 評估 DTO 與 Entity 合一可行性
- **優先級**：`P2`
- **預估 Effort**：`0.5d`
- **價值與收益**：針對欄位 100% 相同且無業務邏輯計算的 DTO 與 Entity，簡化為單一不可變類別，減少代碼行數與轉換開銷。
- **影響檔案路徑**：
  - `lib/data_layer/dto/` vs `lib/domain/entities/`

#### [E-8.4] 建立核心業務單元測試覆蓋率基準線 ($\ge 80\%$) 與報告生成
- **現況與缺口**：`Makefile:103-105` 已於 E-8.3 落地 `test_coverage` target，但 `.github/workflows/pr-check.yml` CI 門禁尚未建立 $\ge 80\%$ 覆蓋率硬性檢查與報告生成。
- **優先級**：`P2`
- **預估 Effort**：`1.0d`
- **價值與收益**：量化業務邏輯覆蓋率，防止迴歸缺陷。
- **影響檔案路徑**：
  - `.github/workflows/pr-check.yml`、`Makefile`、`test/` 全目錄

#### [UI-8.6] 嚴格無障礙架構守衛：永久禁止 TextScaler.noScaling，補齊 Semantics 標籤
- **優先級**：`P2`
- **預估 Effort**：`0.2d`
- **價值與收益**：將無障礙守衛寫入專案規範，並為無文字 Icon 按鈕（星星評分、關閉按鈕）補齊語義標籤。
- **影響檔案路徑**：
  - 專案規則：`.claude/rules/flutter-styles.md`
  - 元件：`lib/features/component/rating_stars.dart`, `lib/features/component/cell/main_page/restaurant_item_cell.dart`

#### [E-8.5] AI 路徑錯誤處理收尾：移除 i18n fallback 的 `Error` 捕捉、補 `Error` 外拋測試與 repo Logger — ✅ 已完成 (Issue #132 / PR #133, 2026-09-27)
- **落地**：`S` 改由新增的 `test/flutter_test_config.dart` 於所有測試前統一載入（`zh_TW`），取代逐檔 `setUp` 載入。8 處裸 `catch` 全數移除，`A2UIFallbackStrings` 失去存在理由而整個刪除，呼叫點直接讀 `S.current`。`MenuVisionBloc` 保留 `on Exception` 並改為 `catch (e, st)` 補上 `Logger().e`，未依建議 4 放寬成裸 `catch`，以符合 §6.1「不捕捉 `Error`」。兩個 BLoC 測試已補 `StateError` 外拋案例。
- **優先級**：`P2`
- **預估 Effort**：`0.5d`
- **來源**：Issue #126 / PR #127（domain entity 改用 `@JsonSerializable`）審查時刻意留下的後續事項。
- **價值與收益**：PR #127 已讓 JSON 解析與 AI 呼叫路徑不再吞掉 `Error`，但還有三處沒收：
  - i18n fallback 仍用裸 `catch` 接住 `S.current` 未載入時的 `AssertionError`，違反 flutter-styles §6.1「不捕捉 `Error`」。
  - BLoC 層沒有測試鎖住「`Error` 會往外拋出」，之後改回裸 `catch` 不會被發現。
  - Menu Vision 辨識失敗時沒有留下 log，排查困難（PR #127 起 `menu_vision_repo` 不再捕捉例外，改由 `MenuVisionBloc` 接住）。
- **影響檔案路徑**：
  - 修改：`lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart`（L168、L180 共 2 處 i18n fallback 裸 `catch`）
  - 修改：`lib/domain/entities/a2ui_fallback_strings.dart`（6 處 i18n fallback 裸 `catch`）
  - 修改：`lib/flow/menu_vision/bloc/menu_vision_bloc.dart`（2 處 `on Exception catch`）
  - 修改：`test/flow/ai_foodie/ai_foodie_bloc_test.dart`、`test/flow/menu_vision/menu_vision_bloc_test.dart`
- **具體實作建議**：
  1. 讓相關測試在 `setUp` 載入 `S`（`await S.load(const Locale('en'))`），確保 `S.current` 永遠可用。
  2. 確認測試都已載入 `S` 後，移除 8 處 i18n fallback 的裸 `catch`，直接讀 `S.current`。
  3. 在兩個 BLoC 測試各補一個案例：repo 拋出 `Error`（例如 `StateError`）時，事件處理會往外拋出，而不是 emit 失敗狀態。
  4. `menu_vision_bloc.dart` 的 2 處 `on Exception catch (e)` 改為 `catch (e, st)` 同時綁定 stack trace，再補上 `Logger().e(..., error: e, stackTrace: st)`，與 `ai_foodie_repo.dart` 一致。

#### [E-8.6] BLoC 測試統一改用 `blocTest` — ✅ 已完成 (Issue #175 / PR #176, 2026-11-04)
- **狀態**：✅ **已完成**（2026-11-04，Issue #175 / PR #176，將 `sign_in_bloc_test.dart`、`main_bloc_load_more_test.dart`、`ai_foodie_bloc_test.dart` 全面改寫為 `blocTest` 宣告式五段式結構，消除手動 `tearDown` 與 `pumpEventQueue`）。
- **優先級**：`P2`
- **預估 Effort**：`0.5d`
- **來源**：E-8.2（Issue #130 / PR #131）合併前對照誠品 monorepo 測試寫法時發現的落差。
- **價值與收益**：flutter-styles §7.3.3 要求 BLoC 測試使用 `bloc_test`，對照組 98 個 bloc 測試檔中 93 個使用 `blocTest`；本專案 4 個 BLoC 測試檔僅 `menu_vision_bloc_test.dart` 採用（2026-10-22 實查：新增的 `review_summary_bloc_test.dart` 亦已採用，`ai_foodie_bloc_test.dart` 有 1 處 `blocTest`、其餘 13 個仍為 `test()`；`sign_in_bloc_test.dart`、`main_bloc_load_more_test.dart` 尚未採用），其餘仍以 `test()` 搭配 `expectLater(bloc.stream, emitsInOrder(...))` 或 `pumpEventQueue()` 手動等待，狀態序列與互動驗證分散在各 case 內。
- **影響檔案路徑**：
  - 修改：`test/sign_in_bloc_test.dart`（5 個 `test`）
  - 修改：`test/main_bloc_load_more_test.dart`（4 個 `test`）
  - 修改：`test/flow/ai_foodie/ai_foodie_bloc_test.dart`（13 個 `test`，14 處 `pumpEventQueue`）
- **具體實作建議**：
  1. 每個 case 改為 `blocTest<XBloc, XState>`：stub 放 `build`、事件放 `act`、狀態序列放 `expect`、互動驗證放 `verify`，需要初始狀態時用 `seed`。
  2. 由 `blocTest` 負責關閉 bloc，移除手寫的 `tearDown(() => bloc.close())`。
  3. 只改寫測試結構，不刪除、不放寬任何斷言；遷移前後測試數量一致。
  4. 無法以狀態序列表達的斷言（如 `ai_foodie_bloc_test` 對 `history` 的 `captured` 檢查）可保留 `test()`，不強求全數轉換。

#### [E-8.7] 檔內 mock 替身命名統一為 `_Mock` 前綴 — ✅ 已完成 (Issue #163 / PR #164, 2026-10-27)
- **狀態**：✅ 已於 2026-10-27 完成 (Issue #163 / PR #164)。全專案單元測試檔內宣告之 mock 替身全面改名為 `_Mock` 前綴（如 `_MockSignInRepository`、`_MockMainRepository` 等），統一遵循私有命名慣例，消除與 public mock 混用的技術債。
- **優先級**：`P2`
- **預估 Effort**：`0.1d`
- **來源**：同 E-8.6。
- **價值與收益**：E-8.2 後，檔內宣告的替身有 5 個是 public `MockX`、4 個是 `_MockX`，兩種混用。對照組的規則是「共用替身放 `test/mock/` 並用 public `MockX`，檔內私有替身用 `_MockX`」；本專案替身全為檔內宣告，統一為 `_Mock` 前綴即可與對照組一致。純外觀調整，可與 E-8.6 同一個 PR 處理。
- **影響檔案路徑**：
  - 修改：`test/sign_in_bloc_test.dart`（`MockSignInRepository`）
  - 修改：`test/main_bloc_load_more_test.dart`（`MockMainRepository`）
  - 修改：`test/flow/ai_foodie/ai_foodie_bloc_test.dart`（`MockAiFoodieRepository`）
  - 修改：`test/flow/menu_vision/menu_vision_bloc_test.dart`、`test/flow/menu_vision/menu_vision_sheet_test.dart`（`MockMenuVisionRepository`）
- **具體實作建議**：
  1. 上述 5 個類別改名為 `_MockXRepository`（檔內 rename，無跨檔引用）。
  2. 驗收：`rtk proxy grep -rnE "^class Mock" test/` 輸出為空。

#### [A-8.12] 串接 Yelp 分類體系 API (`GET /v3/categories` 與 `/v3/categories/{alias}`) 建立全量菜系分類樹過濾 — 🟡 API/Repo (Issue #159 / PR #160) 與 Filter UI (Issue #177 / PR #178) 已完成合入，剩餘 Cache
- **狀態**：🟡 API 與 Repository 已完成（Issue #159 / PR #160，2026-10-25）：`APIClz.categories`／`category`、外殼 `YelpCategoryListDto`／`YelpCategoryDetailDto`（元素沿用既有 `YelpRestaurantCategoryDto`，未新建 `yelp_category_dto.dart`）、`YelpCategoryRepository`／`YelpCategoryRepo`。篩選 UI（`FilterPage` 菜系 ChoiceChip、最多四列橫向滾動 `CuisineCategoryChipsWidget`）與 `fetchCuisineCategories` 已於 2026-11-07 完成並合入主幹（Issue #177 / PR #178），並於 2026-11-19（Issue #184 / PR #185）將菜系清單載入狀態抽離至 `FilterCuisineBloc`（`FilterPage` 僅保留表單暫存選取狀態）。**仍未做**：本地長週期快取（Hive/SQLite）。
- **優先級**：`P2` (進階搜尋維度)
- **預估 Effort**：`0.5d`（原 1.0d，底層 API 與 Repo 落地後下修）
- **價值與收益**：
  Yelp 擁有千種標準化餐飲層級分類（含在地化多語系稱謂）。透過串接官方分類 API 並在本地做長週期快取（或 Hive 本地保存），可於篩選頁提供階層式或標籤式「熱門菜系（日式、義式、咖啡輕食）」選單，徹底擺脫目前只能依距離/評分粗暴排序的侷限。
- **影響檔案路徑**：
  - 已落地（PR #160 / PR #178 / PR #185）：`lib/api/api_clz.dart`、`lib/api/dto/yelp_category_list_dto.dart`、`lib/api/dto/yelp_category_detail_dto.dart`、`lib/data_layer/repositories/yelp_category_repo.dart`、`lib/flow/filter/view/cuisine_category_chips_widget.dart`、`lib/flow/filter/bloc/filter_cuisine_bloc.dart`、`lib/app/routes/routes_table.dart`
  - 待修改（本地持久化快取）：`lib/data_layer/repositories/yelp_category_repo.dart`（將目前記憶體級快取擴充為本地長週期快取）
- **具體實作建議**：
  1. 宣告 `getCategories({@Query('locale') String? locale})`。
  2. 於本地快取繁體中文餐飲分類，供篩選頁分類 Chip 元件動態渲染。

#### [A-8.13] 評估 Yelp GraphQL 聚合查詢 (`POST /v3/graphql`) 實現單次聚合請求
- **優先級**：`P2` (網路層延遲優化)
- **預估 Effort**：`0.8d`
- **價值與收益**：
  目前點擊進入餐廳詳情頁需同時併發 2 支 REST API（Business Details + Reviews）。若 API Key 具備官方 GraphQL 存取權限，可透過單一 POST GraphQL 請求同時取得店家資訊與精選評論，減少 50% 網路連線建立開銷，顯著改善詳情頁載入延遲。
- **影響檔案路徑**：
  - 新增：`lib/api/graphql/yelp_graphql_client.dart`
  - 修改：`lib/data_layer/repositories/restaurant_detail_repo.dart`

#### [A-8.14] Repository 改以建構子注入 `APIClz` 與 `locale`，解除 data 層對 `app/` 與全域 GetIt 的依賴 — ✅ 已完成 (Issue #165 / PR #168, 2026-10-29)
- **狀態**：✅ 已於 2026-10-29 完成 (Issue #165 / PR #168)。全面為 `MainRepo`、`RestaurantDetailRepo` 及 4 個 Yelp Repository 改用具名建構子注入 `APIClz` 與 `locale`，移除對 `GetIt.I<APIClz>()` 與 `Constants.locale` 的隱性取用，解除 data 層對 `app/` 的反向依賴；統一由 `lib/app/di/injection.dart` 注入。
- **優先級**：`P2`（架構衛生；無行為改變）
- **預估 Effort**：`0.5d`
- **來源**：2026-10-24 檢視 PR #160（Issue #159）新增的 4 個 Yelp Repository 時提出。
- **現況（2026-10-24 實查）**：Yelp 相關的 Repository 在內部直接取用兩個全域依賴：
  1. `Constants.locale`（`lib/app/constants/constants.dart:39`，寫死 `'zh_TW'`）：既有 `main_repo.dart:56`、`restaurant_detail_repo.dart:23,32`，以及 PR #160 新增的 `yelp_business_repo.dart`、`yelp_event_repo.dart`、`yelp_category_repo.dart`、`yelp_autocomplete_repo.dart` 都在 Repository 內塞 locale。`lib/data_layer/repositories/` 共 8 個檔案 import `app/constants`。
  2. `GetIt.I<APIClz>()`：建構子未傳 `api` 時改從全域 service locator 取得（例：`yelp_business_repo.dart` 的 `_api = api ?? GetIt.I<APIClz>()`）。
- **問題**：
  - data 層往外依賴 `app/`（組裝層）。依分層規則，`app/` 應是唯一知道 `Constants` 與 GetIt 的地方，被 data 層依賴屬於反向依賴。
  - Repository 因此無法抽成獨立 package／module：它同時綁定「App 用哪個語系」與「App 用 GetIt 管理物件」。
  - 語系寫死在每個 Repository 內，日後要跟隨裝置語系或讓使用者切換時，必須逐一修改。
  - 測試只能依賴全域常數，無法直接驗證其他 locale。
- **影響檔案路徑**：
  - 修改：`lib/data_layer/repositories/main_repo.dart`、`restaurant_detail_repo.dart`
  - 修改：`lib/data_layer/repositories/yelp_business_repo.dart`、`yelp_event_repo.dart`、`yelp_category_repo.dart`、`yelp_autocomplete_repo.dart`（PR #160 合併後）
  - 修改：`lib/app/di/injection.dart`（改為在此讀取 `Constants.locale` 與 `getIt<APIClz>()` 後注入）
  - 修改：對應的 Repository 測試（改為建構時傳入 `locale`）
- **具體實作建議**：
  1. Repository 建構子改為 `({required APIClz api, required String locale})`，移除 `api ?? GetIt.I<APIClz>()` 的全域退路，並移除 `app/constants` 的 import。
  2. `injection.dart` 統一注入：`YelpBusinessRepo(api: getIt<APIClz>(), locale: Constants.locale)`，其餘 Repository 同理。
  3. 既有 2 個（`MainRepo`、`RestaurantDetailRepo`）與新 4 個 Repository **同一個 PR 一起改**，避免專案內同時存在兩種寫法。
  4. 純重構、無行為改變：`flutter analyze` 零警告、既有測試全過；Repository 測試以 `locale` 參數驗證轉發，不再依賴 `Constants`。
- **非目標**：本項不改變語系來源（仍為 `Constants.locale` 的 `'zh_TW'`）；跟隨裝置語系屬另案。`favor_data_source.dart` 等非 Yelp 依賴的注入方式不在本項範圍。

#### [UI-8.7] 採用專屬靜態地圖佔位圖 (`icon_static_map_plachold.png`) 替換通用 Empty 圖示
- **優先級**：`P2`
- **狀態**：✅ 已於 2026-10-22 完成 (Issue #156 / PR #157)
- **預估 Effort**：`0.1d`
- **來源**：詳情頁 UI 細節打磨（`RestaurantInfoCell`）。
- **價值與收益**：目前 `RestaurantInfoCell`（`lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart:72,74`）在靜態地圖載入中（`placeholder`）或載入失敗（`imageErrorBuilder`）時，皆回退至通用的空碗盤圖示 `Assets.images.empty`。這無法向使用者傳達「此處為地圖位置預覽」之語意。替換為專屬地圖佔位圖示 `images/icon_static_map_plachold.png`（需先在 `pubspec.yaml` 註冊並透過 `make fluttergen` 產生型別安全存取子 `Assets.images.iconStaticMapPlachold`）可大幅改善弱網、離線或未配置金鑰時的版面視覺體驗與語意一致性。
- **影響檔案路徑**：
  - 修改：`pubspec.yaml`（`flutter: assets:` 新增 `images/icon_static_map_plachold.png`）
  - 生成：`lib/gen/assets.gen.dart`（`make fluttergen` 自動產生 `iconStaticMapPlachold` 存取子）
  - 修改：`lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart`（`FadeInImage.assetNetwork` 的 `placeholder` 與 `imageErrorBuilder` 改用 `Assets.images.iconStaticMapPlachold`）
  - 修改：`test/component/restaurant_info_cell_test.dart`（補充靜態地圖佔位圖/錯誤圖示渲染之元件測試）
- **具體實作建議**：
  1. `pubspec.yaml` 的 `flutter: assets:` 區段加入 `- images/icon_static_map_plachold.png`。
  2. 執行 `make fluttergen` 重新生成 `lib/gen/assets.gen.dart`。
  3. 修改 `restaurant_info_cell.dart:72,74`：
     - `placeholder: Assets.images.iconStaticMapPlachold.path`
     - `imageErrorBuilder: (context, error, trace) => Assets.images.iconStaticMapPlachold.image(fit: BoxFit.cover)`
  4. 執行 `flutter test test/component/restaurant_info_cell_test.dart` 驗證無迴歸。
---

## 8.4 與既有 Roadmap 的對齊建議 (Alignment with Existing Roadmap)

本架構審查與優化提案並非憑空增加負擔，而是與當前專案既有的 Roadmap (第 4 章) 進行無縫鑲嵌，作為現有里程碑的堅實支撐：

```
========================================================================================
                          ROADMAP ALIGNMENT ARCHITECTURE
========================================================================================
 Phase 1 收尾 (地基修復) ──► 納入 E-8.1 (PR CI) & E-8.3 (Makefile)
                                     │
 Phase 1.5 (體驗升級)   ──► 納入 A-8.1 (AppErrorCode ✅) & UI-8.1 (Dialog佇列) & UI-8.2 (砍死碼 ✅) & UI-8.7 (地圖佔位圖 ✅)
                                     & A-8.6 (Yelp 假搜尋根治 ✅) & A-8.7 (GPS 解綁 ✅) & A-8.8 (實體欄位補齊 ✅) & A-8.11 (鑑權容錯)
                                     │
 Phase 2 (社群/轉化)    ──► 納入 A-8.3 (併入 A-8.1 ✅) & UI-8.4 (色差校正) & UI-8.3 (語法糖 ✅)
                                     & A-8.9 (Autocomplete 補全 ✅) & A-8.10 (進階篩選 ✅)
                                     │
 Phase 3 (AI M4/M5 支撐) ──► 納入 E-8.2 (mocktail測試 ✅) & E-8.7 (mock命名 ✅) & A-8.14 (Repo注入 ✅) & E-8.6 (blocTest ✅) & E-8.4 (80%覆蓋率) & UI-8.6 (A11y)
                                     & A-8.12 (Yelp 分類樹 🟡 PR #160/#178) & A-8.13 (GraphQL 聚合優化)
========================================================================================
```

1. **融入 Phase 1 基礎設施剩餘收尾**：
   - 目前 Phase 1 進度為 **23/24**（僅剩 P0「移除硬編碼 API Key / Broker」🟡 待金鑰撤銷輪替與 Broker）。**E-8.1 (GitHub Actions PR CI 門禁)** (Issue #119 / PR #120) 與 **E-8.3 (Makefile 健全化)** (Issue #121 / PR #122) 已於 2026-09-17 全數完成，補齊 PR #114 僅完成發布 CD 的缺口。
   - 原規劃之 **A-8.2 (DTO 反向依賴)** 經架構審查確認為「Infra $\leftarrow$ Domain」資料驅動分層之合法構造模式，維持現狀不調整，不再作為收尾項。

2. **融入 Phase 1.5 空間與視覺體驗升級**：
   - **A-8.1** 已完成 (Issue #198 / PR #199, 2026-12-10)：改以 `AppErrorCode` enum ＋ `AppErrorCode.from` 純函式與 `AppErrorCodeL10n` 終結詳情頁錯誤黑洞（未採 Sealed Result）。
   - **A-8.6 (根除 50 筆假過濾直通遠端搜尋)** 已於 2026-11-02 完成 (Issue #171 / PR #172)；**A-8.7 (支援 location 地名與價格區間)** 已於 2026-11-01 完成 (Issue #169 / PR #170)；**A-8.8 (補齊 DTO/Entity 核心欄位並清理死碼)** 已於 2026-10-27 完成 (Issue #161 / PR #162)。
   - **UI-8.1 (DialogQueueManager)** 融入通知與網路異常彈窗機制，杜絕快速連點重疊。
   - **UI-8.2 (刪除 PlatformWidget 死代碼)** 已於 2026-09-26 完成 (Issue #128 / PR #129)，保持 codebase 斯巴達式簡潔。
   - **UI-8.7 (靜態地圖專屬佔位圖)** 已於 2026-10-22 完成 (Issue #156 / PR #157)，替換詳情頁地圖載入/錯誤時的通用空圖，強化位置預覽語意與視覺一致性。

3. **融入 Phase 2 社群生態與轉化閉環**：
   - **A-8.3 (Dio 錯誤對應攔截器)** 已併入 A-8.1 結案 (Issue #198 / PR #199, 2026-12-10)：BLoC 以 `AppErrorCode.from` 區分逾時、伺服器錯誤與鑑權失敗，不新增攔截器。（原規劃的 401 自動換約已於 2026-10-22 移除：Yelp 為固定 API Key，無刷新端點；**A-8.11** 已升 P0 移至 Phase 1.5。）
   - 引入 **A-8.9 (Autocomplete 即時聯想)** 已於 2026-11-10 完成 (Issue #180 / PR #181，落地於 `AutocompleteBloc` 300ms 防抖、`RestaurantSearchDelegate` 與 `MainPage` AppBar 搜尋整合)；**A-8.10 (菜系、半徑、營業中進階篩選與 1,000 筆分頁邊界防護)** ✅ 已於 2026-11-21 完成（PR #174 已完成 `APIClz.businessesSearch`、`MainRepo` 邊界防禦與 `FilterConfigs` 管線串接，PR #178 已補齊菜系篩選，Issue #186 / PR #187 已補齊 `FilterPage` 之 `SwitchListTile` `open_now` 開關與 `RadiusChipsWidget` 搜尋半徑選擇及 `FilterConfigs.fromUI` 正規化）。
   - **UI-8.4 (色差校正)** 將作為視覺打磨的主力；**UI-8.3 (BuildContext 擴充語法糖)** 已於 2026-12-26 完成 (Issue #200 / PR #201)。

4. **全面支撐 Phase 3 (Google AI Studio M4/M5 推進)**：
   - 隨著 2026-09-12 PR #116 拍菜單助手 (M3) 與 2026-10-21 PR #155 評論摘要 (M5-Review) 的落地，已進入深度 AI 賦能階段。
   - **E-8.2 (`mocktail` 測試框架)** 已於 2026-09-27 完成 (Issue #130 / PR #131)；**E-8.7 (mock 命名統一為 `_Mock`)** 已於 2026-10-27 完成 (Issue #163 / PR #164)；**A-8.14 (Repository 建構子注入解耦)** 已於 2026-10-29 完成 (Issue #165 / PR #168)，消除 data 層對全域 GetIt 的隱性依賴；後續由 **E-8.6 (`blocTest` 統一 ✅，Issue #175 / PR #176)** 收齊測試寫法。
   - **E-8.4 (核心測試覆蓋率 $\ge 80\%$)** 與 **UI-8.6 (無障礙守衛)** 作為最終交付上線的堅實品質驗收指標。
   - 長期可透過 **A-8.12 (全量菜系分類樹)**（API/Repo 已於 2026-10-25 隨 PR #160 完成；篩選 UI 與四列橫向滾動已於 2026-11-07 隨 PR #178 完成合入主幹，剩餘本地長週期快取）豐富推薦維度，並藉由 **A-8.13 (GraphQL 單次聚合)** 壓低請求次數與延遲。

---

# 9. 桌面版 (macOS) 與網頁版 (Web) 平台擴展評估 (Platform Expansion: macOS & Web)

> **產出日期**：2026-09-30｜**狀態**：✅ §9.8 八項決策已定（2026-10-09 新增 D-9.6～D-9.8：macOS 最低 14、macOS 不做推播、CI 暫不涵蓋 macOS；原五項：Web 採 W-B 精簡版、macOS 採 M-B 原生、深層連結以內建 `onGenerateRoute` 實作（不導入 `go_router`）、首版無廣告、升級 Blaze）；未排入 Roadmap，待轉為實作計畫
> **產出方式**：直接檢視 `main` @ `355e3e7` 的 `lib/`、`pubspec.yaml`、`ios/`、`.github/workflows/`，並以 `.dart_tool/package_config.json` 解析每個相依套件 `pubspec.yaml` 宣告的 `flutter.plugin.platforms`（非憑記憶）。

## 9.1 Linus 式前置三問

1. **這是真問題嗎？** —— **目前沒有證據**。本 App 是「以定位為核心、在路上找餐廳」的行動產品，文件與 Analytics 皆無「使用者想在桌面/瀏覽器用」的需求紀錄。唯一有實際場景的是**分享連結**（F-2.2 共編地圖 URL、店家詳情分享）——收到連結的人未必裝了 App，這時需要一個可在瀏覽器打開的頁面。
2. **有更簡單的方法嗎？** —— **有，且差距一個量級**：
   - macOS：iOS App 可直接以「iPhone／iPad App 在 Apple Silicon Mac 上執行」上架（App Store Connect 勾選即可），**零程式碼**。本專案 `TARGETED_DEVICE_FAMILY = "1,2"`（已支援 iPad），具備條件。
   - Web：若需求只是「分享連結打得開」，一個靜態落地頁（店名、地址、評分、開 App／下載 App 按鈕）即可，不需要把整個 Flutter App 編成 Web。
3. **會破壞什麼嗎？** —— 原生 macOS／Flutter Web target 本身不破壞行動版，但**現有程式碼有 5 處 `dart:io` 的 `Platform.isX` 與 1 處未受保護的 AdMob 初始化，在 Web 上會直接崩潰**（見 §9.3），任何共用程式碼的改動都必須以行動版零回歸為前提。

**【核心判斷】**
- ✅ **值得做（不論是否擴平台）**：§9.5 的「共用前置清理」—— 它們本身就是既有 P0／技術債，擴平台只是讓它們從「該做」變成「必做」。
- ✅ **值得做（低成本）**：macOS 先走 iOS-on-Mac。
- ⏸ **暫不做，待需求證據**：原生 macOS target、完整功能的 Flutter Web。
- 🔴 **硬性前置**：任何形式的 Web 版在 **P0「Server-side Broker」完成前不可上線**（見 §9.3-1，這不是建議，是 Yelp 的技術限制）。

## 9.2 相依套件平台支援矩陣（實查）

以各套件 `pubspec.yaml` 的 `flutter.plugin.platforms` 為準：

| 套件 | 版本 | macOS | Web | 本專案用途（實查使用點） | 擴平台影響 |
| :--- | :--- | :---: | :---: | :--- | :--- |
| `google_maps_flutter` | 2.18.1 | ❌ | ✅ | 首頁地圖模式 `map_widget.dart` | **macOS 無原生地圖**；Web 需 Maps JS API key |
| `google_mobile_ads` | 9.1.0 | ❌ | ❌ | Banner／插頁／開屏廣告（`component/ad/` 共 7 檔 + `main.dart`） | **兩平台皆無廣告收益** |
| `local_auth` | 3.0.2 | ✅ | ❌ | 生物辨識登入 `biometric_sign_in_manager.dart:23` | Web 須隱藏此功能 |
| `fluttertoast` | 9.1.0 | ❌ | ✅ | `sign_in_page.dart:62,66,72`、`restaurant_detail_page.dart:115` | macOS 無實作。✅ 已隨 UI-9.2 移除（2026-10-18） |
| `flutter_inappwebview` | 6.1.5 | ✅ | ✅ | **僅用 `ChromeSafariBrowser`**（`restaurant_comment_cell.dart:14`），該 API 只有 Android／iOS 實作 | 兩平台都開不了評論連結 |
| `image_picker` | 1.2.3 | ✅ | ✅ | Menu Vision 選圖 | macOS **不支援相機來源**，只能選檔 |
| `firebase_ai` | 4.0.0 | ✅ | ✅（純 Dart） | Menu Vision／AI Foodie | 頂層 `platforms` 宣告含 web；`live_session.dart` 引用 `web_socket_channel/io.dart`，本專案未用 Live API，需以 `flutter build web` 實測確認不影響編譯 |
| `firebase_messaging` | 16.7.0 | ✅ | ✅ | FCM 推播 | macOS 需 APNs entitlement；Web 需 Service Worker + VAPID key |
| `flutter_local_notifications` | 22.3.1 | ✅ | ✅ | 前景推播顯示 | — |
| `google_sign_in` | 6.3.0 | ✅ | ✅ | `google_sign_in_manager.dart:19` 用 `GoogleSignIn().signIn()` 取 `idToken` | **Web 版 `signIn()` 走 GIS，不保證回傳 `idToken`**，現行流程需改 `FirebaseAuth.signInWithPopup` |
| `sign_in_with_apple` | 8.2.0 | ✅ | ✅ | `apple_sign_in_manager.dart:73` | Web 需 Service ID 與 redirect URI |
| `flutter_facebook_auth` | 7.2.0 | ✅ | ✅ | `facebook_sign_in_manager.dart:35` | Web／macOS 需 `webAndDesktopInitialize` 設定 App ID |
| `geolocator` | 14.0.3 | ✅ | ✅ | 定位 | macOS 需 location entitlement；Web 需 HTTPS |
| Firebase 其餘（core／auth／firestore／app_check／remote_config／analytics） | — | ✅ | ✅ | — | 需在 Firebase 專案註冊 macOS／Web App |
| `url_launcher`、`shared_preferences`、`package_info_plus` | — | ✅ | ✅ | — | 無影響 |
| `flutter_platform_widgets` | 10.0.1 | 純 Dart | 純 Dart | `PlatformApp` | 預設 `PlatformStyleData`：**macOS → Cupertino、Web → Material（含 iPhone Safari）** |
| `camera` | 0.12.1 | ❌ | ✅ | **零使用**（`lib/` 無 import） | ✅ **已隨 E-9.1 移除（2026-11-30，PR #193）** |
| `sqflite` | 2.4.4 | ✅ | ❌ | **零使用**（`lib/`、`test/` 無 import） | ✅ **已隨 E-9.1 移除（2026-11-30，PR #193）** |
| `path_provider`、`firebase_storage` | — | — | — | **零直接使用**（`lib/` 無 import） | ✅ **已隨 E-9.1 自 `pubspec.yaml` 移除（2026-11-30，PR #193）**：`firebase_storage` 連帶從 `pubspec.lock` 移除，`path_provider` 轉為 `transitive` 保留 |

> **洞察**：所有相依中，真正卡住擴平台的只有 **地圖（macOS）**、**廣告（兩者）**、**生物辨識（Web）** 三項功能缺口；其餘是「設定工作」而非「重寫工作」。另有 **4 個零使用的相依**與 **1 個只為了一個 API 而引入的 WebView 大套件**——這些是現成可刪的相容面。

## 9.3 🔴 阻擋級問題（不處理就無法運作）

1. **Yelp Fusion API 不支援 CORS —— Web 版無法直接呼叫** 🔴
   - Yelp 刻意不回 `Access-Control-Allow-Origin`，目的正是阻止前端直連並把 API Key 放在瀏覽器（[Yelp/yelp-fusion#579](https://github.com/Yelp/yelp-fusion/issues/579)、[#625](https://github.com/Yelp/yelp-fusion/issues/625)）。
   - 現行 `api_clz.dart:62` 由 client 直接帶 `Authorization` 呼叫 Yelp。在瀏覽器中 **每一個 Yelp 請求都會被 CORS 擋下**，首頁列表、詳情、評論全部空白。
   - 即使用 CORS proxy 繞過，Remote Config 下發的 `yelp_api_auth_token` 在瀏覽器 DevTools 一眼可見，外洩面從「需逆向 APK」降為「按 F12」。
   - **結論：Web 版的硬性前置是 P0「Server-side Broker」**（例：Cloud Functions 代理 Yelp，金鑰只存在伺服器）。擴 Web 讓這個既有 P0 從「安全債」變成「功能阻擋」。
   - **為什麼 Broker 能解**：CORS 是**瀏覽器**強制的檢查，只管「網頁跨網域呼叫」；伺服器對伺服器的呼叫不經瀏覽器、沒有 CORS。資料流改為 `瀏覽器 → 自家 Broker → Yelp` 後，瀏覽器只跟自家後端講話——以 Firebase Hosting rewrite 讓 Broker 與網頁同網域時，連 CORS 設定都不需要。
   - **CORS 不是方案選擇的判準**：W-A／W-B／W-C（§9.7）都要取 Yelp 資料，三者**同樣**以 Broker 為前置；區分三者的仍是 D-9.1（Web 要做到什麼程度）。
   - **App 端改動面小**：Yelp 呼叫全集中在 `lib/api/api_clz.dart`，實際使用 3 個 endpoint（`/v3/businesses/search`、`/v3/businesses/{id}`、`/v3/businesses/{id}/reviews`）。Broker 若原路徑轉發，client 只需改 `Constants.baseUrl`（`constants.dart:30`）並移除 `api_clz.dart:62` 的 `Authorization` header。**建議行動版一併改走 Broker**：全平台單一路徑，消滅「Web 走 Broker、App 直連」的特殊情況，同時完成既有 P0。
   - **順帶清理**：`api_clz.dart:19` 的 `@POST('/oauth2/token')` `fetchToken` 為 Yelp 已廢棄的舊認證流程，全 `lib/`、`test/` **零呼叫**，做 Broker 時一併刪除。
   - **另一個獨立的 CORS 問題**：店家照片（Yelp CDN）與靜態地圖屬**圖片**載入，是否可顯示取決於該 CDN 是否回 CORS header（待實測，見 §9.4.2「圖片跨域」），與 API 的 CORS 無關、Broker 也不處理它。
   - **成本前置**：Cloud Functions 需 Firebase Blaze 方案（D-9.5）。

2. **`dart:io` 的 `Platform.isX` 在 Web 上直接拋例外**（5 處） ✅ **已完成**（A-9.1，2026-10-08 合併）：實際 6 處全數移除，`lib/` 不再使用 `dart:io` 的 `Platform`。`Utils.isLocaleZh()` 因零呼叫改為直接刪除，未改用 `PlatformDispatcher`；Apple 登入改為 iOS 與 macOS 皆顯示，並以 `debugDefaultTargetPlatformOverride` 補上平台測試
   - `features/utils/utils.dart:73` `Platform.localeName`
   - `manager/fcm_manager.dart:109` `Platform.isIOS`
   - `flow/signinup/view/third_party_sign_in_widget.dart:33` `Platform.isIOS`（連帶 macOS 上 Apple 登入按鈕不會出現，但 macOS 其實支援）
   - `component/ad/banner_ad_state.dart:12`、`interstitial_ad_state.dart:9`、`app_open_ad_state.dart:11`
   - 修法都是一行：改用 `defaultTargetPlatform` / `kIsWeb`（`foundation.dart`，全平台可用），`localeName` 改 `PlatformDispatcher.instance.locale`（`main.dart` 載入 `S` 時已用此寫法）。

3. **AdMob 初始化未受保護**：`main.dart:32` `MobileAds.instance.initialize()` 位於 `try` 之外，且結果被 `BannerADState` 持有等待；在 macOS／Web 會得到 `MissingPluginException`。

4. ~~**`firebase_options.dart` 對 Web（`:20`）與 macOS（`:31`）直接 `throw UnsupportedError`**~~ ✅ **2026-10-08 已解（PR #138）**：`flutterfire configure` 已註冊獨立的 macOS app（bundle id `com.yomi.find-restaurant.macos`），Web options 亦一併產生，兩平台皆回傳設定不再 throw。**仍未解**：Web 的 App Check 須改掛 Fraud Defense（reCAPTCHA Enterprise）才可用，見 A-9.3b。

## 9.4 平台特定調整清單

### 9.4.1 共用（macOS 與 Web 都需要）

| 領域 | 現況（實查） | 調整 |
| :--- | :--- | :--- |
| 版面 | 全為手機直式設計；無任何 `LayoutBuilder`；9 檔用 `MediaQuery`（2026-11-15 實查程式碼呼叫 9 檔、含註解共 10 檔；原記 7 檔）；iOS 鎖直向 | 設定內容最大寬度；寬螢幕改雙欄（列表＋地圖／詳情）；`DrawerWidget` 在寬螢幕改 `NavigationRail`。✅ 已完成（UI-9.3，2026-12-19，PR #203）：視窗寬 ≥ 840 時主頁改 `MainNavRail`，主頁／收藏／探店筆記／美食地圖改 `MasterDetailLayout` 雙欄；內容最大寬度經決議不做，僅設定、篩選、登入頁內容置中限寬 |
| BottomSheet | Menu Vision、AI Foodie 以 `DraggableScrollableSheet` 呈現 | 寬螢幕改 Dialog 或側邊面板，避免在 27 吋螢幕底部拉出整片 sheet。✅ 已完成（UI-9.3，2026-12-19，PR #203）：6 個 sheet 經 `showAdaptiveSheet` 於寬 ≥ 840 改置中 Dialog（寬 640），詳情頁導航選單亦改 Dialog |
| 輸入 | 地圖卡片列為 `PageView`（`map_widget.dart:36,180`） | **Flutter 桌面／Web 預設不允許滑鼠拖曳捲動**，需以 `ScrollBehavior.dragDevices` 加入 mouse，或補左右箭頭按鈕。✅ 已以 `dragDevices` 加入 mouse 完成（UI-9.4，2026-10-18） |
| 回饋訊息 | `fluttertoast`（macOS 無實作） | 改 `SnackBar`。⚠️ macOS 走 `CupertinoApp` 分支，**不會自帶 `ScaffoldMessenger`**，需在 `PlatformApp.builder` 補一層。✅ 已完成（UI-9.2，2026-10-18） |
| 外部連結 | `ChromeSafariBrowser` 僅 Android／iOS | 改 `url_launcher` 的 `LaunchMode.inAppBrowserView`（Android Custom Tabs／iOS SFSafariViewController 行為相同），**可一併移除 `flutter_inappwebview`** |
| 能力閘門 | 廣告、生物辨識、推播散落各處，無平台判斷 | 見 §9.6 A-9.2：以「不支援就不註冊／不顯示」處理，而非在每個呼叫點加 `if` |
| App Check | `main.dart:48,53` 只帶 `providerApple`／`providerAndroid` | Web 需 `providerWeb`，但**須用 Fraud Defense（reCAPTCHA Enterprise）**：`ReCaptchaEnterpriseProvider(siteKey)`／debug 用 `WebDebugProvider()`。不採 classic `ReCaptchaV3Provider`（見 A-9.3b）。macOS 目前沿用 `providerApple`（release 分支 `2e2d0ac` 已改 `AppleAppAttestProvider`）。**2026-10-08 實查 `firebase_app_check` 0.4.8 原始碼**：`FirebaseAppCheckPlugin.swift:366-369` 在 macOS 14 以下會把 `AppleAppAttestProvider` **靜默換成 Debug provider**（release 也一樣），而專案 deployment target 當時是 macOS 12（2026-10-09 已上修至 14，見 D-9.6）；同檔註解也指出 macOS 14 以上 App Attest「常常不支援」。結論：macOS 不能沿用 App Attest，處置見 A-9.2 |

### 9.4.2 Web 專屬

| 項目 | 說明 |
| :--- | :--- |
| **路由與重新整理** | 3 處以 `ModalRoute.of(context)!.settings.arguments` 強轉取參數（`restaurant_detail_page.dart:34`、`photo_viewer.dart:25`、`filter_page.dart:40`；`note_detail_page.dart:33` 與 `main_page.dart:252` 已用 `?.`；2026-11-15 實查更新）。瀏覽器**重新整理或直接開網址時 arguments 為 null → 強轉崩潰**。要支援分享連結（`/restaurant/<id>`），網址只能承載 `id`，但詳情頁目前依賴列表頁在記憶體中傳入的整個 `Tuple2<RestaurantEntity, dynamic>`（`restaurant_detail_page.dart:32-37`：頁首店名／圖片與 `_summaryInfo.favor` 收藏狀態皆取自它）。**真正的工作是讓詳情頁只憑 `id` 自足渲染**；路由解析本身以內建 `onGenerateRoute` 拆 `/restaurant/<id>` 即可（見 A-9.4）。其餘頁面（`photo_viewer`、`filter`）缺參數時導回首頁 |
| **圖片跨域** | 店家照片（Yelp CDN）與靜態地圖（`restaurant_detail_bloc.dart:30` 產生 URL）皆以 `FadeInImage.assetNetwork` 載入。CanvasKit／skwasm 渲染器讀取跨域圖片需對方回 CORS header；未回則需改用 `<img>` 元素策略（`NetworkImage` 的 `webHtmlElementStrategy`）。**兩個來源是否回 CORS header 待實測** |
| **Google 登入** | 現行 `GoogleSignIn().signIn()` → `idToken` → `signInWithCredential`；Web 改 `FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider())`，Apple／Facebook 同理可統一走 Firebase popup |
| **推播** | 需 `web/firebase-messaging-sw.js`、VAPID key、瀏覽器授權；iOS Safari 僅限加入主畫面的 PWA 才能收推播 |
| **地圖** | `web/index.html` 載入 Maps JS API，key 為公開值，須以 HTTP referrer 限制 |
| **首次載入** | CanvasKit／wasm 需下載渲染引擎，首屏明顯慢於原生；`--wasm` 需所有套件相容 `dart:js_interop`，以編譯閘門確認 |
| **AI 配額** | 瀏覽器端最容易被腳本濫用 Gemini 配額，App Check（reCAPTCHA）**須在 Console 開啟 enforcement**，不只是 activate |
| **部署** | Firebase Hosting（與 Broker 的 Cloud Functions 同專案，rewrite 同網域可免 CORS） |

### 9.4.3 macOS 原生 target 專屬（若選 §9.7 方案 M-B）

| 項目 | 說明 |
| :--- | :--- |
| **Sandbox entitlements** | `com.apple.security.network.client`（**缺這個所有 HTTP 請求都會失敗**，最常見的踩雷點）、`keychain-access-groups`（Firebase Auth 存 token；**sandbox 下缺它登入會報 `keychain-error`，且此 entitlement 需真實簽章**，ad-hoc 簽不出，故併入 E-9.4a）、`personal-information.location`、`files.user-selected.read-only`（選圖）、~~`aps-environment`（推播）~~（不採用：macOS 不做推播，見 D-9.7）、Sign in with Apple capability |
| **地圖替代** | 無原生 Google Maps。最省：**重用既有 Static Map 縮圖（`GoogleApiUtil.createStaticMapUrl`）＋ 以 `url_launcher` 開 Apple Maps／Google Maps**，隱藏地圖模式切換 |
| **Menu Vision** | 隱藏相機來源，只留「選擇檔案」 |
| **部署目標與建置** | deployment target 上修至 **macOS 14**（見 D-9.6）✅ **已完成**（2026-10-09）；沿用 iOS 的 SPM 混合模式 |
| **視窗** | 在 `MainFlutterWindow.swift` 設最小視窗尺寸，避免縮到版面崩壞（不需引入 `window_manager` 套件） |
| **發布** | Mac App Store（強制 sandbox）或 Developer ID 簽章 + notarization；`release.yml` 已跑在 `macos-15`；CI 暫不涵蓋 macOS，發布先採手動（見 D-9.8） |

## 9.5 共用前置清理（不論是否擴平台都應做）

這些項目**本身就有價值**，擴平台只是讓它們變成必做：

| 編號 | 項目 | Effort | 理由 |
| :--- | :--- | :---: | :--- |
| **E-9.1** | 移除 4 個零使用相依：`camera`、`sqflite`、`path_provider`、`firebase_storage` ✅ **已完成**（2026-11-30，Issue #192 / PR #193）：自 `pubspec.yaml` 移除 4 項直接相依並以 `flutter pub get` 同步 `pubspec.lock`（`camera`、`sqflite`、`firebase_storage` 及其平台子套件已自鎖定檔移除，`path_provider` 降為 `transitive`；保留 `image_picker` 原生相機權限與 `firebase_options.dart` `storageBucket`） | 0.1d | 縮小建置相容面與 App 體積；`sqflite` 還誤導文件（§1.1 記為「本地快取」） |
| **UI-9.1** | `ChromeSafariBrowser` 改 `url_launcher` inAppBrowserView，移除 `flutter_inappwebview` ✅ **已完成**（2026-10-12，併入 A-9.6：macOS 詳情頁因 `ChromeSafariBrowser` 無實作而出錯；`url_launcher` 下限提至 `^6.2.0`；macOS 忽略 mode、改由預設瀏覽器開啟） | 0.2d | 一個 API 養一個大型 WebView 套件；行動版行為不變 |
| **A-9.1** | 5 處 `dart:io` `Platform.isX` 改 `defaultTargetPlatform`／`PlatformDispatcher` ✅ **已完成**（2026-10-08，實際 6 處；`isLocaleZh()` 改為刪除） | 0.1d | 一行一處，行動版語意不變；順帶讓 macOS 顯示 Apple 登入 |
| **E-9.2** | CI 加 `flutter build web` 編譯閘門（ubuntu runner，成本低）；**不含 `build macos`**（見 D-9.8） | 0.2d | 有它才能**機械性**防止下一個 `dart:io` 滲入共用程式碼；比文件規則可靠（Guide → Sensor） |
| **P0（既有）** | Server-side Broker | 既有估計 | Web 的硬性前置（§9.3-1） |

## 9.6 平台擴展本體（決策後才動工）

| 編號 | 項目 | 平台 | Effort（粗估） | 依賴 |
| :--- | :--- | :---: | :---: | :--- |
| **A-9.2** | 平台能力閘門：不支援的平台不初始化 AdMob 與推播（FCM）、不顯示廣告位／生物辨識／地圖模式；集中於**一處**判斷，呼叫點只讀結果。另含 **macOS 的 App Check provider**：改用 `AppleAppAttestWithDeviceCheckFallbackProvider`（不支援 App Attest 時退回 DeviceCheck），或僅 macOS 用 `AppleDeviceCheckProvider`；兩者都需先在 Firebase Console 登記 DeviceCheck 金鑰（PR #138 review 移入）。2026-10-09 決議採前者（見 D-9.6）。⚠️ 推論未實測：DeviceCheck／App Attest token 綁開發者 Team，macOS 目前為 ad-hoc 簽章，執行期驗證可能要等 E-9.4a。✅ **已完成**（2026-10-09）：實作為 `lib/features/utils/platform_capabilities.dart` 的 `platformCapabilities()`，回傳 `ads`／`pushNotifications`／`mapMode` 三項，僅原生 Android／iOS 為 true（macOS、Web 及其他平台一律關閉）；release 的 `providerApple` 於 macOS 改用 fallback provider，iOS 維持 App Attest。與提案落差：**生物辨識未納入閘門**（實查無任何 UI 入口）；Web 啟動期仍會經 `SignInManager` 觸發生物辨識查詢，留給 Web 線處理 | 兩者 | 0.5d | A-9.1 |
| **A-9.3** | `flutterfire configure` 註冊 **macOS** App，重新產生 `firebase_options.dart`（`flutter create --platforms=macos .` 先產生 target）；App Check 的 macOS provider 選擇見 A-9.2，本項不改程式碼。✅ **已完成**（2026-10-22 實查回寫）：`firebase.json` 已含 macOS 平台設定，`lib/app/firebase_options.dart:76` 已產生 `macos` 的 `FirebaseOptions` | macOS | 0.3d | — |
| **A-9.3b** | **Web 的 Firebase 註冊與 App Check**：註冊 Web App、App Check 改掛 **Fraud Defense（reCAPTCHA Enterprise）**。**採 Enterprise、不採 classic v3**：官方文件仍列 v3 provider，但明言新整合應採 Enterprise；2026-10-07 使用者回報「傳統版 reCAPTCHA 已淘汰，請改用 Google Cloud Fraud Defense」（reCAPTCHA 已併入 Fraud Defense）。程式碼用 `ReCaptchaEnterpriseProvider(siteKey)`（release）／`WebDebugProvider()`（debug），兩者皆**非 `const` 建構式**；`firebase_app_check ^0.4.7`（實裝 0.4.8）已內建三個 web provider，**無須升版**。**不需 Blaze**：Spark 可用 Enterprise，僅限 0.1／0.3／0.7／0.9 四個分數級距，連結 Cloud Billing 才開放全部 11 級；超出免費額度的 assessment 計費（2026-10-08 依官方 enterprise-provider 文件更正，原記「Blaze 為硬前置」有誤）。🟡 **部分完成**（2026-10-22 實查）：Web App 已註冊（`firebase.json` 含 web 設定、`lib/app/firebase_options.dart:65` 已產生 `web` 的 `FirebaseOptions`）；剩 App Check 的 web provider，`lib/` 尚無 `ReCaptchaEnterpriseProvider` | Web | 0.3d | — |
| **UI-9.2** | `fluttertoast` → `SnackBar`（含 `CupertinoApp` 分支補 `ScaffoldMessenger`）。✅ **已完成**（2026-10-18，PR #153）：新增 `BuildContext.showAppSnackBar`（`SnackBarExtension`，2026-12-19 已併入 `BuildContextExtension`；先 `hideCurrentSnackBar` 再顯示、查無 messenger 時安全略過、鍵盤開啟時改 floating 並上移到鍵盤上方），`main.dart` 的 `appRootBuilder` 注入 `ScaffoldMessenger` 與透明根 `Scaffold`（`resizeToAvoidBottomInset: false`），登入／註冊／失敗與收藏共 4 處提示遷移，移除 `fluttertoast`。與提案落差：`ScaffoldMessenger` 兩個分支一律注入（Android 與 `MaterialApp` 自帶的那層重疊，實際生效的是內層），並多補透明根 `Scaffold`，因為 Cupertino 頁面沒有 Material `Scaffold` 可承載 SnackBar | 兩者 | 0.3d | — |
| **UI-9.3** | 響應式版面：最大寬度、寬螢幕雙欄、`NavigationRail`、Sheet → Dialog。✅ **已完成**（2026-12-19，Issue #202 / PR #203）：以視窗寬 ≥ 840（`ThemeSize.size840`，經 `BuildContext.isExpandedWidth` 判斷）為唯一斷點、不分平台，< 840 維持現狀；expanded 時主頁 `DrawerWidget` 改 `MainNavRail`（共用 `mainNavItems`），主頁／收藏／探店筆記／美食地圖以 `MasterDetailLayout` 改雙欄（詳情內嵌右欄），6 個 sheet 經 `showAdaptiveSheet` 改置中 Dialog（寬 640）、詳情頁導航選單改 Dialog，地圖卡片比例改由 `mapCarouselFraction` 依寬度計算。與提案落差：**不設內容最大寬度**（兩側留白與 `PhotoViewer` 黑邊不佳），僅 `SettingsPage`／`FilterPage`／`SignInPage` 內容置中限寬、底色延伸 | 兩者 | 2–3d *（2026-11-15 實查已擴至 9 檔 `MediaQuery` 程式碼呼叫且含新頁面，實際工期風險高於原估）* | — |
| **UI-9.4** | 桌面輸入：`ScrollBehavior` 滑鼠拖曳、hover 狀態、AI 對話 Enter 送出。✅ **已完成**（2026-10-18，PR #151）：新增 `AppScrollBehavior`（沿用預設 `dragDevices` 再加 mouse，保留 Voice Access 用的 `unknown`），由 `appRootBuilder` 的 `ScrollConfiguration` 注入，Material／Cupertino 兩分支皆生效；主頁列表與地圖卡片由 `GestureDetector` 改 `InkWell`，取得 hover 高亮與手型游標；AI 對話輸入欄以 Enter／numpadEnter 送出（IME 組字中或載入中不送出），改為 1–4 行多行輸入，Windows 的 IME 動作為換行。與提案落差：iOS／macOS 改用 Material 系的 behavior，macOS 的捲軸由 `CupertinoScrollbar` 變為 Material `Scrollbar` | 兩者 | 0.5d | — |
| **A-9.4** | 深層連結：①詳情頁改為只憑 `id` 自足渲染（頁首取自詳情 API 回應、收藏狀態向收藏資料查詢，不再依賴傳入的 `RestaurantEntity`）；②`PlatformApp` 加 `onGenerateRoute` 解析 `/restaurant/<id>`；③其餘強轉 arguments 處缺參數導回首頁。**不導入 `go_router`**：現有 `routesTable` 與 10 處 `pushNamed` 不需改動 | 兩者（深層連結主要服務 Web） | 1–1.5d（主要成本在①） | D-9.3 |
| **A-9.5** | 第三方登入改 Firebase popup 流程 | Web | 1d | A-9.3b |
| **E-9.3** | Firebase Hosting 部署 workflow、Service Worker、Maps JS key。🟡 **部分完成**（2026-11-23，Issue #190 / PR #191）：已先行以獨立 `website/`（Astro 7 雙語靜態產品展示官網）與 `.github/workflows/website.yml`（綁定 `findrestaurant-c80ea`、`website/firebase.json` 與 `FIREBASE_SERVICE_ACCOUNT_JSON` secret）完成 Firebase Hosting 靜態官網與自動化部署管線；Flutter Web App（W-B）之 Service Worker 與 Maps JS key 仍待 Broker 完成後進行 | Web | 1d | Broker、A-9.3b |
| **A-9.6** | macOS entitlements、地圖降級為靜態圖＋外部導航、選圖只留檔案、Google 登入補 macOS OAuth client 與 `CFBundleURLTypes` URL scheme（PR #138 review 移入）。✅ **已完成**（2026-10-12）：`platformCapabilities()` 新增 `camera`（僅原生 Android／iOS 為 true），Menu Vision 無相機能力時只留選檔入口；Google 登入補 `GIDClientID` 與 `CFBundleURLTypes`；`MainFlutterWindow.swift` 設最小內容尺寸 360×640。與提案落差：**地圖未改動**（靜態圖＋外部導航既有、地圖模式已由 A-9.2 隱藏）；原屬 E-9.4a 的 `DEVELOPMENT_TEAM`（Release／Profile）與 `keychain-access-groups`（三個 configuration）因登入實測需要提前完成；另併入 UI-9.1 | macOS | 1–1.5d | A-9.2 |
| **E-9.4a** | macOS 本機開發簽章：`DEVELOPMENT_TEAM`、Keychain Sharing（`keychain-access-groups`）、Sign in with Apple capability——**完成前 macOS 的 Firebase Auth 登入不可用**；完成後可實測登入、App Check、Apple 登入。CI 不建 macOS（D-9.8），不受 runner 無簽章身分限制，可視需要提前。✅ **已完成**（2026-10-16）：`DEVELOPMENT_TEAM` 與 `keychain-access-groups` 隨 A-9.6 於 2026-10-12 補上，macOS Google 登入實測可用；Sign in with Apple capability 補於三個 configuration 的 entitlements（`com.apple.developer.applesignin`）與 `project.pbxproj` 的 `SystemCapabilities`，Developer Portal 端 App ID 已啟用。與提案落差：Debug／Release 建置與既有測試通過，但 Apple 登入不再回報 `AuthorizationError 1000` 的執行期實測尚無紀錄 | macOS | 兩段合計沿用原估 1d | A-9.3 |
| **E-9.4b** | macOS 發布：Developer ID 簽章 + notarization 或 Mac App Store，先手動；CI 上傳暫不做（D-9.8）。⚠️ Developer ID 版不支援 Sign in with Apple，DMG 版暫隱藏 Apple 登入，後續方向見 D-9.9。✅ **已完成**（2026-10-17，PR #149）：Developer ID 路徑實作為 `scripts/release_macos.sh`（建置、深度簽章＋Hardened Runtime、內嵌並驗證 Developer ID profile、DMG／ZIP、`notarytool` 公證、staple、`spctl`），實機完整跑通公證；操作手冊為 `docs/manuals/macos-release-guide.md`。Mac App Store 路徑僅提供 `ExportOptions-AppStore.plist` 與手冊步驟，未實測。與提案落差：`platformCapabilities()` 新增 `appleSignIn`，以 `--dart-define=DEVELOPER_ID_BUILD=true` 於 DMG 版隱藏 Apple 登入，簽章前移除 `applesignin` entitlement | macOS | （同上） | A-9.6、E-9.4a |

> ⚠️ **effort 估計偏差提醒**（沿用本文件 C-1／C-2 教訓）：UI-9.3 響應式版面是最可能低估的項目——動到的不是「新寫幾個 layout」，而是**每個頁面既有的寬度假設**（`MediaQuery` 9 檔程式碼呼叫〔2026-11-15 實查，含 `main.dart` 註解共 10 檔；原記 7 檔，且後續新增頁面亦須納入評估〕、固定寬 `230`／`260` 的 AI 卡片、`viewportFraction: 0.85`）。動工前先 grep 盤點使用點。

## 9.7 方案比較

### macOS

| 方案 | 內容 | Effort | 取捨 |
| :--- | :--- | :---: | :--- |
| **M-A（建議先做）** | iOS App 以「Designed for iPad」上架 Apple Silicon Mac | 極低（App Store Connect 設定 + 實機驗證） | ✅ 零程式碼、地圖／生物辨識／相機走 iOS 實作照常運作<br>❌ 不支援 Intel Mac；視窗為 iPad 直式比例；AdMob 在 Mac 上是否正常投放**待驗證**；非原生 Mac 操作手感 |
| **M-B** | Flutter 原生 macOS target | 高（§9.4.3 + §9.6 macOS 項） | ✅ 可調整視窗、原生選單、Intel 支援<br>❌ 無 Google 地圖、無廣告、須維護第二套 entitlements／簽章／CI |

### Web

| 方案 | 內容 | Effort | 取捨 |
| :--- | :--- | :---: | :--- |
| **W-A** | 完整功能 Flutter Web | 最高 | 須完成 Broker、登入重寫、路由重構、推播、響應式；無廣告收益；首屏慢 |
| **W-B（若確定要 Web，建議此案）** | 精簡 Flutter Web：瀏覽、搜尋、詳情、收藏、分享連結；**不含**廣告、生物辨識、推播 | 中 | 共用程式碼最多；Broker 仍為硬性前置 |
| **W-C（若需求只是分享）** | 非 Flutter 的靜態分享落地頁（Firebase Hosting + Cloud Function 取店家摘要），導流開 App／下載 | 低 | 首屏快、可被搜尋引擎索引、與 F-2.2 共編地圖 URL 需求直接對應；但不是「網頁版 App」 |

**建議路徑**：先做 §9.5 共用前置（本身就該做）→ macOS 走 M-A 取得低成本曝光 → 以 Analytics 觀察 Mac 使用量與分享連結需求 → 有證據再決定 M-B／W-B／W-C。**不要在沒有需求證據時同時開兩個新平台**——那會讓每個功能的實作與驗證成本乘以 2～3。

> **📌 2026-09-30 決議（見 §9.8）**：採 **W-B + M-B**，兩平台同時擴展，上述「先 M-A 再觀察」的建議路徑不採用。已知代價：每個後續功能的驗證面由 2 平台擴為 4 平台，須由 E-9.2（CI 編譯閘門）擴充為 `build web` + `build macos` 兩道機械檢查來承擔。**2026-10-09 修正**：CI 暫不涵蓋 macOS（D-9.8），macOS 改由每個相關 PR 以本機 `flutter build macos` 驗收；代價是與 macOS 無關的 PR 弄壞 macOS 時不會即時發現。
>
> **建議動工順序**（2026-10-09 依 D-9.6～D-9.8 拆為兩條線）：
> - **macOS 線**：
>   1. E-9.1、UI-9.1，deployment target 上修至 14（E-9.1 ✅ 2026-11-30 隨 PR #193 完成；UI-9.1 ✅ 2026-10-12 隨 A-9.6 完成；✅ 上修已完成，2026-10-09）
>   2. A-9.2 能力閘門（macOS 關 AdMob／推播／生物辨識／地圖模式；App Check 改 fallback provider）（✅ 已完成，2026-10-09；生物辨識因無 UI 入口未納入）
>   3. A-9.6 macOS 適配 ＋ UI-9.2、UI-9.4——先讓 macOS 上直接壞掉的功能可用（A-9.6 ✅ 已完成，2026-10-12；UI-9.2 ✅ 2026-10-18；UI-9.4 ✅ 2026-10-18）
>   4. E-9.4a 本機開發簽章（可視需要提前）→ 實測登入、App Check、Apple 登入；之後 E-9.4b 手動發布（E-9.4a ✅ 2026-10-16；E-9.4b ✅ 2026-10-17，Developer ID 路徑）
>   5. UI-9.3 響應式版面（最大項、純版面，最後做；Web 共用）（✅ 2026-12-19，PR #203）
> - **Web 線**（原順序不變）：§9.5 前置（含 E-9.2 `build web`）＋升級 Blaze 並完成 Broker → A-9.3b（無 Blaze 依賴，可獨立進行；Web 上線仍以 Broker 為硬前置）→ A-9.4 深層連結 → UI-9.2／9.3／9.4 → A-9.5、E-9.3

## 9.8 待決策事項

| # | 問題 | 影響 |
| :--- | :--- | :--- |
| **D-9.1** | Web 的目的是什麼？「完整網頁版 App」還是「分享連結打得開」？ | 決定 W-A／W-B／W-C，工作量相差一個量級。✅ **2026-09-30 決議：採 W-B 精簡版**（瀏覽、搜尋、詳情、收藏、分享；不含廣告、生物辨識、推播），Broker 為硬性前置 |
| **D-9.2** | macOS 是否接受 iOS-on-Mac（M-A）的限制（僅 Apple Silicon、iPad 視窗）？ | 決定是否需要 M-B。✅ **2026-09-30 決議：採 M-B 原生 macOS target**（接受無 Google 地圖——降級為靜態圖＋外部導航、無 AdMob，需維護 entitlements／簽章／CI；§9.4.3 與 §9.6 的 macOS 項目轉為必做） |
| **D-9.3** | Web 是否需要深層連結（直接開 `/restaurant/<id>`）？ | 決定 A-9.4 是簡單容錯還是導入 `go_router`。✅ **2026-09-30 決議：需要深層連結，但不導入 `go_router`**（同日修正，原決議為導入 `go_router`）。修正理由：實查發現瓶頸不在路由套件，而在詳情頁依賴記憶體傳入的 `RestaurantEntity`——不論用哪種路由都得先讓詳情頁只憑 id 渲染；路由解析以內建 `onGenerateRoute` 即可，免新增相依、免改寫 `routesTable` 與 10 處 `pushNamed`。日後若需要路由守衛或巢狀路由再評估 `go_router` |
| **D-9.4** | 桌面／Web 無 AdMob，是否接受無廣告收益，或評估 AdSense（`google_adsense` 套件）？ | Web 營收模式。✅ **2026-09-30 決議：首版接受無廣告**，macOS／Web 由 A-9.2 能力閘門關閉廣告初始化與廣告位；有流量數據後再評估 AdSense |
| **D-9.5** | Broker（Cloud Functions）需 Firebase Blaze 方案，目前計費方案是否允許？ | Web 的硬性前置能否落地。✅ **2026-09-30 確認：目前為 Spark，可升級 Blaze**——升級後以 Cloud Functions 做 Broker、Firebase Hosting rewrite 同網域部署；升級時須同步設定預算警示，避免 Broker 或 Gemini 被濫用時帳單失控 |
| **D-9.6** | macOS 最低支援版本？ | 決定 App Check provider 與可觸及使用者。✅ **2026-10-09 決議：上修至 macOS 14**（`MACOSX_DEPLOYMENT_TARGET` 與 `macos/Podfile` 由 12.0 改 14.0），放棄 macOS 12–13。✅ **已完成**（2026-10-09，Podfile 與 Runner 專案 3 個 build configuration）。14 以上仍有不支援 App Attest 的機器，故 A-9.2 採 `AppleAppAttestWithDeviceCheckFallbackProvider` |
| **D-9.7** | macOS 是否做推播？ | 決定 FCM 範圍與 `aps-environment`／APNs 金鑰。✅ **2026-10-09 決議：不做**。A-9.2 能力閘門在 macOS 跳過 FCM 初始化（`main.dart` 於 `runApp` 前 `await FcmManager().init()`，無 APNs 時可能失敗或拖慢啟動——推論未實測）；不加 `aps-environment` |
| **D-9.8** | CI 是否涵蓋 macOS？ | 決定 macOS 的回歸防線。✅ **2026-10-09 決議：暫不涵蓋**。E-9.2 只做 `build web`；macOS 相關 PR 以本機 `flutter build macos` 驗收。已知代價：與 macOS 無關的 PR 弄壞 macOS 時不會即時被發現 |
| **D-9.9** | macOS DMG（Developer ID 直接分發）版本如何提供 Apple 登入？ | 決定 DMG 版的登入方式與 macOS 發布管道。**背景（2026-10-17 實查）**：Apple 僅允許 Mac App Store 分發的 macOS App 使用 Sign in with Apple；Developer ID profile 即使 App ID 已啟用該 Capability 也不含 `com.apple.developer.applesignin`（本專案 profile 於啟用後建立，實測仍缺），簽入此 entitlement 會導致 App 啟動即被系統終止（Apple DTS 於 Developer Forums thread 760861 證實）。⏳ **暫行作法（選項 A，隨 E-9.4b / PR #149）**：`release_macos.sh` 建置時注入 `--dart-define=DEVELOPER_ID_BUILD=true`，`platformCapabilities().appleSignIn` 於 Developer ID 的 macOS 為 false 而隱藏按鈕；簽章前自 entitlements 移除 `applesignin`。DMG 版僅剩 Google 登入與 Email 登入。**待後續決議**：① 維持 A（DMG 定位為測試／內部分發）；② macOS 改走 Mac App Store（原生 SIWA 可用，須過審）；③ DMG 版改用網頁 OAuth 流程的 Apple 登入（需 Services ID 與 return URL，可與 Web 線 A-9.5 共用），改動最大 |

## 9.9 明確排除 (YAGNI)

| 排除項 | 理由 |
| :--- | :--- |
| ❌ Windows／Linux 桌面版 | 無需求；`firebase_options.dart` 亦未設定 |
| ❌ 為 macOS 引入第三方地圖套件（如 Apple MapKit 橋接） | 靜態地圖＋外部導航已滿足「看位置、去導航」 |
| ❌ Web 版離線快取／PWA 離線模式 | 行動版離線快取都還沒做（§2.5-5） |
| ❌ 導入 `go_router` | 深層連結只需解析 `/restaurant/<id>`，內建 `onGenerateRoute` 已足夠；需要路由守衛或巢狀路由時再評估（D-9.3） |
| ❌ `window_manager` 等視窗管理套件 | 最小視窗尺寸在 `MainFlutterWindow.swift` 設一行即可 |
| ❌ 為每個平台寫一套 Repository 實作 | 資料層本身無平台差異；差異只在「能力有無」，一處閘門即可（A-9.2） |

---

# 10. 競品對標與實查增補待辦 (Competitor-driven Backlog, 2026-12-26)

> **產出日期**：2026-12-26｜**狀態**：E-10.2 已完成（2026-12-28，2027-01-01 改為 Dialog），A-10.1 已完成（2027-01-02），其餘待排程
>
> **方法**：讀 `main` 程式碼與本文件既有待辦，對照台灣、全球與亞洲的同類 App 及平台政策，再逐項反駁查證。34 個候選保留 32 個，另 2 個列於 §10.7。
>
> **限制**：未在裝置上實測；專案沒有使用數據，優先級依程式碼與競品判斷。行號為 2026-12-26 的 `main`，動工前須重查。

**編號**：沿用章節規則，A-10.x（架構／資料）、UI-10.x（介面）、E-10.x（工程）、F-10.x（功能）、D-10.x（決策）。

**Effort**：S＝單一範圍的小改；M＝跨層，含測試與雙語文案；L＝跨多層、含後端，或會影響舊版使用者。

## 10.1 待決策事項（先決定，會影響後續項目）

| # | 問題 | 影響 |
| :--- | :--- | :--- |
| **D-10.1** | Yelp 是否允許本 App 現有與規劃中的用途？ | 需書面詢問：①[API 條款](https://terms.yelp.com/developers/api_terms/) 9.4 對「將 Yelp 內容送入生成式 AI」的限制，涉及評論摘要、覓食助理、美食巡禮；②5(j) 對店家評分與投票的限制，涉及共編地圖；③5(a) 的 24 小時儲存限制，涉及最愛與共編地圖；④含廣告 App 的商業用途。**回覆前**：UI-10.7、UI-10.12、A-10.9 與上述三個 AI 功能的加值不動工 |
| **D-10.2** | Yelp 在台北的收錄率是否足夠？ | 抽查 30～50 家熟悉的店（另抽台南、新竹、花蓮），記錄查得到的比例，以及價位、營業時間、評論的缺值率。收錄率低則不做 F-10.6，並提高 D-10.3 選項 B 的比重 |
| **D-10.3** | 下一階段主軸選哪一條？ | **A. 朋友一起決定吃哪家**：UI-10.12、F-10.4、F-10.5、UI-10.11。賣點明確，但投票受 D-10.1 影響。**B. 看懂菜單、放心點餐**：A-10.6、UI-10.5、F-10.2、F-10.3。不使用 Yelp 資料，**建議採 B** |

## 10.2 修正（缺陷、合規與安全）

| 編號 | 項目 | 現況（實查） | 做法與驗收重點 | 優先級 | Effort | 依賴 |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| **A-10.1** | Firestore 安全規則納入版控並補齊最小權限 | repo 內沒有 `firestore.rules`。F-2.2 計畫 §5 有共編地圖草稿，但未涵蓋 `users`、`favors`、`ugc_notes` | 補齊所有集合的規則，含舊版 `favors/{uid}` 主文件與邀請碼加入流程；CI 加 emulator 規則測試；部署前跑過現有每一條讀寫路徑，並保留回復方式。✅ **已完成**（2027-01-02，Issue #224 / PR #225）：`firestore.rules` 涵蓋 App 用到的所有集合，未列出的路徑一律拒絕；`firestore_tests/` 以 emulator 測試允許與拒絕的操作，由 `make test_rules` 與 PR CI 執行。CI 只測試、不部署，部署、驗證與回復由維運者依 `docs/manuals/firestore-rules-guide.md` 手動執行 | **P0** | M | 建議先發布 E-10.2 |
| **E-10.1** | 簽章材料清查與輪替 | repo 為公開，簽章相關檔案與設定需全面清查 | 確認 Play App Signing 狀態，視結果輪替憑證與密碼、更新 CI secrets，並停止追蹤簽章檔。**清查細節不寫入本文件** | **P0** | S | — |
| **A-10.2** | AI 功能遠端開關 | 評論摘要、覓食助理、美食巡禮沒有遠端開關；評論摘要在詳情頁有評論時自動呼叫（`review_summary_card.dart:45-49`） | 每個功能各加一個 Remote Config 布林值，在送出請求**之前**擋下。不可用模型名稱空值代替，空值會退回預設模型 | **P0** | S | D-10.1 |
| **A-10.3** | 移除搜尋結果的本地重排 | `main_repo.dart:132-164` 會重排 Yelp 結果；`best_match` 的比較函式恆回 0，而 `List.sort` 不保證穩定，筆數多時順序會被打亂 | 刪除本地重排，保留 Yelp 順序；同時處理 `toggleFavor` 移除再加回造成的位置變動 | **P0** | S | — |
| **UI-10.1** | 篩選頁價位與時間補上「不限」 | `filter_page.dart:25-26` 預設第一級價位與現在時間，`FilterConfigs.fromUI` 一律寫入，只改菜系也會套用；價位複選有管線但沒有 UI | 價位與時間改可空、預設不限；價位改複選 chip；`priceIndex` 與 `openAtDateTime` 不可再把 null 轉成預設值；標籤補菜系、距離、營業中 | **P0** | S | — |
| **A-10.4** | 關鍵字與篩選合併為同一組搜尋條件 | 切換列表／地圖、套用篩選、移除標籤都會清掉關鍵字；`FilterListByKeyword` 只帶三個條件（`main_page.dart:274-281`），第二頁卻套用全部條件 | 關鍵字併入 `FilterConfigs`，刪除 `FilterListByKeyword`；切換檢視不重查；條件一變就將 offset 歸零；標籤列在列表與地圖都顯示 | **P1** | M | 建議接在 UI-10.1 之後 |
| **A-10.5** | 詳情頁資料流修正 | 詳情與評論在同一個 `try`，評論失敗即整頁失敗；切換愛心會重載整頁；從搜尋建議或推播進入時，收藏可能被不完整的資料覆寫（`favor_data_source.dart:114-122`） | 頁首改用詳情 API 回應，寫入收藏前補齊欄位；評論獨立載入；切換愛心保留 `Success`；`isFavor` 改讀單筆文件，查詢失敗時不當成未收藏。愛心補 `Semantics` 標籤 | **P0** | M | 即 **A-9.4 第①步**，由 Web 線提前 |
| **A-10.6** | 菜單過敏原支援「無法判斷」 | `menu_analysis_schema.dart:41-56` 只有 `contains`／`may_contain`／`none`，且 `dish_card.dart:36-38` 不顯示 `none`，看不出來時畫面沒有任何提示 | **先單獨上線**固定警語「AI 推測，請向店員確認」；再於 schema 與 prompt 加入 `unknown`、顯示目前未帶出的 `note`，過敏原名稱改 enum。Remote Config 若已覆寫 system instruction 須同步更新 | **P0** | M（警語 S） | — |
| **A-10.7** | 帳號自助：忘記密碼、重寄驗證信、刪除帳號 | 「刪除帳戶」只開啟寄信草稿（`settings_repo.dart:50-62`）；沒有重設密碼與重寄驗證信 | 第一步：登入頁加兩個按鈕（S）。第二步：App 內刪除，順序為重新驗證 → 清資料 → 最後刪 Auth 帳號，中斷後可重跑；Apple 登入另撤銷 token；先決定建立者刪除帳號時共編地圖的去向 | **P1** | M | 第二步依賴 A-10.1 |
| **UI-10.2** | 營業狀態與照片顯示錯誤 | 缺營業時間的店顯示「已打烊」（`restaurant_info_cell.dart:40-46`）；照片同時指定寬高快取尺寸，可能變形（`restaurant_item_cell.dart:55-56` 等） | 狀態分為營業中、已打烊、未提供、永久歇業；時間改 `HH:mm` 並標示跨日；照片只限制單邊並乘上 `devicePixelRatio` | **P1** | S | — |
| **UI-10.3** | 隱私權政策、條款連結與 AI 使用告知 | App 與官網都沒有隱私權頁；首次使用 AI 前沒有告知 | 先出官網中英文頁面與設定頁連結；再做一次性告知同意與 AI 內容回報入口。內容須與實際收集項目及商店申報一致 | **P1** | M（首步 S） | 回報入口依賴 A-10.1 |
| **UI-10.4** | 權限說明與詢問時機 | iOS 相機說明提到不存在的 QR code 掃描（`Info.plist:96`）；權限說明只有中文；首次進主頁就詢問通知 | 改寫文案並補英文 `InfoPlist.strings`，macOS 一併處理；通知延後詢問，且 `fcm_manager.dart:134` 的 `DarwinInitializationSettings` 須關閉自動請求 | **P1** | S | — |
| **UI-10.5** | 英文介面的資料與 AI 輸出跟隨語言 | Yelp 查詢固定 `zh_TW`；菜單、摘要、巡禮的輸出固定繁中 | 先做菜單翻譯（S），再做 Yelp、靜態地圖與其餘 AI。評論端點改 `en_US` 前先實測評論是否變少 | **P1** | M | A-8.14 遺留項 |
| **UI-10.7** | Yelp 內容顯示規範 | 評分使用自製星等元件，列表沒有連回 Yelp 頁面 | 第一步：改用 Yelp 官方星等與標誌並連回（S）。第二步：最愛與地圖只存店家 ID（L），會影響舊版成員，須等 Broker | **P1** | S／L | D-10.1；第二步依賴 Broker |
| **UI-10.6** | AI 對話小修 | `CloseRoulette` 沒有任何送出點，轉盤未轉完就關閉後可能無法再開；對話、菜單、摘要沒有逾時 | 關閉對話框時送出事件；三處補逾時 | **P2** | S | — |
| **E-10.3** | 確認 iOS 正式版 App Check | 尚未在正式簽章版確認 AI 呼叫正常；助理失敗時會改用本地推薦，容易掩蓋問題 | 檢查 Console 登記與驗證比例，以 TestFlight 版實測菜單或摘要，不用助理驗證 | **P2** | S | — |

## 10.3 優化（既有功能改善）

| 編號 | 項目 | 現況（實查） | 做法與驗收重點 | 優先級 | Effort | 依賴 |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| **E-10.4** | 當機回報與關鍵事件 | 已裝 `firebase_analytics` 但沒有自訂事件，也沒有 Crashlytics | 第一步：Crashlytics，並以 `Logger.addLogListener` 統一轉送，過濾 AI 回應原文（S）。第二步：約 8 個事件（搜尋、開詳情、收藏、撥號或導航、AI 對話、掃菜單、加入地圖、投票） | **P1** | M | UI-10.3 的隱私說明 |
| **UI-10.8** | 列表失敗、空白與分頁收尾 | 首頁錯誤寫「請重試」但沒有按鈕（`main_page_content_widget.dart:83-89`）；第二頁失敗後再捲動，清單可能變空；分頁上限寫 1,000，Yelp 目前文件為 240 | `Failure` 帶著現有清單並在底部重試；空結果提供「清除篩選」；最愛區分「沒有資料」與「讀取失敗」；更正分頁上限。**第二頁失敗優先單獨修** | **P1** | M | 不可讓廣告出現在錯誤頁 |
| **A-10.8** | 換地點搜尋與「搜尋此區域」 | 定位失敗時未提示即改用 `'Taipei'`（`main_bloc.dart:140`）；`location` 有管線但沒有 UI；拖動地圖只移動「我的位置」標記（`map_widget.dart:128-144`） | 首頁加地點標籤並可輸入地名，定位失敗時明示；地圖手動拖動後出現「搜尋此區域」；同一次搜尋固定同一座標；移除誤導標記 | **P1** | M | A-10.4 |
| **UI-10.9** | 詳情頁行動列 | 撥號、導航、Yelp 連結已有但不明顯；缺座標時導航到 0,0（`restaurant_info_cell.dart:247-248`），街景相同；沒有分享 | 四個文字按鈕：撥號、導航、在 Google 地圖查看、分享。缺座標改用店名加地址。不寫「訂位」以免承諾落空 | **P1** | M | 需直接相依 `share_plus`；F-4.1 的可行替代 |
| **UI-10.10** | 訪客登入後回到原店 | 訪客按愛心會到登入頁，登入後回首頁，原店消失 | 帶入該店並沿用 `MainPage` 既有參數處理，登入後回到詳情頁；最愛頁對訪客顯示登入說明。匿名帳號（L）另案評估 | **P1** | S | — |
| **UI-10.11** | 共編地圖邀請與管理 | 邀請只複製代碼；沒有改名、移除成員、重設邀請碼、檢舉 | 第一步：分享完整文字（地圖名稱、邀請碼、下載連結）（S）。第二步：暱稱、改名、移除成員並同時換碼（M）。第三步：檢舉、封鎖、條款與過濾，另估 | **P2** | S～L | A-10.1、UI-10.3 |
| **UI-10.12** | 共編地圖依票數排序與「今晚就這家」 | 只依加入時間排序 | 可切換的淨票數排序、標示領先者、平手用既有轉盤。投票當下不重排；即時同步另案（M） | **P1** | S | **D-10.1 ②** |
| **A-10.9** | 覓食助理改為「一句話變成搜尋條件」 | 候選只取首頁已載入清單的前 15 家；規劃的 Function Calling 未實作 | Gemini 只收使用者句子並輸出搜尋條件，由 App 查 Yelp；對話歷史須移除店家資料；另開無狀態查詢，不清空首頁清單 | **P1** | M | D-10.1、A-10.4 |
| **E-10.5** | AI 用量控管 | 摘要每次開啟詳情都重新產生；每人配額可能仍為預設值 | 先在 `ReviewSummaryRepo` 以記憶體重用結果，再於 Console 調低每人配額並設預算警示與支出上限。暫不設輸出長度上限，以免 JSON 被截斷 | **P2** | S | — |

## 10.4 待開發（新功能）

| 編號 | 項目 | 使用者價值與競品 | 首版範圍 | 優先級 | Effort | 依賴 |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| **E-10.2** | 最低版本提示與公告 | 規則收緊或金鑰停用時，舊版使用者需要知道該更新 | Remote Config 下發公告文字與阻擋旗標，以 Console 的版本條件挑選對象；取不到設定時放行；macOS DMG 版只顯示文字。**須先於 A-10.1 與 Broker 發布**。✅ **已完成**（2026-12-28，Issue #222 / PR #223）：以 `announcement_text`、`announcement_blocking` 兩個參數控制，啟動不等待抓取；抓取成功且平台有商店頁（Android／iOS）才阻擋，macOS 一律只顯示可關閉的公告；阻擋中的裝置不受 12 小時抓取間隔限制，改回設定後可立即解除。只對含此功能的版本（v2.7.2 之後）有效；Console 條件與實機驗證（規格 AC-20、AC-21）待發布前執行。**2027-01-01 調整**（Issue #228 / PR #229）：全螢幕改為點空白處不會關閉的 Dialog，只在主頁檢查與顯示，停在登入頁時不顯示也不阻擋；不再記錄關閉狀態，公告沒撤下就每次冷啟動都顯示 | **P0** | S | — |
| **F-10.1** | 最愛分成「想去／去過」 | 記得哪些店想去、哪些去過。[Yelp My Lists](https://blog.yelp.com/news/fall-product-release-2026)、[Beli](https://apps.apple.com/us/app/beli/id1478375386) 均以此為核心 | 狀態、造訪日期、一行私人筆記、依收藏時間排序、依狀態篩選。紀錄存獨立文件，不與愛心綁定，避免取消收藏時遺失 | **P1** | M | A-10.1；延伸 F-2.1 |
| **F-10.2** | 菜單點餐清單與大字卡 | 在國外點餐時直接給店員看。[Equal Eats](https://apps.apple.com/us/app/-/id1574293110) 販售過敏溝通卡 | 菜色數量、估算總額（標示無標價道數）、原文大字卡、主頁掃描入口。多張照片與過敏說明另案 | **P1** | M | 補齊 F-3.1 尚未實作的點餐總額 |
| **F-10.3** | 飲食與過敏設定 | 不必逐道檢查。AllerLens 已有類似功能，差異在與找店整合 | 素別、不吃牛、過敏原存於裝置，結果自動標紅。**不隱藏菜色、不標示「安全」**；登出的 `prefs.clear()` 不可清掉設定 | **P1** | M | **硬性依賴 A-10.6** |
| **F-10.4** | 可點擊的地圖與店家連結 | 朋友點連結就能加入。[Where2Eat](https://apps.apple.com/us/app/id6757765189) 可免安裝投票 | 先做 `/map/<code>`，登入後接續加入；未安裝時官網顯示邀請碼與下載按鈕。`/restaurant/<id>` 等 A-10.5 | **P2** | M | 即 **A-9.4 第②③步**的行動版延伸 |
| **F-10.5** | 複製約會文字 | 決定後不必再手動打字到群組 | 選時間後複製店名、時間、地址與連結；加入 Google 行事曆為輔（重用 `buildGoogleCalendarUri`） | **P2** | S | — |
| **F-10.6** | 從截圖匯入餐廳 | 社群截圖直接變成收藏。[Google Maps](https://support.google.com/maps/answer/16278054) 已有，限部分國家 | 辨識一張截圖中的一或多家店，使用者確認後存入最愛或共編地圖 | **P2** | M | **D-10.2 為停止條件** |

## 10.5 既有待辦的補充與更正

| 既有項目 | 補充 |
| :--- | :--- |
| **P0 移除 API Key／Broker** | ①輪替金鑰不必等 Broker，但會影響仍寫死金鑰的舊版。②App 實際使用**五個**端點，§9.3 的三個之外還有 autocomplete 與 categories，都要代理才能停止下發 token。③Static Map 金鑰直接放在圖片網址，Broker 不會自動解決，須另設限制或一併代理 |
| **A-8.11** Bearer 前綴 | 另補：首次啟動時 token 可能尚未取得，為空時有上限地等待或重抓一次，並共用同一個請求 |
| **A-8.10** 分頁邊界 | 程式採 1,000 筆，Yelp 目前文件為 240 筆，由 UI-10.8 更正 |
| **A-8.7** `price` 多選 | 管線已完成，UI 未做，由 UI-10.1 補齊 |
| **F-3.3／§7.4 情境 1** | 規劃的 Function Calling 未實作，由 A-10.9 接續 |
| **UI-8.6** 無障礙標籤 | 愛心與星等的標籤併入 A-10.5、UI-10.7 驗收 |
| **F-4.1、F-4.3** | 未找到可自助申請、有免費額度且能在 App 內完成訂位的 API；建議暫緩，先以 UI-10.9 導向外部頁面 |
| **F-4.2** 訂金與支付 | 需店家合作與金流責任，建議暫緩 |

## 10.6 建議順序

1. **第一批（止血）**：E-10.1、E-10.2 ✅ → A-10.1 ✅、A-10.2、A-10.3、UI-10.1、A-10.5、A-10.6 警語；同步送出 D-10.1 詢問、進行 D-10.2 抽查。
2. **第二批（基本體驗）**：E-10.4 第一步、A-10.4、UI-10.8、A-10.8、A-10.7、UI-10.2、UI-10.3、UI-10.4。
3. **第三批（主軸）**：依 D-10.3 選定一條線，搭配 F-10.1。

## 10.7 本次評估後不建議排程

| 項目 | 理由 |
| :--- | :--- |
| ❌ 詳情頁顯示朋友短評 | 會與 Yelp 評分並列，涉及條款 5(c) |
| ❌ 以觀光署開放資料補店家 | 4,644 筆中臺北市為 0，且只有中文介紹，部分資料已久未更新 |
| ❌ 公開發文、按讚留言 | 需要審核、檢舉與圖片儲存，單人難以長期維護 |
| ❌ 排行榜、連續打卡、優惠點數 | 需要大量使用者或商務團隊 |
| ❌ 主畫面 widget、Live Activities、語音輸入 | 沒有需求證據，且多數需先有深層連結 |


