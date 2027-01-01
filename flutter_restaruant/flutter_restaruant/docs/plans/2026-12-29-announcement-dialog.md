# 實作計畫：公告與阻擋改以 Dialog 呈現

> 建立日期：2026-12-29
> 關聯規格：[`docs/features/2026-12-29-announcement-dialog.md`](../features/2026-12-29-announcement-dialog.md)（下稱「規格」，AC 編號沿用規格）
> 實查基線：`main` @ `3d400228`；路徑一律相對 App 目錄
> 狀態：已實作。**2027-01-01 起改為只在主頁以 `showDialog` 顯示**（規格 §2.1 第 5 點），`AnnouncementGate` 已刪除。§1 至 §3、§7、§8 已更新為現在的作法，追加的改動見 §10；§4 至 §6、§9 與附錄是初版的紀錄，僅供參考
> 估值：**S**（3 個程式檔、4 個測試檔、3 份文件）
> 原型驗證：本計畫的所有 diff 都在 repo 外的暫存副本跑過，結果見 §6

---

## 1. 作法總覽

**【核心判斷】** ✅ 值得做。原計畫只換呈現方式；2027-01-01 追加移除關閉紀錄、只在主頁顯示（規格 §2.1 第 4、5 點）。

| 要處理的 | 改動前（全螢幕） | 初版（`AnnouncementGate`，已刪除） | 現在 |
| --- | --- | --- | --- |
| 顯示位置 | Navigator 之上，任何頁面 | 同左 | 主頁以 `showDialog` 開啟 |
| 點擊 | `Visibility`（內含 `Offstage`） | 自行放置 `ModalBarrier(dismissible: false)` | `showDialog(barrierDismissible: false)` |
| 螢幕閱讀器 | 同上 | `ModalBarrier`（內含 `BlockSemantics`） | `showDialog` |
| 鍵盤焦點 | `Visibility`（內含 `ExcludeFocus`） | 直接使用 `ExcludeFocus` | `showDialog` |
| 返回鍵 | Gate 註冊 `PopEntry` | 同左 | `AnnouncementDialog` 的 `PopScope` |
| 換頁後仍顯示 | 不受換頁影響 | 同左 | 主頁重建後由新的主頁顯示 |
| 避免被較晚換頁的動作蓋住 | 不需要，公告在 Navigator 之上 | 同左 | 搜尋：等完定位後若有公告就不打開。側邊選單：點擊當下就換頁，不再延後一幀 |
| 關閉 | 狀態改變後直接移除 | 同左 | `AnnouncementDialog` 在公告消失時 `pop` 自己 |
| 狀態 | sealed：`AnnouncementHidden`／`AnnouncementVisible` | 同左 | 單一 `AnnouncementState`：`announcement`（`null` 表示不顯示）、`isChecking` |
| 橫幅廣告 | `Visibility.of` | `MainBannerSlot` 讀 `AnnouncementBloc` | 同左 |

- **對話框**：用 Material 的 `Dialog`，圓角與底色取預設值，與 App 其他對話框一致。寬度上限 `ThemeSize.size480`。
- **瀏海**：由 `AnnouncementView` 的 `SafeArea` 處理，`showDialog` 設 `useSafeArea: false`。
- **遮罩色**：使用 `showDialog` 的預設值，不另外指定。

---

## 2. 橫幅如何得知公告顯示中（AC-6）

`Visibility.of` 在 `lib/` 只有 `main_banner_slot.dart:40` 使用，唯一用途就是公告，因此連同對應測試一起刪除。

| 作法 | 優點 | 缺點 |
| --- | --- | --- |
| **A. 讀 `AnnouncementBloc?`（採用）** | 直接讀唯一的狀態來源；只改 `MainBannerSlot` 一處；單獨掛載廣告位的測試不必修改 | 找不到 bloc 時不會拋錯，視為沒有公告 |
| B. 讀 `AnnouncementBloc`（不可為 null） | 漏接時立即拋錯 | 原型實測：另有 16 個與公告無關的測試因缺少 bloc 而失敗，分布在 5 個檔案，都要補 provider |
| C. `AnnouncementGate` 另外提供一個 `InheritedWidget` | `main` 不必認識公告的 bloc | 新增一個型別，內容與 bloc 狀態重複 |

**A 的缺點不會在 App 內發生**：`MainPage` 以不可為 null 的方式讀取同一個 bloc，bloc 不存在時一進主頁就會拋錯。另外由掛載真實 App 的測試（T2）鎖住這條接線。

**分層**：`main` 引用 `announcement` 是表現層之間的引用，沒有碰到 Repository。`main_page.dart:14-23` 已引用其他 feature 的 barrel，做法相同。

用 `select` 而不是 `watch`：「重新檢查」期間只有 `isChecking` 改變，橫幅不必重建。

---

