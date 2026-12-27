# Finding Restaurant App - 檔案用途與類型參考表 (File Reference)

本文件列出專案中所有核心源檔的單一職責、包含的關鍵類別與模組歸屬，以作為新加入的貢獻者快速熟悉專案結構的指南。

> **命名慣例**：檔案 `snake_case`、類別 `PascalCase`、變數 `camelCase`。各目錄皆有 `*_barrel.dart` 統一導出，import 時優先用 barrel 而非逐檔引用。
>
> **自動產生檔**：`*.g.dart` 由 `build_runner` 產生（`json_serializable` / `retrofit_generator`），**不應手動編輯**。本表只列來源檔，不逐一列出對應的 `.g.dart`。

---

## 📂 核心模組與檔案結構

### 1. 入口與組合根 (`lib/` 根目錄、`lib/app/di/`、`lib/app/routes/`)

| 檔案路徑 | 關鍵類別/變數 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/main.dart`](../../lib/main.dart) | `main()`<br>`FindingRestaruantApp`<br>`navigatorKey`<br>`appRootBuilder` | App 入口。初始化 binding、DI、Firebase 與登入狀態後 `runApp`；`runApp` 前非阻塞呼叫 `AnnouncementRepository.check()`（同一次抓取帶回 AI 參數與 Yelp token）。組裝 `PlatformApp`（iOS/Android 雙分支）、掛載 `navigatorKey`、`navigatorObservers` 與 debug-only 的 5 連點喚起手勢。`builder:` 以 `BlocProvider<AnnouncementBloc>` 包住 Navigator 再交給 `appRootBuilder`；後者注入 `Theme`、全域 `ScaffoldMessenger` 與透明根 `Scaffold`，讓兩個分支都能顯示 SnackBar，並以 `ScrollConfiguration(AppScrollBehavior)` 讓兩個分支都能用滑鼠拖曳捲動。 |
| [`lib/app/di/injection.dart`](../../lib/app/di/injection.dart) | `getIt`<br>`setupInjection()` | GetIt 依賴注入註冊中心。以**介面為 key、實作為 value** 註冊全部 Repository、DataSource 與 Manager，全數 `registerLazySingleton`。 |
| [`lib/features/utils/inspector/inspector.dart`](../../lib/features/utils/inspector/inspector.dart) | `inspector`<br>`registerSharedPreferencesSource()` | Debug-only 除錯工具實例與 SharedPreferences 來源註冊。`kDebugMode` 為 false 時恆為 `null`，release build 中所有引用點成為 dead code 被 tree-shaking 移除。 |
| [`lib/features/utils/inspector/shared_preferences_source.dart`](../../lib/features/utils/inspector/shared_preferences_source.dart) | `SharedPreferencesSource` | `KeyValueBrowserSource` 介面實作，支援除錯工具之 Key-Value Storage 瀏覽與增刪改查。 |
| [`lib/app/routes/routes_table.dart`](../../lib/app/routes/routes_table.dart) | `routesTable` | **Composition Root**。路由名稱 → WidgetBuilder 的對照表，是全 App 唯一把「路由 / Bloc / Repository」接起來的地方（`BlocProvider` + `GetIt.I<介面>()`）。 |
| [`lib/app/firebase_options.dart`](../../lib/app/firebase_options.dart) | `DefaultFirebaseOptions` | FlutterFire CLI 產生的各平台 Firebase 設定，供 `Firebase.initializeApp` 使用。 |

### 2. 領域層 — 契約與業務模型 (`lib/domain/`)

> ⚠️ **本層不依賴 I/O 技術**：全目錄無 `dio`、`cloud_firestore`、`retrofit` 等 import，唯一例外是 `entities/app_error_code.dart`：只拿 `DioException` 等型別分類例外，不發起任何 I/O（A-8.1）。
>
> 🔴 **但有已知反向依賴**：11 個 entity 檔案全數 import `api/dto/dto_barrel.dart`（因 `fromDto`/`toDto` 寫在 Entity 上）。原本 `UserEntity` ⇄ `AccountDto` 之雙向循環 import 已透過拆分 `AccountType` / `AccountTypeModel` 解開，`AccountDto` 不再反向依賴 Domain，但 Entity 對 DTO 的依賴仍待未來抽取 Mapper 解除。Repository 介面原本完全乾淨；PR #160 新增的 4 個 Yelp 介面（`YelpBusinessRepository` 等）依設計直接回傳 DTO，因此 import `api/dto/dto_barrel.dart`。詳見 [`overview.md`](./overview.md#-已知架構缺陷entity-反向依賴-dto)。

| 檔案路徑 | 關鍵類別/列舉 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/domain/repositories/main_repository.dart`](../../lib/domain/repositories/main_repository.dart) | `MainRepository` | 主畫面資料契約（`abstract interface class`）：Yelp 搜尋、關鍵字過濾、最愛切換。 |
| [`lib/domain/repositories/restaurant_detail_repository.dart`](../../lib/domain/repositories/restaurant_detail_repository.dart) | `RestaurantDetailRepository` | 餐廳詳情與評論的資料契約。 |
| [`lib/domain/repositories/favor_repository.dart`](../../lib/domain/repositories/favor_repository.dart) | `FavorRepository` | 最愛清單的讀取、存在檢查（`isFavor`）與切換契約。 |
| [`lib/domain/repositories/sign_in_repository.dart`](../../lib/domain/repositories/sign_in_repository.dart) | `SignInRepository` | 登入／登出／帳號狀態的資料契約。 |
| [`lib/domain/repositories/settings_repository.dart`](../../lib/domain/repositories/settings_repository.dart) | `SettingsRepository` | 設定頁的資料契約。 |
| [`lib/domain/repositories/menu_vision_repository.dart`](../../lib/domain/repositories/menu_vision_repository.dart) | `MenuVisionRepository` | AI 多模態菜單視覺識別契約（`abstract interface class`）。 |
| [`lib/domain/repositories/ai_foodie_repository.dart`](../../lib/domain/repositories/ai_foodie_repository.dart) | `AiFoodieRepository` | AI 智能覓食助理對話與初始建議契約（`abstract interface class`）。 |
| [`lib/domain/repositories/yelp_business_repository.dart`](../../lib/domain/repositories/yelp_business_repository.dart) | `YelpBusinessRepository` | Yelp Business 類端點契約：電話搜尋、商家比對、外送搜尋、engagement、service offerings、review highlights（後三者需特別權限）。直接回傳 DTO。 |
| [`lib/domain/repositories/yelp_event_repository.dart`](../../lib/domain/repositories/yelp_event_repository.dart) | `YelpEventRepository` | Yelp 活動契約：活動搜尋、單一活動、精選活動。直接回傳 DTO。 |
| [`lib/domain/repositories/yelp_category_repository.dart`](../../lib/domain/repositories/yelp_category_repository.dart) | `YelpCategoryRepository` | Yelp 分類契約：全部分類清單與單一分類詳情。直接回傳 DTO。 |
| [`lib/domain/repositories/yelp_autocomplete_repository.dart`](../../lib/domain/repositories/yelp_autocomplete_repository.dart) | `YelpAutocompleteRepository` | Yelp 搜尋補全契約（關鍵字、商家、分類建議）。直接回傳 DTO。 |
| [`lib/domain/repositories/ugc_note_repository.dart`](../../lib/domain/repositories/ugc_note_repository.dart) | `UgcNoteRepository` | UGC 探店筆記瀑布流的讀取契約（`abstract interface class`）。 |
| [`lib/domain/repositories/food_map_repository.dart`](../../lib/domain/repositories/food_map_repository.dart) | `FoodMapRepository` | 共編美食地圖資料存取契約（`abstract interface class`：地圖建立／邀請碼加入／刪除／離開、餐廳增刪／批次匯入、私房筆記更新與投票切換）。 |
| [`lib/domain/entities/food_map_entity.dart`](../../lib/domain/entities/food_map_entity.dart) | `FoodMapEntity` | 共編美食地圖領域實體，封裝 `fromDto`（含 `ownerUid`/`memberUids`/`memberNames` 正規化與長度常數）。 |
| [`lib/domain/entities/food_map_item_entity.dart`](../../lib/domain/entities/food_map_item_entity.dart) | `FoodMapItemEntity` | 共編美食地圖內單筆餐廳項目實體（含 `RestaurantEntity` 快照、推薦人資訊、私房筆記與 `votes` 對應表）。 |
| [`lib/domain/entities/food_map_vote.dart`](../../lib/domain/entities/food_map_vote.dart) | `FoodMapVote` | 共編美食地圖餐廳投票列舉（`up(1)`、`down(-1)`、`none(0)`）。 |
| [`lib/domain/entities/food_map_exception.dart`](../../lib/domain/entities/food_map_exception.dart) | `FoodMapException`<br>`FoodMapErrorCode` | 共編美食地圖領域例外與錯誤碼列舉。 |
| [`lib/domain/entities/app_error_code.dart`](../../lib/domain/entities/app_error_code.dart) | `AppErrorCode` | 跨流程共用錯誤分類列舉（`timeout`／`network`／`unauthorized`／`notFound`／`server`／`unexpected`）；`AppErrorCode.from(Object)` 為純函式，依 `DioException` 類型與狀態碼、`FormatException` 分類，其餘一律 `unexpected`。 |
| [`lib/domain/repositories/food_crawl_repository.dart`](../../lib/domain/repositories/food_crawl_repository.dart) | `FoodCrawlRepository`<br>`FoodCrawlConstraints` | AI 一日美食巡禮行程生成契約（`abstract interface class`）與 2～4 間餐廳正規化規則。 |
| [`lib/domain/entities/food_crawl_itinerary_entity.dart`](../../lib/domain/entities/food_crawl_itinerary_entity.dart) | `FoodCrawlItineraryEntity`<br>`FoodCrawlStopEntity`<br>`FoodCrawlTransitEntity`<br>`FoodCrawlTransitMode` | AI 美食巡禮行程、單站停靠點與站間移動方式之領域實體（`@JsonSerializable`）。 |
| [`lib/domain/entities/ugc_note_entity.dart`](../../lib/domain/entities/ugc_note_entity.dart) | `UgcNoteEntity` | UGC 探店筆記領域實體，封裝 `fromDto`（含比例/長度夾限與選填 `restaurantId` 正規化）與 `formattedVideoDuration`。 |
| [`lib/domain/entities/dish_item_entity.dart`](../../lib/domain/entities/dish_item_entity.dart) | `DishItemEntity` | 菜品項目業務模型（含中英菜名、價錢、過敏原與辣度標籤）。 |
| [`lib/domain/entities/allergen_info.dart`](../../lib/domain/entities/allergen_info.dart) | `AllergenInfo` | 過敏原與飲食偏好實體（含標籤文字與嚴重度）。 |
| [`lib/domain/entities/ai_foodie_message.dart`](../../lib/domain/entities/ai_foodie_message.dart) | `AiFoodieMessage` | 覓食助理訊息模型（包含使用者或助理身份、文字內容及 A2UIComponent 動態元件陣列）。 |
| [`lib/domain/entities/auth_failure_reason.dart`](../../lib/domain/entities/auth_failure_reason.dart) | `AuthFailureReason` | 登入與認證失敗領域列舉（Domain Enum），消滅 Manager 與 Repository 硬編碼字串。 |
| [`lib/domain/entities/a2ui_component.dart`](../../lib/domain/entities/a2ui_component.dart) | `A2UIComponent`<br>`DishCatalogComponent`<br>`ComparisonMatrixComponent`<br>`DecisionRouletteComponent`<br>`ActionChipGroupComponent`<br>`FallbackMarkdownComponent` | GenUI / A2UI 宣告式動態元件 Sealed Class 階層。子類別以 `@JsonSerializable` 產生欄位序列化；基底類別的 `fromJson` 分派器與 `toEnvelopeJson()` 處理協定外殼。 |
| [`lib/domain/entities/entity_json_converters.dart`](../../lib/domain/entities/entity_json_converters.dart) | `stringListFromJson`<br>`mapListFromJson` | entity 共用的 JSON 清單轉換函式（過濾非預期元素）。 |
| [`lib/domain/entities/restaurant_entity.dart`](../../lib/domain/entities/restaurant_entity.dart) | `RestaurantEntity` | 餐廳摘要業務模型。持有 `fromDto` 具名建構式與 `copyWith`，欄位全 nullable 以容忍 Yelp 回傳缺漏。`RestaurantEntityListX.indexById()` 以去空白的 id 建立索引，為 AI 覓食助理認定「真實店家」的共用依據。 |
| [`lib/domain/entities/restaurant_detail_entity.dart`](../../lib/domain/entities/restaurant_detail_entity.dart) | `RestaurantDetailEntity` | 餐廳詳情業務模型（含營業時間、座標、照片集）。 |
| [`lib/domain/entities/review_entity.dart`](../../lib/domain/entities/review_entity.dart) | `ReviewEntity` | 評論集合業務模型。 |
| [`lib/domain/entities/review_detail_entity.dart`](../../lib/domain/entities/review_detail_entity.dart) | `ReviewDetailEntity` | 單筆評論內容。 |
| [`lib/domain/entities/reviewer_entity.dart`](../../lib/domain/entities/reviewer_entity.dart) | `ReviewerEntity` | 評論者資訊。 |
| [`lib/domain/entities/user_entity.dart`](../../lib/domain/entities/user_entity.dart) | `UserEntity` | 使用者帳號業務模型。 |
| [`lib/domain/entities/account_type_model.dart`](../../lib/domain/entities/account_type_model.dart) | `AccountTypeModel` | 使用者帳號登入方式之純領域枚舉（Domain Enum）。 |
| [`lib/domain/entities/restaurant_category_entity.dart`](../../lib/domain/entities/restaurant_category_entity.dart) | `RestaurantCategoryEntity` | 餐廳分類標籤。 |
| [`lib/domain/entities/restaurant_location_entity.dart`](../../lib/domain/entities/restaurant_location_entity.dart) | `RestaurantLocationEntity` | 地址資訊。 |
| [`lib/domain/entities/restaurant_coordinates_entity.dart`](../../lib/domain/entities/restaurant_coordinates_entity.dart) | `RestaurantCoordinatesEntity` | 經緯度座標。 |
| [`lib/domain/entities/restaurant_business_time_entity.dart`](../../lib/domain/entities/restaurant_business_time_entity.dart) | `RestaurantBusinessTimeEntity` | 單段營業時間。 |
| [`lib/domain/entities/restaurant_hours_entity.dart`](../../lib/domain/entities/restaurant_hours_entity.dart) | `RestaurantHoursEntity` | 營業時間集合與是否營業中。 |
| [`lib/domain/repositories/announcement_repository.dart`](../../lib/domain/repositories/announcement_repository.dart) | `AnnouncementRepository` | 啟動公告的契約（`abstract interface class`）：`check()` 回傳此刻該顯示的公告（沒有則為 null，進行中重複呼叫共用同一次抓取）。 |
| [`lib/domain/entities/announcement_entity.dart`](../../lib/domain/entities/announcement_entity.dart) | `AnnouncementEntity` | 一則要顯示的公告：文字與是否阻擋（`isBlocking` 時不可關閉）。 |

