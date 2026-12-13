# 功能規格：AdMob「無發布商內容畫面放送廣告」違規修正

- **日期**：2026-12-13
- **狀態**：✅ 規格已確認（STAGE 0a，2026-12-13）；OQ-1 已決定 (b)
- **實查基線**：`main` @ `e69cc0a`
- **需求來源**：gen-grill brief Q1–Q5 已放行（Q4 範圍由使用者於 2026-12-13 確認「照這個範圍」）
- **相關文件**：`docs/plans/2026-09-04-admob-placement-compliance.md`（橫幅改為固定在主頁底部的前一次合規修正）
- **前次嘗試**：PR #205 已關閉（未依本流程進行）；其審查結論收錄於 §5，本規格不沿用其程式碼

---

## 1. 背景與問題

### 1.1 AdMob 通知（實查）

Google AdMob（寄件者 `admob-noreply@google.com`，由 Han 轉寄）針對 Play 版 `com.yomi.flutter_restaruant`（發布商 `pub-7910179918263365`）先後發出 3 次「廣告放送受限」通知：

| 日期 | 原因 |
|------|------|
| 2026-10-06 | 在沒有發布商內容的畫面上放送 Google 廣告 |
| 2026-10-27 | 同上 |
| 2026-12-12 | 同上 |

信中沒有任何一封表示限制已解除或審查結果。

### 1.2 政策要點

AdMob 的「沒有發布商內容的畫面」政策不允許下列情況：

- 在載入中、錯誤、空白等沒有實質內容的畫面放廣告；
- 插頁廣告在頁面剛載入時、或載入過程中突然跳出；
- 插頁廣告干擾使用者導覽。

插頁廣告應出現在使用者自然的轉場點，例如兩個有內容的畫面之間。

### 1.3 現況（實查）

**詳情頁插頁廣告**

- `lib/flow/restaurant/view/restaurant_detail_page.dart:52-56`：`initState` 中，若 `platformCapabilities().ads && AdCounterManager().decrementAndCheckShouldShowAd()` 成立，就呼叫 `IntersitialAD(adState: InterstitialADState()).load()`。
- `lib/features/component/ad/interstitial_ad.dart:10-23`：`load()` 在 `onAdLoaded` 中直接呼叫 `ad.show()`。
- 結果：插頁廣告在詳情頁剛開啟、`FetchDetailInfo` 還在進行時（畫面為 `RestaurantDetailSkeleton`）就跳出；載入失敗時則跳在錯誤畫面上。兩者都是沒有內容的畫面。
- 詳情頁有 9 個進入點：`main_page.dart:283`、`map_widget.dart:214`、`restaurant_info_list_widget.dart:124`、`favor_page.dart:171`、`ai_foodie_sheet.dart:98`、`restaurant_search_delegate.dart:225`、`note_restaurant_summary_sheet.dart:178`、`food_map_detail_page.dart:165`、`food_crawl_sheet.dart:119`。從這些地方進入，都會共用同一段計數與顯示邏輯。
- 詳情頁的返回方式：AppBar `leading` 按鈕（:98-103，`Navigator.of(context).pop(needRefresh)`）、Android 系統返回、iOS 滑動返回。頁面目前沒有 `PopScope`。

**主頁底部橫幅**

- `lib/flow/main/view/main_page.dart:93-98`：只要 `platformCapabilities().ads` 成立，`bottomNavigationBar` 就固定掛上 `BannerAD`，不看內容狀態。
- `lib/flow/main/view/main_page_content_widget.dart:53-107` 依 `MainState` 決定 body：
  - `InProgress`／`MainInitial`／`ResetSuccess` 顯示 skeleton 或 `LoadingWidget`（:72-81）；
  - `Failure` 且列表為空時顯示錯誤畫面（:83-89）；
  - 列表為空時顯示 `EmptyDataWidget.withDefaults()`（:91-93）；
  - 其餘情況顯示列表或地圖（:96-102）。
- 結果：在載入中、錯誤、空列表三種沒有內容的畫面上，底部橫幅照樣顯示。
- 2026-09-04 的計畫（`docs/plans/2026-09-04-admob-placement-compliance.md` Task 3）把橫幅從列表第 0 項移到主頁底部固定。第一封 AdMob 通知（10/06）出現在這次修改之後。

**未使用的廣告**：`AppOpenAD`／`AppLifecycleReactor` 有定義，但在 `lib/` 中沒有被呼叫，不會放送。

### 1.4 為什麼是問題

- Play 版的廣告放送受到限制，收益直接受影響；舊版本即使修正後仍會維持受限。
- 已經連續收到三次通知，代表問題還在。

### 1.5 【核心判斷】

**值得做。** 違規點是兩處明確的程式行為，修正範圍小，而且可以用測試驗證。

- **詳情頁插頁**：把「載入完成就顯示」改成「先預載，等使用者離開一個已成功載入的詳情頁時再顯示」。
- **主頁橫幅**：只在主頁真的顯示餐廳內容時才顯示。
- **最大破壞風險**：返回導覽。任何返回方式（尤其是 iOS 滑動返回）都不能被廣告擋住或延遲（見 §5）。

---

## 2. 使用者故事

