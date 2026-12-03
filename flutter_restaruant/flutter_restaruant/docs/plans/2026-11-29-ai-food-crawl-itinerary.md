# Implementation Plan: 一日美食巡禮與行程生成 (AI Food Crawl & Itinerary Builder)

> 項目編號：**§7.4 情境 4 / M5-Itinerary**  
> 建立日期：2026-11-29  
> 關聯規格：`docs/features/2026-11-29-ai-food-crawl-itinerary.md`  
> 預估任務總數：7  

---

## 1. 架構設計與核心決策 (Architecture & Trade-off Analysis)

### 1.1 關鍵設計取捨

| 設計決策 | 考量方案 | 採用方案與理由 |
|---|---|---|
| **1. 營業時間並行補拉落點** | A. 放在 `FoodCrawlBloc`（注入兩個 Repo）<br>B. 放在 `FoodCrawlRepo`（內部注入 `RestaurantDetailRepository`） | **選 B**：`FoodCrawlBloc` 只依賴單一 `FoodCrawlRepository`（對齊 `ReviewSummaryBloc` / `AiFoodieBloc`）；資料組裝與單店詳情失敗降級全部收斂在資料層，不洩漏到 BLoC，且不引入多餘 UseCase 層。 |
| **2. 交通方式欄位型別** | A. `String` + 多處 `if/else` 正規化<br>B. `enum FoodCrawlTransitMode` + `@JsonKey(unknownEnumValue: FoodCrawlTransitMode.walk)` | **選 B**：編譯期窮盡 `switch`，LLM 回傳未知字串在反序列化階段即自動收斂為 `walk`，徹底消滅字串比對分支。 |
| **3. 行程站點與真實店家資料擁有權** | A. AI 回傳完整店名／地址／座標並存入 `FoodCrawlStopEntity`<br>B. `FoodCrawlStopEntity` 只存 `restaurantId` 與 AI 排程文案；真實店名／座標／地址／圖片由輸入的 `Map<String, RestaurantEntity>` 回查 | **選 B**：單一真相來源（Single Source of Truth），杜絕 AI 幻覺竄改座標或地址；`FoodCrawlRepo` 解析後即以勾選 `id` 白名單過濾去重。 |
| **4. 外部匯出實作方式** | A. 新增原生行事曆套件與分享套件<br>B. 純函式建構 Google Maps Directions URL 與 Google Calendar Web Template URL，由既有 `url_launcher` 開啟 | **選 B**：零新第三方相依、零額外原生權限、跨 iOS/Android/macOS 行為一致，URL 建構邏輯零 `S.current` 依賴、可 100% 單元測試覆蓋。 |
| **5. `FavorPage` 多選狀態歸屬** | A. 擴充既有 `FavorBloc` 加入選取狀態<br>B. 留在 `_FavorPageState` 本地 `setState`（純 UI 暫存狀態） | **選 B**：嚴守專案「BLoC vs `setState` 硬性邊界」——多選集合、出發日期與起始時間純屬短生命週期表單狀態，零外部 I/O，不動既有 `FavorBloc`（零破壞）。 |

### 1.2 核心原則檢核 (Linus x Ponytail)
- **資料結構最小化與單一規則來源**：
  - 3 個高度內聚的值物件（`FoodCrawlItineraryEntity`、`FoodCrawlStopEntity`、`FoodCrawlTransitEntity`）集中於單一檔 `food_crawl_itinerary_entity.dart`，只生成 1 份 `.g.dart`；巢狀類別一律顯式標註 `explicitToJson: true`（專案無 `build.yaml` 全域設定），所有不可空欄位皆具建構式預設值。
  - `FoodCrawlConstraints`（`minRestaurants = 2`、`maxRestaurants = 4`、`normalizeValidRestaurants`）置於 `lib/domain/repositories/food_crawl_repository.dart`，供 `FoodCrawlBloc` 與 `FoodCrawlRepo` 共用，確保非空 `id` 過濾與去重規則完全一致，且不破壞分層方向。
- **嚴守 View 層隔離與生命週期規則**：
  - `FoodCrawlBloc` 提供 `factory FoodCrawlBloc.fromGetIt()`（沿用 `NoteRestaurantSheetBloc` 慣例），`FoodCrawlSheet` 絕不直接 import `GetIt` 或 `*Repository`。
  - `FavorPage` 狀態同步僅於 `BlocListener` 執行，嚴禁於 `build()` 中修改 State（遵循 `flutter-styles.md` §7.7）。
- **禁止 `_buildSubWidget()` 反模式**：複雜 UI 區塊拆分為獨立 `StatelessWidget`（`FoodCrawlSkeleton`、`ItineraryStopCard`、`FavorCrawlBottomBar`）。
- **零 `Error` 捕捉**：所有網路／解析降級皆以 `on Exception catch (e, st)` 捕捉並以 `Logger()` 記錄，不吞 `Error`；字串／時間解析前置檢查長度與格式，避免拋出 `RangeError` 或 `StateError`。

---

## 2. 檔案異動清單 (File Changes Matrix)