### 3. 資料層 — 契約實作與外部來源 (`lib/data_layer/`)

| 檔案路徑 | 關鍵類別/列舉 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/data_layer/repositories/main_repo.dart`](../../lib/data_layer/repositories/main_repo.dart) | `MainRepo` | `MainRepository` 實作。呼叫 Yelp API 取 Dto → 轉 Entity，並合併 Firestore 的最愛狀態（`copyWith(favor:)`）。 |
| [`lib/data_layer/repositories/restaurant_detail_repo.dart`](../../lib/data_layer/repositories/restaurant_detail_repo.dart) | `RestaurantDetailRepo` | `RestaurantDetailRepository` 實作。驗證 Yelp 商家 ID 格式後取得詳情與評論並轉為 Entity。 |
| [`lib/data_layer/repositories/favor_repo.dart`](../../lib/data_layer/repositories/favor_repo.dart) | `FavorRepo` | `FavorRepository` 實作，委派 `FavorDataSource` 存取 Firestore（含 `isFavor` 查詢）。 |
| [`lib/data_layer/repositories/sign_in_repo.dart`](../../lib/data_layer/repositories/sign_in_repo.dart) | `SignInRepo` | `SignInRepository` 實作，串接各登入 Manager 並轉出 `UserEntity`。 |
| [`lib/data_layer/repositories/settings_repo.dart`](../../lib/data_layer/repositories/settings_repo.dart) | `SettingsRepo` | `SettingsRepository` 實作（`const` 建構式，無狀態）。 |
| [`lib/data_layer/repositories/menu_vision_repo.dart`](../../lib/data_layer/repositories/menu_vision_repo.dart) | `MenuVisionRepo` | `MenuVisionRepository` 實作。串接 `FirebaseAI` 進行結構化菜單視覺辨識與過敏原解析，模型與 system instruction 由 `AiModelConfig` 提供。解析失敗直接拋出例外，由 `MenuVisionBloc` 處理。 |
| [`lib/data_layer/repositories/ai_foodie_repo.dart`](../../lib/data_layer/repositories/ai_foodie_repo.dart) | `AiFoodieRepo` | `AiFoodieRepository` 實作。串接 `FirebaseAI` 進行自然語言意圖理解、真實候選店家比對與 GenUI 元件生成，模型、temperature 與 system instruction 由 `AiModelConfig` 提供，結尾另依 App 語系附加輸出語言。回傳前以候選清單過濾比對卡片與轉盤選項，對應不到真實店家的一律移除；推論失敗或格式不符時改用真實候選降級，不足 2 家只回文字引導。 |
| [`lib/data_layer/repositories/review_summary_repo.dart`](../../lib/data_layer/repositories/review_summary_repo.dart) | `ReviewSummaryRepo` | `ReviewSummaryRepository` 實作。串接 `FirebaseAI` 提煉餐廳真實顧客短評之 Pros、Cons、Highlights 與 Summary。 |
| [`lib/data_layer/repositories/yelp_business_repo.dart`](../../lib/data_layer/repositories/yelp_business_repo.dart) | `YelpBusinessRepo` | `YelpBusinessRepository` 實作。轉發至 `APIClz`，固定帶 `Constants.locale`、陣列參數以逗號串接、`transaction_type` 固定為 `delivery`；不 catch，`DioException` 原樣拋出。 |
| [`lib/data_layer/repositories/yelp_event_repo.dart`](../../lib/data_layer/repositories/yelp_event_repo.dart) | `YelpEventRepo` | `YelpEventRepository` 實作，轉發至 `APIClz`（同上慣例）。 |
| [`lib/data_layer/repositories/yelp_category_repo.dart`](../../lib/data_layer/repositories/yelp_category_repo.dart) | `YelpCategoryRepo` | `YelpCategoryRepository` 實作，轉發至 `APIClz`（同上慣例）。 |
| [`lib/data_layer/repositories/yelp_autocomplete_repo.dart`](../../lib/data_layer/repositories/yelp_autocomplete_repo.dart) | `YelpAutocompleteRepo` | `YelpAutocompleteRepository` 實作，轉發至 `APIClz`（同上慣例）。 |
| [`lib/data_layer/repositories/ugc_note_repo.dart`](../../lib/data_layer/repositories/ugc_note_repo.dart) | `UgcNoteRepo` | `UgcNoteRepository` 實作，委派 `UgcNoteDataSource` 讀取 Firestore 探店筆記清單。 |
| [`lib/data_layer/repositories/food_map_repo.dart`](../../lib/data_layer/repositories/food_map_repo.dart) | `FoodMapRepo` | `FoodMapRepository` 實作，委派 `FoodMapDataSource` 存取 Firestore 共編美食地圖。 |
| [`lib/data_layer/repositories/food_crawl_repo.dart`](../../lib/data_layer/repositories/food_crawl_repo.dart) | `FoodCrawlRepo` | `FoodCrawlRepository` 實作。並行補拉 Yelp 營業時間、跳脫 XML 並串接 `FirebaseAI` 生成結構化美食巡禮行程（含 60 秒逾時與站點完整性校驗）。 |
| [`lib/data_layer/repositories/announcement_repo.dart`](../../lib/data_layer/repositories/announcement_repo.dart) | `AnnouncementRepo` | `AnnouncementRepository` 實作。合併進行中的檢查；文字空白不顯示，抓取成功、平台有商店頁（`platformCapabilities().storeUrl`）且旗標為 true 才阻擋，其餘為可關閉公告。不記錄關閉狀態：設定沒撤下，每次冷啟動都顯示。 |
| [`lib/data_layer/models/menu_analysis_schema.dart`](../../lib/data_layer/models/menu_analysis_schema.dart) | `menuAnalysisSchema` | Gemini API 結構化輸出 JSON Schema 規範（定義菜品清單、價格、過敏原與辣度）。 |
| [`lib/data_layer/models/ai_foodie_schema.dart`](../../lib/data_layer/models/ai_foodie_schema.dart) | `aiFoodieResponseSchema` | Gemini 結構化輸出 JSON Schema 規範（約束 text 及 components 格式）。 |
| [`lib/data_layer/models/review_summary_schema.dart`](../../lib/data_layer/models/review_summary_schema.dart) | `reviewSummarySchema` | Gemini 結構化輸出 JSON Schema 規範（約束 pros, cons, highlights, summary 格式）。 |
| [`lib/data_layer/models/food_crawl_schema.dart`](../../lib/data_layer/models/food_crawl_schema.dart) | `foodCrawlSchema` | Gemini 結構化輸出 JSON Schema 規範（約束美食巡禮行程標題、摘要、停靠點時間軸、站間交通與提醒）。 |
| [`lib/data_layer/datasources/favor_data_source.dart`](../../lib/data_layer/datasources/favor_data_source.dart) | `FavorDataSource` | **最愛清單在 Firestore 的單一存取點**，每個最愛項目以 subcollection `favors/{uid}/items/{restaurant_id}` 結構儲存。內含空字串 uid 的 guard，避免 Firestore 拋 `ArgumentError`。 |
| [`lib/data_layer/datasources/ugc_note_data_source.dart`](../../lib/data_layer/datasources/ugc_note_data_source.dart) | `UgcNoteDataSource` | **UGC 探店筆記在 Firestore（`ugc_notes` 集合）的單一存取點**，依 `created_at` 降序查詢，將 `Timestamp` 轉為 ISO-8601 字串並自動略過損毀或無效媒體之文件。 |
| [`lib/data_layer/datasources/food_map_data_source.dart`](../../lib/data_layer/datasources/food_map_data_source.dart) | `FoodMapDataSource` | **共編美食地圖在 Firestore 的單一存取點**（`food_maps/{mapId}`、`items` 子集合與 `food_map_invites/{inviteCode}` 防枚舉索引），處理邀請碼建立／加入、分批匯入與投票更新。 |
| [`lib/api/dto/ugc_note_dto.dart`](../../lib/api/dto/ugc_note_dto.dart) | `UgcNoteDto` | Firestore `ugc_notes` 文件的傳輸格式鏡射（`@JsonSerializable`），含 `restaurant_id` 容錯反序列化（`_stringOrNullFromJson`）。 |
| [`lib/api/dto/food_map_dto.dart`](../../lib/api/dto/food_map_dto.dart) | `FoodMapDto` | Firestore `food_maps` 文件的傳輸格式鏡射（`@JsonSerializable`）。 |
| [`lib/api/dto/food_map_item_dto.dart`](../../lib/api/dto/food_map_item_dto.dart) | `FoodMapItemDto` | Firestore `food_maps/{mapId}/items` 餐廳項目的傳輸格式鏡射（`@JsonSerializable`）。 |
| [`lib/api/dto/ai_model_config.dart`](../../lib/api/dto/ai_model_config.dart) | `AiModelConfig` | **Firebase Remote Config 的單一存取點**：AI 模型名、temperature、system instruction（非法或未設定時回退程式預設值），Yelp token、Static Map key（必填、無程式預設），以及公告文字與阻擋旗標（`announcement_text`／`announcement_blocking`，旗標僅 `true` 成立，忽略大小寫與前後空白）。每次讀值即時查詢、建構時不碰 Firebase；`fetchAndActivate()` 由 `AnnouncementRepo` 呼叫，回傳有沒有成功（失敗或 30 秒逾時為 `false`，不外拋）；抓取間隔 12 小時，debug 或上次旗標為阻擋時為 0。 |
| [`lib/api/dto/yelp_search_dto.dart`](../../lib/api/dto/yelp_search_dto.dart) | `YelpSearchDto` | Yelp 搜尋結果的線上格式鏡射（`@JsonSerializable`）。 |
| [`lib/api/dto/yelp_restaurant_summary_dto.dart`](../../lib/api/dto/yelp_restaurant_summary_dto.dart) | `YelpRestaurantSummaryDto` | 餐廳摘要 Dto，對應 `RestaurantEntity`。 |
| [`lib/api/dto/yelp_restaurant_detail_dto.dart`](../../lib/api/dto/yelp_restaurant_detail_dto.dart) | `YelpRestaurantDetailDto` | 餐廳詳情 Dto。 |
| [`lib/api/dto/yelp_review_dto.dart`](../../lib/api/dto/yelp_review_dto.dart) | `YelpReviewDto` | 評論集合 Dto。 |
| [`lib/api/dto/yelp_review_detail_dto.dart`](../../lib/api/dto/yelp_review_detail_dto.dart) | `YelpReviewDetailDto` | 單筆評論 Dto。 |
| [`lib/api/dto/yelp_reviewer_dto.dart`](../../lib/api/dto/yelp_reviewer_dto.dart) | `YelpReviewerDto` | 評論者 Dto。 |
| [`lib/api/dto/yelp_restaurant_category_dto.dart`](../../lib/api/dto/yelp_restaurant_category_dto.dart) | `YelpRestaurantCategoryDto` | 分類 Dto。 |
| [`lib/api/dto/yelp_restaurant_location_dto.dart`](../../lib/api/dto/yelp_restaurant_location_dto.dart) | `YelpRestaurantLocationDto` | 地址 Dto。 |
| [`lib/api/dto/yelp_restaurant_coordinates_dto.dart`](../../lib/api/dto/yelp_restaurant_coordinates_dto.dart) | `YelpRestaurantCoordinatesDto` | 座標 Dto。 |
| [`lib/api/dto/yelp_restaurant_business_time_dto.dart`](../../lib/api/dto/yelp_restaurant_business_time_dto.dart) | `YelpRestaurantBusinessTimeDto` | 營業時段 Dto。 |
| [`lib/api/dto/yelp_restaurant_hours_dto.dart`](../../lib/api/dto/yelp_restaurant_hours_dto.dart) | `YelpRestaurantHoursDto` | 營業時間 Dto。 |
| [`lib/data_layer/models/account_model.dart`](../../lib/data_layer/models/account_model.dart) | `AccountModel` | 帳號資料 Model（本機持久化），對應 `UserEntity`。 |
| [`lib/data_layer/models/account_type.dart`](../../lib/data_layer/models/account_type.dart) | `AccountType` | 帳號登入方式 Dto/Data 層枚舉（帶 `@JsonValue` 序列化與雙向映射）。 |

### 4. 網路層 (`lib/api/`)

| 檔案路徑 | 關鍵類別/變數 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/api/api_clz.dart`](../../lib/api/api_clz.dart) | `APIClz`（`@RestApi`）<br>`dioClient`<br>`apiInstance` | Yelp Fusion API 的型別安全宣告（Retrofit）。同時以 IIFE 建構 `dioClient`：先掛 auth `InterceptorsWrapper` 注入 `Authorization`，**再掛** debug-only 的 `FlutterInspectorDioInterceptor`——順序決定除錯面板看得到已注入 header 的真實請求。 |
| [`lib/api/dio/dio_client.dart`](../../lib/api/dio/dio_client.dart) | `DioClient` | Dio 實例的封裝載體，提供 `dio` getter 供攔截器掛載與 Retrofit 使用。 |
| [`lib/api/google_api_util.dart`](../../lib/api/google_api_util.dart) | `GoogleApiUtil` | Google Maps 相關 API 的輔助工具。 |

