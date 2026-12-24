# Feature: BuildContext 主題語法糖擴充 (`context.theme` / `context.colorScheme` / `context.textTheme`)

> 項目編號：**UI-8.3**  
> 優先級別：**P2（介面架構打磨）**  
> 預估 Effort：**0.2d**（brainstorm 原估，依 13 處估算；2026-12-07 實查為 102 處程式碼呼叫，屬機械性替換，動工前建議重估）  
> 建立日期：2026-12-07  
> 參考文檔：`docs/brainstorm/2026-12-04-features-brainstorm.md` §8.3.3 [UI-8.3]（約第 1817 行）；同目錄既有擴充 `lib/features/foundation/extension/widget_extension.dart`（`FrameCallbackExtension`）、`snackbar_extension.dart`（`SnackBarExtension`）  
> 狀態：已確認（2026-12-07，D-1 採預設：新增擴充並遷移全部呼叫端）

---

## 1. 背景與動機 (Why)

- 全 `lib/` 取用主題的唯一寫法是 `Theme.of(context)`。2026-12-07 以 `rtk proxy grep -rn "Theme\.of(" lib` 實查共 **103 行／38 檔**；扣除 `lib/features/foundation/style/theme_text_style.dart:21` 的 doc comment 後，實際程式碼呼叫為 **102 處／37 檔**。其中 3 處被 `dart format` 折成多行（`Theme.of(⏎ context,⏎ ).textTheme`，位於 `add_to_food_map_sheet.dart:238`、`:293` 與 `import_favorites_sheet.dart:235`），以 `Theme\.of(context)` 逐行 grep 會漏掉：
  - `Theme.of(context).colorScheme`：41 處
  - `Theme.of(context).textTheme`：35 處（單行 32 處 + 多行 3 處；另 1 處為上述 doc comment）
  - 單獨 `Theme.of(context)`：26 處，全部是指派給區域變數（23 處 `final theme = Theme.of(context);`、3 處 `final ThemeData theme = Theme.of(context);`）
- 使用最密集的檔案：`note_restaurant_summary_sheet.dart` 15 處、`itinerary_stop_card.dart` 10 處、`menu_vision_sheet.dart` 7 處、`food_crawl_sheet.dart` 7 處。
- 數量持續成長：brainstorm 最初記 18+ 處，2026-10-22 記 13 處，2026-11-15 記 48 處，今日 102 處。每個新畫面（筆記、美食地圖、美食巡禮）都在複製同一段樣板。
- `Theme.of(context).colorScheme.xxx` 這類寫法在 80 字元行長限制下常被迫折行，降低 widget 樹的可讀性。
- 專案已有 `BuildContext` 擴充的慣例（`runAfterFrame`、`waitForFrame`、`showAppSnackBar`），主題存取是缺的那一塊。

## 2. 使用者故事 (User Stories)

- **身為開發者**，在 widget 中取用主題色彩與字級時，寫 `context.colorScheme.primary`、`context.textTheme.titleMedium`，不必每次重寫 `Theme.of(context).` 前綴。
- **身為開發者**，閱讀或照抄任一既有畫面時，主題存取只有一種寫法，不會讓兩種風格在 codebase 裡並存擴散。
- **身為 App 使用者**，重構前後所有畫面的顏色、字級與互動行為完全一致，不會察覺任何變化。

## 3. 規格需求 (What)

### 3.1 新增擴充

- 新增檔案 `lib/features/foundation/extension/theme_extension.dart`，宣告 `extension ThemeContextExtension on BuildContext`，提供三個 getter：

  | Getter | 回傳型別 | 語意 |
  |---|---|---|
  | `theme` | `ThemeData` | 等同 `Theme.of(this)` |
  | `colorScheme` | `ColorScheme` | 等同 `Theme.of(this).colorScheme` |
  | `textTheme` | `TextTheme` | 等同 `Theme.of(this).textTheme` |

- 與既有擴充一致，經 `lib/features/foundation/extension/extension_barrel.dart` 匯出。

### 3.2 遷移既有呼叫端（D-1 已確認）

- 將 `lib/` 內全部 102 處 `Theme.of(context)` 程式碼呼叫（含 3 處多行寫法）機械性替換：
  - `Theme.of(context).colorScheme` → `context.colorScheme`
  - `Theme.of(context).textTheme` → `context.textTheme`
  - 其餘 `Theme.of(context)` → `context.theme`