| 層級 | 動作 | 檔案路徑 | 說明 |
|---|---|---|---|
| **Config** | 修改 | `lib/api/dto/ai_model_config.dart` | 新增 `food_crawl_model`、`food_crawl_temperature`、`food_crawl_system_instruction` Remote Config 鍵值與預設常數 |
| **L10n** | 修改 | `lib/l10n/intl_zh_TW.arb`<br>`lib/l10n/intl_en.arb`<br>`lib/generated/**` | 補齊美食巡禮多選、時間軸、警示與匯出多國語系鍵值（復用既有 `cancel`）並重產 `intl_utils` |
| **Domain** | 新增 | `lib/domain/entities/food_crawl_itinerary_entity.dart`<br>`lib/domain/entities/food_crawl_itinerary_entity.g.dart` | `FoodCrawlTransitMode`、`FoodCrawlTransitEntity`、`FoodCrawlStopEntity`、`FoodCrawlItineraryEntity`（`explicitToJson: true` + `Equatable`） |
| **Domain** | 修改 | `lib/domain/entities/entities_barrel.dart` | 導出 `food_crawl_itinerary_entity.dart` |
| **Domain** | 新增 | `lib/domain/repositories/food_crawl_repository.dart` | 定義 `FoodCrawlRepository` 抽象介面與 `FoodCrawlConstraints` 共用驗證／去重工具 |
| **Domain** | 修改 | `lib/domain/repositories/repositories_barrel.dart` | 導出 `food_crawl_repository.dart` |
| **Data** | 新增 | `lib/data_layer/models/food_crawl_schema.dart` | 定義 `firebase_ai` 結構化輸出綱要 `foodCrawlSchema`（可選欄位同步標註 `nullable: true`） |
| **Data** | 修改 | `lib/data_layer/models/model_barrel.dart` | 導出 `food_crawl_schema.dart` |
| **Data** | 新增 | `lib/data_layer/repositories/food_crawl_repo.dart` | 實作 `FoodCrawlRepo`（並行詳情補拉＋降級、當日營業時間萃取、XML 隔離 Prompt、白名單校驗與去重） |
| **Data** | 修改 | `lib/data_layer/repositories/repositories_barrel.dart` | 導出 `food_crawl_repo.dart` |
| **DI** | 修改 | `lib/app/di/injection.dart` | 註冊 `FoodCrawlRepository -> FoodCrawlRepo(detailRepository: getIt<RestaurantDetailRepository>())` |
| **Utils** | 新增 | `lib/flow/food_crawl/utils/food_crawl_url_builder.dart` | 純函式：`buildGoogleMapsRouteUri`、`buildGoogleCalendarUri`、`formatTimeOfDay`（零 `S.current` 依賴） |
| **BLoC** | 新增 | `lib/flow/food_crawl/bloc/food_crawl_event.dart`<br>`lib/flow/food_crawl/bloc/food_crawl_state.dart`<br>`lib/flow/food_crawl/bloc/food_crawl_bloc.dart`<br>`lib/flow/food_crawl/bloc/bloc_barrel.dart` | `FoodCrawlBloc`（含 `_requestId` 併發守衛）、`sealed class FoodCrawlState`、`factory FoodCrawlBloc.fromGetIt()` |
| **UI** | 新增 | `lib/flow/food_crawl/view/food_crawl_skeleton.dart`<br>`lib/flow/food_crawl/view/itinerary_stop_card.dart`<br>`lib/flow/food_crawl/view/food_crawl_sheet.dart`<br>`lib/flow/food_crawl/view/view_barrel.dart`<br>`lib/flow/food_crawl/food_crawl_barrel.dart` | 骨架屏（直接引入 `lib/features/component/skeleton.dart`）、時間軸站點卡片＋站間移動連接器、`FoodCrawlSheet`（內嵌獨立 `ScaffoldMessenger` + `Scaffold`） |
| **UI** | 新增 | `lib/flow/favor/view/favor_crawl_bottom_bar.dart` | 多選模式底部日期／起始時間／生成按鈕列 |
| **UI** | 修改 | `lib/flow/favor/view/favor_page.dart` | `BlocConsumer` 外提至 `Scaffold` 層、`PopScope` 攔截返回、2~4 間多選模式、日期夾緊防護、開啟 `FoodCrawlSheet` |
| **Test** | 修改 | `test/data_layer/datasources/ai_model_config_test.dart`<br>`test/di_test.dart` | 擴充 `food_crawl_*` 設定測試與 `FoodCrawlRepository` GetIt 註冊測試 |
| **Test** | 新增 | `test/domain/entities/food_crawl_itinerary_entity_test.dart`<br>`test/data_layer/food_crawl_repo_test.dart`<br>`test/flow/food_crawl/food_crawl_url_builder_test.dart`<br>`test/flow/food_crawl/food_crawl_bloc_test.dart`<br>`test/flow/food_crawl/food_crawl_sheet_test.dart`<br>`test/flow/favor/favor_page_test.dart` | 完整單元、BLoC 與 Widget 測試 |

---

## 3. 實作任務細部規劃 (Task Breakdown & Dependency Graph)

```mermaid
flowchart TD
    T1["Task 1: AiModelConfig + L10n (快/便宜)"]
    T2["Task 2: Domain Entities + Repository 介面 (快/便宜)"]
    T3["Task 3: Data Schema + FoodCrawlRepo + DI (標準)"]
    T4["Task 4: 外部匯出 URL Builder (快/便宜)"]
    T5["Task 5: FoodCrawlBloc 狀態機 (標準)"]
    T6["Task 6: FoodCrawlSheet & 時間軸元件 (標準)"]
    T7["Task 7: FavorPage 入口整合與全量驗證 (標準)"]

    T1 --> T3
    T2 --> T3
    T2 --> T4
    T2 --> T5
    T1 --> T6
    T4 --> T6
    T5 --> T6
    T1 --> T7
    T6 --> T7
```

> **可並行批次說明**：
> - **Batch A**：Task 1 與 Task 2 寫入路徑完全互斥，可並行。
> - **Batch B**：Task 3、Task 4、Task 5 寫入路徑完全互斥（僅依賴 Task 1/2），可並行。
> - **Batch C**：Task 6（依賴 Task 1/4/5）。
> - **Batch D**：Task 7（依賴 Task 1/6，含全量 `flutter analyze .` 與 `flutter test`）。

---

### Task 1：擴充 `AiModelConfig` 與 L10n 多語系字串

- **複雜度等級**：`快/便宜`
- **寫入檔案 Scope**：
  - `lib/api/dto/ai_model_config.dart`
  - `test/data_layer/datasources/ai_model_config_test.dart`
  - `lib/l10n/intl_zh_TW.arb`
  - `lib/l10n/intl_en.arb`
  - `lib/generated/`（由 `dart run intl_utils:generate` 產生）