## 3. 焦點與返回鍵

焦點完全交給 `showDialog` 的路由處理，專案內沒有相關程式；返回鍵只有 `AnnouncementDialog` 的 `PopScope` 一處。

| 時機 | 發生的事 | 由誰負責 |
| --- | --- | --- |
| 公告出現 | 對話框路由取得焦點（SDK `widgets/routes.dart:1690-1695`），底下的輸入框失去焦點、鍵盤收起 | Flutter |
| 顯示期間按 Tab | 只在對話框路由的焦點範圍內移動（AC-5） | Flutter |
| 按返回鍵或返回手勢（AC-4） | `PopScope(canPop: false)` 攔下，改送出 `AnnouncementDismissed`。公告由 bloc 移除後關閉；阻擋時 bloc 忽略這個事件，對話框留著 | `AnnouncementDialog`、`AnnouncementBloc` |
| 顯示期間換頁（AC-3） | 點推播會清掉舊主頁與對話框，新的主頁在 `initState` 後重新顯示，新的對話框取得焦點。換頁動畫期間新舊主頁並存，舊主頁以 `isActive` 排除，不會多開一個 | `MainPage` |
| 公告關閉（AC-7） | 對話框 `pop` 自己，焦點回到底下頁面原本的輸入框，鍵盤重新出現，輸入內容保留 | Flutter |

- **關閉前要確認 `isCurrent`**：重新檢查途中點推播時，換頁動畫期間新舊對話框並存。此時若解除公告，兩個都會收到通知，只有最上層的可以 `pop`，否則會多關掉一頁。
- **測試**：焦點與鍵盤由「在其他頁打字時出現」驗證，返回鍵由公告、阻擋各一個案例驗證，`isActive` 與 `isCurrent` 由兩個「點推播、換頁動畫未完」的案例驗證，都在 `main_page_announcement_test.dart`。Tab 的範圍與返回手勢是框架行為，沒有另外測試。

初版的 `AnnouncementGate` 掛在 Navigator 之上，必須自行以 `ExcludeFocus` 排除焦點、註冊返回鍵、在關閉後復原焦點；這些程式已隨 Gate 一起刪除。

---

## 4. 任務

| 任務 | 內容 | 相依 | AC |
| --- | --- | --- | --- |
| T1 | 公告與阻擋改成 Dialog | 無 | 1–5、7–10 |
| T2 | 橫幅改讀 `AnnouncementBloc` | T1 | 6、11 |
| T3 | 文件同步 | T1、T2 的結果 | — |

依序執行，不並行：T2 的測試要在 T1 之後才會以正確的原因失敗，T3 要描述最後的結果。T1 單獨完成時橫幅會暫時在遮罩後面放送，因此 **T1 與 T2 必須在同一個 PR**。

每個任務完成後以 `gen-commit` skill 提交。

### T1：公告與阻擋改成 Dialog

**檔案**：`lib/flow/announcement/view/announcement_view.dart`、`lib/flow/announcement/view/announcement_gate.dart`、`test/flow/announcement/announcement_view_test.dart`、`test/flow/announcement/announcement_gate_test.dart`

1. 套用附錄 A.1、A.2 的測試 diff。
2. 執行 `flutter test test/flow/announcement`，預期 **6 個失敗**：清空堆疊（公告、阻擋）、置中對話框（公告、阻擋）、短文字、長文字。
3. 修改 `announcement_view.dart`：

```diff
--- a/lib/flow/announcement/view/announcement_view.dart
+++ b/lib/flow/announcement/view/announcement_view.dart
@@ -11,7 +11,7 @@
 import '../bloc/announcement_event.dart';
 import '../bloc/announcement_state.dart';
 
-/// 公告與阻擋共用的全螢幕版面。
+/// 公告與阻擋共用的對話框；遮罩由 `AnnouncementGate` 提供。
 ///
 /// 掛在 Navigator 之上，祖先沒有 `Overlay`：不可使用 tooltip、`SelectableText`、
 /// `TextField`、下拉選單、`showDialog` 或 `Navigator.of`。
@@ -27,33 +27,24 @@
   Widget build(BuildContext context) {
     return FocusScope(
       autofocus: true,
-      child: Material(
-        color: context.colorScheme.surface,
-        child: Semantics(
-          scopesRoute: true,
-          explicitChildNodes: true,
-          child: SafeArea(
-            child: Center(
-              child: ConstrainedBox(
-                constraints: const BoxConstraints(maxWidth: ThemeSize.size480),
-                child: Padding(
-                  padding: const EdgeInsets.all(ThemeSize.space16),
-                  child: Column(
-                    crossAxisAlignment: CrossAxisAlignment.stretch,
-                    children: [
-                      Expanded(
-                        child: _AnnouncementMessage(
-                          text: state.announcement.text,
-                        ),
-                      ),
-                      const SizedBox(height: ThemeSize.space16),
-                      _AnnouncementActions(
-                        state: state,
-                        onLaunchUri: onLaunchUri,
-                      ),
-                    ],
+      child: Semantics(
+        scopesRoute: true,
+        explicitChildNodes: true,
+        child: SafeArea(
+          child: Dialog(
+            constraints: const BoxConstraints(maxWidth: ThemeSize.size480),
+            child: Padding(
+              padding: const EdgeInsets.all(ThemeSize.space16),
+              child: Column(
+                mainAxisSize: MainAxisSize.min,
+                crossAxisAlignment: CrossAxisAlignment.stretch,
+                children: [
+                  Flexible(
+                    child: _AnnouncementMessage(text: state.announcement.text),
                   ),
-                ),
+                  const SizedBox(height: ThemeSize.space16),
+                  _AnnouncementActions(state: state, onLaunchUri: onLaunchUri),
+                ],
               ),
             ),
           ),
```

