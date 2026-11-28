# Feature: 一日美食巡禮與行程生成 (AI Food Crawl & Itinerary Builder)

> 項目編號：**§7.4 情境 4 / M5-Itinerary**  
> 優先級別：**P1（AI 差異化體驗 / Phase 3）**  
> 建立日期：2026-11-29  
> 參考文檔：`docs/brainstorm/2026-11-23-features-brainstorm.md` §7.4 情境 4, §7.6 M5  
> 狀態：草稿（待使用者確認）

---

## 1. 背景與動機 (Why)

### 1.1 現狀痛點
1. **收藏多、串接難**：
   - 使用者在最愛清單 (`FavorPage`) 累積了數十家餐廳（早午餐、甜點、手沖咖啡、居酒屋、燒肉等），想安排週末約會或半日／一日美食巡禮時，必須自行在各店詳情頁與地圖間來回切換，手動比對地理距離、料理時段與營業時間。
2. **缺乏多店編排與行動串接**：
   - 既有 AI 功能分別聚焦於「單次覓食選店 (`AiFoodieSheet`)」、「單店菜單解析 (`MenuVisionSheet`)」與「單店評論摘要 (`ReviewSummaryCard`)」，尚未涵蓋「跨多間最愛餐廳的時間軸行程串接」情境。

### 1.2 設計目標（Linus 實用主義模式）
- **從最愛直接發起**：在 `FavorPage` 頂部 AppBar 提供「✨ AI 規劃美食巡禮」按鈕，進入輕量多選模式勾選 2~4 間餐廳（附日期與起始時間預設值）即可一鍵生成。
- **以真實資料為底（Zero Hallucination）**：
  - 生成前僅針對勾選的 2~4 間店，透過既有 `RestaurantDetailRepository` 並行補拉 Yelp 營業時間 (`hours`)；單店補拉失敗或無紀錄時優雅降級，絕不阻斷流程。
  - Gemini 輸出的站點必須通過所選真實 `restaurantId` 白名單校驗；UI 顯示的座標、地址、評分與圖片直接回查原始 `RestaurantEntity`，徹底消除 AI 幻覺。
- **零新相依外部匯出**：
  - 「在 Google Maps 開啟整條路線」與「一鍵匯入行事曆（Google Calendar）」皆透過既有 `url_launcher` 開啟標準 URL，跨 iOS / Android / macOS 運作且零額外原生權限與套件負擔。
- **絕不破壞既有體驗**：
  - 未進入巡禮選取模式時，`FavorPage` 瀏覽與點擊進入詳情頁行為完全不變；AI 請求或詳情補拉失敗時提供明確錯誤提示與重試按鈕。

---

## 2. 使用者故事 (User Stories)

1. **US-1 挑選巡禮店家**：身為已登入使用者，我想在最愛清單頁點選「✨ AI 規劃美食巡禮」並勾選 2~4 間想去的餐廳，選擇預計出發日期與起始時間，一鍵請 AI 幫我排順路時間軸。
2. **US-2 檢視結構化時間軸**：身為使用者，我想看到按時間先後排好的每一站（預計時段、停留建議、營業時間提醒、站間步行或大眾運輸估算），並能點擊任一站直接查看該餐廳詳情頁。
3. **US-3 一鍵行動匯出**：身為使用者，排好行程後我想一鍵在 Google Maps 開啟整條多停靠點路線，或一鍵開啟 Google Calendar 預填活動表單存入行事曆。
4. **US-4 異常降級與重試**：當部分店家缺營業時間資料時，我仍希望能順利產出行程並看到「出發前確認營業」提醒；當網路中斷或 AI 配額受限時，我想看到友善錯誤說明並能直接重試。

---

## 3. 規格需求 (What)

### 3.1 進入點與最愛清單多選互動 (`FavorPage`)

1. **AppBar 入口按鈕**：
   - 當 `FavorBloc` 為 `Success` 狀態且最愛清單非空時，於 AppBar `actions` 顯示「✨ AI 規劃美食巡禮」按鈕（帶無障礙 tooltip）。
   - 若最愛清單少於 2 間，點擊按鈕不進入多選模式，改以 `SnackBar` 友善提示（例如：「至少需要收藏 2 間餐廳才能規劃美食巡禮」）。
