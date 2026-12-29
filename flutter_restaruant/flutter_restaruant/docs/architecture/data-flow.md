# Finding Restaurant App - 數據流與功能流程 (Data Flow)

> 「好的程式碼沒有特殊情況。」 —— Linus Torvalds

本文件剖析 App 內核心功能的運作流程、狀態移轉與數據傳遞軌跡，涵蓋「App 啟動與依賴組裝」、「餐廳搜尋與最愛合併」、「最愛狀態雙向同步」、「登入流程分派」與「除錯工具接線」等主要路徑。

---

## 1. App 啟動與依賴組裝流程 (Bootstrap & Composition)

啟動順序是**有意義的依賴序**，不可任意調換：Flutter binding → DI 註冊 → 外部服務並行初始化 → 登入狀態載入 → `runApp`。

```text
  main()
    │
    ├─ 1. WidgetsFlutterBinding.ensureInitialized()
    │     （必須最先：後續 platform channel 呼叫的前提）
    │
    ├─ 2. setupInjection()
    │     GetIt 註冊「介面 → 實作」，全數 registerLazySingleton
    │     ┌──────────────────────────────────────────────┐
    │     │ DioClient / APIClz                           │
    │     │ SignInManager / FcmManager / AdCounterManager│
    │     │ FavorDataSource                              │
    │     │ MainRepository        → MainRepo             │
    │     │ RestaurantDetailRepository → RestaurantDetailRepo│
    │     │ FavorRepository       → FavorRepo            │
    │     │ SignInRepository      → SignInRepo           │
    │     │ SettingsRepository    → SettingsRepo         │
    │     │ AnnouncementRepository → AnnouncementRepo    │
    │     └──────────────────────────────────────────────┘
    │     ※ 只註冊工廠函式，尚未建構任何實例（lazy）
    │
    ├─ 3. MobileAds.instance.initialize()（不 await）
    │     其 Future 直接包進 BannerADState 交由消費端等待
    │     getIt.registerSingleton<BannerADState>(...)
    │     ⚠️ 這是唯一的 eager singleton，且註冊點在 main.dart
    │        而非 injection.dart——讀 injection.dart 會誤以為那是全部
    │
    ├─ 4. try { await Future.wait([...]); ... } catch (e, st)
    │     ├─ Constants.init()          （PackageInfo）
    │     ├─ Firebase.initializeApp(...)
    │     ├─ S.load(系統語系)
    │     ├─ SignInManager().loadPrefs()
    │     │     （於 runApp 前載入，使 isGuest 可被 UI 同步查詢，
    │     │       SplashPage 才不需要 await 就能決定導向哪一頁）
    │     └─ [debug] registerSharedPreferencesSource()
    │     （後續依序啟動 FirebaseAppCheck.activate、unawaited(getIt<AnnouncementRepository>().check())、FcmManager().init()；
    │       任一環節拋錯由 catch 記錄 Logger().e，不阻斷後續 runApp。
    │       check() 不等待，這個 catch 接不到它的例外：抓取與讀取關閉紀錄失敗由 AiModelConfig、AnnouncementRepo 自行記錄。
    │       第一幀由 AnnouncementBloc 再次檢查，進行中則共用同一次抓取）
    │
    └─ 5. runApp(const FindingRestaruantApp())
              │
              ▼
       ┌───────────────────────────────────────────────────────────────────────┐
       │  PlatformApp                                                          │
       │   ├─ navigatorKey ─────► 全域 NavigatorState                          │
       │   ├─ navigatorObservers ► [debug] inspector                           │
       │   ├─ routes: routesTable                                              │
       │   ├─ material: → MaterialAppData                                      │
       │   ├─ cupertino: → CupertinoAppData                                    │
       │   └─ builder: ─┬─ Theme(AppThemeData)                                 │
       │                │   └─ ScaffoldMessenger                               │
       │                │       └─ Scaffold（透明根）                          │
       │                │           └─ ScrollConfiguration                     │
       │                │               └─ BlocProvider<AnnouncementBloc>      │
       │                │                   └─ AnnouncementGate                │
       │                │                       ├─ Navigator（公告時排除焦點） │
       │                │                       ├─ ModalBarrier（公告時）      │
       │                │                       └─ AnnouncementView（公告時）  │
       │                └─ [debug] MagicalTap (5 連點)                         │
       └───────────────────────────────────────────────────────────────────────┘
```

### ~~🔴 關鍵風險：`Future.wait` 無錯誤處理，任一項失敗即白屏~~ ✅ 已修復

> **實查更新**：`lib/main.dart:43-82` 已將原先無防護的 `Future.wait([...]).then(...)` 改為 `try { await Future.wait([...]); ... } catch (e, st)` 完整包覆，並把 `runApp(const FindingRestaruantApp())` 置於 `try/catch` 之後確保必定執行，同時消除了永久白屏風險與 `.then()` 規範違反：