### 5. 表現層 — Feature 垂直切片 (`lib/flow/`)

每個 feature 皆為 `bloc/`（Bloc + Event + State 三檔）與 `view/`（Page 與其專屬 Widget）的組合。

> **本表的收錄規則**：`main` feature 的 Event / State 檔已完整列出作為**參考範本**，其餘 feature 的 `*_event.dart` / `*_state.dart` 結構與之同形（Event 繼承 `Equatable` 基類、State 以互斥具名子類別表達），故不逐檔重複列舉。`lib/features/component/ad/*_state.dart` 三檔為廣告元件的內部狀態載體，同理省略。

| 檔案路徑 | 關鍵類別 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/flow/splash/view/splash_page.dart`](../../lib/flow/splash/view/splash_page.dart) | `SplashPage` | 啟動頁。首幀後依 `SignInManager().isGuest` 導向主畫面或登入頁，並帶上點推播啟動時的餐廳（取自 `FcmManager().initialArguments`，取出即清空）；並在 debug 下掛載 Inspector 常駐 FAB。 |
| [`lib/flow/splash/view/splash_hero_widget.dart`](../../lib/flow/splash/view/splash_hero_widget.dart) | `SplashHeroWidget` | 啟動頁主視覺區塊。 |
| [`lib/flow/main/bloc/main_bloc.dart`](../../lib/flow/main/bloc/main_bloc.dart) | `MainBloc` | 主畫面業務邏輯：搜尋、載入更多、關鍵字過濾、最愛切換、推播設定。 |
| [`lib/flow/main/bloc/main_event.dart`](../../lib/flow/main/bloc/main_event.dart) | `MainEvent`<br>`FetchSearchInfo`<br>`FilterListByKeyword`<br>`ToggleFavor`<br>`Reset`<br>`NotificationSetup` | 主畫面事件定義（`Equatable`）。 |
| [`lib/flow/main/bloc/main_state.dart`](../../lib/flow/main/bloc/main_state.dart) | `MainState`<br>`MainInitial` / `InProgress` / `Success` / `Failure` / `LoadMoreSuccess` / `ResetSuccess` / `ToggleFavorSuccess` | 主畫面狀態。以**具名子類別**表達互斥狀態，而非布林旗標組合。 |
| [`lib/flow/main/view/main_page.dart`](../../lib/flow/main/view/main_page.dart) | `MainPage` | 主畫面 Scaffold，組合 `MainPageContentWidget`、`DrawerWidget` 與底部 `MainBannerSlot`；持有兩者共用的 `MainContentTracker`。視窗寬 ≥ 840 時改以 `MainNavRail` 取代 Drawer，並以 `MasterDetailLayout` 在右欄內嵌餐廳詳情。也是公告的唯一檢查點：`AnnouncementBloc` 有公告時以 `showDialog` 顯示。 |
| [`lib/flow/main/view/drawer_widget.dart`](../../lib/flow/main/view/drawer_widget.dart) | `DrawerWidget`<br>`mainNavItems` | 側邊導航抽屜（重設位置、我的最愛、美食地圖、探店筆記、設定）；`mainNavItems` 是 Drawer 與 `MainNavRail` 共用的導覽項目唯一來源。 |
| [`lib/flow/main/view/main_nav_rail.dart`](../../lib/flow/main/view/main_nav_rail.dart) | `MainNavRail` | expanded（寬 ≥ 840）主頁的常駐 `NavigationRail`，項目與 Drawer 共用、全為動作、無選取態。 |
| [`lib/flow/main/view/main_page_content_widget.dart`](../../lib/flow/main/view/main_page_content_widget.dart) | `MainPageContentWidget` | 主頁內容容器（地圖與列表模式切換呈現、載入骨架屏）；清單由 `MainContentTracker` 提供。 |
| [`lib/flow/main/view/main_content_tracker.dart`](../../lib/flow/main/view/main_content_tracker.dart) | `MainContentTracker` | 依 `MainState` 每次轉換追蹤目前餐廳清單，回答畫面有沒有餐廳內容；內容區與廣告位共用同一實例，判斷一致；AI 覓食助理的候選店家也取自此清單。 |
| [`lib/flow/main/view/main_banner_slot.dart`](../../lib/flow/main/view/main_banner_slot.dart) | `MainBannerSlot` | 主頁底部廣告位：有餐廳列表或地圖時顯示 `BannerAD`，載入中、錯誤頁、空列表只保留 50dp 空白（AdMob 無內容畫面政策）；公告／阻擋顯示期間（讀 `AnnouncementBloc`）同樣移除廣告。 |
| [`lib/flow/main/view/map_widget.dart`](../../lib/flow/main/view/map_widget.dart) | `MapWidget` | Google Maps 地圖與 Marker 呈現，右上角自訂定位按鈕與底部橫向餐廳卡片預覽。 |
| [`lib/flow/main/view/restaurant_info_list_widget.dart`](../../lib/flow/main/view/restaurant_info_list_widget.dart) | `RestaurantInfoListWidget` | 餐廳列表（已移除內嵌廣告，含載入更多指示器）。 |
| [`lib/flow/main/view/filter_tags_widget.dart`](../../lib/flow/main/view/filter_tags_widget.dart) | `FilterTagsWidget` | 已套用篩選條件的標籤列。 |
| [`lib/flow/autocomplete/bloc/autocomplete_bloc.dart`](../../lib/flow/autocomplete/bloc/autocomplete_bloc.dart) | `AutocompleteBloc` | Yelp 搜尋即時補全業務邏輯（300ms 防抖、請求取消、錯誤處理）。 |
| [`lib/flow/autocomplete/view/restaurant_search_delegate.dart`](../../lib/flow/autocomplete/view/restaurant_search_delegate.dart) | `RestaurantSearchDelegate` | Material 3 搜尋體驗，分區展示熱門詞條、推薦店家與相關分類，串接導航與關鍵字篩選。 |
| [`lib/flow/notes/bloc/notes_feed_bloc.dart`](../../lib/flow/notes/bloc/notes_feed_bloc.dart) | `NotesFeedBloc` | UGC 探店筆記瀑布流業務邏輯（處理初次載入、下拉重整 `Completer` 同步與請求版本 Token 防並發舊回應覆蓋）。 |
| [`lib/flow/notes/view/notes_feed_page.dart`](../../lib/flow/notes/view/notes_feed_page.dart) | `NotesFeedPage` | 雙排瀑布流（`MasonryGridView.count`）探店筆記總覽頁，支援下拉重整（重整期間保留既有卡片）、空狀態、錯誤重試與點擊餐廳標籤開啟 `NoteRestaurantSummarySheet`。 |
| [`lib/flow/notes/view/note_detail_page.dart`](../../lib/flow/notes/view/note_detail_page.dart) | `NoteDetailPage` | 探店筆記詳情頁（支援多圖 `PageView` 輪播、15 秒短影片 `VideoPlayerController` 循環播放、逾時／播中錯誤降級面板及點擊 `NoteRestaurantTag` 開啟摘要彈窗）。 |
| [`lib/flow/notes/bloc/note_restaurant_sheet_bloc.dart`](../../lib/flow/notes/bloc/note_restaurant_sheet_bloc.dart) | `NoteRestaurantSheetBloc` | 筆記餐廳標籤摘要彈窗業務邏輯（餐廳 ID 校驗、詳情查詢、收藏狀態 2 秒逾時降級與逾期請求捨棄）。 |
| [`lib/flow/notes/view/note_restaurant_summary_sheet.dart`](../../lib/flow/notes/view/note_restaurant_summary_sheet.dart) | `NoteRestaurantSummarySheet` | 筆記打卡地點標籤點擊彈出的餐廳摘要 BottomSheet（支援跳轉 `RestaurantDetailPage` 與 Google Maps 導航）。 |
| [`lib/flow/food_maps/bloc/food_maps_bloc.dart`](../../lib/flow/food_maps/bloc/food_maps_bloc.dart) | `FoodMapsBloc` | 共編美食地圖清單業務邏輯（載入清單、建立地圖、8 碼邀請碼加入、刪除與離開地圖）。 |
| [`lib/flow/food_maps/bloc/food_map_detail_bloc.dart`](../../lib/flow/food_maps/bloc/food_map_detail_bloc.dart) | `FoodMapDetailBloc` | 共編美食地圖詳情業務邏輯（載入地圖與餐廳項目、移除餐廳、編輯私房推薦語與讚／倒讚投票切換）。 |
| [`lib/flow/food_maps/bloc/add_to_food_map_bloc.dart`](../../lib/flow/food_maps/bloc/add_to_food_map_bloc.dart) | `AddToFoodMapBloc` | 「加入共編美食地圖」彈窗業務邏輯（讀取可選地圖、就地建立地圖並加入餐廳與推薦語）。 |
| [`lib/flow/food_maps/bloc/import_favorites_bloc.dart`](../../lib/flow/food_maps/bloc/import_favorites_bloc.dart) | `ImportFavoritesBloc` | 自個人最愛清單批次匯入餐廳至共編美食地圖之業務邏輯。 |
| [`lib/flow/food_maps/model/food_map_member_style.dart`](../../lib/flow/food_maps/model/food_map_member_style.dart) | `FoodMapMemberStyle` | 依成員 UID 決定性產生 8 色頭像色票、GoogleMap Marker 色相與首字母標記之純函式工具。 |
| [`lib/flow/food_maps/view/food_maps_page.dart`](../../lib/flow/food_maps/view/food_maps_page.dart) | `FoodMapsPage` | 共編美食地圖總覽頁（建立地圖、輸入邀請碼加入、複製邀請碼、刪除／離開與點擊進入詳情）。 |
| [`lib/flow/food_maps/view/food_map_detail_page.dart`](../../lib/flow/food_maps/view/food_map_detail_page.dart) | `FoodMapDetailPage`<br>`FoodMapMemberAvatar` | 共編美食地圖詳情頁（列表／地圖雙視圖切換、複製邀請碼、投票、編輯筆記、刪除項目與匯入最愛）。 |
| [`lib/flow/food_maps/view/food_map_map_view.dart`](../../lib/flow/food_maps/view/food_map_map_view.dart) | `FoodMapMapView` | 共編美食地圖 Google Maps 視圖（依成員色相繪製 Marker 並與底部橫向卡片雙向聯動）。 |
| [`lib/flow/food_maps/view/add_to_food_map_sheet.dart`](../../lib/flow/food_maps/view/add_to_food_map_sheet.dart) | `AddToFoodMapSheet` | 從 `RestaurantDetailPage` AppBar 開啟之「加入共編美食地圖」BottomSheet。 |
| [`lib/flow/food_maps/view/import_favorites_sheet.dart`](../../lib/flow/food_maps/view/import_favorites_sheet.dart) | `ImportFavoritesSheet` | 自個人最愛清單勾選並批次匯入餐廳至共編美食地圖之 BottomSheet。 |
| [`lib/flow/restaurant/bloc/restaurant_detail_bloc.dart`](../../lib/flow/restaurant/bloc/restaurant_detail_bloc.dart) | `RestaurantDetailBloc` | 餐廳詳情頁業務邏輯。載入失敗以 `AppErrorCode.from` 分類後發出 `Failure(code)`；收藏失敗發出 `ToggleFavorFailure` 後還原為切換前的 `Success`。 |
| [`lib/flow/restaurant/view/restaurant_detail_page.dart`](../../lib/flow/restaurant/view/restaurant_detail_page.dart) | `RestaurantDetailPage` | 餐廳詳情頁。載入失敗以 `EmptyDataWidget` 顯示錯誤原因與重試；收藏失敗以 snackbar 提示並保留詳情。只在離開已載入內容的詳情時顯示插頁廣告（`PopScope` 不攔截返回）。 |
| [`lib/flow/favor/bloc/favor_bloc.dart`](../../lib/flow/favor/bloc/favor_bloc.dart) | `FavorBloc` | 最愛清單業務邏輯。 |
| [`lib/flow/favor/view/favor_page.dart`](../../lib/flow/favor/view/favor_page.dart) | `FavorPage` | 最愛清單頁（支援單筆刪除與 2～4 間多選進入 AI 美食巡禮規劃模式）。 |
| [`lib/flow/favor/view/favor_crawl_bottom_bar.dart`](../../lib/flow/favor/view/favor_crawl_bottom_bar.dart) | `FavorCrawlBottomBar` | 最愛清單多選美食巡禮模式之底部摘要與「生成巡禮行程」操作列。 |
| [`lib/flow/food_crawl/bloc/food_crawl_bloc.dart`](../../lib/flow/food_crawl/bloc/food_crawl_bloc.dart) | `FoodCrawlBloc` | AI 一日美食巡禮業務邏輯（管理行程生成、日期／起始時間重算、請求版本防護與單站最愛狀態同步）。 |
| [`lib/flow/food_crawl/utils/food_crawl_url_builder.dart`](../../lib/flow/food_crawl/utils/food_crawl_url_builder.dart) | `FoodCrawlUrlBuilder` | Google Maps 多停靠點路線（含 2,048 字元上限與完整站點校驗）及 DST-safe Google Calendar 匯入 URL 建構純函式工具。 |
| [`lib/flow/food_crawl/view/food_crawl_sheet.dart`](../../lib/flow/food_crawl/view/food_crawl_sheet.dart) | `FoodCrawlSheet` | AI 美食巡禮行程底部彈窗（出發日期／時間選擇、時間軸清單、匯出 Google Maps 與行事曆、錯誤重試）。 |
| [`lib/flow/food_crawl/view/itinerary_stop_card.dart`](../../lib/flow/food_crawl/view/itinerary_stop_card.dart) | `ItineraryStopCard` | 單站巡禮行程卡片與站間交通指引顯示元件（支援營業異常警示與點擊跳轉餐廳詳情）。 |
| [`lib/flow/food_crawl/view/food_crawl_skeleton.dart`](../../lib/flow/food_crawl/view/food_crawl_skeleton.dart) | `FoodCrawlSkeleton` | AI 美食巡禮行程生成期間之骨架屏元件。 |
| [`lib/flow/signinup/bloc/sign_in_bloc.dart`](../../lib/flow/signinup/bloc/sign_in_bloc.dart) | `SignInBloc` | 登入流程業務邏輯（多種登入方式分派）。 |
| [`lib/flow/signinup/view/sign_in_page.dart`](../../lib/flow/signinup/view/sign_in_page.dart) | `SignInPage` | 登入頁；組合下列四個區塊 widget。進主畫面時帶上推播的餐廳，登入期間新點的優先於啟動時帶來的。 |
| [`lib/flow/signinup/view/sign_in_header_widget.dart`](../../lib/flow/signinup/view/sign_in_header_widget.dart) | `SignInHeaderWidget` | 登入頁頁首視覺（依 MediaQuery 寬度定高）。 |
| [`lib/flow/signinup/view/sign_in_form_widget.dart`](../../lib/flow/signinup/view/sign_in_form_widget.dart) | `SignInFormWidget` | 帳號／密碼輸入表單。 |
| [`lib/flow/signinup/view/sign_in_actions_widget.dart`](../../lib/flow/signinup/view/sign_in_actions_widget.dart) | `SignInActionsWidget` | 登入／註冊主要動作按鈕與訪客入口。 |
| [`lib/flow/signinup/view/third_party_sign_in_widget.dart`](../../lib/flow/signinup/view/third_party_sign_in_widget.dart) | `ThirdPartySignInWidget` | 第三方登入（Google／Apple／Facebook）按鈕列。 |
| [`lib/flow/settings/bloc/settings_bloc.dart`](../../lib/flow/settings/bloc/settings_bloc.dart) | `SettingsBloc` | 設定頁業務邏輯。 |
| [`lib/flow/settings/view/settings_page.dart`](../../lib/flow/settings/view/settings_page.dart) | `SettingsPage` | 設定頁；組合下列三個區塊 widget。 |
| [`lib/flow/settings/view/settings_header_widget.dart`](../../lib/flow/settings/view/settings_header_widget.dart) | `SettingsHeaderWidget` | 設定頁頁首。 |
| [`lib/flow/settings/view/settings_account_section_widget.dart`](../../lib/flow/settings/view/settings_account_section_widget.dart) | `SettingsAccountSectionWidget` | 帳號區塊（登入狀態與登出）。 |
| [`lib/flow/settings/view/settings_info_section_widget.dart`](../../lib/flow/settings/view/settings_info_section_widget.dart) | `SettingsInfoSectionWidget` | 資訊區塊（版本、條款等）。 |
| [`lib/flow/filter/bloc/filter_cuisine_bloc.dart`](../../lib/flow/filter/bloc/filter_cuisine_bloc.dart) | `FilterCuisineBloc` | 篩選頁餐飲菜系分類載入（失敗降級為 `defaultCuisines`）。 |
| [`lib/flow/filter/view/filter_page.dart`](../../lib/flow/filter/view/filter_page.dart) | `FilterPage` | 搜尋條件篩選頁；菜系清單由 `FilterCuisineBloc` 提供，價格、營業中（`open_now` 連動收合時間選擇器）、搜尋半徑（`RadiusChipsWidget`）與排序暫存值以本地狀態管理。 |
| [`lib/flow/filter/view/radius_chips_widget.dart`](../../lib/flow/filter/view/radius_chips_widget.dart) | `RadiusChipsWidget` | 搜尋半徑選項 Chip 元件，支援不限（含 `<= 0` 收斂）、預設級距（500 m～40 km）與合法非預設半徑自訂 Chip 呈現及清除。 |
| [`lib/flow/photo_viewer/view/photo_viewer.dart`](../../lib/flow/photo_viewer/view/photo_viewer.dart) | `PhotoViewer` | 全螢幕照片瀏覽（無 Bloc）。 |
| [`lib/flow/splash/bloc/splash_bloc.dart`](../../lib/flow/splash/bloc/splash_bloc.dart) | `SplashBloc` | 啟動頁業務邏輯。 |
| [`lib/flow/menu_vision/bloc/menu_vision_bloc.dart`](../../lib/flow/menu_vision/bloc/menu_vision_bloc.dart) | `MenuVisionBloc` | AI 多模態菜單視覺識別業務邏輯（事件驅動、狀態模式比對）。 |
| [`lib/flow/menu_vision/models/menu_vision_model.dart`](../../lib/flow/menu_vision/models/menu_vision_model.dart) | `DishCatalogModel`<br>`DishModel`<br>`AllergenModel` | Menu Vision UI model（欄位 non-null），由 BLoC 從 entity 轉換並補上呈現預設值。 |
| [`lib/flow/menu_vision/view/menu_vision_sheet.dart`](../../lib/flow/menu_vision/view/menu_vision_sheet.dart) | `MenuVisionSheet` | 底部動態彈出式菜單看板（包含拍照/選圖、類別 Tab、點餐試算與重試）。 |
| [`lib/flow/menu_vision/view/dish_card.dart`](../../lib/flow/menu_vision/view/dish_card.dart) | `DishCard` | 單道菜色卡片元件（雙語菜名、價格格式化、點餐數量控制）。 |
| [`lib/flow/menu_vision/view/allergen_badge.dart`](../../lib/flow/menu_vision/view/allergen_badge.dart) | `AllergenBadge` | 食材過敏原與辣度警示膠囊標籤（色彩語意化）。 |
| [`lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart`](../../lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart) | `AiFoodieBloc` | AI 智能覓食助理業務邏輯（管理對話歷程、請求 Token 版本控制與樂觀更新）。`AiFoodieState.candidateById` 保存真實店家索引，供 View 判斷卡片能否導航。 |
| [`lib/flow/ai_foodie/models/ai_foodie_model.dart`](../../lib/flow/ai_foodie/models/ai_foodie_model.dart) | `AiFoodieMessageModel`<br>`A2UIComponentModel`（sealed） | AI 覓食 UI model（欄位 non-null），`AiFoodieState.messageModels` 由 entity 即時轉換。 |
| [`lib/flow/ai_foodie/view/ai_foodie_sheet.dart`](../../lib/flow/ai_foodie/view/ai_foodie_sheet.dart) | `AiFoodieSheet` | 底部對話畫布視窗（包含對話串流、GenUI 動態元件容器與輸入欄；輸入欄以 Enter／numpadEnter 送出，IME 組字中或載入中不送出）。 |
| [`lib/flow/ai_foodie/view/comparison_matrix_card.dart`](../../lib/flow/ai_foodie/view/comparison_matrix_card.dart) | `ComparisonMatrixCard` | 橫向滑動餐廳比對卡片（支援特色標籤、評分、價格及點擊導航至詳情頁）。只有對應到真實店家的卡片可點擊；沒有評分時不顯示星等。 |
| [`lib/flow/ai_foodie/view/decision_roulette_dialog.dart`](../../lib/flow/ai_foodie/view/decision_roulette_dialog.dart) | `DecisionRouletteDialog` | 轉盤隨機挑選對話框（視覺化動態指針、勝選呈現與再轉一次控制）。 |
| [`lib/flow/signinup/view/auth_failure_l10n_extension.dart`](../../lib/flow/signinup/view/auth_failure_l10n_extension.dart) | `AuthFailureL10n` | 將 `AuthFailureReason` 領域錯誤列舉映射為本地化 SnackBar 錯誤文字的擴充。 |
| [`lib/flow/announcement/bloc/announcement_bloc.dart`](../../lib/flow/announcement/bloc/announcement_bloc.dart) | `AnnouncementBloc` | 啟動公告業務邏輯：進主頁時的檢查與「重新檢查」共用同一事件；關閉只對非阻擋公告生效，只隱藏到下次冷啟動。要不要顯示、是否阻擋由 `AnnouncementRepository` 決定。 |
| [`lib/flow/announcement/bloc/announcement_event.dart`](../../lib/flow/announcement/bloc/announcement_event.dart) | `AnnouncementEvent`<br>`AnnouncementCheckRequested`<br>`AnnouncementDismissed` | 公告事件定義（sealed，`Equatable`）。 |
| [`lib/flow/announcement/bloc/announcement_state.dart`](../../lib/flow/announcement/bloc/announcement_state.dart) | `AnnouncementState` | 公告狀態：`announcement`（`null` 表示不顯示）與 `isChecking`（檢查中）。 |
| [`lib/flow/announcement/view/announcement_view.dart`](../../lib/flow/announcement/view/announcement_view.dart) | `AnnouncementView` | 公告與阻擋共用的 `Dialog`（寬度上限 480，高度隨內容）：標題與文字可捲動，按鈕固定在下方（有商店頁的平台顯示「前往商店」；阻擋顯示「重新檢查」，公告顯示「關閉」）。 |
| [`lib/flow/announcement/view/announcement_dialog.dart`](../../lib/flow/announcement/view/announcement_dialog.dart) | `AnnouncementDialog` | `showDialog` 的內容：依 `AnnouncementBloc` 顯示 `AnnouncementView`，不再需要時自行關閉；返回鍵等同「關閉」，阻擋時不解除。 |

### 6. 共用元件層 (`lib/features/component/`)

| 檔案路徑 | 關鍵類別 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/features/component/loading_widget.dart`](../../lib/features/component/loading_widget.dart) | `LoadingWidget` | 統一的載入中指示器。 |
| [`lib/features/component/empty_data_widget.dart`](../../lib/features/component/empty_data_widget.dart) | `EmptyDataWidget` | 統一的空資料狀態呈現。 |
| [`lib/features/component/rating_stars.dart`](../../lib/features/component/rating_stars.dart) | `RatingStars` | 星等評分繪製元件（以 Flutter 內建 Icon 取代舊版 11 張 PNG）。 |
| [`lib/features/component/skeleton.dart`](../../lib/features/component/skeleton.dart) | `Skeleton` | Shimmer 骨架屏基底元件。 |
| [`lib/features/component/master_detail_layout.dart`](../../lib/features/component/master_detail_layout.dart) | `MasterDetailLayout` | 寬 ≥ 840 時並排「清單｜詳情」雙欄，其餘寬度只顯示清單；主頁、收藏、探店筆記、美食地圖共用。 |
| [`lib/features/component/adaptive_sheet.dart`](../../lib/features/component/adaptive_sheet.dart) | `showAdaptiveSheet` | 依開啟當下的視窗寬度呈現面板：寬 ≥ 840 為置中 Dialog（寬 640），其餘維持 BottomSheet。 |
| [`lib/features/component/map_carousel.dart`](../../lib/features/component/map_carousel.dart) | `mapCarouselFraction` | 依視窗寬度計算地圖底部卡片列的 `viewportFraction`（窄螢幕維持 0.85）。 |
| [`lib/features/component/cell/main_page/restaurant_item_skeleton.dart`](../../lib/features/component/cell/main_page/restaurant_item_skeleton.dart) | `RestaurantItemSkeleton` | 餐廳列表卡片骨架屏。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_detail_skeleton.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_detail_skeleton.dart) | `RestaurantDetailSkeleton` | 餐廳詳情頁骨架屏；尺寸刻意對齊真實 cell，避免載入完成時版面跳動。 |
| [`lib/features/component/cell/main_page/restaurant_item_cell.dart`](../../lib/features/component/cell/main_page/restaurant_item_cell.dart) | `RestaurantItemCell` | 餐廳列表卡片（列表與最愛頁共用）。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart) | `RestaurantHeadCell` | 詳情頁頁首（名稱、評分、價位）。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart) | `RestaurantInfoCell` | 詳情頁基本資訊列。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_image_cell.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_image_cell.dart) | `RestaurantImageCell` | 詳情頁照片輪播。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_business_hour_cell.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_business_hour_cell.dart) | `RestaurantBusinessHourCell` | 詳情頁營業時間。 |
| [`lib/features/component/cell/restaurant_detail/restaurant_comment_cell.dart`](../../lib/features/component/cell/restaurant_detail/restaurant_comment_cell.dart) | `RestaurantCommentCell` | 詳情頁評論卡片。 |
| [`lib/features/component/ad/banner_ad.dart`](../../lib/features/component/ad/banner_ad.dart) | `BannerAD` | AdMob 底部常駐標準 320x50 橫幅廣告元件，鎖定 50dp 高度佔位消滅版面突跳 (CLS) 並具備頂部邊界線。 |
| [`lib/features/component/ad/interstitial_ad.dart`](../../lib/features/component/ad/interstitial_ad.dart) | `IntersitialAD` | 插頁廣告：進頁 `preload()` 預載，由頁面在離開時 `showIfReady()` 就緒才顯示，`dispose()` 釋放未顯示的廣告。 |
| [`lib/features/component/ad/app_open_ad.dart`](../../lib/features/component/ad/app_open_ad.dart) | `AppOpenAd` | 開屏廣告。 |
| [`lib/features/component/ad/app_lifecycle_reactor.dart`](../../lib/features/component/ad/app_lifecycle_reactor.dart) | `AppLifecycleReactor` | 監聽 App 前景/背景切換以觸發開屏廣告。 |

