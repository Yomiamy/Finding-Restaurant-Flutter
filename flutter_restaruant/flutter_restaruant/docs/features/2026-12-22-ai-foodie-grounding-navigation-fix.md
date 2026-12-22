# 功能規格：AI 覓食助理真實店家接地驗證與無效跳轉修正（AdMob「網站行為：瀏覽」合規）

- **日期**：2026-12-22
- **狀態**：✅ 規格已確認（STAGE 0a，2026-12-22）
- **實查基線**：`main` @ `5bf1dd45`
- **需求來源**：`gen-grill` brief Q1–Q5 已放行（Q4 範圍由使用者於 2026-12-22 確認：保留入口與純文字建議，僅封鎖假卡片與假跳轉）
- **相關文件**：
  - `docs/features/2026-09-15-ai-foodie-assistant-genui.md`（AI 覓食助理原始規格）
  - `docs/features/2026-12-13-admob-no-content-screens.md`（前一次 AdMob 合規修正）

---

## 1. 背景與問題

### 1.1 AdMob 政策中心回報（實查）

Google AdMob 政策中心針對已審查版本 `2.6.0` 回報政策問題 **「網站行為：瀏覽（Site behavior: Navigation）」**，並附上連續兩張操作截圖：

1. **截圖 1**：審查員於英文語系開啟 `AI Foodie Assistant`（`AiFoodieSheet`），點擊預設引導標籤後，畫面上出現 `ComparisonMatrixCard` 推薦卡片（`赤峰街居酒屋`、`中山串燒食堂`，地址 `台北市中山區赤峰街1號`）與轉盤結果。
2. **截圖 2**：審查員點擊該餐廳卡片跳轉至 `RestaurantDetailPage`，因傳入的餐廳 ID 不存在於 Yelp API，畫面直接呈現 `This restaurant could not be found.`（`Retry`）錯誤頁。

此流程直接命中 AdMob「網站行為：瀏覽」條款中的「**連結到不存在的內容／點擊後導向錯誤或無效頁面**」。

### 1.2 現況缺陷（實查）

程式碼中共有四處問題共同造成此違規：

1. **只靠 Prompt 約束、程式層無白名單驗證**：
   - `lib/api/dto/ai_model_config.dart:22-29` 雖在系統提示詞要求只能從候選名單挑選真實 ID，但 `lib/data_layer/repositories/ai_foodie_repo.dart:218-249` 的 `_parseResponse` 直接解析 LLM 回傳的 `ComparisonMatrixComponent`，未比對 `candidateRestaurants` 的真實 ID。截圖 1 中的 `赤峰街居酒屋` 即為 Gemini 脫離名單捏造的假店家。
2. **本地 Fallback 硬編碼假餐廳 ID**：
   - `lib/data_layer/repositories/ai_foodie_repo.dart:317-476` 的 `_generateSmartFallback` 在無候選名單（或候選不足 2 家）時，回傳硬編碼的假餐廳卡片，ID 為 `izakaya_1`～`izakaya_3`、`date_1`～`date_2`、`top_1`～`top_3`，點擊後 100% 進 Yelp 404 錯誤頁。
3. **預設歡迎語與引導標籤綁死台北中文情境**：
   - `lib/data_layer/repositories/ai_foodie_repo.dart:35-66` 的 `getInitialSuggestions()` 硬編碼繁體中文歡迎語與「`🍢 4 人中山站居酒屋 (每人 $600)`」等台北情境標籤。海外／英文語系使用者（含 Google 審查員）點擊後，其周邊真實 Yelp 候選名單不含中山站居酒屋，直接誘發 AI 捏造假店。
4. **View 無條件將卡片 ID 送進詳情頁**：
   - `lib/flow/ai_foodie/view/ai_foodie_sheet.dart:88-102` 的 `_navigateToRestaurantDetail` 不檢查 `item.id` 是否為已驗證的真實候選店家，直接組裝不完整的 `RestaurantEntity` 並 `pushNamed(RestaurantDetailPage.routeName)`。
   - `lib/flow/ai_foodie/view/comparison_matrix_card.dart:60-65` 與 `:94-96` 讓每一張對比卡片一律可點擊，即使對應不到真實店家或 `id` 為空字串。

### 1.3 【核心判斷】

**值得做。** 這不是廣告版位問題，而是資料契約失真——將未經認證的字串 ID 當成真實 Yelp 餐廳 ID 導航。只要把「真實候選名單白名單驗證」落實在資料層與 UI 層，並移除寫死台北假店與假標籤，就能徹底消滅點進 404 詳情頁的路徑。

---

## 2. 使用者故事