4. 修改 `announcement_gate.dart`：

```diff
--- a/lib/flow/announcement/view/announcement_gate.dart
+++ b/lib/flow/announcement/view/announcement_gate.dart
@@ -2,12 +2,13 @@
 import 'package:flutter_bloc/flutter_bloc.dart';
 
 import '../../../features/foundation/extension/extension_barrel.dart';
+import '../../../features/foundation/style/style_barrel.dart';
 import '../bloc/announcement_bloc.dart';
 import '../bloc/announcement_event.dart';
 import '../bloc/announcement_state.dart';
 import 'announcement_view.dart';
 
-/// 有公告時蓋住整個 Navigator，並接管返回鍵與鍵盤焦點。
+/// 有公告時以遮罩與對話框蓋在 Navigator 上，並接管返回鍵與鍵盤焦點。
 ///
 /// 掛在 Navigator 之上，換頁與清空堆疊都不會移除公告；
 /// 沒有公告時不攔截任何事件，底下頁面的行為不變。
@@ -98,17 +99,19 @@
         builder: (context, state) => Stack(
           fit: StackFit.expand,
           children: [
-            // 不可改用 Offstage：它不擋焦點，底下的廣告也讀不到 Visibility.of。
-            Visibility(
-              visible: state is AnnouncementHidden,
-              maintainState: true,
-              maintainAnimation: true,
+            // ModalBarrier 只擋點擊與螢幕閱讀器，鍵盤焦點要另外排除。
+            ExcludeFocus(
+              excluding: state is AnnouncementVisible,
               child: widget.child,
             ),
-            switch (state) {
-              AnnouncementHidden() => const SizedBox.shrink(),
-              AnnouncementVisible() => AnnouncementView(state: state),
-            },
+            if (state is AnnouncementVisible) ...[
+              // 與 showDialog 的預設遮罩同色。
+              const ModalBarrier(
+                dismissible: false,
+                color: ThemeColor.color8a000000,
+              ),
+              AnnouncementView(state: state),
+            ],
           ],
         ),
       ),
```

5. 執行 `flutter test test/flow/announcement`，預期全數通過。
6. 執行 `flutter analyze .` 與 `flutter test`，預期零 issue、**1021** 個測試全數通過（基線 1014）。

### T2：橫幅改讀 `AnnouncementBloc`

**檔案**：`lib/flow/main/view/main_banner_slot.dart`、`test/flow/main/view/main_banner_slot_test.dart`、`test/app_announcement_test.dart`

1. 套用附錄 A.3、A.4 的測試 diff。
2. 執行 `flutter test test/app_announcement_test.dart test/flow/main/view/main_banner_slot_test.dart`，預期 **2 個失敗**：`公告／阻擋顯示期間移除主頁橫幅並保留空白，消失後恢復`。
3. 修改 `main_banner_slot.dart`：

```diff
--- a/lib/flow/main/view/main_banner_slot.dart
+++ b/lib/flow/main/view/main_banner_slot.dart
@@ -4,6 +4,7 @@
 import '../../../app/di/di_barrel.dart';
 import '../../../features/component/component_barrel.dart';
 import '../../../features/foundation/style/style_barrel.dart';
+import '../../announcement/announcement_barrel.dart';
 import '../bloc/bloc_barrel.dart';
 import 'main_content_tracker.dart';
 
@@ -11,8 +12,7 @@
 ///
 /// 畫面有餐廳列表或地圖時顯示 [BannerAD]；載入中、錯誤頁、空列表時
 /// 不建立廣告，只保留同樣 50dp 高的空白，內容出現時版面不會跳動。
-/// 整頁被全螢幕畫面蓋住（[Visibility.of] 為 false）時同樣移除廣告，
-/// 不在看不見的地方放送。
+/// 公告或阻擋顯示期間同樣移除廣告，不在遮罩後面放送。
 class MainBannerSlot extends StatefulWidget {
   static const Key placeholderKey = Key('main_banner_placeholder');
 
@@ -37,13 +37,16 @@
 
   @override
   Widget build(BuildContext context) {
-    final isVisible = Visibility.of(context);
+    // 可為 null：測試單獨掛載主頁時祖先沒有這個 bloc，視為沒有公告。
+    final isAnnouncing = context.select<AnnouncementBloc?, bool>(
+      (bloc) => bloc?.state is AnnouncementVisible,
+    );
     return SafeArea(
       top: false,
       child: BlocConsumer<MainBloc, MainState>(
         listener: (context, state) => widget.contentTracker.update(state),
         builder: (context, state) =>
-            isVisible && widget.contentTracker.hasContent(state)
+            !isAnnouncing && widget.contentTracker.hasContent(state)
             ? BannerAD(adState: getIt<BannerADState>())
             : const SizedBox(
                 key: MainBannerSlot.placeholderKey,
```