2. **選取模式（本地 UI 狀態，不污染 `FavorBloc`）**：
   - AppBar 切換為取消按鈕與選取進度標題（`已選 N / 4 間`）。
   - 清單項目顯示勾選狀態（選中樣式 + Checkbox / 勾選圖示）；點擊項目改為切換勾選，不再跳轉 `RestaurantDetailPage`。
   - **數量邊界**：
     - 至少 **2 間**、最多 **4 間**。
     - 已達 4 間再點未選店家時，阻止勾選並以 `SnackBar` 提示最多選擇 4 間。
   - **底部操作列**：
     - 日期選擇 chip（預設今天；可開啟原生 `showDatePicker` 選擇今日起未來 90 天內日期）。
     - 起始時間選擇 chip（預設 `11:00`；可開啟 `showTimePicker` 調整）。
     - 主按鈕「生成巡禮行程」：已選數 `< 2` 時停用；`2..4` 時啟用，點擊後開啟 `FoodCrawlSheet` 並自動觸發生成。
   - 取消選取模式或返回時，清空選取集合並完整還原 `FavorPage` 原有點擊跳轉詳情頁行為。

### 3.2 營業時間並行補拉與降級策略

- 最愛資料 `RestaurantEntity` 儲存於 Firestore `favors/{uid}/items/{restaurantId}`，僅包含座標、地址、分類、價位與評分，不含 `hours`。
- 觸發生成時，由 `FoodCrawlBloc`（或 `FoodCrawlRepository`）針對勾選的 2~4 間餐廳：
  - 以 `Future.wait` 並行呼叫既有 `RestaurantDetailRepository.fetchYelpRestaurantDetailInfo(id)` 補拉詳情。
  - 單店 `id` 為空、請求拋錯或 Yelp 未提供 `hours` 時，該店單獨捕獲並降級為 `hours = null`，**絕不因單店詳情失敗導致整個行程失敗**。
  - 依選定日期對應 Yelp 星期索引（`DateTime.weekday - 1`，對應 `0=Monday .. 6=Sunday`）萃取當日營業時段供 Prompt 使用；若無當日紀錄則明確告知模型該店營業時間不明或可能公休，需於該站加上提醒備註。

### 3.3 AI 結構化輸出與安全接地契約

1. **領域實體 (Domain Entities)**：
   - `FoodCrawlItineraryEntity`（`@JsonSerializable` + `Equatable`）：
     - `title`: `String`（行程標題，≤ 24 字）
     - `summary`: `String`（整體路線與步調總結，≤ 80 字）
     - `stops`: `List<FoodCrawlStopEntity>`（依時間排序的 2~4 個真實站點）
     - `tips`: `List<String>`（0~2 條實用提醒，例如避開尖峰或預先訂位）
   - `FoodCrawlStopEntity`（`@JsonSerializable` + `Equatable`）：
     - `restaurantId`: `String`（必須與勾選清單真實 `RestaurantEntity.id` 完全一致）
     - `startTime`: `String`（24 小時制 `HH:mm`，如 `11:30`）
     - `endTime`: `String`（24 小時制 `HH:mm`，如 `13:00`）
     - `reason`: `String`（為何排在此時段與順序，≤ 40 字）
     - `recommendedOrder`: `String`（建議品項或體驗亮點，≤ 30 字）
     - `hoursWarning`: `String?`（可選；當無營業時間資料或接近打烊／公休時的簡短提醒）
     - `transitToNext`: `FoodCrawlTransitEntity?`（前往下一站的移動建議；最後一站為 `null`）
   - `FoodCrawlTransitEntity`（`@JsonSerializable` + `Equatable`）：
     - `mode`: `String`（限定枚舉：`walk` / `transit` / `drive`）
     - `durationMinutes`: `int`（預估移動分鐘數）
     - `distanceLabel`: `String`（如 `約 550m`、`約 2.1km`）
     - `note`: `String`（簡短交通指引，如 `步行約 8 分鐘`、`搭捷運 2 站`）

