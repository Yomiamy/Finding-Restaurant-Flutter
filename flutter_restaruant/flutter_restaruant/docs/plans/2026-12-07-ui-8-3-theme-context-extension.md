# 實作計畫：UI-8.3 BuildContext 主題語法糖擴充

> **給執行者（For agentic workers）：** 本計畫於 STAGE 1 依 `main` 建立的獨立 worktree 內執行。共 3 個實作任務加 1 個整合驗收：T1 新增公共 API（extension + barrel export），不符派發煞車條件；T2a／T2b 為多檔機械性替換，寫入路徑互不重疊，可在 T1 完成後並行；T3 為主進程原地整合驗收，不改程式碼。步驟以核取方塊（`- [ ]`）追蹤進度。

- **建立日期**：2026-12-07
- **對應規格**：[`docs/features/2026-12-07-ui-8-3-theme-context-extension.md`](../features/2026-12-07-ui-8-3-theme-context-extension.md)（D-1 已確認：新增擴充並遷移 `lib/` 全部呼叫端，`test/` 不動）
- **狀態**：修訂版 1（STAGE 0b，已依 `plan-verifier` 第 1 次 REVISE 意見修正，待複審）

**Goal：** 新增 `ThemeContextExtension`（`context.theme`／`context.colorScheme`／`context.textTheme`），並把 `lib/` 內全部 `Theme.of(context)` 程式碼呼叫機械性替換為擴充 getter，零視覺、零行為變化。

**Architecture：** 純重構。新增 1 個 extension 檔與 1 個測試檔，`extension_barrel.dart` 多 1 行 export；37 個呼叫端檔案只替換 `Theme.of(context)` 運算式、視需要補 1 行 import，以及 `dart format` 造成的換行調整。唯一例外是 `segment_control_widget.dart` 須多刪 1 行 material import（見 §0）。

**Tech Stack：** Flutter 3.47.1（fvm）、Dart 3、`flutter_test`；lint：`flutter_lints` + `prefer_relative_imports`、`unused_import: warning`。

## 0. 實查重點（動工前必讀）

2026-12-07 以 `rtk proxy grep -rn "Theme\.of(" lib` 實查（規格 §1、§3.2、§6-1 已同步更正為以下數字）：

- 程式碼呼叫共 **102 處／37 檔**。其中 3 處被 `dart format` 折成多行，以 `Theme\.of(context)` 逐行 grep 會漏掉：

  ```dart
  style: Theme.of(
    context,
  ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
  ```

  位置：`lib/flow/food_maps/view/add_to_food_map_sheet.dart:238`、`:293`，`lib/flow/food_maps/view/import_favorites_sheet.dart:235`。
- 分類：`.colorScheme` 41 處、`.textTheme` 32 + 3（多行）= 35 處、單獨 `Theme.of(context)` 26 處，合計 102。
- **驗收 grep 一律用 `Theme\.of(`**：`rtk proxy grep -rn "Theme\.of(" lib` 遷移前 103 行（102 處呼叫 + `theme_text_style.dart:21` 的 doc comment），遷移後只剩 3 行：`theme_extension.dart:5`（doc comment）、`:8`（getter 實作），以及 `theme_text_style.dart:21`（doc comment）。
- `restaurant_info_cell.dart` 與 `decision_roulette_dialog.dart` **目前就不符合 `dart format`**（既有格式漂移，與本案無關）。這 2 檔**不得執行 `dart format`**，否則 diff 會混入無關的格式變更，違反規格 §6-3。2 檔內共 3 處皆為單行宣告（`final theme = ...;`、`final colorScheme = ...;`），替換後不需重新排版。
- **`lib/flow/filter/view/segment_control_widget.dart` 須刪除 material import**：這個檔案同時匯入 `package:flutter/cupertino.dart` 與 `package:flutter/material.dart`，而第 45 行的 `Theme` 是它唯一只能從 material 取得的符號。替換後其餘用到的符號（`SizedBox`、`MediaQuery`、`Padding`、`Text`、`CupertinoSegmentedControl` 等）都由 `cupertino.dart` 提供，analyzer 會把 material import 判為 `unnecessary_import`。因此該檔額外刪除 `import 'package:flutter/material.dart';`。這是規格 §6-3 明列的唯一例外，須寫進 PR 說明。另一個同時匯入 cupertino 的 `restaurant_info_cell.dart` 仍在用 `Icons`、`InkWell` 等 material 符號，不受影響。
- 已掃描 `.dart_tool/package_config.json` 解析的全部套件：沒有任何 `BuildContext` extension 提供 `theme`／`colorScheme`／`textTheme` getter，不會產生 extension 衝突。
- 基線：`flutter analyze` 在 2026-12-07 回報 `No issues found!`。

