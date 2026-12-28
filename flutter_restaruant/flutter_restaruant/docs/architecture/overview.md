# Finding Restaurant App - 整體架構概覽 (Overview)

> 「差勁的程式員只擔心程式碼，優秀的程式員關心資料結構。」 —— Linus Torvalds

`flutter_restaruant` 是一個餐廳探索與收藏的 Flutter App。資料來源為 **Yelp Fusion API**（搜尋、詳情、評論）與 **Cloud Firestore**（使用者最愛清單、UGC 探店筆記），並整合多種第三方登入、FCM 推播與 AdMob 廣告。

本專案採 **Clean Architecture 三層分離** + **BLoC 單向資料流** + **GetIt 依賴注入**。

---

## 🏗️ 核心架構分層

依賴方向嚴格單向：**Presentation → Domain ← Data**。`domain/` 是最內層，不依賴任何外層或第三方套件。

```text
  ┌────────────────────────────────────────────────────────────┐
  │                 表現層 (Presentation Layer)                │
  │  lib/flow/<feature>/view/  ── Page + Widget                │
  │  lib/flow/<feature>/bloc/  ── Bloc / Event / State         │
  │  lib/features/component/  [Cell] [Ad] [Loading]            │
  │  lib/features/foundation/style/  ── Design Tokens          │
  └─────────────────────────────┬──────────────────────────────┘
                                │ 發送 Event / 監聽 State
                                ▼
  ┌────────────────────────────────────────────────────────────┐
  │              路由與注入接縫 (Composition Root)             │
  │   [routesTable]  ── BlocProvider + GetIt.I<Repository>()   │
  │   [setupInjection]  ── GetIt 註冊介面 → 實作                │
  └─────────────────────────────┬──────────────────────────────┘
                                │ 建構子注入 Repository 介面
                                ▼
  ┌────────────────────────────────────────────────────────────┐
  │                   領域層 (Domain Layer)                    │
  │   lib/domain/repositories/  ── abstract interface class    │
  │   ⚠️ 介面層乾淨：6 個介面皆不 import data_layer            │
  │   lib/domain/entities/      ── Entity (業務模型)            │
  │   🔴 11 個 Yelp entity 反向 import api/dto（見下方）       │
  │   ✅ 新增 AI entities (DishItem/Allergen/A2UI) 零依賴 DTO   │
  └─────────────────────────────▲──────────────────────────────┘
                                │ implements（依賴反轉）
                                │ ▲ 但 entity 有反向 import ─┐
  ┌─────────────────────────────┴──────────────────────────────┐
  │                    資料層 (Data Layer)                     │
  │   lib/data_layer/repositories/  ── Repo 實作                │
  │   lib/api/dto/                  ── Dto (@JsonSerializable) │
  │   lib/data_layer/datasources/   ── FavorDataSource,        │
  │                                    AiModelConfig           │
  └─────────────────────────────┬──────────────────────────────┘
                                │
                                ▼
  ┌────────────────────────────────────────────────────────────┐
  │                外部資源 (External Sources)                 │
  │  [APIClz @RestApi] ──► Yelp Fusion API (經 Dio)            │
  │  [FavorDataSource] ──► Cloud Firestore                     │
  │  [FirebaseAI]      ──► Google AI (Gemini 3.5 Flash Lite)   │
  │  [Manager × 9]     ──► Firebase Auth / FCM / 生物辨識 / 廣告 │
  └────────────────────────────────────────────────────────────┘
```

### 1. 領域層 (Domain Layer) — 架構的錨點（但錨沒有完全打穩）