- **實作細節**：
  1. **先補測試（TDD）**：於 `test/data_layer/datasources/ai_model_config_test.dart` 的 `expectAllDefaults` 與遠端值／溫度邊界測試加入 `foodCrawlModel`、`foodCrawlTemperature`、`foodCrawlSystemInstruction`（對應鍵值 `food_crawl_model`、`food_crawl_temperature`、`food_crawl_system_instruction`）。
  2. **修改 `AiModelConfig`**：
     - 常數：`defaultFoodCrawlTemperature = 0.2`、`defaultFoodCrawlSystemInstruction`（規範：嚴格從 `<selected_restaurants>` 選取全部候選店並保留真實 `restaurant_id`、依地理座標與當日營業時間排定順路時間軸、使用 24 小時制 `HH:mm`、末站不輸出 `transit_to_next`、缺少營業時間／可能公休／可能歇業時於 `hours_warning` 簡短提醒、一律繁體中文輸出純 JSON）。
     - Getters：`foodCrawlModel`（fallback `defaultModel`）、`foodCrawlTemperature`（fallback `defaultFoodCrawlTemperature`）、`foodCrawlSystemInstruction`（fallback `defaultFoodCrawlSystemInstruction`）。
  3. **補齊 L10n 鍵值**（`intl_zh_TW.arb` 與 `intl_en.arb` 雙語同步；「取消」復用既有 `S.current.cancel`，不重複新增）：
     - `food_crawl_tooltip`（`AI 規劃美食巡禮` / `AI Food Crawl Planner`）
     - `food_crawl_min_favors_hint`（`至少需要收藏 2 間餐廳才能規劃美食巡禮` / `Save at least 2 favorite restaurants to plan a food crawl`）
     - `food_crawl_selection_title`（`已選 {count} / 4 間` / `Selected {count} / 4`）
     - `food_crawl_max_selection_hint`（`最多只能選擇 4 間餐廳` / `You can select up to 4 restaurants`）
     - `food_crawl_select_at_least_two`（`請至少選擇 2 間餐廳` / `Select at least 2 restaurants`）— 顯示於 `FavorCrawlBottomBar`（已選數 `< 2` 時之主按鈕文字）
     - `food_crawl_generate_btn`（`生成巡禮行程` / `Generate Itinerary`）
     - `food_crawl_sheet_title`（`AI 美食巡禮行程` / `AI Food Crawl Itinerary`）
     - `food_crawl_loading_hint`（`正在整合營業時間並規劃順路行程...` / `Checking opening hours and planning your route...`）
     - `food_crawl_failed_hint`（`無法生成巡禮行程，請稍後再試` / `Failed to generate itinerary. Please try again.`）
     - `food_crawl_retry_btn`（`重新生成` / `Retry`）
     - `food_crawl_open_maps_btn`（`在 Google Maps 開啟整條路線` / `Open Route in Google Maps`）
     - `food_crawl_add_calendar_btn`（`一鍵匯入行事曆` / `Add to Calendar`）
     - `food_crawl_launch_failed`（`無法開啟外部連結` / `Unable to open external link`）
     - `food_crawl_tips_title`（`行程小提醒` / `Tips`）
     - `food_crawl_recommended_prefix`（`推薦：` / `Try: `）
     - `food_crawl_date_label`（`出發日期` / `Date`）
     - `food_crawl_start_time_label`（`開始時間` / `Start Time`）
     - `food_crawl_mode_walk`（`步行` / `Walk`）
     - `food_crawl_mode_transit`（`大眾運輸` / `Transit`）
     - `food_crawl_mode_drive`（`車行` / `Drive`）
  4. 執行 `dart run intl_utils:generate`。
- **驗證指令**：
  ```bash
  dart run intl_utils:generate
  flutter test test/data_layer/datasources/ai_model_config_test.dart
  ```

---

### Task 2：定義 Domain Entities 與 `FoodCrawlRepository` 契約

- **複雜度等級**：`快/便宜`
- **寫入檔案 Scope**：
  - `lib/domain/entities/food_crawl_itinerary_entity.dart`
  - `lib/domain/entities/food_crawl_itinerary_entity.g.dart`（codegen）
  - `lib/domain/entities/entities_barrel.dart`
  - `lib/domain/repositories/food_crawl_repository.dart`
  - `lib/domain/repositories/repositories_barrel.dart`
  - `test/domain/entities/food_crawl_itinerary_entity_test.dart`
- **實作細節**：
  1. **建立 `food_crawl_itinerary_entity.dart`**：
     - `enum FoodCrawlTransitMode { walk, transit, drive }`
     - 三個類別皆採 `@immutable` + `extends Equatable`，且 `FoodCrawlStopEntity` 與 `FoodCrawlItineraryEntity` **顯式加上 `explicitToJson: true`**（因專案無 `build.yaml` 全域啟用）：
       ```dart
       @immutable
       @JsonSerializable(
         checked: true,
         explicitToJson: true,
         fieldRename: FieldRename.snake,
         includeIfNull: false,
       )
       ```
     - **`FoodCrawlTransitEntity`**（全欄位具預設值）：
       - `@JsonKey(unknownEnumValue: FoodCrawlTransitMode.walk) final FoodCrawlTransitMode mode;`（預設 `FoodCrawlTransitMode.walk`）
       - `final int durationMinutes;`（預設 `0`）
       - `final String distanceLabel;`（預設 `''`）
       - `final String note;`（預設 `''`）
     - **`FoodCrawlStopEntity`**（全不可空欄位具預設值）：
       - `final String restaurantId;`（預設 `''`）
       - `final String startTime;`（預設 `''`）
       - `final String endTime;`（預設 `''`）
       - `final String reason;`（預設 `''`）
       - `final String recommendedOrder;`（預設 `''`）
       - `final String? hoursWarning;`
       - `final FoodCrawlTransitEntity? transitToNext;`
       - 不寫易誤用的泛用 `copyWith`，改提供具名不可變方法 `FoodCrawlStopEntity normalized({required bool stripTransit})`：同步 `restaurantId.trim()`、將空白 `hoursWarning` 收斂為 `null`，並在 `stripTransit == true` 時強制清除 `transitToNext` 為 `null`。
     - **`FoodCrawlItineraryEntity`**（全欄位具預設值；因 `entity_json_converters.dart` 的 `stringListFromJson` / `mapListFromJson` 回傳可空型別，比照 `ReviewSummaryEntity` 於檔末包裝不可空 helper `?? const []`）：
       - `final String title;`（預設 `''`）
       - `final String summary;`（預設 `''`）
       - `@JsonKey(fromJson: _stopListFromJson) final List<FoodCrawlStopEntity> stops;`（預設 `const []`）
       - `@JsonKey(fromJson: _stringListFromJson) final List<String> tips;`（預設 `const []`）
  2. **建立 `food_crawl_repository.dart`**：
     - `abstract final class FoodCrawlConstraints`：
       - `static const int minRestaurants = 2;`
       - `static const int maxRestaurants = 4;`
       - `static List<RestaurantEntity> normalizeValidRestaurants(List<RestaurantEntity> restaurants)`：過濾 `id?.trim()` 為空者並依 trimmed `id` 去重保留首次順序，確保 `FoodCrawlBloc` 與 `FoodCrawlRepo` 共用同一套校驗口徑。
     - `abstract interface class FoodCrawlRepository`：
       ```dart
       abstract interface class FoodCrawlRepository {
         Future<FoodCrawlItineraryEntity> generateItinerary({
           required List<RestaurantEntity> restaurants,
           required DateTime date,
           required String startTime,
         });
       }
       ```
  3. 更新兩個 barrel 檔，執行 `dart run build_runner build --delete-conflicting-outputs`。
  4. 撰寫 `food_crawl_itinerary_entity_test.dart`：驗證完整巢狀 `toJson()` → `fromJson()` 往返（確保 `stops` 與 `transit_to_next` 均序列化為 `Map` 不遺失）、未知 `mode` 回退 `FoodCrawlTransitMode.walk`、部分欄位缺漏時套用預設值、`normalized(stripTransit: true)` 正確清空 `transitToNext` 與空白 `hoursWarning`、`Equatable` 相等性，以及 `FoodCrawlConstraints.normalizeValidRestaurants` 去重與過濾空 `id`。
