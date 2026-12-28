# 實作計畫：E-10.2 最低版本提示與公告

> 建立日期：2026-12-26（第 1 次修正）
> 關聯規格：[`docs/features/2026-12-26-e-10-2-min-version-announcement.md`](../features/2026-12-26-e-10-2-min-version-announcement.md)（下稱「規格」，§、AC 編號沿用規格）
> 實查基線：`main` @ `9c1bdf60`（以下 App 內的 `file:line` 皆以此為準）
> 狀態：🟡 初審通過（READY），待使用者確認（STAGE 0b）
> 估值：**M**（規格標 S）。新增與修改共 37 檔，且返回鍵與啟動時序需要框架層級的處理與測試。
> 原型驗證：本計畫的設計已在 `main` 的暫存副本（repo 之外）實作並執行過，結果見 §9.1。

---

## 1. 目標

- 啟動時抓取 Remote Config，依結果在**所有頁面之上**顯示公告（可關閉）或阻擋（不可關閉），兩者共用一個版面。
- 啟動流程不等待；所有不確定的情況一律放行。
- 不新增依賴，不比對版號，不改路由。

**【核心判斷】✅ 值得做。**

- **資料結構**：領域只有一筆 `AnnouncementEntity?`（文字＋是否阻擋），`null` 就是「沒有要顯示的東西」。規格 §3.2 的三列規則在 Repository 內一次算完，BLoC 和畫面不再判斷旗標、平台或抓取成敗。
- **消除的特殊情況**：`main` 與 BLoC 呼叫同一個 `check()`，正在抓就共用、沒在抓就重抓。「已抓完」「抓取中」「從未觸發」三種啟動時序走同一條路（§4.3）。
- **最大風險**：把使用者鎖在外面，或把底下的頁面弄壞。前者靠放行規則與 `finally`（§4.4），後者靠固定不變的 widget 樹（§4.5）。

---

## 2. 資料結構與資料流

```dart
// domain/entities/announcement_entity.dart（Equatable；不經 JSON，故不加 @JsonSerializable）
class AnnouncementEntity { final String text; final bool isBlocking; }

// domain/repositories/announcement_repository.dart
abstract interface class AnnouncementRepository {
  /// 抓取一次設定，回傳此刻該顯示的公告；沒有則為 null。
  /// 抓取進行中再次呼叫，會得到同一次抓取的結果。
  Future<AnnouncementEntity?> check();

  /// 記住最後一次關閉的公告文字。
  Future<void> markDismissed(String text);
}
```

```text
main()，runApp 之前（原 main.dart:67 的位置）
  └─ unawaited(AnnouncementRepository.check())        只為了盡早開始抓取，不看結果

FindingRestaruantApp.builder，第一幀
  └─ BlocProvider<AnnouncementBloc>  建立後立刻 add(AnnouncementCheckRequested)
       └─ AnnouncementRepository.check()              進行中 → 接到同一個 Future；否則重新檢查
            ├─ AiModelConfig.fetchAndActivate() → bool（有沒有成功）
            ├─ announcementText 空白                              → null
            ├─ 成功 && storeUrl != null && announcementBlocking   → isBlocking: true
            ├─ 文字 == prefs[dismissed_announcement]              → null
            └─ 其餘                                               → isBlocking: false
       └─ AnnouncementState：AnnouncementHidden ｜ AnnouncementVisible(announcement, isChecking)
            └─ AnnouncementGate：Stack[ Visibility(Navigator), AnnouncementView? ]
```

**抓取失敗、上次的旗標是阻擋、而該文字已關閉過 → 結果是 `null`（放行）。** 失敗時不成立第二條規則，接著比對關閉紀錄而命中。這符合「抓取失敗就不阻擋」與「關閉過的文字不再顯示」，不另外處理。

| 狀態擁有者 | 內容 | 誰會修改 |
|---|---|---|
| Remote Config（SDK 保存在裝置上） | `announcement_text`、`announcement_blocking` | 只有 `fetchAndActivate()` |
| SharedPreferences `dismissed_announcement` | 最後一次關閉的文字 | `markDismissed()`；登出時的 `prefs.clear()` |
| `AnnouncementRepo`（App 級 singleton） | 進行中的那次檢查 | `check()` 開始與結束時 |
| `AnnouncementBloc` | 目前顯示什麼 | 事件 `AnnouncementCheckRequested`（啟動與「重新檢查」共用）、`AnnouncementDismissed`（按鈕與返回鍵共用） |

---

## 3. 實作方向與 Trade-off

### 3.1 掛載位置

| 方向 | 評估 |
|---|---|
| **A. `PlatformApp.builder` 內，包在 `appRootBuilder` 的 `child` 外層（採用）** | 在 Navigator 之上，清堆疊影響不到它；仍在 `Localizations`、`Theme`、`ScaffoldMessenger`、root `Scaffold` 之內。`appRootBuilder` 一行不改，直接 mount 它的 6 個測試檔不受影響 |
| B. 一般 dialog route，被移除後再推一次 | 會閃爍，還要追蹤自己是不是被移除 |
| C. 用 `OverlayEntry` 插進 Navigator 的 Overlay | 不受換頁影響，但插入與移除都是命令式，時機要自己管；返回鍵問題仍在 |
| D. 包在 `FindingRestaruantApp` 外面（`runApp`） | 沒有 `Localizations`、`Theme`、`Material`、預設快捷鍵，等於要再養一個 App |

### 3.2 返回鍵

| 方向 | 評估 |
|---|---|
| **A. 顯示期間，把一個 `PopEntry` 註冊到最上層的 `ModalRoute`（採用）** | 使用框架的公開 API，一次解決返回鍵、predictive back 手勢與系統直接退到背景三個問題（§4.2） |
| B. 在 `WidgetsApp` 之上的 widget 註冊 `WidgetsBindingObserver`，搶先收到 `didPopRoute` | 只能處理返回鍵。predictive back 手勢會由路由自己的 observer 直接 pop；堆疊只剩一頁時系統也不會通知 App |
| C. 在 builder 內註冊 observer | 順序晚於 `WidgetsApp`，返回鍵會先 pop 掉底下的頁面 |

### 3.3 抓取由誰觸發

