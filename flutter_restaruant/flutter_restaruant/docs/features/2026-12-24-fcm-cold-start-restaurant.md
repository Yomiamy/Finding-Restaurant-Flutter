# 功能規格：已登入使用者點推播冷啟動時打開指定餐廳

- **日期**：2026-12-24
- **狀態**：🟡 已實作，待實機驗證與合併（PR #218）
- **撰寫時機**：以 `quick` 模式先完成實作，本文件於實作後依分支內容補寫
- **實查基線**：`main` @ `c6772615`
- **實作分支**：`fix/202612/fcm-cold-start-restaurant`（修正在 `9977f772`，後續 commit 補測試與文件）
- **對應計畫**：`docs/plans/2026-12-24-fcm-cold-start-restaurant.md`

---

## 1. 背景與問題

### 1.1 推播的既有約定

推播資料帶 `store_id`（`Constants.fcmNotificationPayloadKeyStoreId`）時，點擊後應打開該餐廳的詳情頁；沒有帶則進主頁。只有 Android 與 iOS 支援推播（`platformCapabilities().pushNotifications`）。

### 1.2 現況缺陷（實查）

App 完全關閉時點推播啟動（以下稱「冷啟動」），結果依登入狀態而不同：

| 身分 | 啟動路徑 | 修正前的結果 |
| --- | --- | --- |
| 訪客 | Splash → 主頁 | ✅ 打開指定餐廳 |
| 已登入 | Splash → 登入頁（自動登入）→ 主頁 | ❌ 停在主頁 |
| 自動登入失敗，改以其他方式繼續 | Splash → 登入頁 → 主頁 | ❌ 停在主頁 |

餐廳資料在兩個地方遺失：

1. `SplashPage` 取出並清空 `FcmManager().initialArguments` 後，只有下一頁是 `MainPage` 時才帶上它；前往 `SignInPage` 時直接丟棄。
2. `SignInPage._goToMainPage` 前往 `MainPage` 時沒有傳遞任何 arguments。

`MainPage.handleNotificationData` 本來就會在收到餐廳時打開詳情頁，這一段沒有問題。

### 1.3 【核心判斷】

**值得做。** 已登入的使用者點推播卻看不到推播的內容，等於推播的跳轉功能對他們失效。需要的資料已經存在，只是中途沒有接續傳下去，不需要新增狀態或元件。

---

## 2. 使用者故事

1. 身為**已登入的使用者**，App 關閉時點了餐廳推播，自動登入後應直接看到那間餐廳，按返回則回到主頁。
2. 身為**登入已失效的使用者**，點推播後需要重新登入或改用訪客，完成後仍應看到那間餐廳。
3. 身為**訪客**或**一般開啟 App 的使用者**，啟動行為應與現在完全相同。

---

## 3. 驗收條件

| 編號 | 條件 | 驗證方式 | 結果 |
| --- | --- | --- | --- |
| **AC-1** | 已登入、冷啟動點推播：自動登入後打開 `store_id` 指定的餐廳 | Widget 測試 | ✅ |
| **AC-2** | 自動登入失敗後，以訪客、手動登入或註冊繼續：仍打開指定的餐廳 | Widget 測試（訪客、Email 登入、Email 註冊）；第三方登入與 Email 登入共用 `SignInSuccess` 分支 | ✅ |
| **AC-3** | 訪客冷啟動點推播：略過登入頁，直接打開指定的餐廳（行為不變） | Widget 測試 | ✅ |
| **AC-4** | 一般啟動（沒有推播）：停在主頁，不打開任何餐廳（行為不變） | Widget 測試 | ✅ |
| **AC-5** | 推播資料只使用一次：Splash 讀取後 `FcmManager().initialArguments` 為 null | Widget 測試 | ✅ |
| **AC-6** | 從詳情頁、設定頁、主頁或登出進入登入頁後再登入：不會誤開餐廳 | 程式碼審查（這些入口都不帶 arguments） | ✅ |
| **AC-7** | `flutter analyze` 零 issue，`flutter test` 全數通過 | 本機執行，931 個測試通過 | ✅ |
| **AC-8** | Android 與 iOS 實機：已登入 → 完全關閉 App → 點推播 → 打開指定餐廳 | 實機操作 | ⬜ 未驗證 |

---

## 4. 範圍

### 4.1 要做

1. `SplashPage` 不論下一頁是哪一頁，都帶上推播資料。
2. `SignInPage` 前往主頁時，把自己收到的 route arguments 接續傳下去。
3. 新增覆蓋 AC-1 ～ AC-5 的 Widget 測試。

### 4.2 不做

- **不動 `MainPage`**：既有的 `handleNotificationData` 已能處理。
- **不動 `FcmManager`**：§5.2 的兩個既有問題另行處理。
- **不新增推播類型或後端**：App 目前沒有把裝置 token 存到後端，repo 內也沒有發送推播的程式，維持現狀。
- **不含 macOS 與 Web**：macOS 已決議不做推播（D-9.7），Web 精簡版不含推播。

---

## 5. 已知限制與後續

### 5.1 本次改動帶來的邊角情境（接受，不處理）

點推播 A 冷啟動後自動登入失敗、停在登入頁，此時退到背景再點推播 B，接著一路返回登入頁並完成登入，會打開較舊的 A。條件苛刻，後果只是多開一頁；根因是 §5.2 第 2 點，不在這裡加補丁。

### 5.2 既有問題（不在本次範圍）

1. **Android 本機通知的冷啟動仍停在主頁**：App 在前景時收到的推播由 `flutter_local_notifications` 顯示；若使用者關掉 App 才點那則通知，訪客與已登入都不會打開餐廳。套件文件指明 `onDidReceiveNotificationResponse` 不處理「由通知啟動 App」，需改用 `getNotificationAppLaunchDetails`，專案目前沒有呼叫。此點依套件文件判斷，未經實機驗證。
2. **停在登入頁時從背景點推播，登入頁會留在堆疊底部**：`FcmManager` 以 `route.isFirst` 保留最底層頁面，而 Splash 已被取代，最底層就是登入頁；使用者從主頁按返回會回到登入頁。