1. 身為**使用者**，點進餐廳詳情時，我不想在頁面還在載入、或載入失敗時，被突然跳出的全螢幕廣告打斷。
2. 身為**使用者**，我希望在主頁載入中、載入失敗或沒有結果時，畫面上只有狀態提示，沒有廣告。
3. 身為**使用者**，我離開詳情頁時，用按鈕、系統返回或 iOS 滑動返回都要像平常一樣立即生效，廣告不能讓我卡住。
4. 身為**開發者／營運者**，我希望修正後 Play 版能通過 AdMob 重新審查，恢復廣告放送。

---

## 3. 驗收條件

### 3.1 詳情頁插頁廣告

- **AC-1**：詳情頁處於 `InProgress`（含 `ToggleFavorSuccess`／`ToggleFavorFailure` 的 skeleton）或 `Failure` 時，插頁廣告一律不顯示，即使廣告已經載入完成也一樣。
- **AC-2**：插頁廣告只會在使用者離開一個曾經進入 `Success` 狀態的詳情頁時顯示，顯示在返回後的上一個畫面之上。
- **AC-3**：AppBar 返回、Android 系統返回、iOS 滑動返回三種方式都立即離開詳情頁，行為和現在一樣。廣告不得攔截或延遲任何一種返回，iOS 滑動手勢也不得被停用。
- **AC-4**：返回時帶回的結果（`needRefresh`，收藏狀態是否改變）和現在一致。
- **AC-5**：廣告還沒載入完成、載入失敗或顯示失敗時，離開詳情頁的行為和沒有廣告時完全相同，也不會在之後補顯示。
- **AC-6**：每 3 次進入詳情頁才預載一次廣告的頻率（`AdCounterManager`）不變。沒有廣告能力的平台（例如 macOS）不載入廣告，也不消耗計數。
- **AC-7**：沒有顯示的廣告會在詳情頁離開或銷毀時釋放，不會留下沒有釋放的 `InterstitialAd`。

### 3.2 主頁底部橫幅

- **AC-8**：主頁顯示載入中（`InProgress`／`MainInitial`／`ResetSuccess`）、錯誤畫面或空列表畫面時，不顯示橫幅廣告。
- **AC-9**：主頁顯示餐廳列表或地圖（列表非空，包含載入更多中與載入更多失敗但保留原列表）時，橫幅正常顯示，位置和現在相同（底部，`SafeArea`）。
- **AC-10**：判斷「是否有內容」的規則與 `MainPageContentWidget` 實際呈現的畫面一致，不能出現畫面有列表卻沒有橫幅、或畫面是錯誤頁卻有橫幅的情況。
- **AC-11**：沒有廣告能力的平台維持 `bottomNavigationBar` 為 `null`，行為不變。

### 3.3 品質

- **AC-12**：上述每一條都有對應的 widget 測試或單元測試。
- **AC-13**：`flutter analyze` 維持 `No issues found!`，`flutter test` 全數通過。
- **AC-14**：遵守 `.claude/rules/`（`flutter-styles.md` 的 Widget 提取與成員順序等規範）。

---

## 4. 範圍

### 4.1 要做

1. 詳情頁插頁廣告的顯示時機（§3.1）。
2. 主頁底部橫幅的顯示條件（§3.2）。

### 4.2 不做（使用者已確認）

- `AppOpenAD`／`AppLifecycleReactor`：目前沒有被呼叫，不放送，不處理。
- 廣告頻率：`AdCounterManager` 每 3 次一次的規則不變。
- 新增或移除任何廣告版位。
- `BannerAD` 元件本身（50dp 佔位、上緣分隔線、載入流程）不改。
- AdMob 後台設定與重新審查申請：由使用者在新版本上架後自行處理。
- 版號調整與發版。

---

## 5. 待決問題與已知風險

### OQ-1：主頁沒有內容時，底部要完全收起，還是保留空白高度？ — 已決定 (b)

- **(a) 完全收起**：沒有內容時 `bottomNavigationBar` 不佔空間。內容出現、橫幅出現時，列表的可視區域會由下往上縮 50dp。
- **(b) 保留 50dp 空白，但不放廣告**：沿用 2026-09-04 計畫「消滅 Layout Shift」的目標，內容出現時畫面不會跳動。
- **決定 (b)**：使用者於 2026-12-13 確認「保留空白」。沒有內容時不建立 `BannerAD`，只保留同高度的空白；它和 9/4 的設計一致，空白區域裡沒有廣告，不違反政策。

### 已知風險：返回攔截（取自 PR #205 的審查結論）

- 用 `PopScope(canPop: false)` 攔截返回、先顯示廣告再返回的做法，會讓 `CupertinoPageRoute` 停用 iOS 滑動返回手勢，違反 AC-3。這是 PR #205 被 Sourcery 指出並確認的問題。
- 經 widget 測試實查：`Navigator.pop()` 不受 `PopScope.canPop` 影響（只有 `maybePop`、系統返回與滑動手勢會受影響），所以「關閉廣告後 pop 被擋」不會發生。
- 因此本規格要求不攔截返回（AC-2、AC-3）。具體做法交由 STAGE 0b 實作計畫決定。

### 已知衝突：PR #203

開啟中的 PR #203（響應式版面）也修改了 `main_page.dart`、`view_barrel.dart`、`restaurant_detail_page.dart`。兩者之中較晚合併的一方需要解決衝突；若 #203 讓詳情頁以 master-detail 窗格呈現而不再透過 route 返回，§3.1 的觸發點需要隨之重新檢視。