| 方向 | 評估 |
|---|---|
| **A. `main` 在原位置呼叫 `check()`，Repository 合併進行中的檢查，BLoC 再呼叫一次（採用）** | 抓取起點與現況相同，結果必然有人接收。代價：`main` 那次若已結束，BLoC 會再查一次（§4.3） |
| B. 只由 BLoC 觸發 | 少一個呼叫點，但抓取要等到 `runApp` 之後。iOS 全新安裝時，`runApp` 會等使用者回應通知權限對話框（見下），Yelp token 因此太晚到位 |
| C. Repository 永久記住第一次的 Future | BLoC 不必重查，但「重新檢查」與「初始化失敗所以從未觸發」都要另開一條路 |
| D. `main` 維持呼叫 `AiModelConfig`，BLoC 另外抓一次，不合併 | 會同時抓兩次。iOS 在抓取進行中直接回傳上一次的狀態（`RCNConfigFetch.m:159-173`），成敗不可信 |

**為什麼起點不能延後**：`main.dart` 在 `runApp` 之前 `await FcmManager().init()`。該方法以預設的 `DarwinInitializationSettings()` 初始化通知外掛，提示、音效、標記三個權限預設都會請求（`flutter_local_notifications-22.3.1` `lib/src/platform_specifics/darwin/initialization_settings.dart:8-10`）；iOS 原生端要到 `requestAuthorizationWithOptions` 的 `completionHandler` 才回傳（同套件 `FlutterLocalNotificationsPlugin.m:589-592`）。若抓取等到 `runApp` 之後才開始，首次搜尋時 token 可能還是空的，會進到失敗頁，而該頁沒有重試按鈕（`main_page_content_widget.dart:82-88`）。

---

## 4. 八個技術問題的結論與證據

SDK 路徑縮寫：`F/` = Flutter 3.47.8 `packages/flutter/lib/src/`，`E/` = 同版 engine 的 `shell/platform/android/io/flutter/embedding/android/`，`RC/` = pub cache `firebase_remote_config-6.7.1`，`RCP/` = `firebase_remote_config_platform_interface-3.0.7`。

### 4.1 掛載位置的祖先

| 祖先 | 有沒有 | 來源 |
|---|---|---|
| `Localizations` | ✅ | `F/widgets/app.dart:1841` 包在 `builder`（`:1725`）之外 |
| `Theme`、`ScaffoldMessenger`、root `Scaffold`（含 `Material`）、`ScrollConfiguration` | ✅ | `main.dart:138-154`，iOS／macOS 的 `CupertinoApp` 分支也有 |
| `Overlay` | ❌ | 由 Navigator 建立（`F/widgets/navigator.dart:5984`），在本層之下 |

- 因為沒有 `Overlay`，版面**不得使用** `tooltip`、`SelectableText`、`TextField`、下拉選單。
- SnackBar 由最外層的 `Scaffold` 呈現（`F/material/scaffold.dart:242-245`），會顯示在公告之上，開啟商店失敗的提示因此看得到。
- `FindingRestaruantApp` 也被 `test/app_theme_platform_test.dart` 直接 mount，但它在 `setUpAll` 呼叫 `setupInjection()`，新的 Repository 註冊後即可解析。原型實測通過，不需修改。

### 4.2 Android 返回鍵

查證結果：

1. **順序**：`handlePopRoute` 依註冊順序逐一詢問 observer（`F/widgets/binding.dart:1113-1118`）。`WidgetsApp` 在自己的 `initState` 註冊（`app.dart:1467`），早於 builder 內的任何 widget，並直接呼叫 `navigator.maybePop()`（`app.dart:1607-1620`）。
2. **手勢**：Android 預設轉場是 `PredictiveBackPageTransitionsBuilder`（`F/material/page_transitions_theme.dart:766`）。它的 detector 自己就是 observer，只要 `route.popGestureEnabled` 就接下手勢，放開時直接 pop，**不經過** `handlePopRoute`（`F/material/predictive_back_page_transitions_builder.dart:223-225`、`:256-266`、`:285-290`）。
3. **退到背景**：`MainActivity` 繼承 `FlutterFragmentActivity`，返回 callback 預設停用，由 `setFrameworkHandlesBack` 開關（`E/FlutterFragment.java:1091-1101`、`:1775-1780`）。框架依 `NavigationNotification.canHandlePop` 設定它（`app.dart:1442-1454`）；堆疊只剩一頁時為 `false`，系統可以直接退到背景而不通知 App。

作法：公告或阻擋顯示期間，把 `canPopNotifier` 恆為 `false` 的 `PopEntry` 註冊到最上層的 `ModalRoute`。

- `popDisposition` 變成 `doNotPop`（`F/widgets/routes.dart:2034-2042`），`maybePop()` 改為呼叫 `onPopInvokedWithResult(false)` 而不 pop（`navigator.dart:5611-5613`）。
- `popGestureEnabled` 變成 `false`（`routes.dart:1923-1925`），手勢沒有人接，放開時改走 `handlePopRoute`（`binding.dart:1197-1204`）。
- 註冊與取消都會自動送出 `NavigationNotification`（`routes.dart:2117-2132`），不需自己呼叫 `setFrameworkHandlesBack`。
- 換頁時由 Navigator 往上送的 `NavigationNotification`（`navigator.dart:3773-3789`）觸發重新註冊到新的最上層路由。

**清堆疊後必須攔下 Navigator 送出的 `false`。** Navigator 在 post-frame 送出 `canHandlePop: false`（`navigator.dart:3782-3786`）；Gate 收到後重新註冊，內層的 `true` 會在這個回呼之內同步送出（`routes.dart:2145-2147`）。如果 Gate 接著放行外層的 `false`，它會後到並蓋掉 `true`（`app.dart:1452`），整段轉場期間按返回都會直接退到背景。因此監聽器的回傳值是：

```dart
return _guardedRoute != null && !notification.canHandlePop;
```

- **只攔保護期間的 `false`**：`true` 一定要放行，否則註冊時送出的 `true` 也到不了 `WidgetsApp`。
- **關閉後不會殘留 `true`**：`_syncBackEntry()` 先把 `_guardedRoute` 設為 `null` 再取消註冊，取消時送出的值不會被攔。原型已確認五種情況的最終值：單頁為 `false`；兩頁為 `true`，返回一次後為 `false`；底下頁面自己有 `PopScope(canPop: false)` 時為 `true`；轉場途中關閉為 `false`；換頁與關閉發生在同一幀為 `false`。

**結論**：「公告＝關閉」與「阻擋不解除」在三種情況下都做得到，**規格不需調整**。阻擋時返回鍵沒有任何效果，要離開 App 請用 Home。

可接受的副作用：`onPopInvokedWithResult(false)` 會通知該路由上所有的 `PopEntry`。專案內只有兩處：`restaurant_detail_page.dart:172-175` 在 `didPop` 為 `false` 時直接返回；`favor_page.dart:265-269` 若正在多選模式，會同時退出多選，不影響資料。

