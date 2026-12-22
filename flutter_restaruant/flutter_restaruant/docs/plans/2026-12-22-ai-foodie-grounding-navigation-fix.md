# 實作計畫：AI 覓食助理真實店家接地驗證與無效跳轉修正

- **日期**：2026-12-22（Rev 1：依 Plan-Verifier 初審修正單一資料來源與邊界規則）
- **對應規格**：`docs/features/2026-12-22-ai-foodie-grounding-navigation-fix.md`（✅ STAGE 0a 已確認）
- **基線**：`main` @ `5bf1dd45`
- **實作差異**：`_indexCandidates` 改為共用的 `RestaurantEntityListX.indexById()`（`restaurant_entity.dart`），Repo 與 BLoC 不再各寫一份；`_reconcileComparisonItem`、`_filterRouletteOptions` 對應實作為 `_groundMatrix`、`_groundOptions`
- **執行方式建議**：序列逐任務（Task 1 → Task 2 → Task 3，審查後追加 Task 4 → Task 5；Task 1 與 Task 2 共用 `ai_foodie_repo.dart` 與 `ai_foodie_repo_test.dart`，Task 3 調整 `AiFoodieState`／`AiFoodieBloc`／`AiFoodieSheet`／`ComparisonMatrixCard` 與對應測試）

---

## 1. 實作方向與 Trade-off 分析

### 方案比較

| 方案 | 做法 | 優點 | 缺點 / 風險 |
| --- | --- | --- | --- |
| **方案 A（採用）：資料層白名單過濾 + `AiFoodieState` 單一候選索引防線** | `AiFoodieRepo` 解析回應時強制以 `candidateRestaurants` ID 白名單過濾並校準真實欄位、刪除硬編碼假店 fallback；`AiFoodieBloc` 於建構時將 `candidateRestaurants` 索引為不可變 `Map<String, RestaurantEntity> candidateById` 放入 `AiFoodieState`（單一資料來源），`AiFoodieSheet` 直接讀取 `state.candidateById` 控制 `ComparisonMatrixCard` 點擊與真實實體跳轉。 | 從源頭消滅假卡片與假轉盤；`AiFoodieState` 為唯一真相，徹底消除 View 與 BLoC 雙份狀態腦裂（無論從 `AiFoodieSheet(candidateRestaurants:)` 或 `AiFoodieSheet(bloc: customBloc)` 進入皆一致）；淨刪減約 150 行硬編碼假資料；完全向後相容既有公開 API。 | 需更新 2 支既有測試（`ai_foodie_repo_test.dart` 舊靜態假店測試、`ai_foodie_view_characterization_test.dart` 無候選點擊斷言），須在 PR 說明。 |
| **方案 B：僅在 UI 層擋點擊（不動 Repo）** | 保留 Repo 回傳的假卡片，只讓 `AiFoodieSheet` 忽略非候選點擊。 | 改動最少。 | 畫面上仍顯示 AI 捏造的假店卡片與寫死台北假店，使用者看到卡片點不動仍可能被判定為「按鈕失效／誤導導覽」。 |
| **方案 C：在 `_AiFoodieSheetState` 自行複製 `_candidateById` + `didUpdateWidget`** | View 與 BLoC 各自存一份候選清單。 | 不動 `AiFoodieState`。 | 雙重資料來源：外部注入 `AiFoodieSheet(bloc: customBloc)` 時 View 拿不到清單而全部失能，`widget.candidateRestaurants` 更新時又會與 `final _bloc._candidateRestaurants` 腦裂。 |

**結論**：採用 **方案 A**。資料流嚴格單向、唯一真相留在 BLoC `State`、零新增抽象層或額外依賴，且從資料源頭與 UI 兩端同時封死 404 路徑。

---

## 2. 資料流與不變量設計