- **不依賴 I/O 技術**：`lib/domain/` 除 `entities/app_error_code.dart` 外**沒有** import `dio`、`cloud_firestore`、`shared_preferences`、`retrofit`。這個唯一例外（A-8.1）只拿 `DioException`／`DioExceptionType`／`Response` 做型別比對來分類例外，不建立 client、不發起任何 I/O；業務契約仍獨立於任何網路／資料庫技術。
- **`abstract interface class` 契約**：八個 Repository 介面（`MainRepository`、`RestaurantDetailRepository`、`FavorRepository`、`SignInRepository`、`SettingsRepository`、`MenuVisionRepository`、`AiFoodieRepository`、`ReviewSummaryRepository`）以 Dart 3 的 `abstract interface class` 宣告，明確表達「只能被 implement，不能被 extend」。**這 8 個介面檔案全數乾淨**，不 import 任何 data_layer 內容。PR #160 另新增 4 個 Yelp 介面（`YelpBusinessRepository`、`YelpEventRepository`、`YelpCategoryRepository`、`YelpAutocompleteRepository`），同樣不 import data_layer，但依設計直接回傳 DTO（import `api/dto`）。
- **Entity 為業務模型**：除既有 Yelp 相關的 11 個模型（`RestaurantEntity`、`RestaurantDetailEntity`、`UserEntity`、`ReviewEntity` 等）外，包含 AI 視覺菜單領域的 `DishItemEntity`、`AllergenInfo` 與 `A2UIComponent` sealed 階層，以及評論智慧摘要領域的 `ReviewSummaryEntity`、`ReviewDetailEntity`。新加入的 AI 領域模型實現了無 DTO 污染的高品味架構。AI 領域 entity（`A2UIComponent` 階層、`AiFoodieMessage`、`DishItemEntity`、`AllergenInfo`、`ReviewSummaryEntity`、`ReviewDetailEntity`）以 `@JsonSerializable(checked: true)` 產生 `fromJson`／`toJson`，欄位全 nullable、如實反映 LLM 回傳；A2UI 協定外殼 `{component_type, data}` 由 sealed 基底類別的分派器 `A2UIComponent.fromJson` 與 `toEnvelopeJson()` 成對處理。

#### 📌 分層邊界說明：Entity 與 DTO 的關係（資料驅動分層架構 As-Designed）

本專案採用「`Infra (DTO, API, DB) ← Domain (UseCase, Entity) ← Data Layer (Repository) ← BLoC ← Presentation`」之分層拓撲：

- **以底層傳輸契約為基石**：`Infra/DTO` 定義原始資料結構，`Domain` 建立在 `Infra` 之上。因此 Entity 提供 `fromDto` 建構子，將底層 DTO 轉化為高階領域模型，乃本專案既定之高內聚實作方式：
```dart
// lib/domain/entities/restaurant_entity.dart:1
import '../../api/dto/dto_barrel.dart';

factory RestaurantEntity.fromDto(YelpRestaurantSummaryDto dto) => ...
YelpRestaurantSummaryDto get toDto => ...
```

- **解除循環依賴**：曾有 **`AccountDto` ⇄ `UserEntity` 構成直接循環 import**（`account_dto.dart` import domain 取得 `AccountType`，`user_entity.dart` import data_layer dto）。已於 PR #112 藉由在 Data Layer 定義專屬的 `AccountType`（含 `@JsonValue` 與雙向映射）、Domain Layer 定義純業務用的 `AccountTypeModel` 完成解耦，徹底切斷 `AccountDto` 對 Domain 的 import，消除了檔案之間的直接循環引用。
- **無須額外 Mapper 抽象**：在單一後端（Yelp API / Firebase）的實務情境下，若將 `fromDto` 抽離至獨立 Mapper 類別，純屬形式主義的無效轉發（儀式稅）。`fromDto` 由 Entity 自行封裝，維持程式碼短小精悍。
- **DTO 永不外洩**：轉換一律在資料層與領域層內部完成，`Presentation`（UI 與 BLoC）完全不認識 DTO，確保表現層的純淨度。

> 🐧 **Linus 式評註**：依賴關係必須服務於真實問題。在「Infra 為契約、Domain 居中組裝」的架構下，`Entity.fromDto` 是最直接、最少樣板代碼的設計。不需要為了滿足教科書圓圈圖而多寫一層 Mapper 搬運代碼。