1. 身為**使用者**，在 AI 覓食助理看到的每一張可點擊餐廳卡片，點進去都應該開啟真實存在的餐廳詳情頁，不會看到「This restaurant could not be found.」。
2. 身為**英文或其他地區的使用者**，打開 AI 覓食助理看到的歡迎語與預設快捷標籤應該符合我目前的 App 語系且不綁定特定台灣地名，點擊後能針對我附近的真實餐廳推薦。
3. 身為**尚未載入附近餐廳（或周邊無結果）的使用者**，開啟 AI 覓食助理仍可獲得純文字餐飲建議與引導，不會看到點了就報錯的假餐廳卡片。
4. 身為**開發者／營運者**，修正並上架新版本後，App 能消除「網站行為：瀏覽」違規並通過 AdMob 政策重新審查。

---

## 3. 驗收條件

### 3.1 資料層：真實候選名單白名單與移除硬編碼假店

- **AC-1**：`AiFoodieRepo.askAssistant` 解析 LLM 回應中的 `ComparisonMatrixComponent` 時，必須以本次傳入的 `candidateRestaurants` 真實 `id` 作為白名單過濾：
  - 僅保留 `id` 存在於 `candidateRestaurants`（非空且完全吻合）的餐廳項目；
  - 保留的項目以對應真實 `RestaurantEntity` 的核心欄位補齊或校準（確保 `id`、`name`、`rating`、`price`、`address`、`imageUrl` 與真實店家一致，避免 AI 改寫或遺漏）；
  - 過濾後若剩餘有效項目為空（或傳入的 `candidateRestaurants` 為空／`null`），直接移除該 `ComparisonMatrixComponent`，僅保留文字回應與其他合法元件（如文字引導或合法 `ActionChipGroupComponent`）。
- **AC-2**：`AiFoodieRepo` 移除所有硬編碼假餐廳（`izakaya_1`～`3`、`date_1`～`2`、`top_1`～`3` 及對應假轉盤選項）。當推論異常進入 fallback 且 `candidateRestaurants` 為空或不足以組成真實推薦時，改回傳純文字引導（不產出 `ComparisonMatrixComponent`，亦不產出含假店名的 `ActionChipGroupComponent` / `DecisionRouletteComponent`）。
- **AC-3**：當推論異常進入 fallback 且 `candidateRestaurants` 包含有效真實店家（≥ 2 家，具非空 `id` 與 `name`）時，維持既有行為：使用真實候選店家產生 `ComparisonMatrixComponent` 與對應真實店名的轉盤 chip。
- **AC-4**：若回應中另含 `DecisionRouletteComponent` 或 `open_roulette` 類型的 `ActionChipItem`，在無對應有效候選店家時不應殘留假店名（白名單內至少保留 ≥ 2 筆有效真實店名才保留轉盤，否則移除）。

### 3.2 UI 層：點擊防線與完整實體跳轉

- **AC-5**：`AiFoodieSheet` 依據 `candidateRestaurants` 建立真實店家索引（`id -> RestaurantEntity`）。點擊 `ComparisonMatrixCard` 卡片時，**只允許**在索引中找到對應真實 `RestaurantEntity` 的項目觸發跳轉，並直接傳遞該真實 `RestaurantEntity` 進入 `RestaurantDetailPage`。
- **AC-6**：若卡片項目無法對應到 `candidateRestaurants` 中的真實 `RestaurantEntity`（例如 `id` 為空、偽造 ID，或 `candidateRestaurants` 為空／`null`），`ComparisonMatrixCard` 該項目不綁定點擊事件（無 `onTap`／不觸發任何導航），絕不跳轉至 `RestaurantDetailPage`。

### 3.3 在地化：預設歡迎語與引導標籤

- **AC-7**：`AiFoodieRepo.getInitialSuggestions()` 的歡迎語與 4 個預設快捷標籤（`label` 與 `prompt`）改由 l10n（`intl_en.arb` 與 `intl_zh_TW.arb`）提供，不寫死台灣地名（如「中山站」）或特定幣別門檻，改為各地皆適用的餐飲情境（例如：多人聚餐聊天、氣氛佳約會餐廳、深夜宵夜、高 CP 值平價美食）。
- **AC-8**：在英文語系下開啟 `AiFoodieSheet`，歡迎語與預設快捷標籤皆以英文呈現；在繁體中文語系下則以繁體中文呈現。

### 3.4 品質與驗證

- **AC-9**：更新並補齊單元測試與 Widget 測試，明確覆蓋：
  - LLM 回傳幻覺 ID／混雜真假 ID 時的過濾行為；
  - `candidateRestaurants` 為空／`null` 時不產出 `ComparisonMatrixComponent`；
  - Fallback 無真實候選時不產出硬編碼假店卡片；
  - UI 點擊已驗證真實卡片會以真實 `RestaurantEntity` 導航；點擊未驗證卡片（或無候選清單）不會觸發導航；
  - 英文與繁體中文語系下的初始歡迎語與 chips 顯示。