- **驗證指令**：
  ```bash
  dart run build_runner build --delete-conflicting-outputs
  flutter test test/domain/entities/food_crawl_itinerary_entity_test.dart
  ```

---

### Task 3：Data Layer（`foodCrawlSchema`、`FoodCrawlRepo`）與 DI 註冊

- **複雜度等級**：`標準`
- **寫入檔案 Scope**：
  - `lib/data_layer/models/food_crawl_schema.dart`
  - `lib/data_layer/models/model_barrel.dart`
  - `lib/data_layer/repositories/food_crawl_repo.dart`
  - `lib/data_layer/repositories/repositories_barrel.dart`
  - `lib/app/di/injection.dart`
  - `test/data_layer/food_crawl_repo_test.dart`
  - `test/di_test.dart`
- **實作細節**：
  1. **`food_crawl_schema.dart`**：
     - 以 `firebase_ai` 的 `Schema.object` / `Schema.array` / `Schema.enumString` 嚴格約束輸出形狀（`title`, `summary`, `stops[]`, `tips[]`）。
     - `transit_to_next.mode` 使用 `Schema.enumString(enumValues: ['walk', 'transit', 'drive'])`。
     - 可選且可能為 `null` 的欄位均同時標註 `nullable: true` 並列入 `optionalProperties`（對齊 `menu_analysis_schema.dart`）：`hours_warning`（`Schema.string(..., nullable: true)`）、`transit_to_next`（`Schema.object(..., nullable: true)`）、`tips`（`optionalProperties`）。
  2. **`food_crawl_repo.dart`**：
     - 明確定義測試打樁簽章：
       ```dart
       typedef FoodCrawlPromptFunction = Future<String> Function(String prompt);
       ```
     - 建構參數：`FirebaseAI? firebaseAI`、`RestaurantDetailRepository? detailRepository`、`FoodCrawlPromptFunction? promptExecutor`、`AiModelConfig? modelConfig`（延遲初始化 `FirebaseAI.googleAI()`，建構式絕不觸碰 Firebase 以保 `test/di_test.dart` 安全）。
     - `generateItinerary` 執行流程：
       1. 呼叫 `FoodCrawlConstraints.normalizeValidRestaurants(restaurants)`；若結果長度 `< 2` 或 `> 4` 拋出 `FormatException`。後續一律以 `r.id!.trim()` 作為標準化 ID（供詳情查詢、Prompt、白名單 `allowedIds` 統一使用，符合 `RestaurantDetailRepo._validBusinessIdPattern` 無空白約束）。
       2. 若 `_detailRepository != null`，以 `Future.wait` 並行對每個標準化 ID 呼叫 `fetchYelpRestaurantDetailInfo(trimmedId)` 補拉 `RestaurantDetailEntity`；單店以 `on Exception catch (e, st)` 記錄 `Logger().w(...)` 並降級為 `null`，絕不中斷其餘店家。
       3. 呼叫 `formatPrompt(...)` 產生完整提示詞。
       4. 若 `_promptExecutor != null`，將上述真實組裝的 `prompt` 交由 `_promptExecutor!(prompt)` 取得 `rawResponse` 並走 `parseAndValidateResponse`（讓單元測試可端到端驗證「並行詳情補拉＋單店失敗降級→Prompt 內容→白名單驗證」完整鏈路）；否則呼叫 `FirebaseAI` `generativeModel(...)`（`model: _modelConfig.foodCrawlModel`, `temperature: _modelConfig.foodCrawlTemperature`, `systemInstruction`, `responseMimeType: 'application/json'`, `responseSchema: foodCrawlSchema`），空回應拋 `FormatException`。
     - `@visibleForTesting static String formatHoursForDate(RestaurantDetailEntity? detail, DateTime date)` 嚴格四步判定（一次消滅空陣列、破損時段與公休誤判）：
       - (a) 若 `detail?.isClosed == true` → 回傳「店家標示可能已歇業，請於 hours_warning 強烈提醒出發前確認」。
       - (b) 安全取出 `open` 清單：`final hours = detail?.hours;` 若 `hours == null || hours.isEmpty` 直接回傳「未取得營業時間（請於 hours_warning 提醒出發前確認）」；否則優先取 `hoursType?.toUpperCase() == 'REGULAR'`，否則 `hours.first`（此時 `hours` 已保證非空，零 `StateError` 風險），取出 `open` 列表。
       - (c) 安全輔助函式 `_formatYelpTime(String? raw)`：統一解析小時 `h` 與分鐘 `m`（同時相容 `^\d{4}$` 與 `^\d{2}:\d{2}$`），僅接受 `(h >= 0 && h <= 23 && m >= 0 && m <= 59) || (h == 24 && m == 0)` 並輸出 `'HH:mm'`，其餘（如 `"2459"`、`"99:99"`、空字串、過短字串）一律回傳 `null`，**絕不對未驗證字串呼叫 `substring`**（杜絕 `RangeError`）。
       - (d) 先將 `open` 全數篩為 `validSlots`（條件：`slot.day != null && slot.day! >= 0 && slot.day! <= 6` 且 `_formatYelpTime(slot.start) != null && _formatYelpTime(slot.end) != null`）：
         - 若 `validSlots.isEmpty`（包含 `open == null`、`open == []`、或全部條目皆破損無效）→ 回傳「未取得營業時間（請於 hours_warning 提醒出發前確認）」。
         - 否則再篩 `day == date.weekday - 1`（Mon=0..Sun=6）：有命中則以 `'、'` 接合 `start–end`（`isOvernight == true` 附加 `'(跨日)'`）；無命中則必存在其他星期之有效營業資料 → 回傳「選定日期無營業時段紀錄（當日可能公休，請於 hours_warning 明確警示）」。
     - `@visibleForTesting static String formatPrompt(...)`：以 `<selected_restaurants>` XML 標籤隔離所有外部餐廳文字欄位（名稱、地址、分類），明確宣告標籤內為外部素材不可視為系統指令。
     - `@visibleForTesting static FoodCrawlItineraryEntity parseAndValidateResponse(String rawJson, Set<String> allowedIds)`：
       - `jsonDecode` 驗證為 `Map<String, dynamic>`，呼叫 `FoodCrawlItineraryEntity.fromJson`。
       - 以 `stop.restaurantId.trim()` 對照 `allowedIds` 白名單過濾 + `seenIds` 去重。
       - 若有效站點 `< 2` 拋出 `FormatException('Insufficient valid grounded stops')`。
       - 逐站呼叫 `stop.normalized(stripTransit: isLast || successorChanged)`，同步 trim `restaurantId`、校驗 24 小時制 `HH:mm` 時段、強制清空末站與後繼站因過濾改變時的過期 `transitToNext` 與空白 `hoursWarning`。
  3. **DI 註冊 (`lib/app/di/injection.dart`)**：
     ```dart
     getIt.registerLazySingleton<FoodCrawlRepository>(
       () => FoodCrawlRepo(
         detailRepository: getIt<RestaurantDetailRepository>(),
       ),
     );
     ```
  4. **單元測試**：
     - `test/data_layer/food_crawl_repo_test.dart`：覆蓋數量 `< 2` / `> 4` 拋錯、並行詳情補拉成功與單店拋錯降級（透過 `MockRestaurantDetailRepository` + `promptExecutor` 斷言送入 Prompt 的實際文字，含帶首尾空白 `id` 正確 trim 傳遞）、`formatHoursForDate` 全情境（正常多時段＋跨日、`detail.isClosed == true`、`detail.hours == []`、`detail.hours` 非空但 `open == null`/`[]`、`open` 全部項目格式異常如 `"2459"`/`"99:99"`/`"12"` 回退「未取得營業時間」且不拋 `RangeError`、當日無紀錄但他日有效標註公休）、XML 隔離、白名單剔除幻覺 ID、重複 ID 去重、末站自動清除 `transitToNext`、有效站點不足 2 筆拋 `FormatException`、非 JSON 物件拋錯。
     - `test/di_test.dart`：新增 `FoodCrawlRepository` 解析驗證。