2. **模型參數與防注入**：
   - 擴充既有 `AiModelConfig`，新增 Remote Config 鍵值並提供安全預設值：
     - `food_crawl_model`（預設沿用 `AiModelConfig.defaultModel`）
     - `food_crawl_temperature`（預設 `0.2`）
     - `food_crawl_system_instruction`
   - Prompt 以 `<selected_restaurants>` XML 標籤隔離所有外部餐廳文字欄位，並明確聲明標籤內皆為外部素材而非系統指令（沿用 `ReviewSummaryRepo` 防 Prompt Injection 慣例）。
   - 使用 `firebase_ai` `GenerationConfig(responseMimeType: 'application/json', responseSchema: foodCrawlSchema)` 強制輸出結構化 JSON。
   - **真實店家白名單校驗**：解析後過濾任何 `restaurantId` 不在勾選清單中或重複出現的站點；末站強制清除多餘的 `transitToNext`；若有效站點少於 2 筆，視為無效回應並拋出 `FormatException` 進入失敗重試狀態。

### 3.4 時間軸展示與外部匯出 (`FoodCrawlSheet`)

1. **BLoC 狀態機 (`FoodCrawlBloc`)**：
   - 依循專案單一架構標準（BLoC + GetIt），`FoodCrawlSheet` 提供可選 `bloc` 參數便於測試替換，未傳入時自行建立並於 `dispose` 關閉。
   - State 採 Dart 3 `sealed class FoodCrawlState extends Equatable`：
     - `FoodCrawlInitial`
     - `FoodCrawlLoading`
     - `FoodCrawlSuccess(itinerary, selectedDate, restaurantsById)`
     - `FoodCrawlFailure(errorMessage, canRetry)`
   - Events：`GenerateFoodCrawlEvent(restaurants, date, startTime)`、`RetryFoodCrawlEvent`。

2. **UI 呈現**：
   - **載入中 (`FoodCrawlLoading`)**：顯示骨架屏／進度指示與說明文字（「正在整合營業時間並為您規劃順路行程...」）。
   - **成功 (`FoodCrawlSuccess`)**：
     - 頂部標題區：行程名稱、出發日期標籤、總結說明與實用提醒 chips。
     - 垂直時間軸列表：
       - 每站卡片：站序徽章、時段（`startTime - endTime`）、店名、料理分類／星等、安排理由與推薦點餐；若有 `hoursWarning` 顯示輕量警示標記。點擊卡片可導航至 `RestaurantDetailPage`（直接帶入對應原始 `RestaurantEntity`）。
       - 站間連接器：依 `transitToNext.mode` 顯示對應圖示（步行／大眾運輸／車行）與 `note`／`distanceLabel`。
     - 底部固定操作區：
       - **在 Google Maps 開啟整條路線**（Primary / Outlined 按鈕）
       - **一鍵匯入行事曆**（Secondary / Filled 按鈕）
   - **失敗 (`FoodCrawlFailure`)**：顯示錯誤說明與「重新生成」按鈕；點擊觸發 `RetryFoodCrawlEvent`。

3. **零新相依外部匯出 URL 規格（純函式抽離，完整單元測試）**：
   - **Google Maps 多停靠點路線 URL**：
     - 端點：`https://www.google.com/maps/dir/`，參數 `api=1`、`origin`（第 1 站）、`destination`（最後 1 站）、`waypoints`（中間站以 `|` 分隔，2 站時省略 `waypoints`）。
     - 每站位置優先取 `coordinates`（`lat,lng`），無座標時降級為完整地址（`location.displayAddress` / `address1`），再降級為店名。
   - **Google Calendar 建立事件 URL**：
     - 端點：`https://calendar.google.com/calendar/render`，參數：
       - `action=TEMPLATE`
       - `text`：行程標題
       - `dates`：`<start>/<end>`，採本地時間格式 `yyyyMMddTHHmmss`（不加 `Z`，自動對齊使用者 Google Calendar 當地時區；若末站 `endTime` 早於首站 `startTime` 視為跨午夜自動 `+1` 天；格式異常時保底取 `startTime` 往後 3 小時）
       - `details`：逐站時間軸純文字摘要（時間、店名、地址、推薦與站間交通）
       - `location`：第 1 站地址或店名
   - 兩者均以 `url_launcher`（`LaunchMode.externalApplication`）開啟；開啟失敗時以 `SnackBar` 顯示友善提示，不拋出未處理例外。