4. 重跑步驟 2 的指令，預期全數通過。
5. 執行 `flutter analyze .` 與 `flutter test`，預期零 issue、**1022** 個測試全數通過。

### T3：文件同步

1. `docs/architecture/data-flow.md:69`，把「Navigator（公告時隱藏）」一行換成兩行：

```text
       │                │                       ├─ Navigator（公告時排除焦點） │
       │                │                       ├─ ModalBarrier（公告時）      │
```

2. `docs/architecture/file-reference.md`，只改說明欄的下列文字：

| 行 | 原文 | 改為 |
| --- | --- | --- |
| 145 | 整頁被公告／阻擋畫面蓋住（`Visibility.of` 為 false）時同樣移除廣告 | 公告／阻擋顯示期間（讀 `AnnouncementBloc`）同樣移除廣告 |
| 206 | 公告與阻擋共用的全螢幕版面：標題與文字可捲動 | 公告與阻擋共用的 `Dialog`（寬度上限 480，高度隨內容）：標題與文字可捲動 |
| 207 | 有公告時以 `Visibility` 蓋住底下頁面（保留狀態） | 有公告時以 `ModalBarrier` 擋住底下頁面的點擊與螢幕閱讀器、以 `ExcludeFocus` 擋住鍵盤焦點（底下頁面仍看得到） |

3. `docs/features/2026-12-26-e-10-2-min-version-announcement.md`，在開頭清單的「發布順序」之後加一行：

```markdown
- **呈現方式更新（2026-12-29）**：公告與阻擋改以 Dialog 呈現，以 [`2026-12-29-announcement-dialog.md`](2026-12-29-announcement-dialog.md) 為準；其餘規則不變
```

4. 驗證：`rtk proxy grep -rnE --include='*.md' --include='*.dart' '公告時隱藏|Visibility' docs/architecture lib`，預期沒有任何結果。

規格 §6 列出的程式碼註解已在 T1、T2 更新；原計畫是歷史紀錄，不改。

---

## 5. 測試對照

### 5.1 新增與改寫

「拿掉後失敗」一欄是原型實際移除該段實作後的結果。

| 測試 | 動作 | AC | 拿掉後失敗的實作 |
| --- | --- | --- | --- |
| gate：置中對話框加半透明遮罩，底下看得到；點遮罩不關閉，也點不到底下（公告、阻擋） | 新增 2 | 1、2 | `ModalBarrier`、`dismissible: false`、遮罩色 |
| gate：清空堆疊，公告／阻擋仍在，焦點也留在公告 | 改寫 2 | 3、5 | `ExcludeFocus` |
| view：短文字高度隨內容縮小，寬螢幕上寬度為 480 | 新增 1 | 9 | `Flexible`（換成 `Expanded`）、`maxWidth` |
| view：長文字不被瀏海與系統列遮住 | 新增 1 | 10 | `SafeArea` |
| view：兩種小螢幕、字級 2 倍、長文字 | 增加英文介面，4 → 8 | 8 | `Flexible`（文字區無法縮小） |
| app：公告／阻擋顯示期間移除主頁橫幅並保留空白，消失後恢復 | 新增 2 | 6 | `!isAnnouncing` |
| app：開啟商店失敗時看得到提示 | 加一個螢幕閱讀器斷言 | 11 | 見下方說明 |
| gate：`Visibility.of` 為 false | 刪除 1 | — | — |
| slot：被全螢幕畫面蓋住時移除橫幅 | 刪除 1，連同 `visible` 參數 | — | — |

有兩項不是「先紅後綠」：

- **英文小螢幕的 4 個案例**：舊版面也會通過，用途是防止新版面溢出；拿掉 `Flexible` 會失敗。
- **AC-11 的螢幕閱讀器斷言**：由掛載位置決定（提示在根 `Scaffold`，疊在公告之上），沒有對應的單段實作可以移除。