另曾有橫向洩漏：`sign_in_repository.dart:2` 與 `restaurant_business_time_entity.dart:2` import `features/utils/utils_barrel.dart`，而該 barrel 間接拉進 `geolocator` 與 `url_launcher`——後續已隨基礎設施整理收斂。

### 2. 資料層 (Data Layer) — 實作契約，向內依賴

- **`*Repo` implements `*Repository`**：`MainRepo`、`RestaurantDetailRepo`、`FavorRepo`、`SignInRepo`、`SettingsRepo`、`MenuVisionRepo`、`AiFoodieRepo`、`ReviewSummaryRepo`、`UgcNoteRepo`、`FoodMapRepo`、`FoodCrawlRepo`、`AnnouncementRepo`，以及 PR #160 新增的 `YelpBusinessRepo`、`YelpEventRepo`、`YelpCategoryRepo`、`YelpAutocompleteRepo`。依賴方向朝內——`data_layer` import `domain`，反之絕無。
- **Dto 與 Entity 分離**：`lib/api/dto/` 下的 `Yelp*Dto` 以 `@JsonSerializable` 標註，由 `json_serializable` 產生 `*.g.dart`。Dto 是 API 線上格式的鏡射（欄位名對齊 Yelp JSON），Entity 才是 App 內部使用的模型；AI 菜單辨識、評論摘要與美食巡禮行程則透過 `lib/data_layer/models/` 的 `menu_analysis_schema.dart`、`review_summary_schema.dart`、`ai_foodie_schema.dart`、`food_crawl_schema.dart` 定義 Gemini Structured Output Schema，輸出由對應的 Repository 映射為領域 Entity。
- **轉換點明確**：`RestaurantEntity.fromDto(dto)` 一律在 `data_layer` 內呼叫（`main_repo.dart:63`、`restaurant_detail_repo.dart:22,29`、`sign_in_repo.dart:43`、`favor_data_source.dart:52`）。**Dto 永不外洩到 Presentation 層。**
- **`FavorDataSource`**：最愛清單在 Firestore 的**單一存取點**，每個最愛項目以 subcollection `favors/{uid}/items/{restaurant_id}` 結構儲存。內含空字串 uid 的 guard——少了它 Firestore 會拋 `ArgumentError`。
- **`UgcNoteDataSource`**：UGC 探店筆記在 Firestore（`ugc_notes` 集合）的**單一存取點**，依 `created_at` 降序讀取並轉換 `Timestamp`，對損毀或無效媒體之文件採逐筆容錯略過。
- **`FoodMapDataSource`**：共編美食地圖在 Firestore 的**單一存取點**，採頂層集合 `food_maps/{mapId}`、餐廳子集合 `food_maps/{mapId}/items/{restaurantId}` 與防枚舉索引 `food_map_invites/{inviteCode}`，負責 8 碼邀請碼生成／加入、成員與餐廳 CRUD、批次匯入與讚／倒讚投票更新。

### 3. 表現層 (Presentation Layer)

- **Feature-First 目錄**：`lib/flow/<feature>/` 下再分 `bloc/` 與 `view/`，每個 feature 自成一個垂直切片（main、restaurant、favor、signinup、settings、splash、filter、photo_viewer、menu_vision、ai_foodie、autocomplete、notes、food_maps、food_crawl）。
- **BLoC 單向資料流與 `setState` 邊界**：
  - **必須使用 BLoC**：凡頁面、BottomSheet（`MenuVisionSheet`、`AiFoodieSheet`、`NoteRestaurantSummarySheet`、`AddToFoodMapSheet`、`ImportFavoritesSheet`、`FoodCrawlSheet`）或獨立卡片（`ReviewSummaryCard`）需要存取 `Repository` / `GetIt`、執行非同步外部 I/O 或管理載入／失敗／重試狀態機時，一律建置對應 BLoC；View 層不直接依賴 Repository。
  - **僅限 `StatefulWidget` (`setState`)**：只允許用於純本地、無外部資料存取的短生命週期 UI 狀態或控制器（如 `PhotoViewer` 縮放分頁、表單暫存選取、展開收合）。同一頁面可兩者並存：`FilterPage` 的菜系清單由 `FilterCuisineBloc` 載入，表單暫存值（價格、營業中開關、營業時間、搜尋半徑、排序、選取菜系）留在 `State`。
  - **彈窗 BLoC 生命週期**：獨立開啟的 Sheet 若在 `initState` 本地建立 BLoC，須保留可選 `bloc` 注入參數，並僅於自行建立時在 `dispose` 呼叫 `close()`。
