# 實作計畫：已登入使用者點推播冷啟動時打開指定餐廳

- **日期**：2026-12-24
- **狀態**：✅ 已實作（PR #218，修正在 `9977f772`，後續 commit 補測試與文件），本文件於實作後補寫，內容為實際採用的作法
- **對應規格**：`docs/features/2026-12-24-fcm-cold-start-restaurant.md`
- **基線**：`main` @ `c6772615`
- **執行方式**：`gen-dev-workflow quick`，主對話直接實作，由獨立 `reviewer` 審查 correctness

---

## 1. 方案比較

| 方案 | 做法 | 結論 |
| --- | --- | --- |
| **A（採用）** | 沿路由往下傳：`SplashPage` 一律帶上 arguments，`SignInPage` 在跳轉當下以 `ModalRoute.of(context)` 讀取並接續傳給 `MainPage` | 不新增狀態，`SplashPage` 的 if/else 也能合併成一條路徑 |
| **B** | `SignInPage` 在 `initState` 讀取 `ModalRoute.of(context)` 並存成欄位 | ❌ debug 模式會拋出 `dependOnInheritedWidgetOfExactType... was called before initState() completed`；實測使 `sign_in_page_test.dart` 原有 4 個測試全部失敗 |
| **C** | `SplashPage` 不清空 `FcmManager().initialArguments`，改由 `MainPage` 自行讀取 | ❌ `MainPage` 要多認識一個全域狀態，並自行管理清空時機；現有的 route arguments 機制已經足夠 |

---

## 2. 資料流

```text
main()
  └─ FcmManager.init()：getInitialMessage() 帶有 store_id
       └─ initialArguments = Tuple2(RestaurantEntity(id: store_id), null)

SplashPage（讀取後立即清空 initialArguments）
  ├─ 訪客    ──────────────────────── arguments ──▶ MainPage
  └─ 非訪客  ── arguments ──▶ SignInPage
                               └─ _goToMainPage ── arguments ──▶ MainPage
                                                                  │
                        handleNotificationData：arguments 為 null ├─▶ 停在主頁
                                                arguments 有餐廳  └─▶ RestaurantDetailPage
```

**不變量**

1. 沒有推播時 `initialArguments` 為 null。傳入 `arguments: null` 等同不傳，一般啟動的行為不變。
2. 執行期型別固定為 `Tuple2<RestaurantEntity, dynamic>`，與 `MainPage` 的 cast 相符。唯一會帶 arguments 進入 `SignInPage` 的是 `SplashPage`。
3. `ModalRoute.of(context)` 只在 `_goToMainPage` 執行時讀取，此時頁面仍掛載：`BlocConsumer` 的 listener 在呼叫前會檢查 `mounted`，`_continueAsGuest` 在 `await` 之後也有 `if (!mounted) return`。

---

## 3. 檔案異動

| 檔案 | 異動 |
| --- | --- |
| `lib/flow/splash/view/splash_page.dart` | 合併 if/else，`pushReplacementNamed` 一律帶 `arguments: initialArguments` |
| `lib/flow/signinup/view/sign_in_page.dart` | `_goToMainPage` 加上 `arguments: ModalRoute.of(context)?.settings.arguments` |
| `test/flow/splash/splash_notification_navigation_test.dart` | 新增，6 個 Widget 測試 |

不涉及 Domain、Data、DI、路由表、l10n 與相依套件。

---

## 4. 任務

### Task 1：推播資料沿路由傳到主頁（AC-1 ～ AC-6）

- [x] `SplashPage`：移除「只有前往 `MainPage` 才帶資料」的分支
- [x] `SignInPage._goToMainPage`：接續傳遞收到的 arguments，自動登入、手動登入、註冊與訪客繼續共用同一個出口

### Task 2：回歸測試（AC-1 ～ AC-5）

測試使用真正的 `SplashPage`、`SignInPage` 與 `MainPage`，頁面只將 `RestaurantDetailPage` 換成替身，記錄收到的餐廳 id；`SignInRepository` 與 `MainBloc` 使用 mock。

- [x] 新增測試，並以修正前的程式碼確認會失敗：

| 情境 | 修正前 | 修正後 |
| --- | --- | --- |
| 已登入，自動登入成功 | ❌ | ✅ |
| 自動登入失敗，改以訪客繼續 | ❌ | ✅ |
| 自動登入失敗，改以 Email 登入 | ❌ | ✅ |
| 自動登入失敗，改以 Email 註冊 | ❌ | ✅ |
| 訪客，略過登入頁 | ✅ | ✅ |
| 一般啟動，沒有推播 | ✅ | ✅ |

- [x] 兩處改動缺一不可：只還原其中任何一個檔案，修正前會失敗的情境就會再次失敗
- [x] Email 登入與註冊兩個情境依 PR #218 的審查建議追加；單獨破壞註冊成功的跳轉時，只有註冊情境失敗
- [x] 訪客情境另外驗證已進入訪客模式；訪客按鈕誤接成其他登入方式時，只有這個情境失敗

測試的限制：直接設定 `initialArguments`，不涵蓋 `FcmManager.init()` 的 `getInitialMessage()`；路由表由測試自行組成，不是正式的 `routesTable`。這兩段由 Task 4 的實機驗證補足。

### Task 3：驗證與審查（AC-7）

- [x] `flutter analyze`：零 issue
- [x] `flutter test`：931 個全數通過
- [x] 獨立 `reviewer` 審查 correctness：通過，沒有阻擋問題

### Task 4：實機驗證（AC-8）

Android 與 iOS 各執行一次：

- [ ] 登入後完全關閉 App
- [ ] 從 Firebase Console 發送測試推播，自訂資料加上 `store_id`，值為有效的 Yelp 餐廳 ID
- [ ] 點擊通知，確認自動登入後打開該餐廳，按返回回到主頁

---

## 5. 破壞性與回滾

- **破壞性**：沒有更動公開介面、路由名稱或資料格式。從其他頁面進入登入頁時 arguments 為 null，行為不變。
- **回滾**：合併後還原 PR #218 的 merge commit（`git revert -m 1`）即可，沒有資料遷移。

## 6. 後續（另開修正）

規格 §5.2 的兩個既有問題：

1. Android 本機通知的冷啟動，需在 `FcmManager.init()` 以 `getNotificationAppLaunchDetails` 補上這條路徑。
2. `FcmManager` 的 `route.isFirst` 會把登入頁留在堆疊底部。