## Global Constraints

- 所有實作與驗證在 STAGE 1 從 `main` 建立的新 worktree 內執行。
- 只做三種替換，保留既有區域變數名稱與結構，不順手內聯或重組；唯一例外是 `segment_control_widget.dart` 刪除 material import。
- 不改 `test/`（`test/app_theme_platform_test.dart:53`、`test/test_app.dart:50` 維持 `Theme.of(...)`）。
- 不改 `lib/features/foundation/style/theme_text_style.dart:21` 的 doc comment。
- 程式碼編輯一律用 Edit 工具（可用 `replace_all`），禁止 `sed`／`awk`／`perl` 改寫原始碼（專案 `rtk-rules.md` 規定）。

---

## 1. 設計取捨分析（Approaches & Trade-offs）

| 實作方向 | 作法 | 優點 | 缺點 / 風險 | 結論 |
|---|---|---|---|---|
| **方案 A：新增擴充 + 逐檔以 Edit `replace_all` 遷移全部 102 處** | 每檔依序替換 `.colorScheme`、`.textTheme`、單獨 `Theme.of(context)`；3 處多行寫法手動改；補 barrel import；`dart format` | 1. 符合 D-1，一次消滅兩種寫法並存<br>2. 每次 Edit 都是字面量替換，語意等價，可逐檔 review<br>3. 遵守「禁止 shell 改碼」規則 | 37 檔的機械性工作量；須注意 2 個格式漂移檔、4 個經 `foundation_barrel` 間接匯入的檔案，以及 `segment_control_widget.dart` 的 import 例外 | **採用** |
| 方案 B：只新增擴充，新程式逐步採用 | 只做 T1 | 改動最小 | D-1 已否決：兩種寫法長期並存，新程式照抄舊檔仍會沿用 `Theme.of(context)` | 不採用 |
| 方案 C：寫 codemod 腳本（`sed`／`perl` 正規表達式）一次替換 | shell 批次改寫 | 速度最快 | 1. 違反專案「禁止 shell 改碼」規則<br>2. 多行寫法、import 插入位置、2 個格式漂移檔與 import 例外仍需人工判斷，腳本省不了多少事 | 不採用 |

**getter 實作細節：** `colorScheme`／`textTheme` 委派給 `theme` getter（`theme.colorScheme`），與 `Theme.of(this).colorScheme` 完全等價，只保留一個查找入口。

**import 策略（依既有慣例）：** `lib/` 內 10 個檔案都以**相對路徑**匯入 `extension_barrel.dart`，沒有檔案直接匯入單一 extension 檔（另有 `prefer_relative_imports` lint）。因此：

| 呼叫端現況 | 檔數 | 動作 |
|---|---|---|
| 已匯入 `extension_barrel.dart` | 5 | 不新增 import |
| 已匯入 `features/foundation/foundation_barrel.dart`（它會 re-export `extension_barrel.dart`），即 `ai_foodie/view/` 4 檔 | 4 | **不新增 import**，否則會觸發 `unnecessary_import`，讓 `flutter analyze` 多出 issue |
| 其他 | 28 | 新增 1 行相對 import（路徑見下） |

相對路徑：
- `lib/features/component/*.dart` → `import '../foundation/extension/extension_barrel.dart';`
- `lib/features/component/cell/*/*.dart` → `import '../../../foundation/extension/extension_barrel.dart';`
- `lib/flow/*/view/*.dart` → `import '../../../features/foundation/extension/extension_barrel.dart';`

插入位置：若檔案已有 `.../foundation/style/style_barrel.dart` import，插在它的**正上方**；沒有的 2 檔（`dish_card.dart`、`menu_vision_sheet.dart`）插在相對 import 區塊中依字母序的位置（`dish_card.dart` 在 `'../../../generated/l10n.dart'` 上方；`menu_vision_sheet.dart` 在 `'../../../features/utils/utils_barrel.dart'` 上方）。

---

## 2. 檔案異動清單（File Changes）

### 2.1 新增

| 檔案 | 任務 |
|---|---|
| `lib/features/foundation/extension/theme_extension.dart` | T1 |
| `test/features/foundation/extension/theme_extension_test.dart` | T1 |