- **State 建模規範**：`Bloc<Event, State>` + `Equatable`。新模組優先採 `sealed class <Feature>State` 搭配 Pattern Matching（如 `MenuVisionState`、`NotesFeedState`、`NoteRestaurantSheetState`、`FoodMapsState`、`FoodMapDetailState`、`AddToFoodMapState`、`ImportFavoritesState`、`FoodCrawlState`），其餘則以具名子類別表達，而非單一 class 塞 `isLoading` 布林旗標——狀態互斥性由型別系統保證。Menu Vision 與 AI 覓食由 BLoC 將 nullable entity 轉為欄位 non-null 的 UI model（`lib/flow/<feature>/model/`），呈現用預設值集中於轉換處，View 只讀 UI model。
- **Design Tokens**：`lib/features/foundation/style/` 下的 `AppThemeData`、`ThemeColor`、`ThemeSize`、`ThemeFontSize`、`ThemeTextStyle`。

### 4. 跨層設施 (Cross-cutting)

- **`Manager` 層（9 個）**：`SignInManager`、`FcmManager`、`AdCounterManager`、`GoogleSignInManager`、`AppleSignInManager`、`FacebookSignInManager`、`MailSignInUpManager`、`AutoSignInManager`、`BiometricSignInManager`。全數採**同一套 Singleton 模式**（`static final _singleton` + `factory` 回傳），各自封裝一個第三方 SDK 的互動細節。
- **`FlutterInspector`（debug-only）**：`lib/app/di/inspector.dart` 的頂層 `final FlutterInspector?`，`kDebugMode` 為 `false` 時恆為 `null`，所有引用點成為 dead code 被 tree-shaking 移除。

---

## 🛠️ 架構設計原則與「好品味」

### 1. 依賴反轉是靠 GetIt 註冊「介面 → 實作」落實的

`lib/app/di/injection.dart` 的註冊全部以**介面**為 key、**實作**為 value：

```dart
getIt.registerLazySingleton<MainRepository>(
    () => MainRepo(favorDataSource: getIt<FavorDataSource>()));
```

Presentation 層要 `MainRepository`（介面），拿到的是 `MainRepo`（實作）。**Bloc 完全不知道實作類別的存在**——這讓測試時可注入 fake，也讓資料來源抽換不波及 UI。全數使用 `registerLazySingleton`：第一次取用才建構，之後共用同一實例。

### 2. `routesTable` 是 Composition Root

`lib/app/routes/routes_table.dart` 是全 App 唯一把「路由 → Bloc → Repository」三者接起來的地方（`AnnouncementBloc` 不屬於任何路由，由 `main.dart` 的 `builder:` 建立）：

```dart
MainPage.routeName: (context) => BlocProvider<MainBloc>(
    create: (_) => MainBloc(repository: GetIt.I<MainRepository>()),
    child: const MainPage()),
```