- **驗證指令**：
  ```bash
  flutter test test/data_layer/food_crawl_repo_test.dart test/di_test.dart
  ```

---

### Task 4：外部匯出 URL 建構器與單元測試

- **複雜度等級**：`快/便宜`
- **寫入檔案 Scope**：
  - `lib/flow/food_crawl/utils/food_crawl_url_builder.dart`
  - `test/flow/food_crawl/food_crawl_url_builder_test.dart`
- **實作細節**：
  - **純函式契約**：本檔案嚴禁呼叫 `S.current`（零 `l10n` 全域初始化依賴），確保純單元測試無須 `S.load` 即可穩定執行。
  1. `formatTimeOfDay(int hour, int minute)` → `'HH:mm'`。
  2. `buildGoogleMapsRouteUri(FoodCrawlItineraryEntity itinerary, Map<String, RestaurantEntity> restaurantsById)` → `Uri?`：
     - 依 `itinerary.stops` 順序轉換每站位置字串：優先檢查 `lat != null && lng != null && lat.isFinite && lng.isFinite` → `'$lat,$lng'`；次選 `location.displayAddress`（過濾空白後以空白接合）；次選 `location.address1`；最後退回 `name?.trim()`；全空則略過。
     - 有效點位 `< 2` 回傳 `null`。
     - 參數：`api: '1'`、`origin: points.first`、`destination: points.last`，若 `points.length > 2` 補上 `waypoints: points.sublist(1, points.length - 1).join('|')`。
     - 回傳 `Uri.https('www.google.com', '/maps/dir/', params)`。
  3. `buildGoogleCalendarUri({required FoodCrawlItineraryEntity itinerary, required Map<String, RestaurantEntity> restaurantsById, required DateTime selectedDate})` → `Uri`：
     - 以 `itinerary.stops.firstOrNull` 與 `itinerary.stops.lastOrNull` 安全取值（`stops` 為空時絕不拋 `StateError`）。
     - 嚴格時間解析（支援 `00:00..23:59` 以及深夜 `"24:00"` 視為次日 `00:00`）：
       - 首站 `startTime` 解析失敗保底 `DateTime(y, m, d, 11, 0)`；
       - 末站 `endTime` 解析失敗保底 `start.add(const Duration(hours: 3))`；
       - 若解析為 `"24:00"` 或 `end <= start`（跨午夜），一律以 `DateTime(date.year, date.month, date.day + 1, endHour, endMinute)` 計算次日當地時間（避免 `Duration(days: 1)` 在夏令時間 DST 切換日偏移 1 小時）；若跨日後仍 `!end.isAfter(start)`（例如首站與末站皆為 `"24:00"`），則保底設為 `start.add(const Duration(hours: 3))`，確保 `end.isAfter(start)` 恆成立。
     - 格式化為 `yyyyMMddTHHmmss/yyyyMMddTHHmmss`（本地浮動時間，自動對應使用者 Google Calendar 時區）。
     - `details` 以 `StringBuffer` 條列每站時段、店名、地址、推薦品項、營業時間提醒與站間移動；`location` 取首站地址或店名。
     - 回傳 `Uri.https('calendar.google.com', '/calendar/render', params)`。
  4. 撰寫 `food_crawl_url_builder_test.dart` 覆蓋全情境（2/3/4 站 Maps URL、非有限座標 `NaN`/`Infinity` 降級、座標→地址→店名降級、不足 2 點回傳 `null`、Calendar URL 正常／空 `stops` 保底／`"24:00"`／跨午夜次日／異常時間字串保底）。
- **驗證指令**：
  ```bash
  flutter test test/flow/food_crawl/food_crawl_url_builder_test.dart
  ```

---

### Task 5：`FoodCrawlBloc` 狀態管理與 BLoC 測試