### 2.2 修改

`lib/features/foundation/extension/extension_barrel.dart`（T1，+1 行 export，唯一 owner）。

呼叫端 37 檔（cs = `.colorScheme`、tt = `.textTheme`、bare = 單獨 `Theme.of(context)`、ml = 多行 `.textTheme`；import：「新增」／「已有 barrel」／「foundation_barrel」）：

**T2a：`lib/features/component/` + `lib/flow/` 低密度模組（26 檔，41 處）**

| # | 檔案 | cs | tt | bare | ml | 小計 | import | 備註 |
|---|---|---|---|---|---|---|---|---|
| 1 | `lib/features/component/cell/main_page/restaurant_item_cell.dart` | 1 | 1 | | | 2 | 已有 barrel | |
| 2 | `lib/features/component/cell/restaurant_detail/restaurant_business_hour_cell.dart` | | | 1 | | 1 | 新增 | |
| 3 | `lib/features/component/cell/restaurant_detail/restaurant_comment_cell.dart` | | | 2 | | 2 | 新增 | |
| 4 | `lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart` | 1 | | | | 1 | 新增 | |
| 5 | `lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart` | 1 | | 1 | | 2 | 新增 | **不跑 `dart format`** |
| 6 | `lib/features/component/cell/restaurant_detail/review_summary_card.dart` | | | 2 | | 2 | 新增 | |
| 7 | `lib/features/component/cell/restaurant_detail/review_summary_skeleton.dart` | | | 1 | | 1 | 新增 | |
| 8 | `lib/features/component/empty_data_widget.dart` | 1 | 1 | | | 2 | 新增 | |
| 9 | `lib/features/component/rating_stars.dart` | 1 | | | | 1 | 新增 | |
| 10 | `lib/features/component/skeleton.dart` | 1 | | | | 1 | 新增 | |
| 11 | `lib/flow/ai_foodie/view/action_chip_group_widget.dart` | | | 1 | | 1 | foundation_barrel | |
| 12 | `lib/flow/ai_foodie/view/ai_foodie_sheet.dart` | 1 | 1 | 2 | | 4 | foundation_barrel | |
| 13 | `lib/flow/ai_foodie/view/comparison_matrix_card.dart` | | | 2 | | 2 | foundation_barrel | |
| 14 | `lib/flow/ai_foodie/view/decision_roulette_dialog.dart` | | | 1 | | 1 | foundation_barrel | **不跑 `dart format`** |
| 15 | `lib/flow/autocomplete/view/restaurant_search_delegate.dart` | | | 1 | | 1 | 新增 | |
| 16 | `lib/flow/favor/view/favor_crawl_bottom_bar.dart` | 1 | | | | 1 | 新增 | |
| 17 | `lib/flow/favor/view/favor_page.dart` | 1 | | | | 1 | 已有 barrel | |
| 18 | `lib/flow/filter/view/section_card_widget.dart` | | | 1 | | 1 | 新增 | |
| 19 | `lib/flow/filter/view/segment_control_widget.dart` | | | 1 | | 1 | 新增 | **額外刪除 `import 'package:flutter/material.dart';`**（見 §0） |
| 20 | `lib/flow/main/view/filter_tags_widget.dart` | 1 | | | | 1 | 新增 | |
| 21 | `lib/flow/menu_vision/view/dish_card.dart` | | | 1 | | 1 | 新增 | 無 style_barrel |
| 22 | `lib/flow/menu_vision/view/menu_vision_sheet.dart` | 1 | | 6 | | 7 | 新增 | 無 style_barrel |
| 23 | `lib/flow/settings/view/settings_account_section_widget.dart` | | | 1 | | 1 | 新增 | `final ThemeData theme` |
| 24 | `lib/flow/settings/view/settings_info_section_widget.dart` | | | 1 | | 1 | 新增 | `final ThemeData theme` |
| 25 | `lib/flow/signinup/view/sign_in_actions_widget.dart` | 1 | | | | 1 | 新增 | |
| 26 | `lib/flow/splash/view/splash_page.dart` | | | 1 | | 1 | 新增 | `final ThemeData theme` |

**T2b：`lib/flow/` 高密度模組 food_crawl／food_maps／notes（11 檔，61 處）**