```text
MainPage (candidateRestaurants: List<RestaurantEntity>?)
  └─▶ AiFoodieSheet (無候選本地狀態；僅轉交給自建 AiFoodieBloc 或直接使用外部注入 bloc)
        └─▶ AiFoodieBloc (單一持有 _candidateRestaurants + state.candidateById: Map<String, RestaurantEntity>)
              ├─▶ AiFoodieRepo.askAssistant(..., candidateRestaurants: _candidateRestaurants)
              │     ├─ LLM 成功（Line 78 _promptExecutor 與 Line 107 _firebaseAI 兩處皆呼叫）
              │     │     → _parseResponse(rawJson, candidateRestaurants: candidateRestaurants) [required 參數]
              │     │     → _groundComponents(components, candidateRestaurants):
              │     │          • ComparisonMatrixComponent → 以 candidateById[id.trim()] 白名單過濾 + 去重 + 以真實 matched 校準欄位；無有效項目則整塊移除
              │     │          • DecisionRouletteComponent → 依 candidateById.values 建立正規化店名表過濾 + 去重 + 回寫真實店名；< 2 項則整塊移除
              │     │          • ActionChipGroupComponent → 保留 query 等非轉盤 chip；open_roulette chip 依正規化店名表過濾（以 {...?chip.payload, 'options': filtered} 重建不 mutate 原 Map，不足 2 項丟棄該 chip）；無剩餘 chip 則整塊移除
              │     └─ LLM 異常 / 空回應 → _generateSmartFallback(candidateRestaurants: candidateRestaurants)
              │           ├─ 複用 _indexCandidates 並篩選 name.trim().isNotEmpty，有效候選 ≥ 2 家 → 維持既有真實候選對比卡片；轉盤選項依店名去重後 ≥ 2 筆才附帶轉盤 chip
              │           └─ 有效候選 < 2 家 → 純文字引導 (S.current.ai_foodie_fallback_no_candidates)，零假卡片
              └─▶ AiFoodieSheet build(state)
                    └─▶ ComparisonMatrixCard(
                          component: comp,
                          isNavigable: (item) => state.candidateById.containsKey(item.id.trim()),
                          onRestaurantTap: (item) => _navigateToRestaurantDetail(item, state.candidateById),
                        )
                          ├─ item.id.trim() 非空且 isNavigable(item) 為 true → 掛 InkWell.onTap → 以 state.candidateById[id] 真實 RestaurantEntity 導航
                          └─ 否則 → onTap: null（無點擊回饋、不觸發導航）
```

### 核心輔助規則（邊界嚴格定義）

1. **`_indexCandidates(List<RestaurantEntity>? candidates)`**（`AiFoodieRepo` 與 `AiFoodieBloc` 使用相同規格，前者提供 `Map<String, RestaurantEntity>`，後者以 `Map.unmodifiable` 存入 `AiFoodieState.candidateById`）：
   - 以 `r.id?.trim()` 為鍵，忽略 `null` 與空白字串；
   - 使用 `putIfAbsent(id, () => r)` 保持首筆決定性順序並消除重複 ID。
2. **`_reconcileComparisonItem(RestaurantComparisonItem item, RestaurantEntity matched)`**（`AiFoodieRepo`）：
   - 真實來源欄位**直接採用 `matched` 的值，絕不在 `matched` 為 `null` 時回退採用 AI 捏造值**：
     - `id`: 由白名單鍵值直接傳入已正規化的 canonical `id`（不使用 `!`）
     - `name`: `(matched.name?.trim().isNotEmpty ?? false) ? matched.name!.trim() : null`（不回退 AI 捏造名稱，空值交由 `ComparisonItemModel.fromEntity` 補預設名）
     - `rating`: `matched.rating`
     - `price`: `matched.price`
     - `address`: `matched.location?.address1`
     - `imageUrl`: `matched.imageUrl`
   - AI 輔助欄位：`highlights` 保留 `item.highlights`；`category` 優先取真實 `matched.categories` 格式化字串，若為空才沿用 `item.category`。
3. **`_filterRouletteOptions(Object? rawOptions, Map<String, String> canonicalNameByLower)`**（`AiFoodieRepo`）：
   - `canonicalNameByLower` 僅由 `candidateById.values` 中 `name?.trim().isNotEmpty == true` 的真實店家建立（`name.trim().toLowerCase() -> name.trim()`，`putIfAbsent`）；
   - 對 `rawOptions`（若為 `List`）逐項取 `String`，以 `opt.trim().toLowerCase()` 查找 `canonicalNameByLower`，命中則回寫真實正規店名並去重；
   - 回傳清單長度 `< 2` 視為無效（丟棄 `DecisionRouletteComponent` 或該 `open_roulette` chip）；
   - 重建 `open_roulette` chip 時，建立新 `Map<String, Object?>`：`{...?chip.payload, 'options': filteredOptions}`，不 mutate 原 `payload` 並保留 `title` 等欄位。