```dart
try {
  await Future.wait([
    Constants.init(),
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    S.load(ui.PlatformDispatcher.instance.locale),
    SignInManager().loadPrefs(),
    if (kDebugMode) registerSharedPreferencesSource(),
  ]);
  // FirebaseAppCheck.activate / unawaited(getIt<AnnouncementRepository>().check()) / FcmManager().init() ...
} catch (e, st) {
  Logger().e('Initialization failed', error: e, stackTrace: st);
}

runApp(const FindingRestaruantApp());
```

<details>
<summary>歷史紀錄（修復前之舊版問題描述）</summary>

`Future.wait` 的語意是**任一 Future reject，整體即 reject**。舊版 `.then()` 之後沒有 `.catchError`，也沒有 `try/catch`：

```dart
Future.wait([
  Constants.init(),                      // PackageInfo.fromPlatform()
  Firebase.initializeApp(...),
  S.load(...),
  SignInManager().loadPrefs(),           // ← 只有這個自己包了 try/catch
]).then((_) {
  FcmManager().init();
  runApp(const FindingRestaruantApp());  // ← reject 時永不執行
});
```

`Firebase.initializeApp()` 或 `Constants.init()` 若拋例外，`runApp()` **永遠不會被呼叫**——App 停在原生啟動畫面，使用者看到永久白屏，且沒有任何錯誤訊息可循。

> 🐧 **附帶品味問題**：本專案 style guide 明令「禁止 `.then()`」（§7.5），而舊版 `main()` 宣告為 `async` 卻全程不用 `await`，還掛了 `// ignore: unawaited_futures` 壓警告。改成 `await Future.wait([...])` 後接 `try/catch` 即可一次修掉風險與規範違反。
</details>

### 關鍵細節：為什麼登入狀態要在 `runApp` 之前載入

`SplashPage` 的導向判斷是 `SignInManager().isGuest ? MainPage : SignInPage`——這是一次**同步**讀取。若登入狀態改為在 UI 中非同步載入，`SplashPage` 就得先渲染一個不確定狀態、再等結果跳轉，使用者會看到閃爍。**把非同步收斂在 `runApp` 之前，UI 層就只剩同步查詢，特殊情況直接消失。**

點推播啟動時的餐廳走同一條路：`FcmManager().init()` 在 `runApp` 前把它記進 `initialArguments`（先讀系統推播，沒有才讀啟動 App 的本機通知）；`SplashPage` 取出並清空後，不論下一頁是哪一頁都當作 route arguments 帶過去，由 `MainPage` 打開詳情頁。途中經過登入頁時，由 `SignInPage` 接續傳遞（見 §6 登入流程分派）。

### 關鍵細節：`builder:` 為何必須包一層 `Theme`

`PlatformApp` 在 iOS 走 `CupertinoApp` 分支時，`material:` 提供的 `MaterialAppData` **根本不會被呼叫**，Material widget 會退回 Flutter 預設色票（藍色）。因此 `builder:` 額外包一層 `Theme(data: AppThemeData.materialLight)`：

- **iOS**：沒有 `MaterialApp` 可繼承，這層是唯一的 Material 主題來源。
- **Android**：與 `MaterialAppData` 的設定重疊，但值相同故無害。

一個 `builder:` 同時解決兩個平台，不需要 `if (Platform.isIOS)` 分支。

同一層也注入 `ScaffoldMessenger` 與透明根 `Scaffold`：`CupertinoApp` 不自帶 messenger，Cupertino 頁面也沒有 Material `Scaffold` 可承載 SnackBar。Android 會與 `MaterialApp` 自帶的 messenger 重疊，實際生效的是內層這個。根 `Scaffold` 設 `resizeToAvoidBottomInset: false`，鍵盤開啟時改由 `showAppSnackBar` 依 `viewInsets` 把 SnackBar 改為 floating 並上移。

`appRootBuilder` 最內層的 `ScrollConfiguration(AppScrollBehavior)` 包住公告層與 Navigator，讓所有捲動元件都能用滑鼠拖曳。它位於 `MaterialApp`／`CupertinoApp` 自帶的 `ScrollConfiguration` 之下，捲動元件取用最近一層，因此兩個分支都生效；不需在 `MaterialAppData.scrollBehavior` 另外指定。

公告層（`BlocProvider<AnnouncementBloc>` ＋ `AnnouncementGate`）是 `builder:` 交給 `appRootBuilder` 的 `child`：位置在 Navigator 之上，換頁與清空堆疊都移除不了它，同時仍在 `Theme` 與 `ScaffoldMessenger` 之內。