### 5.2 既有測試已涵蓋，不需新增

| AC | 既有測試 |
| --- | --- |
| 3 | 顯示期間底下頁面自行 pop，公告仍在 |
| 4 | 「返回鍵（Android）」與「系統返回開關」兩組 |
| 5 | 底下按鈕點不到、語意樹找不到底下內容、Tab 只在公告內移動；標題的 `namesRoute` 與 `header` |
| 7 | 鍵盤開著時顯示公告（鍵盤收起、輸入保留、焦點回到輸入框）；關閉後按 Tab 可回到頁面 |
| 11 | 開啟商店失敗的提示可點擊、畫面維持 |

---

## 6. 原型結果

| 項目 | 結果 |
| --- | --- |
| 基線 `flutter test` | 1014 通過 |
| 只完成 T1 | 1021 通過 |
| 完成 T1、T2 | 1022 通過；`flutter analyze` 零 issue |
| 新測試搭配原始程式 | 8 個失敗，與 T1（6）、T2（2）的預期一致 |
| 逐一移除 §5.1 的實作 | 每一項都有對應測試失敗 |
| 從本文件取出 diff，依 T1、T2 順序套到乾淨副本 | 全部套用成功，各步驟的失敗數與通過數和 §4 相同 |

**沒有驗證**：任何實機行為，包含原生地圖的觸控、真實 AdMob 橫幅與實際觀感。

---

## 7. 合併前的實機驗證（使用者執行）

Console 的參數與條件設定沿用原計畫 §9.3，使用只符合測試 build 的條件。

1. **AC-12（Android、iOS，debug build）**：冷啟動後立刻切到地圖模式，等公告出現。在遮罩上點擊、拖曳、雙指縮放，地圖不動；畫面上沒有橫幅。關閉公告後橫幅重新出現，地圖可正常操作。要用 debug build，因為它每次啟動都重新抓取；release 在 12 小時內會直接用上次的值，公告會在切到地圖前就出現。來不及切換時，把網路調慢再試。
2. **外觀**：公告與阻擋各看一次，直向與橫向都不被瀏海或系統列遮住。停在登入頁時不應出現公告，進主頁後才出現。另在橫向、從主頁打開可輸入的頁面並開著鍵盤時，等公告出現一次：鍵盤收起，對話框位置不變，也不溢出。
3. **原規格 AC-20（Android、iOS，release build）**：公告 → 關閉 → 同一次啟動不再出現，重開後再次出現；改為阻擋 → 等滿 12 小時或清除 App 資料（iOS 刪除重裝）後重開，才會被擋（release 在 12 小時內沿用上次的設定），返回鍵不解除；Console 改回 → 按「重新檢查」解除；其他 build 不受影響。
4. **原規格 AC-21（macOS，Team 簽章版本）**：旗標為 `true` 時只顯示可關閉的公告；點遮罩不關閉。

---

## 8. 風險與回滾

- **破壞性**：沒有更動路由、Remote Config 參數或文案。`AnnouncementRepository` 移除 `markDismissed()`，`AnnouncementState` 改為單一類別，`AnnouncementView` 的參數改為 `announcement` 與 `isChecking`；這些都只在 App 內使用，引用處已全部更新。
- **行為改變**：登入頁不再顯示公告；關閉過的公告在下次冷啟動會再出現；側邊選單的項目改為點擊當下就換頁。
- **已接受的限制**：開啟商店失敗的提示可能暫時蓋住按鈕約 3 秒（規格 §5）。
- **回滾**：還原本 PR 的 merge commit 即可，沒有資料遷移。本機若留有先前的關閉紀錄，不再讀取，也不影響行為。

---

## 9. 執行方式

| 方式 | 適合情況 |
| --- | --- |
| **subagent-driven（建議）** | 同一個 session 依序派發 T1 → T2 → T3，每個任務完成後審查。任務少且有相依，這個方式最直接 |
| parallel session | 另開 session 在 worktree 內依本計畫執行，適合想把實作與目前對話分開時。任務仍須依序 |

---

## 10. 2027-01-01 追加的改動

初版完成後，依使用者意見與 PR #229 的 review 調整：

| Commit | 改動 | 原因 |
| --- | --- | --- |
| `037661c8` | 鍵盤收起時對話框不位移 | 公告出現時鍵盤同時收起，版面會先偏上再往下滑 |
| `199e46dc` | 移除關閉紀錄 | 「相同文字不再顯示」從設定看不出來 |
| `e57972c9` | 刪除 `AnnouncementGate`，改由主頁以 `showDialog` 顯示 | 每條路徑都會進主頁，不必包住整個 Navigator |
| `30574873` | 公告顯示時不打開搜尋 | 等定位期間出現阻擋，搜尋頁會蓋在上面，重新檢查解除後對話框無法關閉 |
| `1967cd4d` | 側邊選單在點擊當下換頁；對話框維持用 `pop` 關閉，刪除 `buildWhen` | 從來源避免被蓋住，對話框就一定在最上層。`buildWhen` 讓 `Hidden` 分支永遠走不到 |
| `15d1a872` | `AnnouncementState` 改為單一類別 | 只有兩個欄位，比照 `AiFoodieState`，省去型別判斷 |
| `be954ede` | `_showAnnouncement` 不再以迴圈重開對話框 | 只有公告被其他流程 `pop` 關掉時才用得到，實際上幾乎不會發生（規格 §5） |