| # | 檔案 | cs | tt | bare | ml | 小計 | import |
|---|---|---|---|---|---|---|---|
| 27 | `lib/flow/food_crawl/view/food_crawl_sheet.dart` | 4 | 3 | | | 7 | 已有 barrel |
| 28 | `lib/flow/food_crawl/view/food_crawl_skeleton.dart` | 1 | 1 | | | 2 | 新增 |
| 29 | `lib/flow/food_crawl/view/itinerary_stop_card.dart` | 5 | 5 | | | 10 | 新增 |
| 30 | `lib/flow/food_maps/view/add_to_food_map_sheet.dart` | 2 | | | 2 | 4 | 新增 |
| 31 | `lib/flow/food_maps/view/food_map_detail_page.dart` | 2 | 3 | | | 5 | 已有 barrel |
| 32 | `lib/flow/food_maps/view/food_map_map_view.dart` | 1 | 1 | | | 2 | 新增 |
| 33 | `lib/flow/food_maps/view/food_maps_page.dart` | 2 | 2 | | | 4 | 已有 barrel |
| 34 | `lib/flow/food_maps/view/import_favorites_sheet.dart` | 2 | 1 | | 1 | 4 | 新增 |
| 35 | `lib/flow/notes/view/note_detail_page.dart` | 1 | 4 | | | 5 | 新增 |
| 36 | `lib/flow/notes/view/note_restaurant_summary_sheet.dart` | 8 | 7 | | | 15 | 新增 |
| 37 | `lib/flow/notes/view/notes_feed_page.dart` | 1 | 2 | | | 3 | 新增 |

合計：T2a 41 + T2b 61 = 102 處；新增 import T2a 20 檔 + T2b 8 檔 = 28 檔；刪除 import 1 檔（#19）。

分組理由：依模組目錄切分，兩組寫入路徑零重疊，且工作量大致平衡（T2a 檔多但每檔 1–2 處，T2b 檔少但密度高，並包含全部 3 處多行寫法）。

### 2.3 共用 shell 變數（T2a／T2b 驗證指令共用）

每次 Bash 呼叫不保留 shell 狀態，執行含下列陣列的指令前，須在同一次呼叫內先貼上定義。`T2A_FORMAT_FILES` 是 `T2A_FILES` 扣掉 2 個格式漂移檔後的 24 檔，刻意寫死，不用 `grep -v` 動態產生（RTK hook 可能改寫 grep 輸出）。

```bash
T2A_FILES=(
  lib/features/component/cell/main_page/restaurant_item_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_business_hour_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_comment_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart
  lib/features/component/cell/restaurant_detail/review_summary_card.dart
  lib/features/component/cell/restaurant_detail/review_summary_skeleton.dart
  lib/features/component/empty_data_widget.dart
  lib/features/component/rating_stars.dart
  lib/features/component/skeleton.dart
  lib/flow/ai_foodie/view/action_chip_group_widget.dart
  lib/flow/ai_foodie/view/ai_foodie_sheet.dart
  lib/flow/ai_foodie/view/comparison_matrix_card.dart
  lib/flow/ai_foodie/view/decision_roulette_dialog.dart
  lib/flow/autocomplete/view/restaurant_search_delegate.dart
  lib/flow/favor/view/favor_crawl_bottom_bar.dart
  lib/flow/favor/view/favor_page.dart
  lib/flow/filter/view/section_card_widget.dart
  lib/flow/filter/view/segment_control_widget.dart
  lib/flow/main/view/filter_tags_widget.dart
  lib/flow/menu_vision/view/dish_card.dart
  lib/flow/menu_vision/view/menu_vision_sheet.dart
  lib/flow/settings/view/settings_account_section_widget.dart
  lib/flow/settings/view/settings_info_section_widget.dart
  lib/flow/signinup/view/sign_in_actions_widget.dart
  lib/flow/splash/view/splash_page.dart
)
T2A_FORMAT_FILES=(
  lib/features/component/cell/main_page/restaurant_item_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_business_hour_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_comment_cell.dart
  lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart
  lib/features/component/cell/restaurant_detail/review_summary_card.dart
  lib/features/component/cell/restaurant_detail/review_summary_skeleton.dart
  lib/features/component/empty_data_widget.dart
  lib/features/component/rating_stars.dart
  lib/features/component/skeleton.dart
  lib/flow/ai_foodie/view/action_chip_group_widget.dart
  lib/flow/ai_foodie/view/ai_foodie_sheet.dart
  lib/flow/ai_foodie/view/comparison_matrix_card.dart
  lib/flow/autocomplete/view/restaurant_search_delegate.dart
  lib/flow/favor/view/favor_crawl_bottom_bar.dart
  lib/flow/favor/view/favor_page.dart
  lib/flow/filter/view/section_card_widget.dart
  lib/flow/filter/view/segment_control_widget.dart
  lib/flow/main/view/filter_tags_widget.dart
  lib/flow/menu_vision/view/dish_card.dart
  lib/flow/menu_vision/view/menu_vision_sheet.dart
  lib/flow/settings/view/settings_account_section_widget.dart
  lib/flow/settings/view/settings_info_section_widget.dart
  lib/flow/signinup/view/sign_in_actions_widget.dart
  lib/flow/splash/view/splash_page.dart
)
T2A_DRIFT_FILES=(
  lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart
  lib/flow/ai_foodie/view/decision_roulette_dialog.dart
)
T2B_FILES=(
  lib/flow/food_crawl/view/food_crawl_sheet.dart
  lib/flow/food_crawl/view/food_crawl_skeleton.dart
  lib/flow/food_crawl/view/itinerary_stop_card.dart
  lib/flow/food_maps/view/add_to_food_map_sheet.dart
  lib/flow/food_maps/view/food_map_detail_page.dart
  lib/flow/food_maps/view/food_map_map_view.dart
  lib/flow/food_maps/view/food_maps_page.dart
  lib/flow/food_maps/view/import_favorites_sheet.dart
  lib/flow/notes/view/note_detail_page.dart
  lib/flow/notes/view/note_restaurant_summary_sheet.dart
  lib/flow/notes/view/notes_feed_page.dart
)
```