---

## 2. 餐廳搜尋流程：兩個資料源的合併 (Search & Favor Merge)

這是 App 最核心的資料流，也是**唯一需要合併兩個獨立資料源**的路徑：Yelp API 提供餐廳資料，Firestore 提供該使用者的最愛狀態。

```text
  MainPage (UI)          MainBloc              MainRepo           Yelp API / Firestore
      │                     │                      │                       │
      │─ 1. add(FetchSearchInfo) ─►                │                       │
      │                     │                      │                       │
      │                     ├─ 2. 取得目前 GPS 座標  │                       │
      │                     │   Utils.getCurrentPosition()                 │
      │                     │                      │                       │
      │                     ├─ 3. 判斷是否為載入更多 │                       │
      │                     │   isLoadMore = summaryInfoSet.isNotEmpty     │
      │                     │                      │                       │
      │                     ├─ 4. [僅首次] emit(InProgress())              │
      │◄── 顯示 Loading ────┤   （載入更多時不 emit，避免整頁閃爍）          │
      │                     │                      │                       │
      │                     │─ 5. fetchYelpSearchInfo(lat,lng,...) ─►      │
      │                     │                      │                       │
      │                     │                      ├─ 6. 重入守衛           │
      │                     │                      │   if (_isLoading)     │
      │                     │                      │     → 改走本地過濾     │
      │                     │                      │                       │
      │                     │                      │─ 7. businessesSearch ─►│ Yelp
      │                     │                      │◄── YelpSearchDto ─────│
      │                     │                      │                       │
      │                     │                      │─ 8. fetchFavorEntities() ─►│ Firestore
      │                     │                      │    .copyWith(favor)│       │ (favors/{UID}/items)
      │                     │                      │                    │       │
      │◄─────── Entities ───│◄────── Entities ─────│◄───────────────────│       │
      │                     │                      ├─ 9. 合併兩源           │
      │                     │                      │   dto → Entity.fromDto│
      │                     │                      │       .copyWith(favor)│
      │                     │                      │                       │
      │                     │                      ├─ 10. 累積至 summaryInfoSet
      │                     │                      │    _offset += limit    │
      │                     │◄── List<RestaurantEntity> ──                 │
      │                     │                      │                       │
      │                     ├─ 11. emit(Success | LoadMoreSuccess)         │
      │◄── BlocBuilder 重建 ─┤                      │                       │
```

### 關鍵細節：Dto → Entity 的轉換點

轉換一律發生在 **data layer 內部**（`main_repo.dart:63`）：

```dart
List<RestaurantEntity> fetchedEntities = (searchDto.businesses ?? []).map((dto) {
  bool isFavor = favorIds.contains(dto.id);
  return RestaurantEntity.fromDto(dto).copyWith(favor: isFavor);
}).toList();
```

- **`YelpRestaurantSummaryDto` 在執行期永不越過 Repository 邊界**——Bloc 與 UI 拿到的一律是 `RestaurantEntity`。這讓 Yelp 改欄位名時，衝擊被限制在 Dto 與 `fromDto` 兩處。
- **`copyWith(favor:)` 是合併點**：Yelp 不知道使用者收藏了什麼，最愛狀態只能在此疊加。