- **AC-10**：`flutter analyze` 維持 `No issues found!`，`flutter test` 全數通過。
- **AC-11**：遵守 `.claude/rules/flutter-styles.md` 編碼規範（含 const、null 安全、型別安全與 Widget 拆分類別原則）。

### 3.5 審查後追加（使用者於 2026-12-23 確認納入）

- **AC-12**：`MainPage` 傳給 `AiFoodieSheet` 的候選店家一律等於畫面上的清單（`MainContentTracker.summaryInfos`），包含載入更多成功（`LoadMoreSuccess`）與載入更多失敗之後。重新載入期間（畫面為骨架）沿用上一份清單，仍是真實店家，重開助理即更新。
- **AC-13**：LLM 回應格式不符時走與推論異常相同的降級流程，不把原始 JSON 顯示給使用者。
- **AC-14**：降級推薦的文案全數走 l10n；店家沒有評分時不編造分數（取代 AC-3 中的既有預設 4.5 分與中文文案）。
- **AC-15**：送給 LLM 的 system instruction 結尾依 App 語系指定輸出語言，Remote Config 覆寫 instruction 時同樣生效；程式碼預設 instruction 不含特定地名與輸出語言限制。

---

## 4. 範圍

### 4.1 要做

1. `AiFoodieRepo` 實作 `candidateRestaurants` 白名單過濾與資料校準，移除硬編碼假餐廳 fallback。
2. `AiFoodieSheet` 與 `ComparisonMatrixCard` 實作點擊防線，僅對已驗證真實 `RestaurantEntity` 開放跳轉詳情頁。
3. `getInitialSuggestions()` 歡迎語與預設引導標籤（含 `label` 與 `prompt`）改為不綁地區並接入 l10n（`intl_en.arb` / `intl_zh_TW.arb` + 重新產生 `lib/generated/`）。
4. 對應測試更新與新增。
5. 審查後追加的 AC-12 ～ AC-15（見 §3.5）。

### 4.2 不做（使用者已確認；2026-12-23 依 §3.5 調整）

- **不動 `MainPage` 的 AI Foodie 按鈕**：維持隨時可開啟，無附近餐廳時改為純文字建議與引導，不停用或隱藏入口；僅修正傳入的候選清單（AC-12）。
- **不動任何 AdMob 程式碼與版位**：`MainBannerSlot`、`BannerAD`、`InterstitialAD` 維持原狀。
- **不動 Firebase Remote Config 的線上設定值**：程式碼內的預設 instruction 依 AC-15 調整，遠端值由使用者另行決定。
- **不動 `RestaurantDetailPage`**：詳情頁對真正失效之 Yelp ID 顯示「找不到餐廳」屬正常錯誤處理，不在本次修改範圍。
- **不包含發版、版號調整與 AdMob 後台送審操作**。

---

## 5. 已知風險與既有測試影響

### 5.1 既有關聯測試的刻意行為變更（須於 PR 說明）

1. **`test/flow/ai_foodie/ai_foodie_view_characterization_test.dart`**：
   - 原本特性測試在未傳入 `candidateRestaurants` 時，斷言點擊卡片（甚至 `id: ''` 的缺值卡片）會導航至 `RestaurantDetailPage`。
   - 本規格（AC-5、AC-6）刻意改變此行為：未對應真實候選店家的卡片不可觸發導航，僅傳入匹配 `candidateRestaurants` 時才導航。更新該測試時須保留原特性驗證範圍並在 PR 清楚說明。
2. **`test/data_layer/ai_foodie_repo_test.dart`**：
   - 原本測試 `askAssistant 當推論異常且無候選餐廳時能平滑降級為本地靜態智慧推薦` 斷言無候選時回傳 `ComparisonMatrixComponent`；依 AC-2 改為驗證回傳純文字引導、不含 `ComparisonMatrixComponent`。
   - 原本測試 `askAssistant 正確解析包含對比與行動標籤之合法 JSON 回應` 未傳入 `candidateRestaurants` 卻期望保留 `ComparisonMatrixComponent`；依 AC-1 需補入對應的 `candidateRestaurants` 並新增「無候選／假 ID 過濾」測試案例。

3. **`test/data_layer/ai_foodie_repo_test.dart`（AC-13）**：
   - 原本測試斷言回應 JSON 型別不符時顯示原文；改為驗證走降級流程、不顯示原始 JSON。

### 5.2 l10n 在單元測試中的載入

- `AiFoodieRepo.getInitialSuggestions()` 改用 `S.current` 後，直接測試 `getInitialSuggestions()` 的單元測試需先 `S.load(...)` 初始化語系（或檢查既有 `S.current` 呼叫慣例，與 `AiFoodieBloc` 及 `A2UIComponent` 一致）。