---

## 3. 實作任務拆分（Tasks）

依賴：T1 → (T2a ∥ T2b) → T3。

### Task 1：新增 `ThemeContextExtension`、barrel export 與測試（TDD）`[快/便宜]`

**Files:**
- Create: `test/features/foundation/extension/theme_extension_test.dart`
- Create: `lib/features/foundation/extension/theme_extension.dart`
- Modify: `lib/features/foundation/extension/extension_barrel.dart`

**Interfaces:**
- Consumes: `main` 基線
- Produces: `extension ThemeContextExtension on BuildContext`（`ThemeData get theme`、`ColorScheme get colorScheme`、`TextTheme get textTheme`），經 `extension_barrel.dart` 匯出

- [ ] **Step 1：記錄基線**

```bash
rtk proxy grep -rn "Theme\.of(" lib | wc -l     # 預期 103
rtk proxy grep -rn "Theme\.of(" test | wc -l    # 預期 2
flutter analyze                                  # 預期 No issues found!
rtk proxy flutter test 2>&1 | tail -1            # 記下 +N（總測試數基線）
```

- [ ] **Step 2：寫失敗測試** `test/features/foundation/extension/theme_extension_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_restaruant/features/foundation/extension/theme_extension.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThemeContextExtension', () {
    testWidgets('getter 與 Theme.of(context) 回傳同一物件', (tester) async {
      late BuildContext captured;
      await tester.pumpWidget(
        Theme(
          // 非預設主題：確保比對對象是最近的 Theme 祖先，而非 fallback 主題。
          data: ThemeData(colorSchemeSeed: Colors.teal),
          child: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final theme = Theme.of(captured);
      expect(captured.theme, same(theme));
      expect(captured.colorScheme, same(theme.colorScheme));
      expect(captured.textTheme, same(theme.textTheme));
    });
  });
}
```

（`same()` 以 `identical` 比對，對應規格 §6-2。）

- [ ] **Step 3：確認測試失敗**

```bash
flutter test test/features/foundation/extension/theme_extension_test.dart
```

預期：編譯失敗（找不到 `theme_extension.dart`），exit code ≠ 0。

- [ ] **Step 4：實作** `lib/features/foundation/extension/theme_extension.dart`

```dart
import 'package:flutter/material.dart';

/// 以 [BuildContext] 存取 Material 主題的語法糖。
///
/// 與 `Theme.of(context)` 完全等價，只省去重複前綴。查找的 [Theme] 祖先
/// 由呼叫端的 `context` 決定；builder 內請用該 builder 自己的 context。
extension ThemeContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colorScheme => theme.colorScheme;

  TextTheme get textTheme => theme.textTheme;
}
```

- [ ] **Step 5：barrel export**（依字母序插在 `snackbar_extension.dart` 與 `widget_extension.dart` 之間）