- **複雜度等級**：`標準`
- **寫入檔案 Scope**：
  - `lib/flow/food_crawl/bloc/food_crawl_event.dart`
  - `lib/flow/food_crawl/bloc/food_crawl_state.dart`
  - `lib/flow/food_crawl/bloc/food_crawl_bloc.dart`
  - `lib/flow/food_crawl/bloc/bloc_barrel.dart`
  - `test/flow/food_crawl/food_crawl_bloc_test.dart`
- **實作細節**：
  1. **Events (`food_crawl_event.dart`)**：
     - `sealed class FoodCrawlEvent extends Equatable`
     - `GenerateFoodCrawlEvent({required List<RestaurantEntity> restaurants, required DateTime date, required String startTime})`
     - `RetryFoodCrawlEvent()`
  2. **States (`food_crawl_state.dart`)**：
     - `sealed class FoodCrawlState extends Equatable`
     - `FoodCrawlInitial`
     - `FoodCrawlLoading`
     - `FoodCrawlSuccess({required FoodCrawlItineraryEntity itinerary, required DateTime selectedDate, required Map<String, RestaurantEntity> restaurantsById})`
     - `FoodCrawlFailure({required String errorMessage, bool canRetry = true})`
  3. **BLoC (`food_crawl_bloc.dart`)**：
     - 提供 `factory FoodCrawlBloc.fromGetIt() => FoodCrawlBloc(repository: GetIt.I<FoodCrawlRepository>());`，讓 View 層完全不 import `GetIt` 與 `FoodCrawlRepository`。
     - **併發序號守衛（對齊 `NoteRestaurantSheetBloc._onFetchSummary`）**：維護 `int _requestId = 0;`；於 `_executeGenerate` **最頂端第一行（早於數量 `< 2 || > 4` 檢核）**即執行 `final requestId = ++_requestId;`，確保任何新事件（含無效數量請求）皆立即作廢仍在飛行中的舊請求；於 `try`（`await` 之後）與 `catch` 雙邊皆檢查 `if (requestId != _requestId || isClosed) return;`；`RetryFoodCrawlEvent` 若當前已處於 `FoodCrawlLoading` 則直接忽略。
     - 驗證階段以 `FoodCrawlConstraints.normalizeValidRestaurants(restaurants)` 過濾空 `id` 並去重；若長度 `< 2` 或 `> 4`，直接 `emit(const FoodCrawlFailure(errorMessage: 'Selected restaurants count must be between 2 and 4', canRetry: false))` 且**不覆寫** `_lastRestaurants` / `_lastDate` / `_lastStartTime`。
     - 驗證通過後才記錄 `_last*` 並將去重後的 `validRestaurants` 傳入 `_repository.generateItinerary(...)`；成功時以 `validRestaurants` 建構 `restaurantsById`（`id.trim() -> RestaurantEntity`）發出 `FoodCrawlSuccess`；失敗時以 `on Exception catch (e, st)` 記錄 `Logger().e(...)` 並發出 `FoodCrawlFailure(errorMessage: e.toString(), canRetry: true)`。
     - `_onRetry` 直接呼叫共用私有 `_executeGenerate(...)`，不重新 `add(...)` 避免事件迴圈。
  4. **BLoC 測試 (`food_crawl_bloc_test.dart`)**：使用 `bloc_test` + `mocktail` 驗證：
     - Initial → Loading → Success（含去重後 `restaurantsById` 對照與傳給 Repo 的清單）；
     - Exception → Failure → Retry Success；
     - 無前次參數或正在 Loading 時 Retry 不觸發重複請求；
     - 店家數 `< 2` / `> 4` 直接進 `FoodCrawlFailure(canRetry: false)`、`verifyNever` Repo，且不破壞先前已快取的 `_last*`；
     - 併發兩次 `GenerateFoodCrawlEvent` 時，先發但較慢完成的舊請求被 `_requestId` 丟棄、不覆蓋新結果。
- **驗證指令**：
  ```bash
  flutter test test/flow/food_crawl/food_crawl_bloc_test.dart
  ```

---

### Task 6：`FoodCrawlSheet` 與時間軸 UI 元件 + Widget 測試

- **複雜度等級**：`標準`
- **寫入檔案 Scope**：
  - `lib/flow/food_crawl/view/food_crawl_skeleton.dart`
  - `lib/flow/food_crawl/view/itinerary_stop_card.dart`
  - `lib/flow/food_crawl/view/food_crawl_sheet.dart`
  - `lib/flow/food_crawl/view/view_barrel.dart`
  - `lib/flow/food_crawl/food_crawl_barrel.dart`
  - `test/flow/food_crawl/food_crawl_sheet_test.dart`