### 4.3 時序

| 情況 | 行為 |
|---|---|
| 抓取在第一幀之前完成（12 小時內抓過，或 iOS 正在等權限對話框） | `main` 那次的結果沒有人接收，由 BLoC 再次 `check()` 接住。間隔 12 小時的裝置不連網，很快就有結果；**阻擋中的裝置間隔為 0，每次冷啟動會多抓一次**，debug build 也是 |
| 同上，但 BLoC 那次失敗 | 依最後一次的結果判斷，不阻擋，改以可關閉的公告顯示 |
| 第一幀時抓取還在進行 | BLoC 接到同一個 Future，只抓一次 |
| 抓取沒有結果 | 狀態停在 `AnnouncementHidden`，App 照常使用；30 秒後視為失敗（§4.4） |
| `Firebase.initializeApp` 拋錯 | `main` 跳到 `catch`，不會觸發；BLoC 自行呼叫，`FirebaseRemoteConfig.instance` 拋 `FirebaseException`，`fetchAndActivate()` 回傳 `false`，讀到的文字為空，結果是 `null` |
| App Check 啟動失敗 | `main` 跳過 `:67`（與現況相同），但 BLoC 仍會抓取 |

合併的寫法：

```dart
Future<AnnouncementEntity?>? _pending;

@override
Future<AnnouncementEntity?> check() => _pending ??= _check();

Future<AnnouncementEntity?> _check() async {
  try {
    return await _resolve(); // §2 的規則
  } finally {
    _pending = null; // 成功、失敗、拋 Error 都要清掉，下一次才能重新抓取
  }
}
```

`_resolve()` 必須是 `async` 函式：它的例外會包進 Future，`finally` 才一定晚於 `_pending` 的賦值執行。若改成會同步拋錯的寫法，失敗的 Future 會永久留在 `_pending`。

### 4.4 抓取成敗與間隔

- **回報成敗**：`fetchAndActivate()` 改為 `Future<bool>`，沒有拋錯就回傳 `true`。既有測試只檢查 `completes` 與呼叫次數，不受影響。
- **不能用 SDK 的回傳值判斷**：SDK 的 `bool` 代表「設定有沒有變」。12 小時內略過抓取時，Android 以成功完成（`ConfigFetchHandler.fetchIfCacheExpiredAndNotThrottled` 走 `forLocalStorageUsed`，反組譯 `firebase-config` 23.1.0），沒有新內容時 `activate` 回傳 `false`；iOS 回報 `Success` 且沒有 error（`RCNConfigFetch.m:149-156`，firebase-ios-sdk 12.19.3）。兩者都不拋錯。
- **真正的失敗會拋錯**：外掛把原生錯誤轉成 `PlatformException`（`RC/android/.../FirebaseRemoteConfigPlugin.kt:271-279`、iOS `FirebaseRemoteConfigPlugin.swift:89-97`），再轉成 `FirebaseException`。被限流也屬於這一類，結果是放行。
- **只接 `Exception` 足夠**：已知的失敗都是 `Exception`。程式錯誤（`Error`）依規範不接，由 BLoC 的 `try／finally` 保證狀態仍會更新，避免阻擋畫面停在「檢查中」而按鈕永久停用；`Error` 照常往外拋。
- **整體逾時 30 秒**：既有的 `fetchTimeout` 10 秒只管設定請求本身，不含 Firebase Installations 取得 token 的時間。`setConfigSettings()` 與 `rc.fetchAndActivate()` 合在一起加上 `.timeout(30 秒)`，`TimeoutException` 屬於 `Exception`，走同一條失敗路徑。
- **間隔為 0 的判斷**：可以在 `setConfigSettings` 之前讀值，不需要 `ensureInitialized()`。`Firebase.initializeApp` 期間，原生端就把已生效的參數一起回傳（`FirebaseRemoteConfigPlugin.kt:49-66`；iOS `FirebaseRemoteConfigPlugin.swift:70-77`，讀取前會等資料庫載入，`RCNConfigContent.m:401-406`），Dart 端第一次存取時放進 `_activeParameters`（`RCP/lib/src/method_channel/method_channel_firebase_remote_config.dart:67-86`）。
- **旗標讀取**：用 `_read(key).trim().toLowerCase() == 'true'`，不用 SDK 的 `getBool`。理由有二：`getBool` 把 `'1'` 也當成 `true`（`RCP/lib/src/remote_config_value.dart:80-89`）；既有測試的 `FirebaseRemoteConfig` mock 只設定了 `getString`。

```dart
Future<bool> fetchAndActivate({@visibleForTesting bool isDebug = kDebugMode})
// minimumFetchInterval: isDebug || announcementBlocking ? Duration.zero : _releaseFetchInterval
```

`isDebug` 只供測試注入，寫法比照 `platformCapabilities({@visibleForTesting bool isWeb = kIsWeb})`：`kDebugMode` 在測試中恆為 `true`，不注入就測不到 release 分支。

### 4.5 底下頁面不可操作與狀態保留

用框架內建的 `Visibility(visible: 未顯示公告, maintainState: true, maintainAnimation: true)` 包住 Navigator（`F/widgets/indexed_stack.dart:236`、`:452-476`），一個 widget 處理全部：

| 要擋的 | 由誰擋 |
|---|---|
| 觸控、繪製、螢幕閱讀器 | `Offstage`（`F/rendering/proxy_box.dart:3928`、`:3939`、`:3947`） |
| 鍵盤焦點 | `ExcludeFocus`。焦點在底下的輸入框時會被取消，鍵盤隨之收起（`F/widgets/focus_manager.dart:591-602`） |

- **樹結構不變**：`visible` 切換時只改這兩個 widget 的旗標，Navigator 的 Element 不重建，登入頁的輸入內容仍在。
- **保留 `maintainAnimation`**：底下的換頁動畫（例如 Splash 換到登入頁）必須照常跑完。
- **焦點復原**：關閉後焦點會停在最外層的 View Scope，按 Tab 進不了頁面（原型實測）。因此切回 `AnnouncementHidden` 後的下一幀，要對 Navigator 的外層 scope 呼叫 `requestFocus()`；原本在輸入框的使用者會回到輸入狀態。

### 4.6 廣告