```dart
export 'double_extension.dart';
export 'snackbar_extension.dart';
export 'theme_extension.dart';
export 'widget_extension.dart';
```

- [ ] **Step 6：驗證**

```bash
flutter test test/features/foundation/extension/
dart format --output=none --set-exit-if-changed lib/features/foundation/extension test/features/foundation/extension
flutter analyze lib/features/foundation/extension test/features/foundation/extension
```

預期：測試全綠（含新增 1 個）；format exit 0；`No issues found!`。

- [ ] **Step 7：commit**（T1 單獨執行，不與其他任務並行）

```bash
git add -- lib/features/foundation/extension/theme_extension.dart lib/features/foundation/extension/extension_barrel.dart test/features/foundation/extension/theme_extension_test.dart
git commit -m "feat(foundation): add ThemeContextExtension for theme access"
```

---

### 替換規則（T2a／T2b 共用）

每檔依下列順序操作，**先加 import、後替換**。這樣每次 Edit 後檔案都能編譯，並行任務的測試不會讀到半改狀態：

1. 依 §1 import 策略補 import（「已有 barrel」與「foundation_barrel」的檔案跳過）。
2. Edit `replace_all`：`Theme.of(context).colorScheme` → `context.colorScheme`
3. Edit `replace_all`：`Theme.of(context).textTheme` → `context.textTheme`
4. Edit `replace_all`：剩餘的 `Theme.of(context)` → `context.theme`（只會出現在 `final theme = ...;`／`final ThemeData theme = ...;`）
5. 多行寫法（僅 T2b 的 3 處）：把 `Theme.of(` ／ `context,` ／ `).textTheme` 三行收成 `context.textTheme`，後段 `.titleMedium?.copyWith(...)`／`.bodySmall?.copyWith(...)` 原樣保留，交給 `dart format` 重新換行。
6. import 例外（僅 T2a #19 `segment_control_widget.dart`）：完成替換後，刪除 `import 'package:flutter/material.dart';`。該檔其餘符號由 `package:flutter/cupertino.dart` 提供，不刪會出現 `unnecessary_import`。其他檔案一律不刪 import。
7. 不改區域變數名稱、不內聯 `final theme`、不動其他程式碼。所有 102 處都是 `Theme.of(context)`，替換後的 `context` 與原本是同一個識別字，查找的 `Theme` 祖先不變。

**並行 commit 規則：** T2a、T2b 共用同一個 worktree 的 index。commit 時一律在 `git commit` 後面帶 pathspec（`git commit -m "..." -- <本任務檔案>`），只提交自己的檔案；不得先 `git add` 再無 pathspec 提交，也禁止 `git add -A`／`git add .`／`git commit -a`，否則可能把對方已 stage 的檔案一起提交。遇 `index.lock` 衝突稍候重試，不得刪除 lock 檔。

### Task 2a：遷移 `features/component` 與低密度 `flow` 模組（26 檔，41 處）`[標準]`

**Files:** Modify：`T2A_FILES`（§2.3）。**不得**修改 `T2B_FILES`、`extension_barrel.dart`、`test/`。

**Interfaces:**
- Consumes: T1 的 `ThemeContextExtension`（經 `extension_barrel.dart`）
- Produces: `T2A_FILES` 內 0 處 `Theme.of(`

- [ ] **Step 1：紅燈基線與格式前置檢查**

```bash
rtk proxy grep -n "Theme\.of(" "${T2A_FILES[@]}" | wc -l                 # 預期 41
dart format --output=none --set-exit-if-changed "${T2A_FORMAT_FILES[@]}"; echo "rc=$?"   # 預期 rc=0
dart format --output=none --set-exit-if-changed "${T2A_DRIFT_FILES[@]}"; echo "rc=$?"    # 預期 rc=1（既有漂移）
```

若第 2 行不是 0，或第 3 行不是 1，代表格式基線與本計畫不符：停止並回報，不要繼續。

- [ ] **Step 2：補 import**：依 §2.2 表格，標「新增」的 20 檔各加 1 行相對 import。
- [ ] **Step 3：替換**：逐檔套用替換規則 2–4（本組沒有多行寫法）。
- [ ] **Step 4：import 例外**：依替換規則 6，刪除 `lib/flow/filter/view/segment_control_widget.dart` 的 `import 'package:flutter/material.dart';`。
- [ ] **Step 5：格式化**（只處理 24 檔，不碰 2 個漂移檔）