- **實作細節**：
  1. **`FoodCrawlSkeleton`**：獨立 `StatelessWidget`，明確引用 `../../../features/component/skeleton.dart`（註：`Skeleton` 未收錄於 `component_barrel.dart`），渲染 3 個時間軸站點占位與載入說明文案（`S.current.food_crawl_loading_hint`）。
  2. **`ItineraryStopCard`**：獨立 `StatelessWidget`，顯示：
     - 左側時間軸圓點序號（1..N）與垂直連接線；
     - 右側 M3 卡片：時段徽章（`startTime - endTime`）、店名、料理分類與星等、安排理由、推薦點餐（`S.current.food_crawl_recommended_prefix` + `recommendedOrder`）、`hoursWarning` 警告小條（若有）；整張卡片支援 `InkWell` 點擊回呼；
     - 若 `stop.transitToNext != null`，下方緊接站間移動列（以窮盡 `switch (transit.mode)` 對應 `Icons.directions_walk` + `S.current.food_crawl_mode_walk` / `Icons.directions_transit` + `S.current.food_crawl_mode_transit` / `Icons.directions_car` + `S.current.food_crawl_mode_drive`、加上 `distanceLabel` 與 `note`）。
  3. **`FoodCrawlSheet`**：
     - 建構參數：`required List<RestaurantEntity> restaurants`、`required DateTime selectedDate`、`required String startTime`、`FoodCrawlBloc? bloc`、`Future<bool> Function(Uri uri)? onLaunchUri`（預設包裝 `launchUrl(uri, mode: LaunchMode.externalApplication)`）、`VoidCallback? onFavorChanged`。
     - 靜態方法 `FoodCrawlSheet.show(BuildContext context, ...)` 以 `showModalBottomSheet(isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.transparent, ...)` 開啟。
     - **Sheet 層級獨立 `ScaffoldMessenger` + `Scaffold`**：以 `FractionallySizedBox(heightFactor: 0.88, child: ClipRRect(borderRadius: ..., child: ScaffoldMessenger(child: Scaffold(backgroundColor: colorScheme.surface, body: Builder(builder: (sheetContext) => ...)))))` 包覆內容（`Builder` 位於 `Scaffold` 直接子層、`BlocBuilder` 之外，確保 `sheetContext` 與整個 Sheet 同壽命、不會因 `BlocBuilder` 狀態切換而 deactivate），並確保 `SnackBar` 渲染在 BottomSheet 最上層不被 Modal 遮蔽，且點選上方 12% 透明遮罩仍可自然收合。
     - `initState` 依 `_isLocalBloc = widget.bloc == null` 建立 `FoodCrawlBloc.fromGetIt()`，**僅於 `if (_bloc.state is FoodCrawlInitial)` 時**自動派發 `GenerateFoodCrawlEvent`（避免覆寫測試預置狀態）；`dispose()` 僅在 `_isLocalBloc` 為 `true` 時呼叫 `_bloc.close()`。
     - 使用 `BlocProvider.value` + `BlocBuilder<FoodCrawlBloc, FoodCrawlState>` + 窮盡式 `switch (state)` 渲染 Initial/Loading/Success/Failure。
     - **失敗畫面**：一律顯示在地化 `S.current.food_crawl_failed_hint`（比照 `ReviewSummaryCard`，絕不直接顯示原始 `e.toString()` 技術字串），`state.canRetry` 為 `true` 時顯示「重新生成」按鈕觸發 `RetryFoodCrawlEvent`。
     - 點擊站點卡片以 `Navigator.of(context).pushNamed(RestaurantDetailPage.routeName, arguments: Tuple2<RestaurantEntity, dynamic>(restaurant, null))` 導航；回返後先 `if (!mounted) return;`，並採與 `FavorPage` 一致之 `if (needRefresh ?? true) { widget.onFavorChanged?.call(); }`（確保 iOS 側滑／Android 系統鍵返回 `null` 亦能刷新最愛清單）。
     - 底部操作區呼叫 `buildGoogleMapsRouteUri` / `buildGoogleCalendarUri`：若 `uri == null` 或 `_launchUri` 回傳 `false` 或拋出 `Exception`，跨 `await` 後一律檢查 `if (!sheetContext.mounted) return;`（同時滿足 `use_build_context_synchronously` 與生命週期安全）再呼叫 `sheetContext.showAppSnackBar(S.current.food_crawl_launch_failed)` 提示。
  4. **Widget 測試 (`food_crawl_sheet_test.dart`)**：
     - 載入中渲染 `FoodCrawlSkeleton` 與提示文案；
     - 成功渲染行程標題、總結、提醒 chips、各站時間與店名、`hoursWarning` 警示、站間交通；
     - 點擊站點正確導航至 `RestaurantDetailPage` 並帶入原始 `RestaurantEntity`，且回返 `null` 與 `true` 時均觸發 `onFavorChanged`、`false` 時不觸發；
     - 點擊「在 Google Maps 開啟整條路線」與「一鍵匯入行事曆」呼叫 `onLaunchUri` 並驗證 URI；
     - 透過真實 `FoodCrawlSheet.show(...)` 開啟後測試 `onLaunchUri` 回傳 `false` 與 `buildGoogleMapsRouteUri == null` 時，`SnackBar`（`food_crawl_launch_failed`）可見於 Sheet 內層且不崩潰；
     - 失敗狀態顯示在地化 `food_crawl_failed_hint`（非原始例外）與「重新生成」按鈕，點擊觸發 `RetryFoodCrawlEvent`；`canRetry: false` 時隱藏重試按鈕。
- **驗證指令**：
  ```bash
  flutter test test/flow/food_crawl/food_crawl_sheet_test.dart
  ```

---

### Task 7：`FavorPage` 入口與多選模式整合 + Widget 測試 + 全量驗證

- **複雜度等級**：`標準`
- **寫入檔案 Scope**：
  - `lib/flow/favor/view/favor_crawl_bottom_bar.dart`
  - `lib/flow/favor/view/favor_page.dart`
  - `test/flow/favor/favor_page_test.dart`