| 元件 | 現況 | 處理 |
|---|---|---|
| 橫幅 `BannerAD` | `MainBannerSlot`（`main_page.dart:106`） | `MainBannerSlot` 多判斷一個條件 `Visibility.of(context)`（`indexed_stack.dart:434-449`）。被蓋住時換成既有的 50dp 空白，`BannerAD` 隨之 `dispose`，原生 `AdView.destroy()`（`google_mobile_ads-9.1.0` `FlutterBannerAd.java:80-85`） |
| 插頁 `IntersitialAD` | 只在 `restaurant_detail_page.dart:54-55` 建立，離開詳情頁時才顯示（`:172-175`） | 不改。公告或阻擋期間返回鍵與手勢都不會 pop，插頁沒有觸發點 |
| App Open `AppOpenAD` | `lib/` 內沒有任何地方建立它，只有定義 | 不改 |

- **公告狀態同樣收起橫幅**：公告也是全螢幕不透明，留著橫幅等於在看不見的地方放送。代價是關閉公告後重新請求一次廣告。
- 既有廣告元件一行不改。`Visibility.of` 在沒有 `Visibility` 祖先時回傳 `true`，現有測試不受影響。
- 殘留情況：使用者剛離開詳情頁、插頁已經開始顯示時抓取才完成，插頁會先出現，關閉後才看到公告。

### 4.7 關閉紀錄

`Constants.prefKeyDismissedAnnouncement = 'dismissed_announcement'`，放在 `constants.dart` 的 `[SharedPreference]` 區塊。存原文，比對原文。先切換畫面再寫入，儲存失敗不會擋住使用者。

### 4.8 商店連結

- 網址常數放 `constants.dart` 新增的 `[Store]` 區塊；**選哪一個由 `platformCapabilities()` 的新欄位 `String? storeUrl` 決定**，維持平台判斷的唯一來源。`null` 同時代表「沒有商店按鈕」與「不能阻擋」。
- Android：`https://play.google.com/store/apps/details?id=com.yomi.flutter_restaruant`；iOS：`https://apps.apple.com/app/id1490223710`；其餘平台與 Web 為 `null`。
- 測試以 `debugDefaultTargetPlatformOverride` 切換平台。
- 開啟方式沿用 `food_crawl_sheet.dart:140-165`：`LaunchMode.externalApplication`，可注入 `onLaunchUri`。回傳 `false` 或拋 `Exception` 時以 SnackBar 提示使用者自行到商店搜尋，畫面維持原狀。

---

## 5. 檔案異動

### 5.1 新增（15）

| 檔案 | 職責 | 任務 |
|---|---|---|
| `lib/domain/entities/announcement_entity.dart` | 一則要顯示的公告：文字與是否阻擋 | T5 |
| `lib/domain/repositories/announcement_repository.dart` | 公告的契約 | T5 |
| `lib/data_layer/repositories/announcement_repo.dart` | 顯示規則（規格 §3.2）、合併進行中的檢查、關閉紀錄 | T5 |
| `lib/flow/announcement/bloc/announcement_event.dart` | 兩個事件 | T6 |
| `lib/flow/announcement/bloc/announcement_state.dart` | 兩個狀態（sealed） | T6 |
| `lib/flow/announcement/bloc/announcement_bloc.dart` | 檢查、重新檢查、關閉 | T6 |
| `lib/flow/announcement/view/announcement_view.dart` | 公告與阻擋共用的版面，含開啟商店 | T7 |
| `lib/flow/announcement/view/announcement_gate.dart` | 蓋住底下頁面、接管返回鍵、復原焦點 | T8 |
| `lib/flow/announcement/announcement_barrel.dart` | 匯出（全功能只用一個 barrel） | T6 建立，T7、T8 各加一行 |
| `test/data_layer/announcement_repo_test.dart` | T5 測試 | T5 |
| `test/data_layer/announcement_repo_prefs_failure_test.dart` | 讀不到關閉紀錄時不外拋（PR review 補上） | T5 |
| `test/flow/announcement/announcement_bloc_test.dart` | T6 測試 | T6 |
| `test/flow/announcement/announcement_view_test.dart` | T7 測試 | T7 |
| `test/flow/announcement/announcement_gate_test.dart` | T8 測試 | T8 |
| `test/app_announcement_test.dart` | `main.dart` 接線測試（mount 真實的 `FindingRestaruantApp`） | T9 |

### 5.2 修改（22）

| 檔案 | 改動 | 唯一 owner |
|---|---|---|
| `lib/api/dto/ai_model_config.dart`、`test/data_layer/datasources/ai_model_config_test.dart` | 兩個讀取、回傳成敗、間隔、整體逾時 | T1 |
| `lib/app/constants/constants.dart` | 一個 prefKey、兩個商店網址 | T2 |
| `lib/features/utils/platform_capabilities.dart`、`test/features/utils/platform_capabilities_test.dart` | `storeUrl` 欄位；能力矩陣補上期望值 | T2 |
| `lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`、`lib/generated/`（3 檔，由 `make intl` 產生） | 5 個 key | T3 |
| `lib/flow/main/view/main_banner_slot.dart`、`test/flow/main/view/main_banner_slot_test.dart` | 被蓋住時不放廣告 | T4 |
| `lib/domain/entities/entities_barrel.dart`、`lib/domain/repositories/repositories_barrel.dart`、`lib/data_layer/repositories/repositories_barrel.dart` | 各加一行 export | T5 |
| `lib/app/di/injection.dart` | 註冊 `AnnouncementRepository` | T5 |
| `test/di_test.dart` | 固定 `AnnouncementRepository` 為單一實例 | T5 |
| `lib/main.dart` | `:67` 改呼叫 `check()`；`builder` 接線 | T9 |
| `docs/architecture/file-reference.md`、`docs/architecture/data-flow.md`、`docs/architecture/overview.md` | 文件同步 | T10 |
| `test/helpers/app_root.dart` | 移除註解裡過期的行號 | T10 |

**不動**：`pubspec.yaml`、`pubspec.lock`、`appRootBuilder`、`routes_table.dart`、`fcm_manager.dart`、登入頁、`lib/features/component/ad/`、原生專案設定。

---

## 6. 破壞性分析