4. **`_parseResponse` 編譯期強制檢查**（`AiFoodieRepo`）：
   - 簽章為 `AiFoodieMessage _parseResponse(String rawJson, {required List<RestaurantEntity>? candidateRestaurants})`；
   - `askAssistant` 內兩處呼叫點——`_promptExecutor`（`ai_foodie_repo.dart:78`）與 `_firebaseAI`（`ai_foodie_repo.dart:107`）——皆由編譯器強制傳入 `candidateRestaurants`。
5. **`AiFoodieState.candidateById` 生命週期**（`AiFoodieState` / `AiFoodieBloc`）：
   - `AiFoodieState` 新增 `final Map<String, RestaurantEntity> candidateById`（預設 `const {}`，加入 `props`）；
   - `AiFoodieState.initial({Map<String, RestaurantEntity> candidateById = const {}})` 預設回傳空 map，既有 `AiFoodieState.initial()` 呼叫 100% 相容；
   - `copyWith` 自動沿用 `this.candidateById`；`_onResetAiFoodie` 改為 `emit(AiFoodieState.initial(candidateById: state.candidateById))`，重置對話不遺失候選索引。
6. **`ComparisonMatrixCard` ID 正規化**（`comparison_matrix_card.dart`）：
   - 新增可選參數 `final bool Function(ComparisonItemModel item)? isNavigable;`（預設 `null`）；
   - 於 `itemBuilder` 中統一正規化：
     ```dart
     final id = item.id.trim();
     final canTap =
         onRestaurantTap != null &&
         id.isNotEmpty &&
         (isNavigable?.call(item) ?? true);
     ```
   - `_ComparisonItemCard.onTap` 型別改為 `final VoidCallback? onTap;`，先以區域變數接住 `onRestaurantTap` 再判斷，傳入 `canTap ? () => onTapCallback(item) : null`（不使用 `!`）。
   - `ai_foodie_sheet.dart` 同步移除不再使用的 `RestaurantLocationEntity` import（避免 `unused_shown_name`）。

---

## 3. 檔案異動清單

| 檔案 | 變更類型 | 說明 |
| --- | --- | --- |
| `lib/l10n/intl_en.arb` | 修改 | 新增 10 組 `ai_foodie_*` 在地化文案鍵（歡迎語、4 組不綁地區 chip label/prompt、無候選降級提示） |
| `lib/l10n/intl_zh_TW.arb` | 修改 | 對應繁體中文文案鍵 |
| `lib/generated/l10n.dart`、`lib/generated/intl/messages_*.dart` | 產生 | 執行 `dart run intl_utils:generate` 自動更新 |
| `lib/data_layer/repositories/ai_foodie_repo.dart` | 修改 | `getInitialSuggestions()` 改用 `S.current`；`_parseResponse` 強制 `required candidateRestaurants` 並於兩處呼叫點接入白名單接地過濾；`_generateSmartFallback` 複用 `_indexCandidates` 並刪除硬編碼假餐廳 |
| `lib/flow/ai_foodie/bloc/ai_foodie_state.dart` | 修改 | 新增 `candidateById` 欄位（預設 `const {}`，含於 `props`、`initial`、`copyWith`） |
| `lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart` | 修改 | 建構時建立不可變 `candidateById` 存入初始 state；`_onResetAiFoodie` 保留 `state.candidateById` |
| `lib/flow/ai_foodie/view/comparison_matrix_card.dart` | 修改 | 新增可選參數 `isNavigable`；統一 `item.id.trim()` 判定；`_ComparisonItemCard.onTap` 改為 `VoidCallback?` |
| `lib/flow/ai_foodie/view/ai_foodie_sheet.dart` | 修改 | 直接讀取 `state.candidateById` 透傳 `isNavigable` 與真實實體導航 `_navigateToRestaurantDetail`，不新增本地狀態 |
| `lib/domain/entities/restaurant_entity.dart` | 修改 | 新增共用索引 `RestaurantEntityListX.indexById()` |
| `lib/flow/main/view/main_page.dart` | 修改 | 候選清單改讀 `_contentTracker.summaryInfos`（Task 4） |
| `lib/api/dto/ai_model_config.dart` | 修改 | 預設 instruction 移除特定地名與輸出語言限制（Task 5） |
| `test/flow/main/view/main_page_test.dart` | 修改 | 驗證各狀態下傳給助理的候選清單（Task 4） |
| `test/data_layer/ai_foodie_repo_test.dart` | 修改 | 新增中／英 `getInitialSuggestions`（切 `en` 時加 `addTearDown` 還原 `zh_TW`）、幻覺 ID 過濾、真假混雜且真實欄位為 `null` 不回退假值、大小寫正規化轉盤過濾、同名重複候選 fallback、無候選／單候選純文字 fallback 測試 |
| `test/flow/ai_foodie/ai_foodie_bloc_test.dart` | 修改 | 新增建構 `candidateRestaurants` 建立 `state.candidateById`（含去重／去空白）與 `ResetAiFoodie` 保留 `candidateById` 測試 |
| `test/flow/ai_foodie/comparison_matrix_card_test.dart` | 修改 | 新增 `isNavigable` 與純空白／含前後空白 ID 點擊防線測試 |
| `test/flow/ai_foodie/ai_foodie_view_characterization_test.dart` | 修改 | 以 `AiFoodieBloc(repository:, candidateRestaurants:)` 單一來源驗證真實實體導航；驗證假 ID、無候選與缺值 `id: ''` 卡片不觸發導航；新增英文語系測試（附 `addTearDown(() => S.load(const Locale('zh', 'TW')))`） |