- **Bloc 的生命週期綁定路由**：`BlocProvider` 建在 route builder 內，頁面 pop 時 Bloc 自動 dispose，不需手動管理。
- **Page 本身是 `const`**：Page widget 不接收 Bloc，靠 `context.read<MainBloc>()` 取用，因此可宣告為 `const`，減少重建成本。
- **純 UI 頁面不硬套 `BlocProvider`**：無 `Repository` 相依、僅處理純本地 UI 狀態或啟動導頁判斷的頁面（如 `PhotoViewer`、`SplashPage`）直接建構；`FilterPage` 因需載入菜系分類，於 `routesTable` 掛載 `BlocProvider<FilterCuisineBloc>`。

### 3. 攔截器順序決定除錯工具看得到什麼

`lib/api/api_clz.dart` 的 `dioClient` 以 IIFE 建構，最終的攔截器鏈為三層：

| # | Interceptor | 註冊處 | 條件 |
| :--- | :--- | :--- | :--- |
| 0 | `LogInterceptor(requestBody: true, responseBody: true)` | `dio_client.dart:24` | `isLogEnabled` 預設 `true`，**無 `kDebugMode` 圍堵** |
| 1 | `InterceptorsWrapper` — 注入 `Authorization` | `api_clz.dart:57`（經 `interceptWraps`） | 恆常 |
| 2 | `FlutterInspectorDioInterceptor` | `api_clz.dart:71` | `kDebugMode && inspector != null` |

Dio 的 request 攔截器**依註冊順序正向執行**（0→1→2），response/error 則**反向**（2→1→0）。

**Inspector 排在 auth 之後是正確且必要的**：它的 `onRequest` 以 `requestHeaders: options.headers` 取當下快照，因此看得到已注入的 `Authorization`。順序反過來，除錯面板會顯示一個沒有 Authorization 的假請求——那正是排查 401 時最會誤導人的畫面。

> 🔴 **已知缺陷：`LogInterceptor` 會在 release build 印出完整請求與回應**
>
> `DioClient` 的 `isLogEnabled` 預設 `true` 且呼叫端未覆寫，因此 `LogInterceptor(requestBody: true, responseBody: true)` **在 release 版仍然生效**，把完整 request/response body 寫進 stdout。這與 Inspector 嚴謹的 `kDebugMode` 雙重防護形成明顯落差——一邊嚴防除錯資訊外洩，另一邊預設全開。
>
> 附帶一個一致性問題：`LogInterceptor` 位於 index 0、**早於** auth 注入，所以它印的 header **不含** `Authorization`。同一個請求，兩個除錯管道顯示兩份不同的 header 快照。
>
> **建議修法**：`isLogEnabled` 預設改為 `kDebugMode`，並將其註冊順序移到 auth 之後。

### 4. Theme 必須繞過 `PlatformApp` 的 Cupertino 分支

iOS 走 `CupertinoApp` 分支時 `material:` 的設定**根本不會被呼叫**，Material widget 會退回 Flutter 預設色票。因此 `main.dart` 額外用 `builder:` 包一層 `Theme`，讓兩個平台都吃得到 `AppThemeData.materialLight`。

`AppThemeData` 的色票只做 `ColorScheme.fromSeed`，**零 `copyWith` 覆寫**——種子色決定整組色階，不手動微調個別顏色，避免色票之間互相矛盾。

### 5. Debug 工具絕不進 production build

`lib/app/di/inspector.dart` 以三元運算在**編譯期**決定：

```dart
final FlutterInspector? inspector = kDebugMode ? FlutterInspector(...) : null;
```

`kDebugMode` 是編譯期常數，release build 中整個 `FlutterInspector(...)` 建構式成為不可達分支，連同其傳遞相依一併被 tree-shaking 移除。所有使用端（`main.dart` 的 `navigatorObservers`、`MagicalTap`、`api_clz.dart` 的攔截器、`splash_page.dart` 的 FAB）皆為 `null` 檢查或 `?.` 呼叫，release 行為零改變。

這道防線的必要性在於：除錯面板會顯示**完整的請求／回應 body（含 `Authorization` header）**。若隨 release 出貨，等同把 API 金鑰直接攤給終端使用者。