| 對象 | 影響 | 判斷 |
|---|---|---|
| `AiModelConfig.fetchAndActivate()` | 回傳型別 `void` → `bool`，多一個選填參數 | 相容。全專案只有 `main.dart:67` 一個呼叫點，改由 `AnnouncementRepo` 呼叫 |
| 抓取時機 | `main` 的觸發位置不變 | Yelp token 到位的時間與現況相同 |
| 抓取次數 | 第一幀前已抓完時，BLoC 會再呼叫一次 | 一般裝置受 12 小時間隔限制，不連網；阻擋中的裝置每次冷啟動多一次請求 |
| AI 參數、Yelp token、Static Map key 的讀取 | 不變 | 仍是每次即時讀取 |
| `platformCapabilities()` 的 record 型別 | 多一個欄位 | 呼叫端都以欄位名讀取，不受影響；只有能力矩陣測試會變紅，由 T2 同步修改 |
| `MainBannerSlot` | 沒有公告時行為不變 | 相容 |
| 所有頁面 | 多一層 `Stack` 與 `Visibility`；未顯示公告時不攔截任何事件、不註冊 `PopEntry` | 原型的既有測試全數通過（§9.1） |
| 另一個進行中、尚未合併的功能分支 | 該分支也改 `main.dart` 的 import、`Future.wait`、`runApp`、`navigatorObservers`；本計畫只動 import、`:66-67`、`builder:` | 不改同一行；`navigatorObservers` 與 `runApp` 刻意不碰 |

---

## 7. 任務

### 7.0 共通規則

- 在 STAGE 1 建立的 worktree 內、App 目錄 `flutter_restaruant/flutter_restaruant` 執行。**worktree 必須從 `new-main/main` 建立**，不是目前 checkout 的分支。
- 每個任務順序：寫測試 → 執行並確認失敗 → 實作 → 測試通過 → 對**本任務寫入的 Dart 檔案**執行 `flutter analyze <檔案…>`，零 issue。
- **任務內不跑全量檢查**：同批任務共用一個 worktree，別人寫到一半的檔案會讓全量檢查失敗。若相關測試因同批其他任務的檔案編譯不過，等對方完成後重跑，不得修改對方的檔案。
- **每批結束**：由編排者執行 `flutter analyze .` 與 `flutter test`，通過才進下一批。
- **commit**：implementer 一律不 commit，本計畫優先於 `.claude/agents/implementer.md:18`、`:27` 的「實作 → commit」。使用者核准本計畫後，每批驗收通過，由編排者用 `gen-commit` 提交。
- `dart format` 只對本任務寫入的檔案執行。
- 確認改動範圍用 `git status --short -- <路徑>`，不用 `git diff --stat`：未追蹤的新檔不會出現在 diff，同批其他任務的改動則會混進來。
- 搜尋用 `/usr/bin/grep`、`/usr/bin/find` 或 `git grep`，不直接用 `grep`／`find`／`rg`。

**測試陷阱（原型已踩過）**

1. `debugDefaultTargetPlatformOverride` 必須在測試本體內還原。
2. mount `appRootBuilder` 或 `FindingRestaruantApp` 的測試要包在 `withAppRootHandlers` 內（`test/helpers/app_root.dart`）。
3. 驗證 `setFrameworkHandlesBack` 前，要先呼叫 `tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed)`；lifecycle 為 null 時框架不會送出（`app.dart:1443-1446`）。
4. predictive back 以 `flutter/backgesture` channel 依序送出 `startBackGesture`、`updateBackGestureProgress`、`commitBackGesture` 模擬。必須另寫一個「沒有公告時手勢會 pop」的對照測試，證明模擬有效。
5. **清堆疊的測試不能只看 `pumpAndSettle` 之後的值**：轉場結束時會再送一次正確的值，把轉場期間的錯誤蓋掉。要在轉場途中逐幀斷言。
6. 有 Splash 的測試不能用 `pumpAndSettle`（進度條不會停），改用 `pump(Duration)`。
7. 開啟商店一律注入 `onLaunchUri`，不碰真正的 platform channel。

### 7.1 依賴與並行

```text
第 1 批（可並行）：T1、T2、T3、T4
第 2 批：T5（等 T1、T2）→ T6
第 3 批：T7（等 T2、T3、T6）→ T8
第 4 批：T9（等 T5、T8）→ T10
```

| 任務 | 內容 | 等級 | 依賴 | 對應 AC |
|---|---|---|---|---|
| T1 | 設定讀取、抓取成敗、間隔 | 標準 | — | 2、10、11 |
| T2 | 商店連結與關閉紀錄的 key | 快/便宜 | — | 4、5 |
| T3 | 雙語文案 | 快/便宜 | — | 18 |
| T4 | 橫幅收起 | 快/便宜 | — | 3 |
| T5 | Domain、Repository、DI | 標準 | T1、T2 | 1、2、3、4、7、10、12、14 |
| T6 | BLoC | 標準 | T5 | 10、13、14、15 |
| T7 | 共用版面 | 標準 | T2、T3、T6 | 3、4、5、13、17、18 |
| T8 | Gate：覆蓋、返回鍵、焦點 | 最強 | T7 | 1、3、6、7、8、9、12、15、16 |
| T9 | `main.dart` 接線 | 標準 | T5、T8 | 6、7、10 |
| T10 | 架構文件與全量驗證 | 快/便宜 | T9 | 19 |

---

### T1：設定讀取、抓取成敗、間隔

**檔案**：`lib/api/dto/ai_model_config.dart`、`test/data_layer/datasources/ai_model_config_test.dart`

先寫測試：

- `公告文字：有值逐字回傳；未設定與全空白回傳空字串`
- `阻擋旗標：'true'、' TRUE ' 為 true`
- `阻擋旗標：''、'false'、'1'、'yes' 為 false`
- `fetchAndActivate：SDK 回傳 true 或 false 都視為成功`
- `fetchAndActivate：SDK 拋 Exception 時回傳 false`
- `fetchAndActivate：30 秒沒有結果時回傳 false`（用 `testWidgets` 與 `tester.pump` 推進時間，不引入 `fake_async`）
- `release：上次的旗標是阻擋時抓取間隔為 0`（`isDebug: false`）
- `release：上次的旗標不是阻擋時抓取間隔為 12 小時`

實作：依 §4.4。類別與方法的文件註解同步更新（不再只有 AI 參數；失敗時回傳 `false`）。

**驗證**：`flutter test test/data_layer/datasources/ai_model_config_test.dart`

### T2：商店連結與關閉紀錄的 key

**檔案**：`lib/app/constants/constants.dart`、`lib/features/utils/platform_capabilities.dart`、`test/features/utils/platform_capabilities_test.dart`

先改測試：在 `_Data` 的四組期望值補上 `storeUrl`，10 列案例隨之更新。Android 與 iOS 為對應網址，macOS 與其餘（Developer ID、Windows、Linux、Fuchsia、Web）為 `null`。

實作：依 §4.7、§4.8；更新 `platformCapabilities()` 的文件註解。