### 7. 管理層 — 第三方 SDK 封裝 (`lib/features/manager/`)

> 全數採同一套 Singleton 模式：`static final _singleton` + `factory` 回傳同一實例。每個 Manager 只封裝**一個** SDK 的互動細節。

| 檔案路徑 | 關鍵類別 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/features/manager/sign_in_manager.dart`](../../lib/features/manager/sign_in_manager.dart) | `SignInManager` | 登入狀態的單一真實來源（含 `isGuest` 訪客模式判定），供 UI 同步查詢。 |
| [`lib/features/manager/fcm_manager.dart`](../../lib/features/manager/fcm_manager.dart) | `FcmManager` | Firebase Cloud Messaging 推播權限申請、token 管理與訊息處理。點推播後依登入狀態決定去向：已登入或訪客直接進主畫面打開餐廳，停在登入頁時只記進 `initialArguments`，由 `SignInPage` 於完成後取用。 |
| [`lib/features/manager/ad_counter_manager.dart`](../../lib/features/manager/ad_counter_manager.dart) | `AdCounterManager` | 廣告展示次數計數，決定何時顯示插頁廣告。 |
| [`lib/features/manager/google_sign_in_manager.dart`](../../lib/features/manager/google_sign_in_manager.dart) | `GoogleSignInManager` | Google 登入流程。 |
| [`lib/features/manager/apple_sign_in_manager.dart`](../../lib/features/manager/apple_sign_in_manager.dart) | `AppleSignInManager` | Apple 登入流程（iOS 必備）。 |
| [`lib/features/manager/facebook_sign_in_manager.dart`](../../lib/features/manager/facebook_sign_in_manager.dart) | `FacebookSignInManager` | Facebook 登入流程。 |
| [`lib/features/manager/mail_sign_in_up_manager.dart`](../../lib/features/manager/mail_sign_in_up_manager.dart) | `MailSignInUpManager` | Email/密碼註冊與登入。 |
| [`lib/features/manager/auto_sign_in_manager.dart`](../../lib/features/manager/auto_sign_in_manager.dart) | `AutoSignInManager` | 自動登入（憑證持久化與還原）。 |
| [`lib/features/manager/biometric_sign_in_manager.dart`](../../lib/features/manager/biometric_sign_in_manager.dart) | `BiometricSignInManager` | 生物辨識（Face ID / 指紋）登入。 |

### 8. 基礎設施 — 設計 Token 與工具 (`lib/features/`)

| 檔案路徑 | 關鍵類別 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/features/foundation/style/theme_data.dart`](../../lib/features/foundation/style/theme_data.dart) | `AppThemeData` | App 主題定義。`materialLight` 的色票**只做 `ColorScheme.fromSeed`、零 `copyWith` 覆寫**；另提供 `cupertinoLight` 供 iOS 分支使用。 |
| [`lib/features/foundation/style/app_scroll_behavior.dart`](../../lib/features/foundation/style/app_scroll_behavior.dart) | `AppScrollBehavior` | 繼承 `MaterialScrollBehavior`，沿用預設 `dragDevices` 再加入 mouse，讓桌面可用滑鼠拖曳 `PageView`／`ListView`。由 `appRootBuilder` 注入。 |
| [`lib/features/foundation/style/theme_color.dart`](../../lib/features/foundation/style/theme_color.dart) | `ThemeColor` | 色彩 Token 常數。 |
| [`lib/features/foundation/style/theme_size.dart`](../../lib/features/foundation/style/theme_size.dart) | `ThemeSize` | 尺寸與間距 Token 常數。 |
| [`lib/features/foundation/style/theme_font_size.dart`](../../lib/features/foundation/style/theme_font_size.dart) | `ThemeFontSize` | 字級 Token 常數。 |
| [`lib/features/foundation/style/theme_text_style.dart`](../../lib/features/foundation/style/theme_text_style.dart) | `ThemeTextStyle` | 文字樣式 Token。 |
| [`lib/app/constants/constants.dart`](../../lib/app/constants/constants.dart) | `Constants` | 全域常數（API base URL、SharedPreferences key、商店頁網址等）。金鑰已移至 Remote Config（見 `AiModelConfig`）。 |
| [`lib/app/constants/ui_constants.dart`](../../lib/app/constants/ui_constants.dart) | `UIConstants` | UI 專用常數。 |
| [`lib/features/foundation/extension/future_extension.dart`](../../lib/features/foundation/extension/future_extension.dart) | `FutureExtension` | `Future` 的擴充方法。 |
| [`lib/features/foundation/extension/widget_extension.dart`](../../lib/features/foundation/extension/widget_extension.dart) | `BuildContextExtension` | 主題以外的 `BuildContext` 擴充集中於此：`isExpandedWidth`（寬 ≥ `ThemeSize.size840` 的響應式斷點）、`isInDialog`、`runAfterFrame`／`waitForFrame`，以及 `showAppSnackBar`（先清除顯示中的 SnackBar 再顯示新訊息；查無 `ScaffoldMessenger` 時安全略過；鍵盤開啟時改 floating 並上移到鍵盤上方）。 |
| [`lib/features/foundation/extension/theme_extension.dart`](../../lib/features/foundation/extension/theme_extension.dart) | `ThemeContextExtension` | 主題存取語法糖：`context.theme`／`colorScheme`／`textTheme`，等同 `Theme.of(context)`；builder 內須用該 builder 自己的 context。 |
| [`lib/features/foundation/extension/app_error_code_l10n_extension.dart`](../../lib/features/foundation/extension/app_error_code_l10n_extension.dart) | `AppErrorCodeL10n` | 以窮盡式 `switch` 將 `AppErrorCode` 映射為多語系訊息（`unexpected` 沿用 `error_and_retry`）。 |
| [`lib/features/utils/tuple.dart`](../../lib/features/utils/tuple.dart) | `Tuple2` … `Tuple7` | 泛型多值容器。<br>⚠️ **Dart 3 已內建 Records**，新程式碼應優先使用 `(a, b)` 語法，本檔屬既有程式碼的相容保留。 |
| [`lib/features/utils/view_utils.dart`](../../lib/features/utils/view_utils.dart) | `ViewUtils` | 通用 UI 輔助（對話框、提示等）。 |
| [`lib/features/utils/utils.dart`](../../lib/features/utils/utils.dart) | `Utils` | 泛用工具函式集。 |
| [`lib/features/utils/platform_capabilities.dart`](../../lib/features/utils/platform_capabilities.dart) | `platformCapabilities()` | 平台能力閘門：回傳 `ads`／`pushNotifications`／`mapMode`／`camera`／`appleSignIn`／`storeUrl`（本 App 商店頁網址；`null` 代表沒有商店按鈕且公告不得阻擋），呼叫點只讀能力、不判平台。 |