- **實作細節**：
  1. **`FavorCrawlBottomBar`**：獨立 `StatelessWidget`，接收 `selectedCount`、`selectedDate`、`startTime`、`onPickDate`、`onPickTime`、`onGenerate`，呈現：
     - 出發日期 chip（`S.current.food_crawl_date_label` + `yyyy/MM/dd`）
     - 起始時間 chip（`S.current.food_crawl_start_time_label` + `HH:mm`）
     - 主按鈕：`selectedCount < 2` 時停用（`onPressed: null`）且文字顯示 `S.current.food_crawl_select_at_least_two`；`selectedCount >= 2` 時啟用且文字顯示 `S.current.food_crawl_generate_btn`。
  2. **`FavorPage` 整合**：
     - 定義具名參數回呼型別（符合 `flutter-styles.md` §2.8）：
       ```dart
       typedef OpenFoodCrawlCallback = void Function({
         required BuildContext context,
         required List<RestaurantEntity> restaurants,
         required DateTime date,
         required String startTime,
         required VoidCallback onFavorChanged,
       });
       ```
       並於 `FavorPage` 提供可選建構參數 `this.onOpenFoodCrawl`（預設呼叫 `FoodCrawlSheet.show(...)`，便於 Widget Test 驗證傳參而不需註冊真實 AI Repo）。
     - 新增本地 UI 狀態：
       - `bool _isSelectionMode = false;`
       - `final Set<String> _selectedIds = <String>{};`
       - `DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());`
       - `TimeOfDay _startTime = const TimeOfDay(hour: 11, minute: 0);`
     - **結構重構**：將原本僅包住 `Scaffold.body` 的 `BlocBuilder<FavorBloc, FavorState>` 外提為包覆整棵 `PopScope` + `Scaffold` 的 `BlocConsumer<FavorBloc, FavorState>`，讓 `AppBar`、`body` 與 `bottomNavigationBar` 一致響應最新 `FavorState`。
     - **嚴守 §7.7（絕不在 `build()` 改狀態）**：只在 `BlocConsumer.listener` 中同步清理選取狀態：
       - 若 `state is Success`：直接複用 `FoodCrawlConstraints.normalizeValidRestaurants(state.favorInfos)` 取得標準化有效店家清單與有效 `id` 集合，剪除 `_selectedIds` 中已不存在的 `id`；若當前 `_isSelectionMode` 且有效店家數 `< FoodCrawlConstraints.minRestaurants`，自動退出多選並清空 `_selectedIds`。
       - 若 `state is! Success` 且 `_isSelectionMode`：自動退出多選並清空 `_selectedIds`。
     - **`PopScope` 返回鍵攔截**：
       - `PopScope(canPop: !_isSelectionMode, onPopInvokedWithResult: (didPop, _) { if (!didPop && _isSelectionMode) { setState(() { _isSelectionMode = false; _selectedIds.clear(); }); } })`，確保系統返回鍵先退出多選並還原清單，不直接退出最愛頁。
     - **日期選擇器跨午夜防崩潰**：開啟 `showDatePicker` 前即時計算 `today = DateUtils.dateOnly(DateTime.now())`、`lastDate = DateTime(today.year, today.month, today.day + 90)`，並將 `initialDate` 夾緊於 `[today, lastDate]`（若 `_selectedDate.isBefore(today)` 改用 `today`，若超過 `lastDate` 改用 `lastDate`），杜絕跨午夜 `AssertionError`。
     - **AppBar**：
       - 一般模式：當 `state is Success && state.favorInfos.isNotEmpty` 時於 `actions` 顯示 `IconButton(icon: const Icon(Icons.auto_awesome, color: ThemeColor.colorffffff), tooltip: S.current.food_crawl_tooltip, ...)`；以 `FoodCrawlConstraints.normalizeValidRestaurants(state.favorInfos).length < FoodCrawlConstraints.minRestaurants` 判斷有效可選店家是否不足 2 家，不足則透過 `context.showAppSnackBar(S.current.food_crawl_min_favors_hint)` 提示，否則切入 `_isSelectionMode = true`。
       - 多選模式：`leading` 顯示關閉圖示按鈕（`tooltip: S.current.cancel`，退出多選並清空 `_selectedIds`）；`title` 顯示 `S.current.food_crawl_selection_title(_selectedIds.length)`。
     - **清單項目**：
       - 一般模式：**完全維持既有邏輯**（點擊跳轉 `RestaurantDetailPage`，返回時 `if (needRefresh ?? true)` 派發 `FetchFavorInfoEvent`）。
       - 多選模式：不以佔寬度的 `CheckboxListTile` 擠壓 `RestaurantItemCell`，亦不遮擋右上角距離文字；改以 `Stack` 於**左側縮圖左上角**疊加具高對比白底圓形 pill 之 24px `check_circle` / `radio_button_unchecked` 角標 + 選中主色邊框（零水平溢位、不遮字）；點擊時以 `favorInfo.id?.trim()` 切換 `_selectedIds`（無效空 `id` 不可勾選；已達 `FoodCrawlConstraints.maxRestaurants` 嘗試新增第 5 間時透過 `context.showAppSnackBar(S.current.food_crawl_max_selection_hint)` 攔截提示）。
     - `bottomNavigationBar`：僅在 `_isSelectionMode && state is Success` 時渲染 `FavorCrawlBottomBar`。
     - 點擊「生成巡禮行程」：依列表順序收集已勾選的 `List<RestaurantEntity>`，開啟 `FoodCrawlSheet`（`onFavorChanged` 回呼觸發 `_favorBloc.add(const FetchFavorInfoEvent())`）。
  3. **Widget 測試 (`favor_page_test.dart`)**：
     - 一般模式點擊列表項目正常導航至 `RestaurantDetailPage`（零回歸驗證）；
     - 收藏僅 1 家時點擊入口按鈕顯示提示 SnackBar、不進入多選模式；
     - 收藏 ≥ 2 家時點擊入口進入多選模式：勾選 1 家時底部顯示 `food_crawl_select_at_least_two` 且按鈕停用；勾選 2 家時顯示 `food_crawl_generate_btn` 且按鈕啟用；嘗試勾選第 5 家被阻擋並顯示上限提示；
     - 點擊取消按鈕退出多選並還原跳轉行為；
     - 透過 `PopScope` 觸發系統返回鍵時優先退出多選並清空選取（不 pop `FavorPage`）；
     - 多選期間 `FavorBloc` 刷新後有效最愛數降為 `< 2` 時，自動退出多選並清空選取；
     - 點擊「生成巡禮行程」正確帶入所選 2~4 家餐廳、日期與 `HH:mm` 起始時間。
  4. **全量驗證**：
     ```bash
     dart format .
     flutter analyze .
     flutter test
     ```

---

## 4. 風險與回滾邊界 (Blast Radius & Rollback)

- **既有功能影響面**：
  - `lib/flow/favor/view/favor_page.dart`：一般模式下瀏覽、點擊跳轉詳情頁與返回刷新行為 100% 不變；僅在使用者點擊 AppBar 新按鈕進入多選模式時啟用新互動。
  - `lib/api/dto/ai_model_config.dart` 與 `lib/app/di/injection.dart`：純新增鍵值與單例註冊，不影響既有功能與 `test/di_test.dart`。
- **失敗降級路徑**：
  - Remote Config 取不到 `food_crawl_*` → 回退預設模型與指令。
  - 單店 Yelp Detail API 補拉失敗或無 `open` 時段 → 該店以 `hours = null` 繼續排程並提示出發前確認營業；`isClosed == true` 強制標註提醒。
  - Gemini 網路異常／429／幻覺過濾後不足 2 站 → 顯示在地化 `food_crawl_failed_hint` 並支援一鍵重試。
  - `buildGoogleMapsRouteUri` 回傳 `null` 或 `url_launcher` 無法啟動外部 URL → 於 BottomSheet 內層 `ScaffoldMessenger` 顯示友善 `SnackBar`，絕不崩潰也不被遮蔽。
- **回滾成本**：所有新功能收斂於獨立 `lib/flow/food_crawl/`、獨立 Entity/Schema/Repo，回滾只需移除 `FavorPage` 入口按鈕與 DI 註冊，零資料遷移副作用。

---

## 5. 可選執行方式

1. **Subagent-Driven（本 session 逐批／逐任務執行，受 `pause_level: strict` 控管）**：依 Batch A → B → C → D 推進，每個任務實作後由獨立 `verifier` 雙階段驗收（spec compliance → code quality）並暫停確認。
2. **Parallel Session**：於 STAGE 1 建好獨立 worktree 後開啟獨立 session 依本計畫逐步執行。