> 🔴 **但 import 層級並未隔離**：`fromDto` / `toDto` 是寫在 **Entity 自己身上**的成員（11 個 entity 皆然），因此 `domain/entities/` 反向 import 了 `api/dto/`。執行期的資料不會外洩，編譯期的依賴卻已經反向。詳見 [`overview.md` 的架構缺陷章節](./overview.md#-已知架構缺陷entity-反向依賴-dto)。

### 關鍵細節：`_isLoading` 重入守衛與 `_activeRequestId` 競態防護

```dart
final bool isNewSearch = term != null;
if (isNewSearch) {
  _offset = 0;
  _keyword = term.trim();
  summaryInfoSet.clear();
} else if (_isLoading) {
  return _getSortedInfoList(sortByStr, summaryInfoSet.toList());
}
```

使用者快速滑動觸發連續分頁請求時，若不擋下，`_offset` 會被重複遞增造成**分頁跳號**（漏掉整頁資料）。守衛的做法不是丟棄請求，而是**直接返回目前快取的排序清單**——使用者仍會看到列表更新，不會覺得 App 沒反應；若傳入新關鍵字搜尋（`term != null`）則強制重置分頁與快取。此外，透過單調遞增的 `_activeRequestId` 序號檢查，非同步請求返回時若小於當前序號即判定過期丟棄，徹底杜絕競態覆蓋。`_isLoading` 在 `finally` 中於符合當前請求序號時還原，確保例外路徑不會永久卡死。

### 關鍵細節：`_offset` 1,000 筆 Yelp 分頁硬上限防禦

Yelp Fusion API 硬性規定 `offset + limit <= 1000`，滑動累積超過 1,000 筆時會回傳 `400 Bad Request` 導致 App 拋錯崩潰。`MainRepo` 在發起遠端請求前實施邊界防禦：
- 若 `_offset >= 1000`，直接返回既有快取資料，不再對遠端發動請求。
- 若 `_offset + limit > 1000`，動態限縮 `limit = 1000 - _offset`。

### 關鍵細節：載入更多為何不 emit `InProgress`

```dart
if (!isLoadMore) {
  emit(const InProgress());
}
```

`InProgress` 會讓 UI 顯示整頁 Loading。載入更多時列表已有內容，整頁 Loading 會使已渲染的項目消失再出現——**視覺上像是資料被清空**。因此只有首次載入才進入 `InProgress`，載入更多直接 emit `LoadMoreSuccess`，列表無縫延長。

---

## 3. BLoC 狀態機與 UI 重建 (State Machine)

State 以**互斥的具名子類別**表達，而非單一 class 內的布林旗標組合。

```text
                    ┌──────────────┐
                    │ MainInitial  │  ← super(const MainInitial())
                    └──────┬───────┘
                           │ FetchSearchInfo（首次）
                           ▼
                    ┌──────────────┐
                    │  InProgress  │
                    └──────┬───────┘
                  ┌────────┴────────┐
            成功  │                 │  拋出 Exception
                  ▼                 ▼
          ┌──────────────┐   ┌──────────────┐
          │   Success    │   │   Failure    │
          │ summaryInfos │   └──────────────┘
          └──────┬───────┘
                 │
     ┌───────────┼───────────┬──────────────┐
     │           │           │              │
 FetchSearchInfo │      ToggleFavor       Reset
 （已有資料）     │           │              │
     ▼           │           ▼              ▼
┌──────────────┐ │  ┌──────────────────┐ ┌──────────────┐
│LoadMoreSuccess│ │  │ToggleFavorSuccess│ │ ResetSuccess │
└──────────────┘ │  └──────────────────┘ └──────────────┘
                 │
        FilterListByKeyword
                 ▼
          ┌──────────────┐
          │   Success    │（過濾後的子集，空結果也是 Success）
          └──────────────┘
```

### 關鍵細節：為什麼「查無結果」是 `Success` 而非 `Failure`

```dart
if (filterInfos.isNotEmpty) {
  emit(Success(summaryInfos: filterInfos));
} else {
  emit(const Success(summaryInfos: []));
}
```

兩個分支都 emit `Success`。**「查無結果」是成功執行的正常結果，不是錯誤**——`Failure` 保留給真正的例外（網路中斷、API 錯誤）。UI 據此區分「顯示空狀態 `EmptyDataWidget`」與「顯示錯誤重試」兩種截然不同的畫面。

> 🐧 **品味評註**：這兩個分支其實可以直接寫成 `emit(Success(summaryInfos: filterInfos))`——`filterInfos` 為空時結果完全相同。目前的 if/else 是可消除的特殊情況。

### 關鍵細節：`Equatable` 與重複狀態抑制

所有 State 繼承 `Equatable` 並覆寫 `props`：

```dart
class Success extends MainState {
  @override
  List<Object> get props => summaryInfos;
}
```

flutter_bloc 在 `emit` 時會比對新舊 state，**相等則不觸發重建**。`props` 若漏填欄位，內容變了卻被判定相等，UI 就不會更新；填對了則免費獲得重複狀態抑制。

---

## 4. 路由與 Bloc 生命週期 (Routing & Bloc Scoping)

`routesTable` 是全 App 唯一的 Composition Root——路由、Bloc、Repository 三者在此接合。`AnnouncementBloc` 不屬於任何路由，改由 `main.dart` 的 `builder:` 建立，生命週期跟著 App。

```text
  Navigator.pushNamed(context, MainPage.routeName)
                    │
                    ▼
     routesTable[MainPage.routeName] 被呼叫
                    │
                    ▼
  ┌────────────────────────────────────────────────┐
  │ BlocProvider<MainBloc>(                        │
  │   create: (_) => MainBloc(                     │
  │     repository: GetIt.I<MainRepository>()),    │──► GetIt 取出
  │   child: const MainPage())                     │    MainRepo 實例
  └────────────────┬───────────────────────────────┘   （lazy singleton）
                   │
                   ▼
         MainPage 於 widget tree 中
         以 context.read<MainBloc>() 取用
                   │
                   │ 使用者返回上一頁
                   ▼
         route 被 pop → BlocProvider dispose
                     → MainBloc.close() 自動呼叫
```

### 關鍵細節：Bloc 生命週期綁定路由，Repository 生命週期綁定 App

| 物件 | 生命週期 | 由誰管理 |
| :--- | :--- | :--- |
| `MainBloc` | 與路由同生共死，pop 即 dispose | `BlocProvider`（自動） |
| `MainRepo` | 整個 App 存活期間單一實例 | GetIt `registerLazySingleton` |

這個分工讓 **Repository 的快取（`summaryInfoSet`、`_offset`）跨頁面保留**——使用者進詳情頁再返回，列表不需重新請求。若 Repository 也綁定路由，每次返回都會觸發完整重新載入。

> ⚠️ **代價**：`MainRepo` 持有可變狀態且為 singleton，因此 `reset()` 必須在適當時機（切換篩選條件、登出）明確呼叫，否則會看到上一次查詢的殘留資料。這是「快取跨頁保留」換來的必然責任。

### 關鍵細節：Page 為何可以是 `const`

`BlocProvider` 建在 route builder 內、Page 之外，Page 本身不接收 Bloc 作為建構參數，因此可宣告 `const MainPage()`。Flutter 對 `const` widget 會短路重建，減少不必要的 rebuild。

---

## 5. 最愛狀態的雙向同步 (Favor Sync)

最愛是唯一「使用者可寫入」的資料，因此需要處理**本地狀態與遠端的一致性**。

```text
  使用者點擊愛心
        │
        ▼
  add(ToggleFavor(entity))
        │
        ▼
  MainBloc: emit(InProgress())
        │
        ▼
  MainRepo.toggleFavor(entity)
        │
        ▼
  FavorDataSource.toggleFavor(entity)
        │
        ├─ 1. 取得 uid（空字串 guard）
        │     ⚠️ 少了這道 guard，Firestore 會因空字串
        │        doc id 拋出 ArgumentError
        │
        ├─ 2. 寫入 Firestore
        │     collection(favor).doc(uid)
        │
        └─ 3. 回傳「已持久化的 Entity」
              （而非讓呼叫端自行推導新狀態）
        │
        ▼
  emit(ToggleFavorSuccess())
        │
        ▼
  UI 依新的 entity.favor 重繪愛心
```

### 關鍵細節：回傳 Entity 而非 `void`

`MainRepository.toggleFavor` 的契約註解寫得很明確：

> Returns the persisted entity so callers adopt the new favor value instead of deriving it a second time.

若回傳 `void`，呼叫端就得自己算 `!entity.favor`——**同一個「翻轉」邏輯會存在於兩個地方**，一旦 Firestore 寫入失敗或伺服器端有額外規則，本地推導值就與真實狀態不符。回傳持久化後的 Entity 讓真實來源只有一個。

---

## 6. 登入流程分派 (Sign-In Dispatch)

App 支援 5 種登入方式，每種各有一個 Manager 封裝其 SDK 差異。

```text
              SignInPage（使用者選擇登入方式）
                          │
                          ▼
                 add(對應的 SignInEvent)
                          │
                          ▼
                     SignInBloc
                          │
                          ▼
                     SignInRepo
                          │
        ┌────────┬────────┼────────┬─────────────┐
        ▼        ▼        ▼        ▼             ▼
    Google    Apple   Facebook   Mail      Biometric
    SignIn    SignIn   SignIn   SignInUp    SignIn
    Manager   Manager  Manager   Manager     Manager
        │        │        │        │             │
        └────────┴────────┼────────┴─────────────┘
                          │ 統一產出
                          ▼
                   AccountModel
                          │
                          ▼
                UserEntity.fromDto(accountDto)
                          │
                          ▼
              SignInManager 更新登入狀態
              （後續 isGuest 等查詢的單一真實來源）
                          │
                          ▼
              SignInPage 進 MainPage，帶上推播的餐廳
              （登入期間新點的優先，其次是啟動時帶來的）
```

App 執行中點推播時，`FcmManager` 依登入狀態決定去向：已登入或訪客清空堆疊進 `MainPage` 並帶上餐廳；兩者皆非表示停在登入頁（含登入進行中），只記進 `initialArguments`、不換頁，等登入完成或改用訪客時由 `SignInPage` 取用。換頁會讓進行中的登入結果沒有頁面接收，理由見[推播規格 §5.2](../features/2026-12-24-fcm-cold-start-restaurant.md)。

### 關鍵細節：Manager 的統一 Singleton 模式

9 個 Manager 全數採同一模式：

```dart
class SignInManager {
  static final SignInManager _singleton = SignInManager._internal();
  SignInManager._internal();
  factory SignInManager() => _singleton;
}
```

呼叫端寫 `SignInManager()` 看起來像在建構新物件，實際拿到同一實例。**好處**是呼叫端不需要知道它是 singleton；**代價**是無法在測試中替換實作（不像 Repository 走 GetIt 可注入 fake）。

> 🐧 **品味評註**：登入狀態既然是全 App 共享的可變狀態，走 GetIt 註冊會比自建 singleton 更一致——目前專案同時存在兩套單例機制（GetIt 與 `_singleton` factory）。這是既有設計，改動會波及 9 個檔案與大量呼叫點，屬「可改善但非急迫」。

---

## 7. 除錯工具接線 (Debug Inspector Wiring)

Inspector 有 **5 個接線點分散在 4 個檔案**，全數以 `kDebugMode` 或 `?.` 保護，release build 中整條路徑被 tree-shaking 移除。

```text
  lib/app/di/inspector.dart
    final FlutterInspector? inspector = kDebugMode ? FlutterInspector(...) : null;
                    │
                    │ release build：恆為 null，以下引用全成 dead code
                    │
    ┌───────────────┼───────────────┬──────────────┬────────────────┐
    ▼               ▼               ▼              ▼                ▼
 ① api_clz     ② main.dart      ③ main.dart   ④ main.dart    ⑤ splash_page
   攔截器        navigatorObservers  MagicalTap    （builder 層）    attach() FAB
    │               │               │                               │
    │               │               │                               │
  排在 auth      記錄路由變化      5 連點喚起                    常駐 FAB
  攔截器之後                       dashboard                     入口
```

### 關鍵細節：攔截器順序決定看到的是不是真實請求

最終攔截器鏈共三層，request 依序正向執行、response 反向執行：

```text
  request  ──►  [0] LogInterceptor  ──►  [1] auth 注入  ──►  [2] Inspector  ──► 送出
                （dio_client.dart:24）  （Authorization）    （記錄快照）

  response ◄──  [0] LogInterceptor  ◄──  [1] auth（未覆寫） ◄── [2] Inspector ◄── 回應
                                                                 （最先拿到，
                                                                   原地替換 pending entry）
```

**Inspector 排在 auth 之後**才看得到 `Authorization`——它的 `onRequest` 是取 `options.headers` 的當下快照。順序反過來，面板會顯示一個沒有 `Authorization` 的請求，而那正是排查 401 時最會誤導人的畫面。

Inspector 的 pending→complete 機制靠 `options.extra` 傳遞：`onRequest` 寫入 `_inspector_start_time` 與 `_inspector_pending_entry`，`onResponse`/`onError` 取出後以 `replaces:` 原地替換，因此同一筆請求在面板上只佔一列，不會出現重複。

> 🔴 **`LogInterceptor` 在 release build 仍會印出完整 body**：`isLogEnabled` 預設 `true` 且無 `kDebugMode` 圍堵（`dio_client.dart:23`）。且它位於 index 0、早於 auth 注入，印出的 header 不含 `Authorization`——與 Inspector 看到的是兩份不同快照。詳見 [`overview.md`](./overview.md)。

### 關鍵細節：兩個進入點需要兩種不同的 context

| 進入點 | 位置 | context 來源 | 原因 |
| :--- | :--- | :--- | :--- |
| 5 連點喚起 | `main.dart` `builder:` | `navigatorKey.currentContext` | `builder` 的 context **位於 Navigator 之上**，`showGeneralDialog` 從中解析不到 `NavigatorState` |
| 常駐 FAB | `splash_page.dart` | `SplashPage` 自身的 `context` | 路由 widget 的 context **已在 Overlay 之下**，`attach()` 才找得到 `Overlay` |

這是 Flutter widget tree 位置決定 API 可用性的典型案例：**同一個 `inspector` 物件，兩個進入點卻不能共用同一個 context**。

### 關鍵細節：`captureUncaughtErrors` 對測試的副作用

`FlutterInspector` 建構式內會立即改寫三個全域 error hook（`FlutterError.onError`、`PlatformDispatcher.instance.onError`、`ErrorWidget.builder`）。由於 `inspector` 是**頂層 lazy final**，首次求值發生在第一次被讀取時——`test/app_theme_platform_test.dart` 與 `test/app_announcement_test.dart` 會 mount 真實的 `FindingRestaruantApp`，兩者都必須在測試主體內還原這三個 hook（自行 `try/finally`，或用 `test/helpers/app_root.dart` 的 `withAppRootHandlers`）。

> ⚠️ `tearDown()` 來不及救：`flutter_test` 對 `ErrorWidget.builder` 的前後比對發生在測試主體結束時、`tearDown` 執行**之前**。日後若有新測試 mount 真實 App，同樣需要處理。

---

## 6. AI 多模態菜單視覺識別與點餐流程 (AI Multimodal Menu Vision Flow)

> 🐧 **Linus 好品味實踐**：以 `sealed class` 狀態窮盡比對消滅零散布林旗標，以 `failedImageBytes` 保留快取消滅重複選圖重試分支。

```text
  [RestaurantDetailPage]
           │ 點擊相機圖示 (AppBar)
           ▼
    MenuVisionSheet.show(...)
           │ 拍照 / 相簿選圖 (ImagePicker)
           ▼
    MenuVisionBloc.add(AnalyzeMenuImage(bytes))
           │
           ├─► State: MenuVisionLoading
           │
           ├─► MenuVisionRepository.analyzeMenu(bytes)
           │         │
           │         ▼
           │   [MenuVisionRepo]
           │         │ 本機偵測 MIME 類型 + 壓縮
           │         ▼
           │   FirebaseAI.googleAI().generativeModel(
           │     model / systemInstruction: AiModelConfig（Remote Config，每次請求讀取）,
           │     generationConfig: GenerationConfig(
           │       responseMimeType: 'application/json',
           │       responseSchema: menuAnalysisSchema,
           │     ),
           │   )
           │         │
           ▼   返回 Structured JSON
           │ 解析映射
           ▼
           DishCatalogComponent / List<DishItemEntity>
           │
           ├─► 成功 ──► State: MenuVisionSuccess(catalog: DishCatalogModel.fromEntity(...))
           │                 │
           │                 ▼
           │           MenuVisionSheet (DraggableScrollableSheet)
           │             ├─ 類別 Tab 篩選列
           │             ├─ DishCard 清單 (菜名、價格、AllergenBadge)
           │             └─ 虛擬點餐試算底欄 (即時金額累計)
           │
           └─► 失敗 ──► State: MenuVisionFailure(error, failedImageBytes)
                             │
                             ▼
                       優雅錯誤提示 + 一鍵重試 (直接複用快取 bytes，免重新拍照)
```

### 關鍵設計細節

1. **結構化輸出 (Structured Output)**：透過 `menu_analysis_schema.dart` 嚴格約束 Gemini 輸出為 JSON Schema，杜絕正則或 Markdown 字串修剪之脆弱性。
2. **零 DTO 污染 (Pure Domain Entities)**：AI 相關業務模型（`DishItemEntity`、`AllergenInfo`、`A2UIComponent`）定義於 `lib/domain/entities/`，完全不 import `api/dto`，建立 Clean Architecture 的良好示範。Entity 欄位全 nullable（`@JsonSerializable(checked: true)` 產生碼），由 BLoC 轉為 UI model（`DishCatalogModel` 等）時補上呈現預設值；解析失敗時 `MenuVisionRepo` 直接拋出 `FormatException`／`CheckedFromJsonException`，由 BLoC 轉為 `MenuVisionFailure`。
3. **貨幣符號相容性 (`formatPrice`)**：依餐廳幣別格式化價格，前綴符號（如 `$120`）與後綴／文字貨幣（如 `120 TWD`）皆能正確渲染。
4. **App Check 整合**：`main.dart` 於 `kDebugMode` 配置 `AndroidDebugProvider` 與 `AppleDebugProvider`，Release 模式則無縫對接正式 App Attest / Play Integrity。

---

## 9. AI 智能覓食助理與 GenUI 畫布資料流 (AI Foodie Assistant & GenUI Canvas Data Flow)

### 完整端到端流程

```
[使用者] (點擊首頁搜尋列 ✨ AI 按鈕或 Action Chip)
   │
   ▼
[MainPage] ──► showModalBottomSheet ──► AiFoodieSheet(candidateRestaurants: MainContentTracker.summaryInfos)
   │
   ▼
AiFoodieBloc (BlocProvider)
   │
   ├─► Event: LoadInitialSuggestions
   │        │
   │        ▼
   │   AiFoodieRepository.getInitialSuggestions()
   │        │
   │        ▼
   │   State: AiFoodieSuccess(messages: [welcomeMessage + ActionChipGroup])
   │
   ├─► Event: SendUserPrompt(prompt, candidateRestaurants)
   │        │
   │        ├─► State: AiFoodieSending(optimistic update with user message)
   │        │
   │        ├─► AiFoodieRepository.askAssistant(prompt, history, candidateRestaurants)
   │        │         │
   │        │         ▼
   │        │   [AiFoodieRepo]
   │        │         │ 1. 注入歷史對話 Content
   │        │         │ 2. 格式化真實候選店家 (Grounding Context)
   │        │         ▼
   │        │   FirebaseAI.googleAI().generativeModel(
   │        │     model / systemInstruction: AiModelConfig（Remote Config，每次請求讀取）,
   │        │     generationConfig: GenerationConfig(
   │        │       temperature: AiModelConfig.aiFoodieTemperature,
   │        │       responseMimeType: 'application/json',
   │        │       responseSchema: aiFoodieResponseSchema,
   │        │     ),
   │        │   )
   │        │         │
   │        │         ▼
   │        │   返回 Structured JSON
   │        │         │ 解析至 AiFoodieMessage & A2UIComponent
   │        │         │ 白名單過濾：比對卡片、轉盤選項只留候選清單內的店家，欄位以真實資料覆蓋
   │        │         │ 推論失敗／格式不符 → 以真實候選降級（不足 2 家只回文字引導）
   │        │         ▼
   │        │   AiFoodieMessage.assistant(text, components: [
   │        │     ComparisonMatrixComponent,
   │        │     DecisionRouletteComponent,
   │        │     ActionChipGroupComponent,
   │        │   ])
   │        │
   │        ├─► 成功 ──► State: AiFoodieSuccess(messages: [...history, newAssistantMessage])
   │        │                 │
   │        │                 ▼
   │        │           AiFoodieSheet (動態畫布渲染)
   │        │             ├─ 對話氣泡 (User / Assistant)
   │        │             ├─ ComparisonMatrixCard (橫向滾動餐廳比較卡)
   │        │             │    └─ id 存在於 state.candidateById 才可點擊，以真實 entity 跳轉至 RestaurantDetailPage
   │        │             ├─ DecisionRouletteCard / Dialog (命運轉盤隨機挑選)
   │        │             └─ ActionChipGroup (點擊快捷發送 query)
   │        │
   │        └─► 失敗 ──► State: AiFoodieFailure(error)
   │                          │
   │                          ▼
   │                    優雅錯誤氣泡 + 重試引導
   │
   └─► Event: ResetAiFoodie ──► 重置版本 Token + 重新載入 Initial Suggestions
```


---

## 10. AI 餐廳評論智慧摘要資料流 (AI Review Intelligence & Highlights Flow)

```text
RestaurantDetailPage (詳情頁加載)
  │
  ├─► Yelp API 成功回傳 RestaurantDetailEntity 與 List<ReviewDetailEntity>
  │     │
  │     ▼
  │   ReviewSummaryCard 內部掛載 ReviewSummaryBloc
  │     │
  │     ├─► reviews.isEmpty?
  │     │     ├─► [是] ──► 短路發射 ReviewSummaryEmpty ──► SizedBox.shrink() 隱藏，零 API 浪費
  │     │     └─► [否] ──► 發射 ReviewSummaryLoading ──► 渲染 Shimmer 骨架屏
  │     │
  │     ▼
  │   ReviewSummaryRepo.generateReviewSummary(detail, reviews)
  │     │
  │     ├─ 1. formatPrompt(detail, reviews)
  │     │     ├─ 餐廳中繼資料格式化 (店名、評分、分類、地址)
  │     │     ├─ 顧客評論以 <customer_reviews> 標籤安全沙盒隔離 (防 Prompt Injection)
  │     │     └─ 系統任務指示約束 (繁體中文、Pros/Cons/Highlights/Summary 結構化產出)
  │     │
  │     ├─ 2. 呼叫 FirebaseAI.googleAI().generativeModel(...)
  │     │     ├─ model / systemInstruction: AiModelConfig (Remote Config 動態控制)
  │     │     ├─ generationConfig: GenerationConfig(
  │     │     │    temperature: AiModelConfig.reviewSummaryTemperature,
  │     │     │    responseMimeType: 'application/json',
  │     │     │    responseSchema: reviewSummarySchema,
  │     │     │  )
  │     │     └─ Prompt 執行與 Token 採樣 (由 reviewSummarySchema 約束格式)
  │     │
  │     ├─ 3. 解析模型回傳 JSON ➔ ReviewSummaryEntity.fromJson(decoded)
  │     │
  │     ├─► 成功 ──► State: ReviewSummarySuccess(summary)
  │     │                 │
  │     │                 ▼
  │     │           ReviewSummaryCard 渲染情報卡片
  │     │             ├─ 總評摘要 (summary ≤ 40字)
  │     │             ├─ 值得一試 Pros (綠色 Check 標籤)
  │     │             ├─ 注意事項 Cons (橙色 Alert 標籤)
  │     │             └─ 招牌必點 Highlights (紫色 Sparkles 標籤)
  │     │
  │     └─► 失敗 ──► State: ReviewSummaryFailure(error, canRetry: true)
  │                       │
  │                       ▼
  │                 ReviewSummaryCard 渲染輕量重試提示與按鈕
  │                       │ 點擊重試
  │                       ▼
  │                 Event: RetryReviewSummary (使用快取之 detail 與 reviews 重新觸發)
```