**驗證**：`flutter test test/features/utils/platform_capabilities_test.dart`

### T3：雙語文案

**檔案**：`lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`，執行 `make intl` 更新 `lib/generated/`

| key | en | zh_TW |
|---|---|---|
| `announcement_title` | Announcement | 公告 |
| `announcement_open_store` | Go to store | 前往商店 |
| `announcement_close` | Close | 關閉 |
| `announcement_recheck` | Check again | 重新檢查 |
| `announcement_open_store_failed` | Unable to open the store. Please search for this app in the store. | 無法開啟商店，請自行到商店搜尋本 App |

**驗證**：`flutter analyze lib/generated` 零 issue；`git status --short -- lib/l10n lib/generated` 只有 2 個 arb、`l10n.dart`、`messages_en.dart`、`messages_zh_TW.dart`。

### T4：橫幅收起

**檔案**：`lib/flow/main/view/main_banner_slot.dart`、`test/flow/main/view/main_banner_slot_test.dart`

先寫測試：

- `被全螢幕畫面蓋住時移除橫幅，恢復後重新建立`：以 `Visibility(maintainState: true, maintainAnimation: true)` 包住並切換 `visible`。隱藏時 `find.byType(BannerAD, skipOffstage: false)` 為 `findsNothing`，恢復後為 `findsOneWidget`。

實作：`build` 內取 `Visibility.of(context)`，與 `hasContent(state)` 一起決定顯示橫幅或佔位；類別註解補上這個條件。

**驗證**：`flutter test test/flow/main/view/main_banner_slot_test.dart test/component/ad`

### T5：Domain、Repository、DI

**檔案**：§5.1 標示 T5 的 4 個檔案、3 個 barrel、`lib/app/di/injection.dart`

先寫測試（真實的 `AiModelConfig` 注入 mock `FirebaseRemoteConfig`，加上 `SharedPreferences.setMockInitialValues`）：

顯示規則

- `文字空白時回傳 null，旗標為 true 也一樣`
- `有文字、旗標 false 時回傳可關閉的公告`
- `Android、iOS：有文字、旗標 true、抓取成功時回傳阻擋`
- `macOS：旗標 true 時仍回傳可關閉的公告`
- `抓取失敗時不阻擋，改回傳可關閉的公告`
- `抓取失敗、上次的旗標是阻擋、該文字已關閉過時回傳 null`
- `上次是阻擋、這次抓到不阻擋時，不回傳阻擋`
- `關閉過的文字回傳 null，文字改變後再次回傳`
- `阻擋不受關閉紀錄影響`
- `Firebase 未初始化時回傳 null、不外拋`

合併抓取

- `進行中重複呼叫只抓一次，兩邊得到相同結果`
- `結束後再次呼叫會重新抓取`
- `抓取拋 Error 後，下一次呼叫仍會重新抓取`

實作：`class AnnouncementRepo implements AnnouncementRepository`，建構子 `AnnouncementRepo({AiModelConfig? config})`；規則順序照 §2，合併照 §4.3；DI 用 `registerLazySingleton`，`main` 與 BLoC 才會拿到同一個實例。

**驗證**：`flutter test test/data_layer/announcement_repo_test.dart test/di_test.dart`

### T6：BLoC

**檔案**：`lib/flow/announcement/bloc/` 3 檔、`announcement_barrel.dart`、`test/flow/announcement/announcement_bloc_test.dart`

先寫測試（`bloc_test`＋`mocktail`）：

- `檢查結果為 null 時維持 Hidden`
- `檢查結果有公告時顯示`
- `重新檢查：先進入檢查中，再依結果更新`（仍阻擋／改為公告／解除，共 3 例）
- `檢查拋出 Error 時解除顯示，錯誤照常往外拋`（用 `errors:` 斷言）
- `關閉公告：先隱藏，再記錄文字`
- `阻擋狀態下收到關閉事件：不變更狀態、不記錄`
- `沒有公告時收到關閉事件：不做任何事`

實作重點：

```dart
AnnouncementEntity? announcement;
try {
  announcement = await _repository.check();
} finally {
  // 任何意外都要離開「檢查中」，否則阻擋畫面的按鈕會永久停用。
  emit(announcement == null ? const AnnouncementHidden() : AnnouncementVisible(announcement));
}
```

**驗證**：`flutter test test/flow/announcement/announcement_bloc_test.dart`

### T7：共用版面 `AnnouncementView`

**檔案**：`lib/flow/announcement/view/announcement_view.dart`、`announcement_barrel.dart`（加一行）、`test/flow/announcement/announcement_view_test.dart`

簽章：`const AnnouncementView({super.key, required AnnouncementVisible state, Future<bool> Function(Uri uri)? onLaunchUri})`

先寫測試：

- `公告：有關閉、沒有重新檢查；阻擋：有重新檢查、沒有關閉`
- `macOS：沒有商店按鈕`
- `前往商店：Android 開啟 Google Play、iOS 開啟 App Store 的本 App 頁面`（斷言傳給 `onLaunchUri` 的 `Uri`）
- `開啟商店回傳 false 或拋 Exception 時顯示提示，畫面維持`（以 `appRootBuilder` 包住，斷言 SnackBar 可點擊到）
- `檢查中時重新檢查按鈕停用`
- `320×480 與 568×320、字級 2 倍、長文字：文字可捲動，所有按鈕可點擊`

實作重點：

- 由外而內：`FocusScope(autofocus: true)` → `Material(color: surface)` → `Semantics(scopesRoute: true, explicitChildNodes: true)` → `SafeArea` → 置中並限寬 `ThemeSize.size480` → `Column`。
- `Column` 上半為 `Expanded(SingleChildScrollView)`，標題與文字一起捲動；按鈕固定在下方，上下排列。
- 標題包 `Semantics(namesRoute: true, header: true)`，螢幕閱讀器會讀出畫面名稱。
- 不使用需要 `Overlay` 的元件（§4.1）。

**驗證**：`flutter test test/flow/announcement/announcement_view_test.dart`

### T8：`AnnouncementGate`

**檔案**：`lib/flow/announcement/view/announcement_gate.dart`、`announcement_barrel.dart`（加一行）、`test/flow/announcement/announcement_gate_test.dart`

簽章：`const AnnouncementGate({super.key, required GlobalKey<NavigatorState> navigatorKey, required Widget child})`

先寫測試（`MaterialApp`＋真實 BLoC＋mock Repository，用 `Completer` 控制完成時機）：