```bash
dart format "${T2A_FORMAT_FILES[@]}"
```

- [ ] **Step 6：綠燈驗證**

```bash
rtk proxy grep -n "Theme\.of(" "${T2A_FILES[@]}"; [ $? -eq 1 ] && echo "T2A_CLEAN"
rtk proxy grep -c "package:flutter/material.dart" lib/flow/filter/view/segment_control_widget.dart   # 預期 0
flutter analyze "${T2A_FILES[@]}"
flutter test test/component test/flow/ai_foodie test/flow/autocomplete test/flow/favor test/flow/filter test/flow/main test/flow/menu_vision test/flow/restaurant test/flow/signinup test/flow/splash test/filter_tags_widget_test.dart
git diff --stat -- "${T2A_DRIFT_FILES[@]}"
```

預期：印出 `T2A_CLEAN`；material import 計數 0；`No issues found!`；測試全綠；2 個漂移檔的 diff 分別為 `restaurant_info_cell.dart` +3／−2（2 處替換 + 1 行 import）與 `decision_roulette_dialog.dart` +1／−1（1 處替換），沒有其他格式變更。

- [ ] **Step 7：commit**（帶 pathspec，只提交本組檔案）

```bash
git commit -m "refactor(ui): use context theme getters in components and light flows" -- "${T2A_FILES[@]}"
```

### Task 2b：遷移 food_crawl／food_maps／notes（11 檔，61 處）`[標準]`

**Files:** Modify：`T2B_FILES`（§2.3）。**不得**修改 `T2A_FILES`、`extension_barrel.dart`、`test/`。

**Interfaces:**
- Consumes: T1 的 `ThemeContextExtension`
- Produces: `T2B_FILES` 內 0 處 `Theme.of(`

- [ ] **Step 1：紅燈基線與格式前置檢查**

```bash
rtk proxy grep -n "Theme\.of(" "${T2B_FILES[@]}" | wc -l           # 預期 61
dart format --output=none --set-exit-if-changed "${T2B_FILES[@]}"; echo "rc=$?"   # 預期 rc=0
```

本組 11 檔沒有格式漂移檔（2 個漂移檔都在 T2a），因此全數可 format。若 rc 不是 0，停止並回報。

- [ ] **Step 2：補 import**：依 §2.2 表格，標「新增」的 8 檔各加 1 行 `import '../../../features/foundation/extension/extension_barrel.dart';`。
- [ ] **Step 3：替換單行寫法**：逐檔套用替換規則 2–3（本組沒有單獨的 `Theme.of(context)`）。
- [ ] **Step 4：替換 3 處多行寫法**（規則 5）

  - `add_to_food_map_sheet.dart`（原 L238–240）：`style: Theme.of(⏎ context,⏎ ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),` → `style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),`
  - `add_to_food_map_sheet.dart`（原 L293–295）：`style: Theme.of(⏎ context,⏎ ).textTheme.bodySmall?.copyWith(color: colorScheme.error),` → `style: context.textTheme.bodySmall?.copyWith(color: colorScheme.error),`
  - `import_favorites_sheet.dart`（原 L235–237）：同上 `bodySmall` 寫法。

- [ ] **Step 5：格式化**

```bash
dart format "${T2B_FILES[@]}"
```

- [ ] **Step 6：綠燈驗證**

```bash
rtk proxy grep -n "Theme\.of(" "${T2B_FILES[@]}"; [ $? -eq 1 ] && echo "T2B_CLEAN"
flutter analyze "${T2B_FILES[@]}"
flutter test test/flow/food_crawl test/flow/food_maps test/flow/notes
```

預期：印出 `T2B_CLEAN`；`No issues found!`；測試全綠。

- [ ] **Step 7：commit**（帶 pathspec，只提交本組檔案）

```bash
git commit -m "refactor(ui): use context theme getters in food crawl, food maps and notes" -- "${T2B_FILES[@]}"
```

---

### Task 3：整合驗收 `[原地修改，主進程執行，不改程式碼]`

T2a、T2b 都完成後才執行（規格 §6 全部驗收條件）：

- [ ] **Step 1：殘留檢查（§6-1）**

```bash
rtk proxy grep -rn "Theme\.of(" lib    # 預期只剩 3 行：theme_extension.dart:5（doc comment）、:8（getter 實作）、theme_text_style.dart:21（doc comment）
rtk proxy grep -rn "Theme\.of(" test   # 預期 4 行：既有的 app_theme_platform_test.dart:53、test_app.dart:50，加上新測試 theme_extension_test.dart:7、:22
```