**測試**：`announcement_gate_test.dart` 已刪除，改由 `test/flow/main/view/main_page_announcement_test.dart` 涵蓋主頁的顯示、換頁、點推播、登出、返回鍵、重新檢查、搜尋與側邊選單。

**結果**：`flutter analyze` 零 issue，`flutter test` 1014 項全數通過。實機驗證（§7）尚未執行。

---

## 附錄 A：測試 diff

### A.1 `announcement_gate_test.dart`（T1）

```diff
--- a/test/flow/announcement/announcement_gate_test.dart
+++ b/test/flow/announcement/announcement_gate_test.dart
@@ -19,7 +19,7 @@
   static const both = [('公告', notice), ('阻擋', blocking)];
 }
 
-/// 底下的頁面：按鈕可換頁、輸入框可輸入，並顯示 [Visibility.of] 的結果。
+/// 底下的頁面：按鈕可換頁、輸入框可輸入。
 class _Page extends StatelessWidget {
   const _Page(this.title);
 
@@ -35,7 +35,6 @@
           child: const Text('下一頁'),
         ),
         const TextField(),
-        Text('visible=${Visibility.of(context)}'),
       ],
     ),
   );
@@ -205,15 +204,22 @@
 
   group('換頁與狀態保留', () {
     for (final (name, announcement) in _Data.both) {
-      testWidgets('顯示期間 pushNamedAndRemoveUntil 清空堆疊，$name仍在', (tester) async {
+      testWidgets('顯示期間 pushNamedAndRemoveUntil 清空堆疊，$name仍在，焦點也留在公告', (
+        tester,
+      ) async {
         await pumpApp(tester);
         await completeCheck(tester, announcement);
+        final scope = FocusScope.of(
+          tester.element(find.text(announcement.text)),
+        );
+        expect(scope.hasFocus, isTrue);
 
         clearStackToMainPage();
         await tester.pumpAndSettle();
 
+        expect(scope.hasFocus, isTrue);
         expect(find.text(announcement.text), findsOneWidget);
-        expect(find.text('主頁', skipOffstage: false), findsOneWidget);
+        expect(find.text('主頁'), findsOneWidget);
         expect(find.text('登入頁', skipOffstage: false), findsNothing);
       });
     }
@@ -246,15 +252,6 @@
       expect(tester.element(find.byType(TextField)), same(field));
       expect(tester.testTextInput.isVisible, isTrue);
     });
-
-    testWidgets('顯示期間底下子樹的 Visibility.of 為 false，關閉後為 true', (tester) async {
-      await pumpApp(tester);
-      await completeCheck(tester, _Data.notice);
-      expect(find.text('visible=false', skipOffstage: false), findsOneWidget);
-
-      await closeNotice(tester);
-      expect(find.text('visible=true'), findsOneWidget);
-    });
   });
 
   group('返回鍵（Android）', () {
@@ -381,6 +378,39 @@
   });
 
   group('隔離與焦點', () {
+    for (final (name, announcement) in _Data.both) {
+      testWidgets('$name：置中對話框加半透明遮罩，底下看得到；點遮罩不關閉，也點不到底下', (tester) async {
+        await pumpApp(tester);
+        final button = tester.getCenter(find.text('下一頁'));
+        await completeCheck(tester, announcement);
+
+        final dialog = tester.getRect(
+          find
+              .descendant(
+                of: find.byType(Dialog),
+                matching: find.byType(Material),
+              )
+              .first,
+        );
+        expect(dialog.center, tester.getCenter(find.byType(AnnouncementView)));
+        expect(
+          find.byWidgetPredicate(
+            (w) => w is ModalBarrier && w.color == Colors.black54,
+          ),
+          findsOneWidget,
+        );
+        expect(find.text('登入頁'), findsOneWidget);
+
+        // 按鈕在對話框之外，點到的是遮罩。
+        expect(dialog.contains(button), isFalse);
+        await tester.tapAt(button);
+        await tester.pumpAndSettle();
+
+        expect(find.byType(AnnouncementView), findsOneWidget);
+        expect(find.text('登入頁'), findsOneWidget);
+      });
+    }
+
     testWidgets('顯示期間底下按鈕點不到，語意樹找不到底下內容，Tab 只在公告內移動', (tester) async {
       await pumpApp(tester);
       final button = find.text('下一頁', skipOffstage: false);
```