- 時序：`抓取沒有結果時，底下頁面可操作、可換頁`；`第一幀即有結果、停在登入頁、停在主頁時完成，都會顯示`；`檢查完成前與結果為 null 時，從未出現 AnnouncementView`
- 換頁：`顯示期間 pushNamedAndRemoveUntil 清空堆疊，畫面仍在`（公告、阻擋各一）
- 狀態保留：`鍵盤開著時顯示公告，鍵盤收起；關閉後輸入內容仍在，且 TextField 的 Element 是同一個`
- 廣告：`顯示期間底下子樹的 Visibility.of 為 false，關閉後為 true`（`MainBannerSlot` 依此收起橫幅，與 T4 合起來滿足 AC-3）
- 返回鍵（Android）
  - `對照組：沒有公告時手勢會 pop`
  - `公告：返回鍵與手勢都只關閉公告，底下頁面不變，之後返回恢復正常`
  - `阻擋：返回鍵與手勢都不解除，也不 pop 底下頁面`
  - `最上層是 dialog 時，返回只關閉公告，dialog 仍在；再按一次才關閉 dialog`
- 系統返回開關（`setFrameworkHandlesBack`）
  - `清堆疊的轉場途中每一幀都是 true`（公告、阻擋各一；每 50ms 推進一次，至少取樣 5 次）
  - `關閉後送出正確的值：單頁為 false、兩頁為 true、底下頁面有自己的 PopScope 時為 true`
  - `轉場途中關閉公告，最後為 false`
- 隔離：`顯示期間底下按鈕點不到，語意樹找不到底下內容，Tab 只在公告內移動`；`關閉後按 Tab 可回到頁面內的按鈕`

實作重點：

```dart
void _syncBackEntry() {
  final top = _bloc.state is AnnouncementHidden ? null : _topRoute();
  if (identical(top, _guardedRoute)) return;
  final previous = _guardedRoute;
  _guardedRoute = top; // 註冊與取消會同步觸發 NavigationNotification，必須先更新
  previous?.unregisterPopEntry(_backEntry);
  top?.registerPopEntry(_backEntry);
}

// NotificationListener<NavigationNotification>
onNotification: (notification) {
  _syncBackEntry();
  // 保護期間攔下 Navigator 的 false，否則它會蓋掉剛送出的 true（§4.2）
  return _guardedRoute != null && !notification.canHandlePop;
},
```

- `_syncBackEntry()` 的呼叫時機：BLoC 狀態改變，以及上面的 `onNotification`。
- `_topRoute()` 以 `navigatorKey.currentState?.popUntil((route) { …; return true; })` 取得最上層路由；第一次就回傳 `true`，不會 pop 任何頁面。
- `_BackEntry extends PopEntry<Object?>`：`canPopNotifier` 恆為 `false`；`didPop` 為 `false` 時送出 `AnnouncementDismissed`，由 BLoC 決定要不要關閉。
- `build`：`BlocConsumer` → `Stack(fit: StackFit.expand)`，兩個子項固定為 `Visibility`（§4.5）與依狀態窮盡 `switch` 的畫面。
- 切回 `AnnouncementHidden` 時：`context.runAfterFrame(...)` 內呼叫 `navigatorKey.currentState?.focusNode.enclosingScope?.requestFocus()`。
- `dispose`：取消註冊並釋放 `canPopNotifier`。

**驗證**：`flutter test test/flow/announcement`

### T9：`main.dart` 接線

**檔案**：`lib/main.dart`、`test/app_announcement_test.dart`

先寫測試（mount 真實的 `FindingRestaruantApp`；除最後一項外，把 `getIt` 的 `AnnouncementRepository` 換成注入 mock `FirebaseRemoteConfig` 的真實 `AnnouncementRepo`）：

- `啟動前的抓取已完成：公告仍會出現`（iOS、Android 各一；iOS 走 `CupertinoApp` 分支）
- `啟動前的抓取進行中：Splash 照常換到登入頁，完成後公告出現，且只抓一次`（Android）
- `Firebase 未初始化時不顯示任何畫面、不拋錯`（使用 `setupInjection()` 註冊的預設實例）

「啟動前的抓取」在測試中以 `unawaited(getIt<AnnouncementRepository>().check())` 重現。`main()` 本身需要真實的 Firebase，無法在測試中執行；呼叫的位置由程式碼審查與 §9.3 第 1 點確認。

實作：

```dart
// 原 :66-67，位置不變：App Check 之後、FcmManager().init() 之前
// 不阻塞 runApp：先開始抓取，結果由 AnnouncementBloc 接收。
unawaited(getIt<AnnouncementRepository>().check());
```

```dart
builder: (context, child) => appRootBuilder(
  context,
  BlocProvider<AnnouncementBloc>(
    create: (_) =>
        AnnouncementBloc(repository: getIt<AnnouncementRepository>())
          ..add(const AnnouncementCheckRequested()),
    child: AnnouncementGate(
      navigatorKey: navigatorKey,
      child: child ?? const SizedBox.shrink(),
    ),
  ),
),
```

- import：移除 `ai_model_config.dart`，加入 `flutter_bloc`、`domain_barrel.dart`、`announcement_barrel.dart`；`dart:async` 保留（`unawaited` 仍在使用）。
- `appRootBuilder`、`navigatorObservers`、`runApp` 不改。

**驗證**：`flutter test test/app_announcement_test.dart test/app_theme_platform_test.dart`

### T10：架構文件與全量驗證

**檔案**：`docs/architecture/file-reference.md`、`docs/architecture/data-flow.md`

- `file-reference.md`：新增 8 個 lib 檔（barrel 除外）；更新 `main.dart`、`ai_model_config.dart`（改由 `AnnouncementRepo` 呼叫抓取）、`main_banner_slot.dart`、`platform_capabilities.dart` 四列。
- `data-flow.md`：啟動序（`:47`、`:81`）的 `AiModelConfig().fetchAndActivate()` 改為 `getIt<AnnouncementRepository>().check()`，補上「第一幀由 `AnnouncementBloc` 再次檢查，進行中則共用」，並更新 `builder` 的結構圖。

**驗證**：`git status --short -- docs/architecture` 只有這 2 個檔案；接著執行 §9.2，任一項不符就回到對應任務修正。

---

## 8. AC 對照