- [ ] **Step 2：diff 範圍（§6-3）**

```bash
git status --short              # 預期乾淨（確認沒有漏 commit 或被對方 commit 帶走的檔案）
git diff --stat main...HEAD     # 預期 43 檔：38 呼叫端（含實查後才併入 main 的 master_detail_layout.dart）+ extension_barrel.dart + 2 個新檔 + 2 份文件
git diff --word-diff main...HEAD -- lib/features/component lib/flow
```

逐檔確認 word-diff 只有：`Theme.of(context)` → `context.xxx` 的替換、新增的 import 行、`dart format` 的換行調整，以及 `segment_control_widget.dart` 刪除的 material import（唯一例外，須寫進 PR 說明）。

- [ ] **Step 3：靜態分析與全案測試（§6-4、§6-5）**

```bash
flutter analyze                            # 預期 No issues found!
rtk proxy flutter test 2>&1 | tail -1      # 預期 +(N+1): All tests passed!（N 為 T1 Step 1 基線）
```

---

## 4. 非目標（Out of Scope，摘自規格 §5）

- 不做 UI-8.4（`ThemeColor` 語意化改名、`primary` 色差校正），保留 `colorXXXXXX` 命名。
- 不做 UI-8.5（8-pt 間距尺度、`ThemeSize` 命名）。
- 不動 `lib/main.dart` 的 `Theme(...)` 建構與 `lib/features/foundation/style/theme_data.dart` 的 `ThemeData` 組裝。
- 不改 `theme_text_style.dart:21` 的 doc comment。
- 不遷移 `test/` 的 2 處呼叫。
- 不新增其他 getter（`brightness`、`mediaQuery`、`CupertinoTheme` 等），不新增禁止 `Theme.of` 的 lint 規則。
- 不修改 widget 結構、樣式數值或 BLoC 邏輯；不修正 2 個檔案的既有格式漂移。

## 5. 風險與回滾

- **風險**：純語法替換，執行期語意等價（getter 直接回傳 `Theme.of(this)` 及其欄位）。可能出錯的只有編譯期問題：import 漏加或多加（`unnecessary_import`），以及誤對 2 個漂移檔執行 `dart format`。這些都會在 T2 Step 6 與 T3 被 `flutter analyze`、`git diff --stat` 抓到。
- **import 例外**：`segment_control_widget.dart` 替換後 material import 會變成 `unnecessary_import`，因此須刪除（§0、替換規則 6）。這是本案唯一超出「替換 + 新增 import + format 換行」的變更，**須在 PR 說明中列出並附理由**（規格 §6-3）。刪除不影響執行期：該檔不再引用任何只存在於 material 的符號，`flutter analyze` 與 `test/flow/filter` 會驗證。
- **並行 commit**：T2a、T2b 共用 index，靠 `git commit -- <pathspec>` 隔離；T3 Step 2 的 `git status` 與 `--stat` 會抓出漏提交或誤提交。
- **回滾**：
  - 合併前：`git reset --hard <T1 之前的 commit>`，或直接捨棄 worktree 分支。
  - 合併後：還原 PR #201 的 merge commit（`git revert -m 1 <merge commit>`），一次退回 extension 與全部呼叫端。只想退回部分呼叫端時，可單獨 revert 對應的 commit；只留 T1 的 extension 也不會影響任何既有程式。
  - 不涉及資料、設定、相依套件或產生檔，回滾沒有副作用。

## 6. 可選執行方式（Execution Options）

1. **Subagent-Driven（推薦）**：T1 派 implementer（快/便宜）並由 verifier 驗收 → T2a、T2b 依並行三規則同時派發（寫入清單為 §2.3 的兩組檔案，`extension_barrel.dart` 唯一 owner 為 T1；commit 一律帶 pathspec；一組失敗不中止另一組，聚合時分別回報）→ 兩者都通過後，主進程原地執行 T3。
2. **Subagent-Driven（序列）**：若想完全避開同一 worktree 內並行 commit 的 `index.lock` 競爭，改為 T1 → T2a → T2b → T3 依序執行。總工時多幾分鐘，其餘不變。
3. **Parallel Session**：STAGE 1 建好 worktree 後，另開乾淨 session，搭配 `executing-plans` skill 依本計畫逐步執行。