---

## 4. 任務拆分（TDD-First）

### Task 1：l10n 在地化與 `getInitialSuggestions()` 去地區化（對應 AC-7、AC-8）

**寫入檔案**：`lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`、`lib/generated/*`、`lib/data_layer/repositories/ai_foodie_repo.dart`、`test/data_layer/ai_foodie_repo_test.dart`

1. **新增 ARB 鍵值**（`intl_en.arb` 與 `intl_zh_TW.arb` 同步新增）：
   - `ai_foodie_welcome_message`
   - `ai_foodie_chip_group_label`、`ai_foodie_chip_group_prompt`
   - `ai_foodie_chip_date_label`、`ai_foodie_chip_date_prompt`
   - `ai_foodie_chip_late_night_label`、`ai_foodie_chip_late_night_prompt`
   - `ai_foodie_chip_budget_label`、`ai_foodie_chip_budget_prompt`
   - `ai_foodie_fallback_no_candidates`
2. **執行產生器**：
   ```bash
   dart run intl_utils:generate
   ```
3. **先寫測試（Red）**：於 `test/data_layer/ai_foodie_repo_test.dart` 更新／新增測試（註：`test/flutter_test_config.dart` 已全域載入 `zh_TW`，無須重複加 `setUpAll`；切至 `Locale('en')` 的測試必須以 `addTearDown(() => S.load(const Locale('zh', 'TW')))` 還原）：
   - 繁中語系：`getInitialSuggestions()` 回傳 1 則助理歡迎語（等於 `S.current.ai_foodie_welcome_message`）與 4 個 `query` chips，且全部文案不含「中山站」。
   - 英文語系：`await S.load(const Locale('en'))` 後，`text` 與 4 個 chips 的 `label`/`prompt` 皆符合英文 ARB，且不含硬編碼中文或台灣地名。
4. **實作（Green）**：更新 `AiFoodieRepo.getInitialSuggestions()` 全面改用 `S.current.*`。
5. **驗證**：
   ```bash
   flutter test test/data_layer/ai_foodie_repo_test.dart
   ```

---

### Task 2：`AiFoodieRepo` 真實候選白名單過濾與移除硬編碼假店 Fallback（對應 AC-1 ～ AC-4）

**寫入檔案**：`lib/data_layer/repositories/ai_foodie_repo.dart`、`test/data_layer/ai_foodie_repo_test.dart`