### A.2 `announcement_view_test.dart`（T1）

```diff
--- a/test/flow/announcement/announcement_view_test.dart
+++ b/test/flow/announcement/announcement_view_test.dart
@@ -3,6 +3,7 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_restaruant/domain/domain_barrel.dart';
+import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
 import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
 import 'package:flutter_restaruant/generated/l10n.dart';
 import 'package:flutter_restaruant/main.dart' show appRootBuilder;
@@ -172,12 +173,55 @@
     }),
   );
 
-  for (final size in const [Size(320, 480), Size(568, 320)]) {
+  Rect dialogRect(WidgetTester tester) => tester.getRect(
+    find
+        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
+        .first,
+  );
+
+  testWidgets(
+    '短文字：高度隨內容縮小，寬螢幕上寬度為 480',
+    (tester) => withAppRootHandlers(() async {
+      setWindowSize(tester, kExpandedWindow);
+      await pumpView(tester, _Data.notice);
+
+      final dialog = dialogRect(tester);
+      expect(dialog.width, ThemeSize.size480);
+      expect(dialog.height, lessThan(kExpandedWindow.height / 2));
+    }),
+  );
+
+  testWidgets(
+    '長文字：不被瀏海與系統列遮住',
+    (tester) => withAppRootHandlers(() async {
+      setWindowSize(tester, kCompactWindow);
+      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
+      await pumpView(
+        tester,
+        AnnouncementVisible(
+          AnnouncementEntity(text: _Data.longText, isBlocking: false),
+        ),
+      );
+
+      final dialog = dialogRect(tester);
+      expect(dialog.top, greaterThanOrEqualTo(59));
+      expect(dialog.bottom, lessThanOrEqualTo(kCompactWindow.height - 34));
+    }),
+  );
+
+  for (final (size, locale) in const [
+    (Size(320, 480), Locale('zh', 'TW')),
+    (Size(320, 480), Locale('en')),
+    (Size(568, 320), Locale('zh', 'TW')),
+    (Size(568, 320), Locale('en')),
+  ]) {
     for (final isBlocking in const [false, true]) {
       testWidgets(
-        '${size.width.toInt()}×${size.height.toInt()}、字級 2 倍、長文字'
+        '${size.width.toInt()}×${size.height.toInt()}、$locale、字級 2 倍、長文字'
         '（${isBlocking ? '阻擋' : '公告'}）：文字可捲動，所有按鈕可點擊',
         (tester) => withAppRootHandlers(() async {
+          await S.load(locale);
+          addTearDown(() => S.load(const Locale('zh', 'TW')));
           setWindowSize(tester, size);
           tester.platformDispatcher.textScaleFactorTestValue = 2;
           addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
```

### A.3 `main_banner_slot_test.dart`（T2）

```diff
--- a/test/flow/main/view/main_banner_slot_test.dart
+++ b/test/flow/main/view/main_banner_slot_test.dart
@@ -39,30 +39,19 @@
 
   Future<_StateMainBloc> pumpSlot(
     WidgetTester tester,
-    MainState initialState, {
-    ValueNotifier<bool>? visible,
-  }) async {
+    MainState initialState,
+  ) async {
     final bloc = _StateMainBloc(initialState);
     addTearDown(bloc.close);
-    final page = Scaffold(
-      bottomNavigationBar: MainBannerSlot(contentTracker: MainContentTracker()),
-    );
     await tester.pumpWidget(
       MaterialApp(
         home: BlocProvider<MainBloc>.value(
           value: bloc,
-          // page 是同一個實例：切換 visible 時，廣告位只能靠 Visibility.of 的相依重建。
-          child: visible == null
-              ? page
-              : ValueListenableBuilder<bool>(
-                  valueListenable: visible,
-                  builder: (_, isVisible, __) => Visibility(
-                    visible: isVisible,
-                    maintainState: true,
-                    maintainAnimation: true,
-                    child: page,
-                  ),
-                ),
+          child: Scaffold(
+            bottomNavigationBar: MainBannerSlot(
+              contentTracker: MainContentTracker(),
+            ),
+          ),
         ),
       ),
     );
@@ -100,31 +89,6 @@
     expect(find.byType(BannerAD), findsNothing);
   });
 
-  testWidgets('被全螢幕畫面蓋住時移除橫幅，恢復後重新建立', (tester) async {
-    final visible = ValueNotifier(true);
-    addTearDown(visible.dispose);
-    await pumpSlot(
-      tester,
-      const Success(summaryInfos: restaurants),
-      visible: visible,
-    );
-    // 蓋住時整棵子樹是 offstage，連 offstage 一起找才分得出橫幅有沒有移除。
-    final banner = find.byType(BannerAD, skipOffstage: false);
-    expect(banner, findsOneWidget);
-
-    visible.value = false;
-    await tester.pumpAndSettle();
-    expect(banner, findsNothing);
-    expect(
-      find.byKey(MainBannerSlot.placeholderKey, skipOffstage: false),
-      findsOneWidget,
-    );
-
-    visible.value = true;
-    await tester.pumpAndSettle();
-    expect(banner, findsOneWidget);
-  });
-
   testWidgets('載入更多失敗、列表仍在時橫幅保留', (tester) async {
     final bloc = await pumpSlot(
       tester,
```