- 純重構，**零視覺／零行為變化**：
  - 既有區域變數（如 `final theme = ...`）保留，只替換等號右側，不順手內聯或重組。
  - 呼叫端若使用不同名稱的 `BuildContext` 變數（例如 builder 參數 `ctx`），使用該變數本身（`ctx.colorScheme`），不得改用外層 `context`，以免改變查找的 `Theme` 祖先。2026-12-07 實查 102 處皆以 `context` 為參數（含 3 處多行寫法），但仍須逐處確認該 `context` 即原本傳入的那一個。
  - 每個受影響檔案補上擴充的 import；行長縮短後 `dart format` 產生的換行調整視為機械性變化。

## 4. 待確認決策 (Decision)

- **D-1：是否連同遷移所有呼叫端？**
  - **預設（建議）**：新增擴充 **並** 一次遷移全部 102 處。理由：只新增擴充而零呼叫端等於沒有交付任何價值，且兩種寫法會長期並存，新程式照抄舊檔時仍會沿用 `Theme.of(context)`。
  - 替代：只新增擴充、不動既有程式，由新程式逐步採用。代價是風格分裂持續存在，§1 的成長趨勢不會停止。

## 5. 邊界與非目標 (Out of Scope)

- 不做 UI-8.4（`ThemeColor` 語意化改名、`primary` 濁橘色差校正）。使用者明確保留 `colorXXXXXX` 十六進位命名。
- 不做 UI-8.5（8-pt 間距尺度、`ThemeSize` 命名）。
- 不動 `lib/main.dart` 的 `Theme(...)` 建構與 `lib/features/foundation/style/theme_data.dart` 的 `ThemeData` 組裝。
- 不改 doc comment：`theme_text_style.dart:21` 描述的是字級的語意來源，保留原文。
- 不遷移 `test/` 內的 2 處呼叫：
  - `test/app_theme_platform_test.dart:53`：以 `Theme.of(...)` 作為驗證主題接線的獨立基準，改用擴充會讓測試轉而驗證擴充本身。
  - `test/test_app.dart:50`：測試用外殼，不屬於產品程式碼。
- 不新增其他 getter（如 `brightness`、`mediaQuery`、`CupertinoTheme`），不新增 lint 規則禁止 `Theme.of`。
- 不修改任何 widget 的結構、樣式數值或 BLoC 邏輯。

## 6. 驗收條件 (Verification)

1. `rtk proxy grep -rn "Theme\.of(" lib` 只剩 3 行，都是刻意保留（遷移前為 103 行）：`lib/features/foundation/extension/theme_extension.dart:5` 的 doc comment 與 `:8` 的 getter 實作（`Theme.of(this)`）、`lib/features/foundation/style/theme_text_style.dart:21` 的 doc comment。實查之後才併入 `main` 的 `lib/features/component/master_detail_layout.dart:48`（UI-9.3）也已替換。改用 `Theme\.of(` 才抓得到 3 處多行寫法。若實作時發現必須保留的例外，須逐一列於 PR 說明並附理由。
2. 新增 `test/features/foundation/extension/theme_extension_test.dart`（與既有 `widget_extension_test.dart`、`snackbar_extension_test.dart` 同目錄），在套用非預設 `ThemeData` 的 widget 樹中驗證：`context.theme`、`context.colorScheme`、`context.textTheme` 分別與同一 `context` 的 `Theme.of(context)`、`.colorScheme`、`.textTheme` 為同一物件（`identical`）。
3. 受影響檔案的 diff 只包含 `Theme.of(context)` 的替換、import 新增，以及 `dart format` 造成的換行調整，不含其他重構。唯一例外：`lib/flow/filter/view/segment_control_widget.dart` 須刪除 `import 'package:flutter/material.dart';`。該檔同時匯入 `cupertino.dart`，替換後 material 已無獨占用途，保留會被 analyzer 判為 `unnecessary_import`。此例外須列於 PR 說明。
4. `flutter analyze` 無新增 issue。
5. `flutter test` 全數通過，總測試數 = 遷移前數量 + 新增的擴充測試數。