1. **先寫／更新測試（Red）**（`test/data_layer/ai_foodie_repo_test.dart`）：
   - 更新既有「合法 JSON 解析」測試：傳入對應 `candidateRestaurants`（含 `id: 'rest_1'` 與轉盤真實店名），驗證白名單通過並以真實 entity 欄位校準輸出。
   - 新增「真實 `RestaurantEntity` 欄位為 `null`（如 `address`/`price`/`imageUrl` 為 `null`）時，校準結果維持 `null`、不回退採用 AI 捏造假值」測試。
   - 新增「LLM 回傳全為假 ID 或未傳 `candidateRestaurants` 時移除 `ComparisonMatrixComponent`」測試（保留 `text` 與 `query` chip）。
   - 新增「LLM 回傳真假 ID 混雜、前後空白 ID、與重複 ID 時，僅保留唯一真實項目並校準為 canonical ID」測試。
   - 新增「`DecisionRouletteComponent` 與 `open_roulette` chip 支援大小寫／空白正規化比對並回寫真實店名、保留 `title` 等原 payload 欄位、不 mutate 原 payload；有效店名 `< 2` 時移除該元件／該 chip，且不影響同群組 `query` chip」測試。
   - 更新既有「推論異常且無候選餐廳 fallback」測試：驗證回傳 `S.current.ai_foodie_fallback_no_candidates` 純文字訊息，且 `components` 為空（不含 `ComparisonMatrixComponent`、不含 `izakaya_1`／`date_1`／`top_1`）。
   - 新增「推論異常且僅有 1 家有效候選（或含重複 ID／純空白 ID 過濾後 `< 2` 家）時，回傳純文字引導、不產出假卡片」測試。
   - 新增「推論異常且有 2 家不同 ID 但同名連鎖店時，產出對比卡片但不產出選項不足 2 個不重複店名的轉盤 chip」測試。
   - 確認既有「推論異常且有 ≥ 2 家真實候選餐廳」測試持續通過（AC-3）。
2. **實作（Green）**（`lib/data_layer/repositories/ai_foodie_repo.dart`）：
   - 將 `_parseResponse` 簽章改為 `_parseResponse(String rawJson, {required List<RestaurantEntity>? candidateRestaurants})`；
   - 更新 `askAssistant` **兩處**呼叫點：Line 78（`_promptExecutor` 分支）與 Line 107（`_firebaseAI` 分支）皆傳入 `candidateRestaurants: candidateRestaurants`；
   - 新增私有純函式：`_indexCandidates`、`_groundComponents`、`_reconcileComparisonItem`、`_filterRouletteOptions`、`_formatCategories`；
   - 重構 `_generateSmartFallback`：複用 `_indexCandidates` 並過濾 `name?.trim().isNotEmpty == true`，刪除全部硬編碼 `izakaya_*` / `date_*` / `top_*` 分支；轉盤選項以真實店名去重，`< 2` 筆不產出轉盤 chip；有效候選 `< 2` 家時直接回傳 `AiFoodieMessage.assistant(text: S.current.ai_foodie_fallback_no_candidates)`。
3. **驗證**：
   ```bash
   flutter test test/data_layer/ai_foodie_repo_test.dart
   ```

---

### Task 3：`AiFoodieState` 單一候選索引與 `AiFoodieSheet`／`ComparisonMatrixCard` 點擊防線（對應 AC-5、AC-6、AC-9）

**寫入檔案**：`lib/flow/ai_foodie/bloc/ai_foodie_state.dart`、`lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart`、`lib/flow/ai_foodie/view/comparison_matrix_card.dart`、`lib/flow/ai_foodie/view/ai_foodie_sheet.dart`、`test/flow/ai_foodie/ai_foodie_bloc_test.dart`、`test/flow/ai_foodie/comparison_matrix_card_test.dart`、`test/flow/ai_foodie/ai_foodie_view_characterization_test.dart`

1. **先寫／更新測試（Red）**：
   - `test/flow/ai_foodie/ai_foodie_bloc_test.dart`：
     - 驗證傳入 `candidateRestaurants`（含前後空白 ID、重複 ID、空白 ID）時，初始 `state.candidateById` 正確收錄合法真實店家；
     - 驗證 `ResetAiFoodie` 後 `state.candidateById` 仍完整保留。
   - `test/flow/ai_foodie/comparison_matrix_card_test.dart`：
     - 驗證傳入 `isNavigable` 與 `onRestaurantTap` 時，命中者 `InkWell.onTap != null` 且點擊觸發回呼；
     - 驗證未命中 `isNavigable`、空字串 `''` 或純空白 `'   '`（即使未傳 `isNavigable`）皆 `InkWell.onTap == null`，點擊不觸發回呼；
     - 驗證含前後空白 `' 1 '` 透過 `trim()` 正規化一致處理。
   - `test/flow/ai_foodie/ai_foodie_view_characterization_test.dart`：
     - `全欄位有值`：透過 `AiFoodieBloc(repository: repo, candidateRestaurants: [realEntity])` 注入真實候選（且不重複傳給 `AiFoodieSheet`，順便驗證單一來源），驗證點擊卡片後導航帶出完整真實 `RestaurantEntity`（含 `phone`/`favor` 等非卡片欄位）。
     - 新增測試：卡片為未在 `candidateRestaurants` 中的假 ID，或 `candidateRestaurants` 為空時，點擊卡片不觸發導航（`routeArgs` 為空）。
     - 更新 `全欄位缺值`「點比較卡片」測試：斷言 `id: ''` 的缺值卡片不觸發導航（`routeArgs` 為空，對應刻意行為變更）。
     - 新增英文語系 Widget 測試：以 `Locale('en')` + 真實 `AiFoodieRepo` 呈現英文歡迎語與 4 個不綁地名之英文 chips，並於測試內加上 `addTearDown(() => S.load(const Locale('zh', 'TW')))`。