| AC | 任務 | 驗證 |
|---|---|---|
| AC-1 | T5、T8 | 自動 |
| AC-2 | T1、T5 | 自動 |
| AC-3 | T4、T5、T7、T8 | 自動 |
| AC-4 | T2、T5、T7 | 自動 |
| AC-5 | T2、T7 | 自動驗證網址；**實機**驗證能開啟，含非台灣帳號（使用者執行） |
| AC-6 | T8、T9 | 自動 |
| AC-7 | T5、T8、T9 | 自動 |
| AC-8 | T8 | 自動 |
| AC-9 | T8 | 自動 |
| AC-10 | T1、T5、T6、T9 | 自動 |
| AC-11 | T1 | 自動 |
| AC-12 | T5、T8 | 自動 |
| AC-13 | T6、T7 | 自動 |
| AC-14 | T5、T6 | 自動 |
| AC-15 | T6、T8 | 自動；實機補充驗證見 §9.3 |
| AC-16 | T8 | 自動 |
| AC-17 | T7 | 自動 |
| AC-18 | T3、T7 | 程式碼審查 |
| AC-19 | T10 | 自動與 PR CI |
| AC-20 | — | **實機**（使用者執行） |
| AC-21 | — | **實機**（使用者執行） |

---

## 9. 驗證

### 9.1 原型結果（`main` 暫存副本，依修正後的設計重建）

| 項目 | 結果 |
|---|---|
| 基線 | `flutter analyze .` 零 issue；`flutter test` 941 個全數通過 |
| 套用修正後的設計，並完成 T2 的能力矩陣 | 971 個全數通過（既有 941＋原型測試 30）；`lib/` 零 issue；`pubspec.lock` 與 `main` 相同 |
| 清堆疊轉場途中的返回開關 | **舊寫法**（監聽器恆回傳 `false`）：依序送出 `[true, false]`，轉場途中 6 次取樣都是 `false`，公告與阻擋 2 個測試皆失敗。**新寫法**：只送出 `[true]`，6 次取樣都是 `true`，測試全數通過 |
| 關閉後的返回開關 | §4.2 的五種情況都送出正確的值 |
| 合併抓取 | 進行中只抓一次、結束後可再抓、拋 `Error` 後可再抓；「失敗＋上次阻擋＋已關閉過」為 `null` |
| 真實 App 接線 | iOS、Android 各測「啟動前已抓完」（抓 2 次）與「抓取進行中」（抓 1 次），公告都會出現；macOS 沒有商店按鈕 |
| 其他重跑通過的項目 | 返回鍵與手勢（含對照組）、最上層是 dialog、`Visibility.of`、橫幅移除與重建、鍵盤收起與輸入保留、語意樹與點擊隔離、焦點復原、320×480 兩倍字級、SnackBar 位置、30 秒逾時、間隔 0／12 小時、重新檢查時拋 `Error` 仍解除 |
| **沒有驗證** | `main()` 的執行順序、任何實機行為、真實的 Remote Config 與 AdMob |

### 9.2 全量驗證（App 目錄，第 4 批）

1. `flutter analyze .`：零 issue。
2. `flutter test`：全數通過，總數等於 941 加上本計畫新增的測試數。
3. （由編排者在第 4 批提交後執行）`git status --short` 為空，且 `git diff --stat new-main/main...HEAD` 的檔案等於 §5 加上本規格與計畫；`pubspec.yaml`、`pubspec.lock` 沒有變更。

### 9.3 實機清單（使用者執行）

在 Console 建立兩個參數，預設值維持空白與 `false`；Android、iOS 各建一個只符合測試 build 的條件。

1. **抓取起點**：iOS 全新安裝，通知權限對話框停留約 10 秒再回應；進主頁後首次搜尋有結果。
2. **AC-20**：公告 → 關閉 → 重開不再出現；改為阻擋 → 重開後被擋；Console 改回 → 按「重新檢查」解除；其他 build 不受影響。抓取間隔要用 release build 驗證，debug 恆為 0。
3. **AC-5**：兩個平台按「前往商店」都到本 App 的頁面。
4. **AC-15 補充**：Android 16 與較舊版本各一台，用按鍵與手勢返回，包含換頁轉場途中。公告會關閉、阻擋不解除，App 不會直接退到背景。
5. **廣告補充**：主頁橫幅顯示中時出現公告，畫面上沒有殘留廣告；關閉後橫幅重新載入。
6. **AC-21**：macOS Team 簽章版本，旗標為 `true` 時只顯示可關閉的公告。

---

## 10. 執行方式

| 方式 | 適合情況 |
|---|---|
| **subagent-driven（建議）** | 同一個 session 依 §7.1 分批派發，第 1 批 4 個任務沒有共用檔案，可以並行；每批完成後審查再繼續 |
| parallel session | 另開 session 依本計畫執行，適合想把實作與規劃的脈絡分開時 |

---

## 11. 規格補充建議與剩餘風險

### 11.1 建議補進規格（不影響實作）

1. 估值由 S 改為 M。
2. §3.4：抓取另有 30 秒的整體上限，超過視為失敗，行為與離線相同。
3. §6.4：公告狀態也會收起主頁橫幅，不只阻擋狀態。
4. §4.5 AC-20：加上 §9.3 第 4 點的返回鍵實機確認。

### 11.2 剩餘風險

- **阻擋中的裝置多一次請求**：第一幀前已抓完時，每次冷啟動會抓兩次（§4.3）。只影響被阻擋的裝置，解除後恢復。
- **iOS 逾時後立刻重抓**：30 秒逾時只結束 Dart 端的等待，原生抓取可能仍在進行。此時再查，iOS 會直接回傳上一次的狀態（`RCNConfigFetch.m:159-173`），可能用上次的旗標顯示阻擋。前提是第一幀比 `main` 觸發抓取晚 30 秒以上；會擋這麼久的只有首次安裝的通知權限對話框，而那時沒有舊旗標，所以不另外處理。真的發生時，要等原生抓取結束後按「重新檢查」，或重啟 App。
- **macOS 視窗不在前景時出現公告**：切回視窗後按 Tab 進不了公告的按鈕（以模擬事件重現），滑鼠可關閉，關閉後焦點恢復正常。macOS 不會阻擋，不違反 AC-16，所以不另外處理。
- **自動登入的提示可能短暫蓋住按鈕**：登入成功的 SnackBar 顯示在公告之上約 3 秒，之後恢復。
- **Android 16 的 predictive back**：engine 與框架原始碼已查證，手勢以模擬訊息測試；系統端的實際行為由 §9.3 第 4 點確認。
- **iOS 廣告釋放**：Dart 端會呼叫 `dispose`，iOS 外掛只移除對廣告物件的參照（`FLTAdInstanceManager_Internal.m:67-69`）；原生元件是否立刻停止更新未驗證。