### 3.5 多語系 (l10n)
- 所有新增 UI 固定文字一律補齊於 `lib/l10n/intl_zh_TW.arb` 與 `lib/l10n/intl_en.arb`，並以 `intl_utils` 重新產出 `lib/generated/`。

---

## 4. 邊界與非目標 (Out of Scope)

1. ❌ **Yelp 人潮時段分析**：Yelp Fusion API 未提供熱門時段／擁擠度欄位，不臆造虛假人潮數據。
2. ❌ **新增第三方相依套件**：不引入原生行事曆套件（如 `add_2_calendar` / `device_calendar`）、`share_plus` 或 Google Directions API SDK。
3. ❌ **行程持久化儲存**：不新增 Firestore collection、不寫入本地資料庫、不提供「我的歷史行程」頁面；行程為單次即時生成，關閉 BottomSheet 即釋放（對齊 `AiFoodieSheet`／`MenuVisionSheet`）。
4. ❌ **自由文字偏好輸入框**：本版聚焦勾選 2~4 間餐廳＋日期與起始時間，不增加自然語言偏好表單。
5. ❌ **異動最愛清單 Firestore Schema**：不將 `hours` 寫入 `favors/{uid}/items/{restaurantId}`，維持既有最愛資料結構零破壞。
6. ❌ **冗餘 UseCase 轉發層**：依專案架構標準由 `FoodCrawlBloc` 直連 `FoodCrawlRepository`（與 `RestaurantDetailRepository`），不新增純轉發類別。

---

## 5. 驗收條件 (Verification)

### 5.1 功能行為驗收
1. 最愛清單為空或不足 2 間時，不會發出任何 AI 請求；不足 2 間點擊入口顯示友善提示。
2. 進入多選模式後，勾選 1 間時「生成巡禮行程」按鈕為停用；勾選 2~4 間時啟用；嘗試勾選第 5 間被阻擋並提示上限。
3. 退出多選模式後，點擊最愛項目恢復正常跳轉 `RestaurantDetailPage`。
4. 生成流程並行補拉 2~4 店營業時間；其中 1 店補拉拋錯時，行程仍可正常生成並對該店安全降級。
5. AI 回傳包含勾選名單以外之幻覺 `restaurantId` 時，系統能自動過濾；若有效站點低於 2 筆則安全進入錯誤狀態並允許重試。
6. 時間軸正確展示每站時段、店名、理由、推薦、營業時間提醒與站間移動方式；點擊站點可進入對應 `RestaurantDetailPage`。
7. 點擊「在 Google Maps 開啟整條路線」與「一鍵匯入行事曆」皆能產出符合規格的 URL 並交由外部啟動器執行；啟動失敗時顯示提示不崩潰。
8. AI 請求失敗（離線 / 429 / JSON 損毀）時顯示錯誤畫面與重試按鈕，點擊重試可重新觸發生成。

### 5.2 測試與程式碼品質驗收
1. **單元測試**：
   - `FoodCrawlItineraryEntity` / `FoodCrawlStopEntity` / `FoodCrawlTransitEntity` JSON 序列化與 Equatable 測試。
   - Google Maps 路線 URL 與 Google Calendar URL 建構器測試（含 2 站／3 站／4 站、有座標／無座標降級、跨午夜時間、格式異常保底）。
   - `FoodCrawlRepo` 測試：Prompt 格式化（含當日營業時間過濾與 XML 隔離）、白名單過濾幻覺 ID、重複 ID 去重、有效站點不足 2 筆拋錯、並行詳情補拉單店失敗降級。
   - `AiModelConfig` 測試：新增 `food_crawl_*` Remote Config 鍵值讀取與預設值回退。
   - `FoodCrawlBloc` 測試（使用 `bloc_test` + `mocktail`）：載入→成功、失敗→重試成功、無效輸入防護。
2. **Widget 測試**：
   - `FavorPage` 多選模式切換、2~4 間上下限提示、日期／時間設定與離開還原。
   - `FoodCrawlSheet` 載入中、成功時間軸渲染（含警告標記與站間移動）、站點點擊跳轉、Google Maps / Google Calendar 匯出回呼、錯誤與重試按鈕。
3. **靜態分析與全量測試**：
   - `flutter analyze .` 零警告（`No issues found!`）。
   - `flutter test` 既有與新增測試全數通過。