2. **實作（Green）**：
   - `lib/flow/ai_foodie/bloc/ai_foodie_state.dart`：新增 `candidateById`（預設 `const {}`）、更新 `initial`／`copyWith`／`props`。
   - `lib/flow/ai_foodie/bloc/ai_foodie_bloc.dart`：建構時建立 `Map.unmodifiable` 索引傳入 `AiFoodieState.initial(candidateById: ...)`；`_onResetAiFoodie` 改為 `emit(AiFoodieState.initial(candidateById: state.candidateById))`。
   - `lib/flow/ai_foodie/view/comparison_matrix_card.dart`：新增可選 `isNavigable`，於 `itemBuilder` 統一對 `item.id.trim()` 判定，`_ComparisonItemCard.onTap` 改為 `VoidCallback?`。
   - `lib/flow/ai_foodie/view/ai_foodie_sheet.dart`：`_navigateToRestaurantDetail(ComparisonItemModel item, Map<String, RestaurantEntity> candidateById)` 查表取真實 entity 導航（查無直接 `return`）；`_MessageItem` 透傳 `isRestaurantNavigable` 給 `ComparisonMatrixCard`，`_AiFoodieSheetState` 不新增任何候選本地狀態或 `didUpdateWidget`。
3. **全套驗證（AC-10、AC-11）**：
   ```bash
   dart format --output=none --set-exit-if-changed lib/ test/
   flutter analyze
   flutter test
   ```

### Task 4：`MainPage` 候選清單修正（對應 AC-12）

- `main_page.dart` 改傳 `_contentTracker.summaryInfos`；`main_page_test.dart` 驗證四種狀態。
- `ai_foodie_view_characterization_test.dart` 補上假卡片 `InkWell.onTap` 為 `null` 的斷言。

### Task 5：降級流程與輸出語言（對應 AC-13 ～ AC-15）

- `ai_foodie_repo.dart`：`_parseResponse` 不再自行 catch，交由 `askAssistant` 統一降級；降級文案走 l10n、移除預設 4.5 分；system instruction 結尾附加輸出語言。
- `ai_model_config.dart`：預設 instruction 移除「中山站」範例與繁體中文限制。

---

## 5. 破壞性與回滾邊界

- **對外契約影響**：
  - `AiFoodieRepository` 介面簽章零變更。
  - `AiFoodieState()` 與 `AiFoodieState.initial()` 預設 `candidateById: const {}`，既有測試與呼叫端 100% 向後相容。
  - `ComparisonMatrixCard` 僅新增選填參數 `isNavigable`，既有呼叫點無須改動。
  - `AiFoodieSheet` 既有建構式參數不變，且修復 `AiFoodieSheet(bloc: customBloc)` 與 `AiFoodieSheet(candidateRestaurants:)` 的一致行為。
  - `RestaurantDetailPage`、`AdMob` 元件零改動；`MainPage`、`AiModelConfig` 僅依 Task 4／5 調整。
- **刻意行為變更（須註明於 PR）**：
  - 未對應 `candidateRestaurants` 的卡片不再產出（Repo 層）且不可點擊跳轉（UI 層），反映於 `ai_foodie_view_characterization_test.dart` 與 `ai_foodie_repo_test.dart`。
  - LLM 回應格式不符時不再顯示原文，改走降級流程（`ai_foodie_repo_test.dart` 對應測試的期望值因此改變）。
- **回滾方式**：所有變更集中於 8 個業務檔案與 l10n／測試檔，revert 合併 commit 即可完整回滾，無資料庫 schema 或遠端設定遷移。