### 9. 資料傳輸與在地化 (`lib/models/`、`lib/l10n/`、`lib/gen/`)

| 檔案路徑 | 關鍵類別 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`lib/models/filter_configs.dart`](../../lib/models/filter_configs.dart) | `FilterConfigs`<br>`SortBy` | 搜尋篩選條件 UI 模型（價位、營業中開關、營業時間、搜尋半徑、菜系、排序方式），於 `fromUI` 強制正規化 `openNow`/`openAt` 互斥與 `_maxRadiusMeters`（40,000 公尺）邊界，並以 `SortBy` 窮盡式輸出排序文案。 |
| [`lib/generated/l10n.dart`](../../lib/generated/l10n.dart) | `S` | `intl_utils` 產生的在地化存取類別（en / zh_TW）。 |
| [`lib/gen/assets.gen.dart`](../../lib/gen/assets.gen.dart) | `Assets` | `flutter_gen` 產生的型別安全資源路徑。 |

### 10. Firestore 規則與測試（App 目錄根層）

| 檔案路徑 | 關鍵內容 | 單一職責 (Single Responsibility) |
| :--- | :--- | :--- |
| [`firestore.rules`](../../firestore.rules) | — | Firestore 安全規則的唯一來源，未列出的路徑一律拒絕。長度上限對應 `FoodMapEntity`、`FoodMapItemEntity` 的常數，修改時須同步。 |
| [`firestore_tests/firestore.rules.test.mjs`](../../firestore_tests/firestore.rules.test.mjs) | — | 以 Firestore Emulator 測試現有讀寫路徑（允許）與越權操作（拒絕），由 `make test_rules` 與 PR CI 的 `Firestore Rules` job 執行。 |
| [`docs/manuals/firestore-rules-guide.md`](../manuals/firestore-rules-guide.md) | — | 規則的本機測試、部署、驗證與回復步驟。 |