### A.4 `app_announcement_test.dart`（T2）

```diff
--- a/test/app_announcement_test.dart
+++ b/test/app_announcement_test.dart
@@ -1,20 +1,26 @@
 import 'dart:async';
 
+import 'package:bloc_test/bloc_test.dart';
 import 'package:firebase_remote_config/firebase_remote_config.dart';
 import 'package:flutter/cupertino.dart';
 import 'package:flutter/foundation.dart';
 import 'package:flutter/material.dart';
 import 'package:flutter/services.dart';
+import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
 import 'package:flutter_restaruant/app/di/di_barrel.dart';
 import 'package:flutter_restaruant/data_layer/repositories/repositories_barrel.dart';
 import 'package:flutter_restaruant/domain/domain_barrel.dart';
+import 'package:flutter_restaruant/features/component/component_barrel.dart';
 import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
+import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
+import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
 import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
 import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
 import 'package:flutter_restaruant/generated/l10n.dart';
 import 'package:flutter_restaruant/main.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:google_mobile_ads/google_mobile_ads.dart';
 import 'package:mocktail/mocktail.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
@@ -22,6 +28,9 @@
 
 class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}
 
+class _MockMainBloc extends MockBloc<MainEvent, MainState>
+    implements MainBloc {}
+
 class _Data {
   static const text = '系統維護中';
 }
@@ -147,6 +156,10 @@
           find.text(S.current.announcement_open_store_failed).hitTestable(),
           findsOneWidget,
         );
+        expect(
+          find.semantics.byLabel(S.current.announcement_open_store_failed),
+          findsOne,
+        );
 
         await tester.binding.handlePopRoute();
         await pumpFrames(tester);
@@ -154,6 +167,70 @@
         expect(find.byType(SignInPage), findsOneWidget);
       });
     });
+
+    for (final (name, blocking) in const [('公告', ''), ('阻擋', 'true')]) {
+      testWidgets('$name顯示期間移除主頁橫幅並保留空白，消失後恢復', (tester) async {
+        await runOn(TargetPlatform.android, () async {
+          when(
+            () => rc.getString('announcement_blocking'),
+          ).thenReturn(blocking);
+          final fetch = Completer<bool>();
+          when(() => rc.fetchAndActivate()).thenAnswer((_) => fetch.future);
+          // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
+          getIt.registerSingleton<BannerADState>(
+            BannerADState(Completer<InitializationStatus>().future),
+          );
+          final mainBloc = _MockMainBloc();
+          whenListen(
+            mainBloc,
+            const Stream<MainState>.empty(),
+            initialState: const Success(
+              summaryInfos: [RestaurantEntity(id: '1', name: 'Restaurant')],
+            ),
+          );
+          await pumpApp(tester, TargetPlatform.android);
+          await pumpFrames(tester);
+          unawaited(
+            navigatorKey.currentState?.push(
+              MaterialPageRoute<void>(
+                builder: (_) => BlocProvider<MainBloc>.value(
+                  value: mainBloc,
+                  child: Scaffold(
+                    bottomNavigationBar: MainBannerSlot(
+                      contentTracker: MainContentTracker(),
+                    ),
+                  ),
+                ),
+              ),
+            ),
+          );
+          await pumpFrames(tester);
+          expect(find.byType(BannerAD), findsOneWidget);
+
+          fetch.complete(true);
+          await pumpFrames(tester);
+          expect(find.text(_Data.text), findsOneWidget);
+          expect(find.byType(BannerAD), findsNothing);
+          expect(
+            tester.getSize(find.byKey(MainBannerSlot.placeholderKey)).height,
+            50,
+          );
+
+          // 阻擋不能關閉，改成撤下公告後重新檢查。
+          when(() => rc.getString('announcement_text')).thenReturn('');
+          await tester.tap(
+            find.text(
+              blocking.isEmpty
+                  ? S.current.announcement_close
+                  : S.current.announcement_recheck,
+            ),
+          );
+          await pumpFrames(tester);
+          expect(find.byType(AnnouncementView), findsNothing);
+          expect(find.byType(BannerAD), findsOneWidget);
+        });
+      });
+    }
   });
 
   testWidgets('Firebase 未初始化時不顯示任何畫面、不拋錯', (tester) async {
```
