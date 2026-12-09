# 實作計畫：UI-9.3 響應式版面（寬螢幕雙欄、NavigationRail、Sheet → Dialog）

> 項目編號：**UI-9.3**
> 建立日期：2026-12-07（計畫撰寫於 2026-12-08）
> 關聯規格：`docs/features/2026-12-07-ui-9-3-responsive-layout.md`（以 §9 決議紀錄為最終準則）
> 執行環境：`fvm` Flutter 3.47.1（本文所有 SDK 行為以 `~/fvm/versions/3.47.1` 原始碼實查）
> 預估任務總數：20（A 2、B 6、C 2、D1 4、D2 6）
> 修訂：2026-12-08 依 plan-verifier 初審（REVISE 第 1 次）修正 H1、H2、M1–M3、L1–L7，並補 AC-11 圓角、AC-6 右欄往下導覽的測試
> 狀態：等待確認 (Pending Confirmation)

---

## 0. 核心判斷

- **值得做**：macOS 寬視窗的雙欄、常駐導覽、置中面板都是真實痛點；只要把「斷點」與「呈現形式」各收斂成一個判定點，改動面就能壓在「expanded 分支」內，< 840 的路徑逐行不變。
- **關鍵洞察**
  - **資料結構**：本功能只新增兩份狀態。一是「視窗寬是否 ≥ 840」，由 `MediaQuery.sizeOf` 推導，不存。二是「各宿主頁的右欄選取」，存在宿主 `State`。其餘都是既有資料。
  - **可消滅的複雜度**：
    - 四頁的雙欄不寫四套 if/else，共用一個 `MasterDetailLayout`，把宿主「原本的整個 Scaffold」當左欄。FAB、`bottomNavigationBar`、Banner 會自動被限縮在左欄，R-7 不需要逐頁特判。
    - 7 個 sheet 共用一個 `showAdaptiveSheet`。sheet 內部要分流時，從「所在 route 是不是 `DialogRoute`」判斷，不另傳旗標。
  - **最大破壞風險**：
    - 內嵌詳情誤讀宿主 route 的參數（FCM 冷啟動）。
    - AppBar 自動補上返回鍵，按下會 pop 掉宿主頁。
    - 右欄詳情的收藏狀態過期：詳情只從傳入的 entity 讀 `favor`，宿主的選取若不跟著更新，縮窄再拉寬後愛心會回到舊值，再按一次會寫入反方向（§1.1 (3)）。
    - 三者都有專門的測試案例守住。
  - **不是風險**：並排兩欄不會各出現一次 SnackBar。`appRootBuilder`（`main.dart:138–150`）已在 Navigator 外包了 `ScaffoldMessenger` 與透明的 root `Scaffold`，route 內所有 Scaffold 都是巢狀，SnackBar 只在視窗底部出現一次（§1.4）。

---

## 1. 架構設計與核心決策

### 1.1 先定資料結構

#### (1) 斷點判定的唯一來源

```dart
// lib/features/foundation/extension/window_size_extension.dart
const double kExpandedWidthBreakpoint = 840;

extension WindowSizeExtension on BuildContext {
  bool get isExpandedWidth =>
      MediaQuery.sizeOf(this).width >= kExpandedWidthBreakpoint;
}
```

- 只看視窗寬度，不分平台、不看高度（§9 決議 1）。`MediaQuery.sizeOf` 只訂閱 size 這個 aspect。
- 呼叫點只有 5 類：`showAdaptiveSheet`、`RestaurantInfoCell` 導航選單、`MainPage`、`MasterDetailLayout`、四個宿主頁的點擊分流。
- **不建** compact／medium／expanded 三值 enum。規格 §8 明定只區分 < 840 與 ≥ 840，第三個值永遠不會被讀到。
- **緊急回滾開關**：把常數改成 `double.infinity`，所有 expanded 分支一次失效，回到現狀（見 §6）。

#### (2) 面板呈現形式的唯一來源

```dart
// lib/features/component/adaptive_sheet.dart
extension AdaptiveSheetContext on BuildContext {
  // shortcut: 依賴 showDialog 產生 DialogRoute；啟用 windowing 時需改用 InheritedWidget 標記
  bool get isInDialog => ModalRoute.of(this) is DialogRoute;
}
```

- 呈現形式只在 `showAdaptiveSheet` 開啟的那一刻決定一次（AC-11「依開啟當下」）。之後 sheet 內部要分流（拖曳把手、`DraggableScrollableSheet`、捲動包裝）時，一律問「我所在的 route 是不是 `DialogRoute`」。
- 好處：
  - 不需要在 widget 建構式傳旗標，旗標也不可能與實際 route 不一致。
  - 開啟後即使視窗縮放跨越斷點，route 型別不變，呈現形式自然維持（AC-11 跨斷點條款）。
  - 既有測試直接 pump sheet widget 時，所在 route 是 `MaterialPageRoute`，自動走原本的 sheet 版面。

#### (3) 雙欄選取狀態：擁有者、保留方式、失效規則

| 宿主 | 欄位（宿主 `State`） | 型別 | 點擊分流位置 | 清除與更新規則 |
| :--- | :--- | :--- | :--- | :--- |
| `MainPage` | `_selectedRestaurant` | `RestaurantEntity?` | `RestaurantInfoListWidget.onSelect`（可空 callback） | 不清除（Reset／篩選不清除）；右欄收藏切換成功時，改存回傳的新 entity |
| `FavorPage` | `_selected` | `RestaurantEntity?` | `_openDetail` 開頭一行 guard | 不清除（AC-8：取消收藏後左欄移除、右欄保留）；右欄收藏切換成功時，改存回傳的新 entity |
| `NotesFeedPage` | `_selected` | `UgcNoteEntity?` | `NoteMasonryCard.onTap`（可空 callback） | 不清除（詳情只展示 entity 本身） |
| `FoodMapsPage` | `_selected` | `FoodMapEntity?` | `_openDetail` 開頭一行 guard | `FoodMapsLoaded` 中找不到該 id 即清除（刪除、退出、遠端移除；AC-10）；詳情以 id 重新載入，不需更新 |

- **擁有者是宿主 `State`（`setState`），不是 BLoC。**依 `flutter-styles.md`「BLoC vs setState 硬性邊界」，判斷依據是「這份狀態是否來自資料層」。選取只是 UI 指向哪一筆，不做 I/O，也不跨頁共享。規格 §5.2 也禁止改動任何 BLoC 的事件與狀態。
- **縮窄、拉寬時的保留**：
  - 選取存在宿主 `State`。宿主頁不會因斷點而重建，選取自然保留。
  - 縮窄時，`MasterDetailLayout` 不建右欄，右欄子樹（含 BLoC、影片 controller）隨之 dispose。拉寬時用同一個選取重建右欄，並重新載入（§1.3 定案 4）。
  - 左欄以 `GlobalKey` 掛載，跨斷點時沿用同一個 element，清單捲動位置與 `MainPageContentWidget._summaryInfos` 這類本地快取都不會重建。`MainPage` 的 `Scaffold` 本來就有 `_scaffoldKey`。
- **收藏切換後必須更新選取**（修正前一版「詳情自行以 id 載入，所以不失效」的錯誤前提）：
  - `RestaurantDetailPage` 只在 `didChangeDependencies` 讀一次傳入的 entity（`restaurant_detail_page.dart:35–39`），之後收到 `ToggleFavorSuccess` 只更新自己 State 裡的副本（`:155–158`）。
  - `FetchDetailInfo` 只帶 id，載入結果不含 `favor`（`restaurant_detail_bloc.dart:19–41`）。愛心狀態完全來自傳入的 entity，切換方向是 `!summaryInfo.favor`（`favor_data_source.dart:114`）。
  - 所以拉寬恢復右欄時，若宿主的選取仍是舊 entity，愛心會顯示舊狀態，再按一次會寫入反方向。
  - 作法：`RestaurantDetailPage.embedded` 的 `onFavorChanged` 改為 `ValueChanged<RestaurantEntity>`，交出 `ToggleFavorSuccess.summaryInfo`，宿主 `setState(() => _selected = updated)`。id 不變，key 也不變，右欄的 BLoC 與 State 都沿用，不會重新載入。
  - 主頁的 A → B → A 仍有既有限制：選回 A 時，選取取自左欄清單，而清單本身沒有隨收藏切換更新。現行 compact 從清單再次進入同一間店也是如此，列入 §7.2，不在本次處理。
- **只有 expanded 的點擊會寫入選取。**compact 的點擊仍然 push，不改動選取，路徑逐行不變。
- **不做**泛型 `MasterDetailController<T>`：四頁的項目型別、失效規則、點擊分流位置都不同，抽象出來只會多一層間接。

#### (4) 內嵌詳情：身分、生命週期與通知

三個詳情頁都新增「內嵌入口」，原本的無參數建構式與 route 路徑完全不動：

| 詳情頁 | 內嵌入口 | 內嵌時的資料來源 | BLoC | key（換選取即整棵重建） | 通知宿主 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `RestaurantDetailPage` | `static Widget embedded({required RestaurantEntity summaryInfo, ValueChanged<RestaurantEntity>? onFavorChanged})` | 私有欄位 `_embeddedSummary`（建構式參數） | `BlocProvider(create: RestaurantDetailBloc.fromGetIt())` | `ValueKey('restaurant_detail_<id>')` | `BlocListener` 收到 `ToggleFavorSuccess` 時交出新的 `summaryInfo` |
| `FoodMapDetailPage` | `static Widget embedded({required FoodMapEntity map, VoidCallback? onChanged})` | 私有欄位 `_embeddedMap` | `BlocProvider(create: FoodMapDetailBloc.fromGetIt())` | `ValueKey('food_map_detail_<id>')` | `BlocListener` 監聽「Loaded → Loaded 且 `map` 改變」 |
| `NoteDetailPage` | 具名建構式 `NoteDetailPage.embedded({required UgcNoteEntity note})` | 沿用既有 `initialNote`（AC-9） | 無 | `ValueKey('note_detail_<id>')` | 不需要 |

- **ModalRoute**：
  - 讀參數一律寫成 `widget._embeddedX ?? <原 ModalRoute 讀法>`。內嵌時 `??` 短路，永遠不碰宿主 route。FCM 冷啟動時宿主 `MainPage` route 帶著推播那間店的 `Tuple2`，內嵌詳情不會誤讀（R-1）。
  - `NoteDetailPage` 原本就是 `initialNote ?? args`，不需要改。
- **返回鍵**：內嵌時 `leading: null`，並設 `automaticallyImplyLeading: false`。若只拿掉 `leading`，`AppBar` 會在可 pop 的宿主 route（收藏、筆記、美食地圖都是被 push 的頁）上自動補一個 `BackButton`，按下就把宿主頁 pop 掉。
- **BLoC 建立點**：新增 `RestaurantDetailBloc.fromGetIt()` 與 `FoodMapDetailBloc.fromGetIt()`，沿用專案 `FoodCrawlBloc.fromGetIt` 的慣例。`routesTable` 與內嵌入口都改呼叫這兩個工廠，DI 參數只有一處（R-4）。
- **插頁廣告（R-13 定案）**：內嵌時不載入插頁，也不扣 `AdCounterManager` 計數。整頁 push 的詳情維持「每 3 次一次」。雙欄下不另設計次時機，見 §1.3 定案 3。
- **通知管道**：
  - 回呼掛在 `embedded()` 包出的 `BlocListener` 上，詳情頁本體不新增任何 callback 欄位。
  - `FoodMapsBloc` 的 `RefreshFoodMaps` 不會先 emit Loading（`food_maps_bloc.dart:63–98` 實查），左欄刷新不會閃爍。

### 1.2 關鍵設計取捨

| # | 決策 | 考量方案 | 採用與理由 |
| :---: | :--- | :--- | :--- |
| 1 | 斷點判定形態 | A. 三值 enum `WindowSizeClass`<br>B. `BuildContext.isExpandedWidth` 加一個常數<br>C. 各處自行 `LayoutBuilder` | **B**。只有一種分流（≥ 840），enum 會多出永遠不用的分支。C 量的是父層寬度而非視窗寬度，違反 §3「版面骨架只看視窗寬度」，而且會散成多份門檻。 |
| 2 | 雙欄骨架 | A. 四頁各寫 `if (expanded) Row(...)`<br>B. 共用 `MasterDetailLayout(master: 宿主整個 Scaffold, detail:)`<br>C. 共用骨架，但 master 只放宿主的 body | **B**。A 是四套特殊情況。C 必須逐頁搬移 FAB、`bottomNavigationBar`、Banner，才能避免它們壓到右欄（R-7）。B 讓宿主原本的 Scaffold 原封不動當左欄，這些元件自動落在左欄；compact 時直接回傳同一個 Scaffold，零差異。 |
| 3 | 雙欄下的 SnackBar | A. 不另處理，沿用 `appRootBuilder` 的 root Scaffold<br>B. expanded 時在 Row 外再包一層 root `Scaffold` | **A**。`appRootBuilder`（`main.dart:128`、`:138–150`）已在 Navigator 外包了 `ScaffoldMessenger` 與透明的 root `Scaffold`。`ScaffoldMessenger` 只在「沒有已註冊 Scaffold 祖先」的 Scaffold 顯示 SnackBar（`material/scaffold.dart:231–245`），所以 route 內的 Scaffold，包括並排的左右兩欄，全都是巢狀，SnackBar 只在 root，也就是整個視窗底部出現一次，正好符合 R-11。B 多包的那層沒有作用。佔位畫面需要的底色與文字樣式，改由只包住佔位畫面的 `Material` 提供。（前一版以為兩欄都是 root、會出現兩條，是漏看了 `appRootBuilder`。） |
| 4 | Sheet → Dialog 的分流 | A. 每個 `show()` 各自 if/else<br>B. 共用 `showAdaptiveSheet`，sheet 內部以 `isInDialog`（route 型別）分流<br>C. 共用 helper，並在 widget 建構式加 `asDialog` 旗標 | **B**。A 是 6 份重複。C 改動 widget 建構式，旗標也可能與實際 route 不一致。B 的 helper 在 compact 分支與原呼叫逐參數相同（6 處都是 `isScrollControlled: true`，其餘 `useSafeArea`／`backgroundColor`／`shape` 原樣傳遞）。 |
| 5 | Dialog 高度 | A. 統一由 helper 包一層固定高度<br>B. 依各 sheet 原本的高度策略決定 | **B**。實查 `Dialog`（`material/dialog.dart:262–330`）給子樹的是鬆約束；`showDialog` 預設 `useSafeArea: true`，所以 maxHeight 為「視窗高 − 上下安全區 − 48 − 鍵盤」：<br>- #2、#6 原本的 `FractionallySizedBox(0.88)` 在 Dialog 內可直接運作，高度為 0.88 × maxHeight，不超過視窗高 × 0.88。<br>- #3、#5 本來就有 `SingleChildScrollView`。<br>- 需要改的只剩兩處：#1 的 `DraggableScrollableSheet` 改成 `SizedBox(height: 視窗高 × 0.88)`，由 Dialog 約束自動截短，可用高度低於 280 時整個面板改為可捲動（B4）；#4 在 Dialog 內補上捲動。 |
| 6 | #7 導航選單的替代元件 | A. 同一個 `CupertinoActionSheet`，改由 `showDialog` 置中，外加 `maxWidth: 640`<br>B. 改寫成 Material `SimpleDialog`<br>C. 改寫成 `CupertinoAlertDialog` | **A**。選項、文案、`Navigator.pop` 對象與 URL 邏輯都不必改，也沒有重複程式碼。B、C 都要複製 3 個 action（或先抽出方法），約多 30 行，換來的只是外觀差異。`CupertinoActionSheet` 的寬度取自 MediaQuery（`cupertino/dialog.dart:1331`），會被外層 `ConstrainedBox` 截到 ≤ 640。（外觀偏好列入 §7 待確認） |
| 7 | 詳情頁的內嵌入口形態 | A. 公開可選建構式參數 `summaryInfo`<br>B. 公開 `bool embedded` 加資料參數<br>C. 公開 `static embedded()`，內部呼叫私有具名建構式，並由 `embedded()` 負責 key、BLoC 與通知 | **C**。A 把「資料來源」與「呈現模式」混成一個欄位，日後 A-9.4 改用建構式傳參時會誤判。B 可以組出「embedded 為 true 但沒有資料」這種非法狀態。C 讓非法組合無法建構，宿主也不可能忘記加 key 或建 BLoC。`NoteDetailPage` 沒有 BLoC，所以用具名建構式即可。 |
| 8 | 選取狀態擁有者 | A. 宿主 `State`<br>B. 擴充宿主 BLoC | **A**。理由見 §1.1 (3)。B 違反 §5.2「不改任何 BLoC 事件、狀態」。 |
| 9 | Rail 位置 | A. Rail 放在宿主 Scaffold body 內（AppBar 橫跨 Rail）<br>B. Rail 放在 Scaffold 外，全高 | **B**。雙欄時左欄寬度固定 360，若 Rail 在 Scaffold 內，就得把 Rail 寬度加進左欄寬度，`MasterDetailLayout` 必須知道 Rail 的存在。B 讓 `MasterDetailLayout` 完全不知道 Rail。SDK 實查 `NavigationRail` 自帶 `Material` 與 `SafeArea`（`navigation_rail.dart:547–560`），放在 Scaffold 外仍能正確避開狀態列。 |

### 1.3 STAGE 0b 定案項（規格 §8 遺留 4 項）

1. **清單欄寬度**：固定 `MasterDetailLayout.masterWidth = 360`，不做區間。
   - 360 等於 macOS 最小視窗寬（A-9.6），四個清單元件都已在這個寬度驗證過，瀑布流 2 欄每欄約 165。
   - 840 寬時，非主頁的詳情欄為 840 − 361 = 479。主頁再扣掉 Rail 80 與分隔線 1，詳情欄為 398，不低於手機寬度。
   - Rail 能固定 80，是因為 C1 把 label 寬限制在 64（§1.4）。不限制時，`labelType: all` 的 Rail 會被最寬的 label 撐開：en 的 "favorite stores" 在 macOS 約 120、在 flutter_test 的 FlutterTest 字型約 196，主頁詳情欄會降到約 358／282。前一版的「約 398」沒有算進這一點。
2. **#7 替代元件**：同一個 `CupertinoActionSheet`，以 `showDialog` 置中，寬度不超過 640（§1.2 #6）。
3. **內嵌模式插頁計次**：內嵌詳情不載入插頁、不扣計數。雙欄下不另設替代計次時機，因為任何「點清單就計次」的時機都會落回 R-13 的非預期插頁風險。整頁 push 的入口照舊計次：FCM、搜尋、AI、食記巡禮、筆記摘要、美食地圖內點餐廳，以及 compact／medium 的清單。代價是 expanded 裝置（iPad、大螢幕 Android 橫放）的插頁曝光會下降，列入 §7 讓使用者知情。
4. **恢復右欄時是否保留載入結果**：不保留，重新載入。BLoC 跟著右欄子樹建立與釋放，不需要快取層，也不會出現跨 BLoC 的狀態殘留（AC-6「新詳情以新的 BLoC 從頭載入」）。

### 1.4 實查發現（規格未載明、影響設計）

| 發現 | 出處（SDK 3.47.1） | 對計畫的影響 |
| :--- | :--- | :--- |
| `appRootBuilder` 已在 Navigator 外包 `ScaffoldMessenger` 與透明 root `Scaffold`；`ScaffoldMessenger` 只在沒有已註冊 Scaffold 祖先的 Scaffold 顯示 SnackBar | `lib/main.dart:128`、`:138–150`；`material/scaffold.dart:231–245` | 決策 3：route 內的 Scaffold 全是巢狀，雙欄下 SnackBar 仍只在視窗底部出現一次，`MasterDetailLayout` 不包 Scaffold。SnackBar 測試必須用 `MaterialApp(builder: appRootBuilder)`，否則並排兩欄都會成為 root，測試看到兩條（§4）。（前一版誤判為產品行為，已修正。） |
| `binding.setSurfaceSize` 只改 render 約束，不改 `MediaQuery` | `flutter_test/lib/src/binding.dart:1425–1477` | 斷點測試必須改用 `tester.view.physicalSize` 加 `devicePixelRatio = 1`。新增共用 helper `test/helpers/window_size.dart`。既有測試用 `setSurfaceSize(800, 2000)` 時，MediaQuery 寬度仍是 800，落在 medium，不受影響。 |
| `Dialog` 以 `Align` 包 `ConstrainedBox`，給子樹的是鬆約束；未指定 `constraints` 時為 `minWidth: 280` | `material/dialog.dart:269–299` | 只給 maxWidth 時 Dialog 會縮到內容寬。helper 改傳 `BoxConstraints.tightFor(width: 640)`，固定 640（expanded 最窄 840，扣掉 inset 80 仍有 760）。 |
| `NavigationRail` 自帶 `Material`、`SafeArea`，`scrollable: true` 時以 `SingleChildScrollView` 包住項目 | `material/navigation_rail.dart:543–560` | 決策 9。R-8 只要設 `scrollable: true`。 |
| AppBar 的 `leading` 為 null 時，會依 route 是否可 pop 自動補 `BackButton` | `AppBar.automaticallyImplyLeading` | 內嵌時必須同時設 `automaticallyImplyLeading: false`（§1.1 (4)）。 |
| `showDialog` 預設 `useSafeArea: true`，Dialog 外層再扣上下安全區 | `material/dialog.dart:1628`、`:1845–1846` | Dialog 可用高度 = 視窗高 − 安全區 − 48 − 鍵盤。915×412、狀態列 24、鍵盤 200 時只剩 140，B4 為此加最小高度與整體捲動。 |
| `NavigationRail` 在 `labelType: all` 時，每個項目寬為 `max(minWidth 80, label 寬 + 16)` | `material/navigation_rail.dart:893–933` | 不限制 label 時 Rail 寬隨語系與字型變動（en 在 flutter_test 約 196）。C1 把 label 寬限制在 64，Rail 固定 80（§1.3 定案 1）。 |
| 行動平台上 route 提供 `PrimaryScrollController`，沒有指定 controller 的垂直捲動會自動接上 | `widgets/primary_scroll_controller.dart:24`、`:65–72` | 雙欄時左右兩欄會同時接上。右欄以 `PrimaryScrollController.none` 隔開（D2-1）。 |

---

## 2. 檔案異動清單

| 層級 | 動作 | 檔案 | 任務 | 說明 |
| :--- | :--- | :--- | :---: | :--- |
| Foundation | 新增 | `lib/features/foundation/extension/window_size_extension.dart` | A1 | `kExpandedWidthBreakpoint`、`isExpandedWidth` |
| Foundation | 修改 | `lib/features/foundation/extension/extension_barrel.dart` | A1 | 匯出上列檔案 |
| Component | 修改 | `lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart` | A2 | 頁首圖改取容器寬 |
| Component | 修改 | `lib/features/component/cell/restaurant_detail/restaurant_image_cell.dart` | A2 | 縮圖改取容器寬，量測點在 Padding 外 |
| Component | 修改 | `lib/features/component/cell/restaurant_detail/restaurant_detail_skeleton.dart` | A2 | 骨架改取容器寬 |
| Component | 新增 | `lib/features/component/adaptive_sheet.dart` | B1 | `showAdaptiveSheet`、`isInDialog`、`kAdaptiveDialogMaxWidth` |
| Component | 修改 | `lib/features/component/component_barrel.dart` | B1、D2-1 | 匯出 `adaptive_sheet.dart`、`master_detail_layout.dart`（兩任務分屬不同階段，循序進行） |
| Sheet | 修改 | `lib/flow/food_maps/view/add_to_food_map_sheet.dart`、`import_favorites_sheet.dart` | B2 | 改用 helper；#4 在 Dialog 內補捲動 |
| Sheet | 修改 | `lib/flow/notes/view/note_restaurant_summary_sheet.dart`、`lib/flow/menu_vision/view/menu_vision_sheet.dart` | B3 | 改用 helper |
| Sheet | 修改 | `lib/flow/ai_foodie/view/ai_foodie_sheet.dart` | B4 | 改用 helper；新增 `_AdaptiveScrollFrame`；Dialog 內不顯示把手 |
| Sheet | 修改 | `lib/flow/food_crawl/view/food_crawl_sheet.dart` | B5 | 改用 helper；Dialog 內不顯示把手 |
| Component | 修改 | `lib/features/component/cell/restaurant_detail/restaurant_info_cell.dart` | B6 | 導航選單在 expanded 下置中 |
| Main | 修改 | `lib/flow/main/view/drawer_widget.dart` | C1 | 抽出 `MainNavItem` 與頂層函式 `mainNavItems(...)`，作為 Drawer 與 Rail 的唯一項目定義 |
| Main | 新增 | `lib/flow/main/view/main_nav_rail.dart` | C1 | `MainNavRail` |
| Main | 修改 | `lib/flow/main/view/main_page.dart` | C2、D2-2 | Rail、漢堡鍵分流；之後接上雙欄 |
| BLoC | 修改 | `lib/flow/restaurant/bloc/restaurant_detail_bloc.dart`、`lib/flow/food_maps/bloc/food_map_detail_bloc.dart` | D1-1 | 新增 `factory fromGetIt()`（不改事件與狀態） |
| Routes | 修改 | `lib/app/routes/routes_table.dart` | D1-1 | 兩個詳情 route 改呼叫 `fromGetIt()`，route 名稱不變 |
| Detail | 修改 | `lib/flow/restaurant/view/restaurant_detail_page.dart` | D1-2 | 內嵌入口、ModalRoute 短路、返回鍵、插頁 |
| Detail | 修改 | `lib/flow/food_maps/view/food_map_detail_page.dart` | D1-3 | 內嵌入口、ModalRoute 短路、返回鍵、變更通知 |
| Detail | 修改 | `lib/flow/notes/view/note_detail_page.dart` | D1-4 | `NoteDetailPage.embedded` |
| Component | 新增 | `lib/features/component/master_detail_layout.dart` | D2-1 | `MasterDetailLayout` |
| L10n | 修改 | `lib/l10n/intl_zh_TW.arb`、`lib/l10n/intl_en.arb`、`lib/generated/**` | D2-1 | `master_detail_placeholder` |
| Main | 修改 | `lib/flow/main/view/main_page_content_widget.dart`、`restaurant_info_list_widget.dart` | D2-2 | 可空的 `onSelectRestaurant`／`onSelect` |
| Host | 修改 | `lib/flow/favor/view/favor_page.dart` | D2-3 | 雙欄 |
| Host | 修改 | `lib/flow/notes/view/notes_feed_page.dart` | D2-4 | 雙欄；`NoteMasonryCard` 新增可空 `onTap` |
| Host | 修改 | `lib/flow/food_maps/view/food_maps_page.dart` | D2-5 | 雙欄；選取失效清除 |
| Test | 新增 | `test/helpers/window_size.dart`、`test/helpers/app_root.dart` 與各任務的新測試檔 | A1、各任務 | **所有新測試都放新檔，既有測試檔零修改**（§4）；元件測試放 `test/component/` |

**不動**：

- `macos/Runner/MainFlutterWindow.swift`
- `ios/Runner/Info.plist`、`AndroidManifest.xml`
- `splash_page.dart`、`sign_in_page.dart`、`photo_viewer.dart`、`filter_page.dart`、`settings_page.dart`
- `map_widget.dart`、`food_map_map_view.dart`
- 所有 BLoC 的事件與狀態、資料層

---

## 3. 任務拆分與相依

### 3.1 相依圖

```mermaid
flowchart TD
    A1["A1 斷點判定 + 測試 helper"]
    A2["A2 #1–#3 改取容器寬"]
    B1["B1 showAdaptiveSheet"]
    B2["B2 #3 #4 美食地圖 sheet"]
    B3["B3 #5 #6 筆記摘要 / 菜單辨識"]
    B4["B4 #1 AI 美食家"]
    B5["B5 #2 食記巡禮"]
    B6["B6 #7 導航選單"]
    C1["C1 共用導覽項目 + MainNavRail"]
    C2["C2 MainPage 接上 Rail"]
    D11["D1-1 詳情 BLoC 共用工廠"]
    D12["D1-2 RestaurantDetailPage 內嵌"]
    D13["D1-3 FoodMapDetailPage 內嵌"]
    D14["D1-4 NoteDetailPage 內嵌"]
    D21["D2-1 MasterDetailLayout + 佔位文案"]
    D22["D2-2 主頁雙欄"]
    D23["D2-3 收藏雙欄"]
    D24["D2-4 筆記雙欄"]
    D25["D2-5 美食地圖雙欄"]
    D26["D2-6 全量驗證 + 手動走查"]

    A1 --> A2
    A1 --> B1
    A1 --> C2
    B1 --> B2 & B3 & B4 & B5 & B6
    C1 --> C2
    A2 --> D12
    D11 --> D12 & D13
    A1 --> D21
    B1 --> D21
    C2 --> D22
    D12 --> D22 & D23
    D14 --> D24
    B3 --> D24
    D13 --> D25
    D21 --> D22 & D23 & D24 & D25
    D22 & D23 & D24 & D25 --> D26
    B2 & B4 & B5 & B6 --> D26
```

> **批次與並行**（每批內的任務寫入路徑完全不重疊）
> - **Batch A**：A1 → A2（A2 的測試要用 A1 的 helper）。
> - **Batch B ∥ C**：B1 完成後，B2–B6 五個任務可互相並行；C1 → C2 循序。整個 B 與整個 C 可以並行。
> - **Batch D1**：D1-1 → D1-2 ∥ D1-3。D1-4 不依賴 D1-1，可與 D1-1～D1-3 並行。
> - **Batch D2**：D2-1 只依賴 A1、B1，可提前與 D1 並行開發，但隨 D2 的 PR 一起合併。D2-2～D2-5 互相並行。D2-4 另需等 B3：它的測試會從卡片標籤開出 #5 的 Dialog。其餘 D2 測試都不經過 B2–B6 的面板（D2-5 的匯入情境直接對右欄 BLoC 送 `RefreshFoodMapDetail`）。最後是 D2-6，需等 B、C 全部完成。
> - PR 切分建議與規格 §8 相同：A、B、C、D1 各一個 PR；D2 可整包一個 PR，也可依頁面拆成 D2-1+D2-2、D2-3、D2-4、D2-5。**每個 PR 都必須滿足「寬 < 840 與現狀一致」**。

### 3.2 任務總表

> 預估 diff 以 `git diff -w`（忽略縮排）計。有包裝層的任務會另外列出原始行數，review 時請用 `git diff -w`。
> 「公共 API」一欄只列**對外可見**的新增或變更。所有既有的 `show()` 簽名與 route 契約都不變。

| 編號 | 內容 | 寫入檔案 | 預估 diff（lib／test） | 公共 API | 可並行 | 對應 AC | 測試（新檔） |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| A1 | 斷點判定、測試 helper | `window_size_extension.dart`、`extension_barrel.dart`、`test/helpers/window_size.dart`、`test/helpers/app_root.dart` | +18／+75 | 新增 `isExpandedWidth`、`kExpandedWidthBreakpoint` | 無（第一個） | AC-1、AC-2、AC-13 | `test/features/foundation/extension/window_size_extension_test.dart`：599／600／839／840／1440 |
| A2 | #1–#3 改取容器寬 | `restaurant_head_cell.dart`、`restaurant_image_cell.dart`、`restaurant_detail_skeleton.dart` | +35 −15（原始約 110）／+120 | 否 | B1、C1 | AC-4、AC-1、R-6 | `test/component/restaurant_detail_width_test.dart`：360／390／430 與現值相同；1440 視窗下 480 容器 |
| B1 | `showAdaptiveSheet` 與 `isInDialog` | `adaptive_sheet.dart`、`component_barrel.dart` | +50／+150 | 新增 `showAdaptiveSheet`、`isInDialog`、`kAdaptiveDialogMaxWidth` | A2、C1、C2 | AC-11、AC-1、AC-2 | `test/component/adaptive_sheet_test.dart` |
| B2 | #3 加入美食地圖、#4 匯入收藏 | `add_to_food_map_sheet.dart`、`import_favorites_sheet.dart` | +12 −10（原始約 90）／+150 | 否 | B3–B6、C* | AC-11、R-14 | `test/flow/food_maps/food_maps_sheets_dialog_test.dart` |
| B3 | #5 筆記餐廳摘要、#6 菜單辨識 | `note_restaurant_summary_sheet.dart`、`menu_vision_sheet.dart` | +10 −12／+110 | 否 | B2、B4–B6、C* | AC-11 | `test/flow/notes/note_restaurant_summary_sheet_dialog_test.dart`、`test/flow/menu_vision/menu_vision_sheet_dialog_test.dart` |
| B4 | #1 AI 美食家 | `ai_foodie_sheet.dart` | +55 −10／+170 | 否 | B2、B3、B5、B6、C* | AC-11、R-14 | `test/flow/ai_foodie/ai_foodie_sheet_dialog_test.dart`（含 915×412 加狀態列、鍵盤與 4 行輸入，巢狀轉盤） |
| B5 | #2 食記巡禮 | `food_crawl_sheet.dart` | +14 −8／+90 | 否 | B2–B4、B6、C* | AC-11、AC-8 | `test/flow/food_crawl/food_crawl_sheet_dialog_test.dart` |
| B6 | #7 導航選單 | `restaurant_info_cell.dart` | +22 −4／+80 | 否 | B2–B5、C* | AC-11 | `test/component/restaurant_info_cell_dialog_test.dart` |
| C1 | 共用導覽項目、`MainNavRail` | `drawer_widget.dart`、`main_nav_rail.dart` | +85 −60／+110 | 新增 `MainNavItem`、`mainNavItems()`、`MainNavRail`（`DrawerWidget` 建構式不變） | B* | AC-5 | `test/flow/main/view/main_nav_rail_test.dart` |
| C2 | `MainPage` 接上 Rail | `main_page.dart` | +35 −5／+170 | 否 | B* | AC-5、AC-1 | `test/flow/main/view/main_page_rail_test.dart`（390、1280、840×640 含 en、915×412） |
| D1-1 | 詳情 BLoC 共用工廠 | `restaurant_detail_bloc.dart`、`food_map_detail_bloc.dart`、`routes_table.dart` | +12 −6／+70 | 新增 `fromGetIt()`（兩個） | D1-4、D2-1 | R-4 | `test/app/routes/detail_bloc_factory_test.dart` |
| D1-2 | `RestaurantDetailPage` 內嵌 | `restaurant_detail_page.dart` | +40 −10／+230 | 新增 `RestaurantDetailPage.embedded`（`onFavorChanged` 交出新 entity） | D1-3、D1-4、D2-1 | AC-6、AC-4、AC-8、R-1、R-13 | `test/flow/restaurant/restaurant_detail_page_embedded_test.dart` |
| D1-3 | `FoodMapDetailPage` 內嵌 | `food_map_detail_page.dart` | +35 −8／+180 | 新增 `FoodMapDetailPage.embedded` | D1-2、D1-4、D2-1 | AC-6、AC-10 | `test/flow/food_maps/food_map_detail_page_embedded_test.dart` |
| D1-4 | `NoteDetailPage` 內嵌 | `note_detail_page.dart` | +10 −3／+60 | 新增 `NoteDetailPage.embedded` | D1-1～D1-3、D2-1 | AC-6、AC-9 | `test/flow/notes/note_detail_page_embedded_test.dart` |
| D2-1 | `MasterDetailLayout` 與佔位文案 | `master_detail_layout.dart`、`component_barrel.dart`、兩個 arb、`lib/generated/**` | +65（加 generated）／+170 | 新增 `MasterDetailLayout` | D1-* | AC-6、R-7、R-11 | `test/component/master_detail_layout_test.dart` |
| D2-2 | 主頁雙欄 | `main_page.dart`、`main_page_content_widget.dart`、`restaurant_info_list_widget.dart` | +35 −3／+270 | `MainPageContentWidget.onSelectRestaurant`、`RestaurantInfoListWidget.onSelect`（皆為可選） | D2-3～D2-5 | AC-6、AC-7、AC-13、R-11 | `test/flow/main/view/main_page_master_detail_test.dart` |
| D2-3 | 收藏雙欄 | `favor_page.dart` | +25 −8（原始約 140）／+240 | 否 | D2-2、D2-4、D2-5 | AC-6、AC-8 | `test/flow/favor/favor_page_master_detail_test.dart` |
| D2-4 | 筆記雙欄 | `notes_feed_page.dart` | +25 −6（原始約 130）／+150 | `NoteMasonryCard.onTap`（可選） | D2-2、D2-3、D2-5（須在 B3 之後） | AC-6、AC-9 | `test/flow/notes/notes_feed_page_master_detail_test.dart` |
| D2-5 | 美食地圖雙欄 | `food_maps_page.dart` | +35 −6（原始約 200）／+250 | 否 | D2-2～D2-4 | AC-6、AC-10、R-11 | `test/flow/food_maps/food_maps_page_master_detail_test.dart` |
| D2-6 | 全量驗證與手動走查 | （必要時修正） | 0／0 | 否 | 無（最後） | AC-12、AC-13 | `fvm flutter analyze`、全量 `fvm flutter test`、`fvm flutter build macos` |

**工期重估（R-2）**：A 0.5d、B 1.75d、C 0.5d、D1 1d、D2 2.25d、AC-12 的裝置實測 0.5–1d，合計約 6.5–7d，比原估 2–3d 多一倍以上。主因是 D 與裝置矩陣。第 1 次修正後多出約 0.5d：B4 的矮視窗分支，以及各頁補上的跨斷點收藏、SnackBar 位置、en 840 寬測試。

---

### 3.3 各任務細節

> 共通規則：
> - 每個任務都先寫測試並確認失敗，再實作。
> - 每個任務結束時，執行該任務的新測試，加上「相關既有測試」清單，全部必須綠燈。
> - 指令一律用 `fvm`。

#### A1：斷點判定與測試視窗 helper

1. 新增 `test/helpers/window_size.dart`：

   ```dart
   import 'package:flutter/widgets.dart';
   import 'package:flutter_test/flutter_test.dart';

   const Size kCompactWindow = Size(390, 844);
   const Size kExpandedWindow = Size(1280, 800);
   const Size kShortExpandedWindow = Size(915, 412);

   /// 以 logical px 設定測試視窗。必須改 `tester.view`：
   /// `binding.setSurfaceSize` 只改 render 約束、不改 MediaQuery，斷點讀不到。
   void setWindowSize(WidgetTester tester, Size size) {
     tester.view
       ..physicalSize = size
       ..devicePixelRatio = 1.0;
     addTearDown(tester.view.reset);
   }
   ```

2. 新增 `test/helpers/app_root.dart`，供所有要斷言 SnackBar 的測試使用（§4）：

   ```dart
   import 'dart:ui';

   import 'package:flutter/widgets.dart';
   import 'package:flutter_test/flutter_test.dart';

   /// `appRootBuilder` 在 debug 下會初始化 inspector 並改寫全域錯誤 handler；
   /// 測試結束時還原（同 `snackbar_extension_test.dart:125–134` 的 addTearDown 寫法）。
   ///
   /// 必須在第一次 `pumpWidget` 之前呼叫：`inspector` 是延遲初始化的頂層 final
   /// （`lib/features/utils/inspector/inspector.dart:23`），在 `appRootBuilder` 首次 build
   /// 時（`main.dart:155`）才改寫 handler，之後才記錄就會把改寫後的值當成原值。
   void restoreGlobalHandlersOnTearDown() {
     final errorWidgetBuilder = ErrorWidget.builder;
     final flutterOnError = FlutterError.onError;
     final platformOnError = PlatformDispatcher.instance.onError;
     addTearDown(() {
       ErrorWidget.builder = errorWidgetBuilder;
       FlutterError.onError = flutterOnError;
       PlatformDispatcher.instance.onError = platformOnError;
     });
   }
   ```

3. 寫 `window_size_extension_test.dart`：用 `Builder` 讀 `context.isExpandedWidth`，在 599、600、839、840、1440 寬下分別斷言 false、false、false、true、true。執行後確認失敗。
4. 新增 `window_size_extension.dart`（內容見 §1.1 (1)，附 `///` 說明「唯一判定點、只看寬度」），並在 `extension_barrel.dart` 加一行 export。
5. 驗證：`fvm flutter test test/features/foundation/extension/window_size_extension_test.dart`

#### A2：#1–#3 改取容器寬（AC-4）

- **量測點**：一律用 `LayoutBuilder` 的 `constraints.maxWidth`，而且量測點必須在水平 `Padding` 之外（R-6）。在 `RestaurantDetailPage` 的 `ListView` 中，這個值等於頁面寬，compact 下等於視窗寬。
- `RestaurantHeadCell`：只把 `FadeInImage.assetNetwork` 包進 `LayoutBuilder`（它在 `Stack` 中是非 positioned 子節點，拿到的 maxWidth 等於 cell 寬）。4 處 `MediaQuery.of(context).size.width` 全部改成 `width`，包含 `imageErrorBuilder` 裡的那一處。
- `RestaurantImageCell`：保留 `_photos.isEmpty` 的提早返回，接著 `return LayoutBuilder(builder: (context, constraints) { final width = constraints.maxWidth; final itemSize = width / 3.2; return Padding(...原內容，3 處改用 width...); });`。
- `RestaurantDetailSkeleton`：就地包一層 `LayoutBuilder`，不拆類別。整段 `ListView` 多縮排兩層，以 `git diff -w` review：

  ```dart
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double photoSize = width / 3.2;
        return ListView(/* 原內容；2 處 screenWidth 改為 width */);
      },
    );
  }
  ```

  `_CommentSkeleton` 裡的 `MediaQuery.sizeOf(context).width` 改為 `double.infinity`。它位在 `Expanded > Column` 中，原本的值本來就會被截到可用寬，兩者結果相同。
- **測試**（`restaurant_detail_width_test.dart`）：
  - **compact 等值**：在 360、390、430 視窗下，把三個 cell 直接放在全寬容器中，斷言以下數值與「視窗寬」公式相同（AC-1）：頁首 `FadeInImage` 寬等於視窗寬；第一張縮圖邊長等於視窗寬 ÷ 3.2；骨架頁首寬等於視窗寬。
  - **容器寬**：在 1440×900 視窗下，把元件放進 `SizedBox(width: 480)`。斷言頁首寬 480、縮圖 150（不等於 450）、`tester.takeException()` 為 null。
  - `RestaurantHeadCell` 需要 `BlocProvider<RestaurantDetailBloc>`。比照既有 `restaurant_head_cell_test.dart`，用 mock repository。
- 相關既有測試：`test/component/restaurant_head_cell_test.dart`、`test/flow/restaurant/restaurant_detail_page_test.dart`。

#### B1：`showAdaptiveSheet`（AC-11 骨架）

```dart
// lib/features/component/adaptive_sheet.dart
const double kAdaptiveDialogMaxWidth = 640; // 與 M3 BottomSheet 預設上限一致（§9 決議 2）

/// 依「開啟當下」的視窗寬度呈現面板：expanded 為置中 [Dialog]，其餘維持 BottomSheet。
///
/// compact／medium 分支與原本的 `showModalBottomSheet(isScrollControlled: true, ...)`
/// 逐參數相同（AC-1）。開啟後不隨視窗縮放切換形式（AC-11）；sheet 內部以 [isInDialog]
/// 判斷自己所在的 route。
Future<T?> showAdaptiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool useSafeArea = false,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  if (!context.isExpandedWidth) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: useSafeArea,
      backgroundColor: backgroundColor,
      shape: shape,
      builder: builder,
    );
  }
  return showDialog<T>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: backgroundColor,
      // 不傳 shape：sheet 的上緣圓角只屬於 BottomSheet，Dialog 用 M3 預設的四角 28 圓角（AC-11）。
      // antiAlias 把 sheet 內容自帶的上緣圓角容器一起裁成四角圓角。
      clipBehavior: Clip.antiAlias,
      // Dialog 給子樹鬆約束，只設 maxWidth 會縮到內容寬，所以固定寬度。
      // expanded 最窄 840，扣掉 inset 80 仍有 760，不會被截。
      constraints: const BoxConstraints.tightFor(
        width: kAdaptiveDialogMaxWidth,
      ),
      child: builder(dialogContext),
    ),
  );
}

extension AdaptiveSheetContext on BuildContext {
  // shortcut: 依賴 showDialog 產生 DialogRoute；啟用 windowing 時需改用 InheritedWidget 標記
  /// 所在 modal 是否以 Dialog 呈現（由 [showAdaptiveSheet] 開啟時決定，之後不變）。
  bool get isInDialog => ModalRoute.of(this) is DialogRoute;
}
```

- **測試**（`adaptive_sheet_test.dart`；host 上放一顆按鈕，按下後呼叫 helper 開一個 `Text('x')`）：
  1. 390 寬：出現 `BottomSheet`、沒有 `Dialog`。`ModalRoute.of(element)` 是 `ModalBottomSheetRoute`，`isScrollControlled == true`，`useSafeArea` 等於傳入值。builder 內的 `isInDialog` 為 false。
  2. 1280 寬：出現 `Dialog`、沒有 `BottomSheet`。內容只有一行 `Text('x')` 時，Dialog 內的 `Material` 寬度仍為 640（驗證 `tightFor`）。builder 內的 `isInDialog` 為 true。
  3. **四角圓角（AC-11）**：1280 下傳入上緣圓角的 `shape`（與 #3–#6 的參數相同），Dialog 內 `Material.shape` 仍為 `RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(28)))`，`clipBehavior` 為 `Clip.antiAlias`。同一組參數在 390 下，`BottomSheet.shape` 等於傳入值。
  4. 839 與 840 的邊界分流。
  5. 回傳值：`pop(42)` 收到 42；點遮罩收到 null（`tester.tapAt(const Offset(5, 5))`）。
  6. 跨斷點：1280 開 Dialog 後縮到 390，仍是 Dialog，沒有例外；390 開 sheet 後拉到 1280，仍是 BottomSheet。
- 驗證：`fvm flutter test test/component/adaptive_sheet_test.dart`

#### B2：#3 `AddToFoodMapSheet`、#4 `ImportFavoritesSheet`

- 兩個 `show()` 都把 `showModalBottomSheet<X>(context: context, isScrollControlled: true,` 換成 `showAdaptiveSheet<X>(context,`，其餘參數原樣保留。`ImportFavoritesSheet.show` 的回傳型別仍是 `Future<bool?>`。
- #4 在 Dialog 內補上捲動（R-14：清單 maxHeight 320 在 915×412 會超出可用高度）。builder 改為：

  ```dart
  final content = Padding(/* 原內容不變 */);
  return SafeArea(
    top: false,
    child: context.isInDialog
        ? SingleChildScrollView(child: content)
        : content,
  );
  ```

  compact 分支的樹與原本完全相同。#3 原本就有 `SingleChildScrollView`，`viewInsets` 在 Dialog 內為 0，由 Dialog 本身避開鍵盤，所以不必改。
- **測試**（1280 與 390 各一組，鏡像既有測試的 harness）：
  - #4 回傳契約：匯入成功為 `true`、按取消為 `false`、點遮罩為 `null`，兩種寬度都驗。
  - #3 成功流程（`MaterialApp(builder: appRootBuilder)`，見 §4）：Dialog 先關閉，再出現 SnackBar（`find.byType(SnackBar)` findsOneWidget），且沒有 `Dialog`。
  - #3 與 #4 在 915×412 下，加上 `tester.view.viewInsets = FakeViewPadding(bottom: 200)` 不溢出。
- 相關既有測試：`add_to_food_map_sheet_test.dart`、`import_favorites_sheet_test.dart`、`food_map_detail_page_test.dart`。

#### B3：#5 `NoteRestaurantSummarySheet`、#6 `MenuVisionSheet`

- 兩個 `show()` 都改用 helper，參數原樣保留。內容不必改：
  - #5 是 `SafeArea > SingleChildScrollView`，在 Dialog 有界高度下可以捲動。
  - #6 的 `FractionallySizedBox(0.88)` 會以 Dialog 的 maxHeight 為基準，`Expanded` 仍拿得到有界高度。
- **測試**：
  - #5：1280 下從按鈕開啟，是 `Dialog`；「進詳情」會先關閉 Dialog，再 push 出 `RestaurantDetailPage` route stub（AC-11「先 pop 再 push」）。390 下是 `BottomSheet`。
  - #6：1280 下是 `Dialog`；在 1280×800 時高度不超過 704（0.88 × 800）；`autoStartCapture: true` 仍會觸發 `CaptureAndAnalyzeMenu`（mock bloc 記錄事件）。
- 相關既有測試：`note_restaurant_summary_sheet_test.dart`、`menu_vision_sheet_test.dart`、`menu_vision_sheet_camera_capability_test.dart`、`menu_vision_view_characterization_test.dart`。

#### B4：#1 `AiFoodieSheet`

- `show()` 改用 helper，參數為 `backgroundColor: Colors.transparent`，不傳 `useSafeArea`，與原呼叫相同。
- 把 builder 裡的 `DraggableScrollableSheet(...)` 換成同一位置的 `_AdaptiveScrollFrame`。builder lambda 的縮排不變，只刪掉 3 行 size 參數、加 1 行 controller：

  ```dart
  /// 頁首與分隔線 65 + 四行輸入列 141 + 訊息列至少約 74。Dialog 可用高度低於此值時，面板以此高度排版並可捲動。
  const double _kDialogMinHeight = 280;

  /// sheet 模式沿用 DraggableScrollableSheet；Dialog 內改固定高度並使用自有 controller，
  /// 讓「捲到底」與 sheet 拖曳脫鉤。
  class _AdaptiveScrollFrame extends StatelessWidget {
    const _AdaptiveScrollFrame({
      required this.dialogController,
      required this.builder,
    });

    final ScrollController dialogController;
    final ScrollableWidgetBuilder builder;

    @override
    Widget build(BuildContext context) {
      if (!context.isInDialog) {
        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: builder,
        );
      }
      final height = MediaQuery.sizeOf(context).height * 0.88;
      // 根型別固定為 SingleChildScrollView，不依高度切換：鍵盤彈出跨過 280 時若換根，
      // 整個 frame（含沒有 focusNode 的 TextField）會重建、失焦、鍵盤收回，來回振盪。
      // 高度足夠時 SizedBox 等於可用高度，maxScrollExtent 為 0，行為與不捲動相同；
      // 矮視窗加鍵盤（R-14）時以 280 排版，輸入時 EditableText 會把游標捲進可視範圍。
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          primary: false,
          child: SizedBox(
            height: math.max(
              _kDialogMinHeight,
              math.min(height, constraints.maxHeight),
            ),
            child: builder(context, dialogController),
          ),
        ),
      );
    }
  }
  ```

- `ai_foodie_sheet.dart` 新增 `import 'dart:math' as math;`。
- `_AiFoodieSheetState` 新增 `final ScrollController _dialogScrollController = ScrollController();`，並在 `dispose` 釋放。
- 拖曳把手改為 `if (!context.isInDialog) Container(...)`。`_sheetScrollController = scrollController` 這行不動，兩種模式下「捲到底」都指向正確的 controller。輸入列讀 `viewInsets`：在 Dialog 內為 0，由 Dialog 避開鍵盤，不必改。
- **矮視窗高度估算（M2）**：`showDialog` 預設 `useSafeArea: true`，所以 915×412、狀態列 24、鍵盤 200 時，Dialog 可用高度 = 412 − 24 − 200 − 48 = 140。面板的固定部分為頁首 64（列高由 48 的 `IconButton` 決定，加上下 padding 16）、分隔線 1、輸入列（1 行 69、4 行 141），4 行時共 206，必然溢出。
  - 不採「隱藏副標」：頁首列高由 `IconButton` 決定，拿掉副標省不到高度。
  - 不採「頁首隨清單捲動」：4 行時固定部分仍有 1 + 141 = 142 > 140，而且要改動 500 行 sheet 的主體結構。
  - 採用 `_AdaptiveScrollFrame` 的最小高度：Dialog 模式一律以 `SingleChildScrollView` 為根，高度取 `max(280, min(視窗高 × 0.88, 可用高度))`。可用高度低於 280 時面板以 280 排版並可捲動，否則捲動範圍為 0。不依高度切換根型別，鍵盤彈出跨過門檻時 element 不重建、TextField 不失焦。改動集中在這一個類別。代價是頁首（含關閉鍵）會被捲出畫面，點遮罩仍可關閉（§7.2）。
- **測試**：
  - 1280：是 `Dialog`；沒有 `DraggableScrollableSheet`；面板的 `SingleChildScrollView` 的 `position.maxScrollExtent` 為 0、高度 ≤ 704；Enter 送出後訊息列表捲到底（`ScrollController.offset` 等於 `maxScrollExtent`）。
  - **矮視窗（M2）**：915×412，`tester.view.padding = const FakeViewPadding(top: 24)`、`tester.view.viewInsets = const FakeViewPadding(bottom: 200)`（`setWindowSize` 已設 dpr 1，`tester.view.reset` 會一併還原）。`enterText` 輸入 4 行（`'1\n2\n3\n4'`）並 `pumpAndSettle` 後：`tester.takeException()` 為 null；面板的 `maxScrollExtent` 大於 0；`TextField` 完整落在 Dialog 可視範圍內（頂緣 ≥ 48、底緣 ≤ 188）。
  - **鍵盤跨過門檻（N1）**：915×412 加 `FakeViewPadding(top: 24)`，不設鍵盤時開面板（可用高度 412 − 24 − 48 = 340，高於 280）。點 `TextField` 取得焦點，記下 `tester.state<EditableTextState>(find.byType(EditableText))`；接著設 `viewInsets = const FakeViewPadding(bottom: 200)` 並 `pumpAndSettle`（可用高度降為 140）。斷言 `EditableTextState` 為同一實例（`identical`）、`FocusManager.instance.primaryFocus` 仍是該 TextField 的 focus node、`tester.takeException()` 為 null。
  - 若實作後這個案例仍無法通過，不得放寬斷言：回報，並在 §7.2 註記「AC-11 的輸入列可見在此情境不成立」。
  - 以 `MockBloc` 推入 `isRouletteVisible` 狀態：`DecisionRouletteDialog` 能疊在 Dialog 上開啟（巢狀 Dialog）。
  - 390：仍有 `DraggableScrollableSheet`。
- 相關既有測試：`ai_foodie_sheet_keyboard_test.dart`、`ai_foodie_view_characterization_test.dart`（皆為 800 寬，走 sheet 路徑）。

#### B5：#2 `FoodCrawlSheet`

- `show()` 改用 helper，參數為 `useSafeArea: true` 與 `backgroundColor: Colors.transparent`。
- `_FoodCrawlSheetHeader` 的把手改成 `if (!context.isInDialog) ...[Container(把手), const SizedBox(height: ThemeSize.space8)]`。
- `FractionallySizedBox(0.88)`、內嵌的 `ScaffoldMessenger` 與 `Scaffold` 都不必改。SnackBar 仍顯示在面板內。
- **測試**：
  - 1280：是 `Dialog`，Dialog 內的 `Material` 寬 640；啟動外部連結失敗時，SnackBar 顯示在 Dialog 內。
  - 點站點會 push 詳情 stub；以 `pop(true)`、`pop(null)` 返回時，都會觸發 `onFavorChanged`（AC-8，與既有 sheet 路徑語意相同）。
- 相關既有測試：`food_crawl_sheet_test.dart`、`favor_page_test.dart`。

#### B6：#7 `RestaurantInfoCell` 導航選單

```dart
void _showNavigationMenu(BuildContext context) {
  if (!context.isExpandedWidth) {
    showCupertinoModalPopup(
      context: context,
      builder: buildNavigationActionSheet,
    );
    return;
  }
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kAdaptiveDialogMaxWidth),
        child: buildNavigationActionSheet(dialogContext),
      ),
    ),
  );
}
// GestureDetector：onTap: () => _showNavigationMenu(context),
```

- `buildNavigationActionSheet` 一字不改。各選項的 `Navigator.pop(context)` 用的是 builder 收到的 context，pop 的仍是這個選單自己的 route。
- **測試**：
  - 1280：`CupertinoActionSheet` 所在的 route 是 `DialogRoute`；寬度 ≤ 640；垂直中心約在 400 ± 50；點「取消」後關閉；點遮罩後關閉。
  - 390：所在 route 是 `CupertinoModalPopupRoute`。
- 相關既有測試：`test/component/restaurant_info_cell_test.dart`。

#### C1：共用導覽項目與 `MainNavRail`

- `drawer_widget.dart`：

  ```dart
  typedef MainNavItem = ({IconData icon, String label, VoidCallback onTap});

  /// Drawer 與 [MainNavRail] 共用的導覽項目：圖示、文案、順序的唯一來源。
  List<MainNavItem> mainNavItems({
    required bool isListMode,
    required VoidCallback onFilterRules,
    required VoidCallback onToggleViewMode,
    required VoidCallback onMapMyLoc,
    required VoidCallback onFavorites,
    required VoidCallback onFoodMaps,
    required VoidCallback onNotesFeed,
    required VoidCallback onSettings,
  }) {
    final s = S.current;
    return [
      (icon: Icons.filter_list, label: s.filter_rules, onTap: onFilterRules),
      if (platformCapabilities().mapMode)
        (
          icon: Icons.map,
          label: isListMode ? s.map_mode : s.list_mode,
          onTap: onToggleViewMode,
        ),
      (icon: Icons.navigation, label: s.map_my_loc_title, onTap: onMapMyLoc),
      (icon: Icons.favorite, label: s.favorite_stores, onTap: onFavorites),
      (icon: Icons.edit_location_alt, label: s.food_maps_title, onTap: onFoodMaps),
      (icon: Icons.explore, label: s.notes_feed_title, onTap: onNotesFeed),
      (icon: Icons.settings, label: s.settings_title, onTap: onSettings),
    ];
  }
  ```

  - 用頂層函式而非 `DrawerWidget` 的 getter：導覽項目是資料，不該掛在 widget 實例上；MainPage 在 expanded 時也根本不建 `DrawerWidget`。
  - `DrawerWidget` 建構式與欄位不變（`drawer_widget_test.dart` 的契約）。`build` 開頭以自己的 8 個欄位呼叫 `mainNavItems(...)`，7 個 `ListTile` 收斂成 `for (final item in items) ListTile(leading: Icon(item.icon, color: ThemeColor.colord84a20), title: Text(item.label), onTap: () => _handleTap(context, item.onTap))`。`DrawerHeader` 不動。
- `main_nav_rail.dart`：

  ```dart
  /// Rail 的 minWidth 80 扣掉左右 padding 8 × 2。label 超過時折行，Rail 寬固定 80，不隨語系與字型變動。
  const double _kLabelMaxWidth = 64;

  /// expanded 主頁的常駐導覽列。項目與 [DrawerWidget] 共用，全為動作、無選取態（AC-5）。
  class MainNavRail extends StatelessWidget {
    const MainNavRail({super.key, required this.items});

    final List<MainNavItem> items;

    @override
    Widget build(BuildContext context) => NavigationRail(
      selectedIndex: null,
      scrollable: true, // R-8：915×412 時可用高度約 300
      labelType: NavigationRailLabelType.all,
      onDestinationSelected: (index) => items[index].onTap(),
      destinations: [
        for (final item in items)
          NavigationRailDestination(
            icon: Icon(item.icon, color: ThemeColor.colord84a20),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _kLabelMaxWidth),
              child: Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
  ```

- **測試**：
  - 傳入 7 個記錄用 callback，逐一點擊 label，斷言對應 callback 各被呼叫 1 次。
  - `selectedIndex` 為 null。
  - 在 915×412 下不溢出，而且能捲到最後一項（`dragUntilVisible`）。
  - zh_TW 與 en 下，`NavigationRail` 寬度都是 80（en 的長 label 折行，不撐寬）。
  - `mainNavItems(...)` 的順序與文案和規格 AC-5 列表相同；android 覆寫下為 7 項，macOS 下為 6 項。
- 相關既有測試：`test/flow/main/view/drawer_widget_test.dart`、`main_page_test.dart`。

#### C2：`MainPage` 接上 Rail

```dart
@override
Widget build(BuildContext context) {
  final isExpanded = context.isExpandedWidth;
  final scaffold = Scaffold(
    key: _scaffoldKey,
    drawer: isExpanded ? null : DrawerWidget(/* 原 8 個參數不變 */),
    appBar: _buildAppBar(context), // leading 改為 context.isExpandedWidth ? null : IconButton(...)
    body: MainPageContentWidget(filterConfigs: _configs, isListMode: _isListMode),
    bottomNavigationBar: /* 不變 */,
  );
  if (!isExpanded) return scaffold;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MainNavRail(
        items: mainNavItems(/* 與 DrawerWidget 相同的 8 個參數 */),
      ),
      const VerticalDivider(width: 1),
      Expanded(child: scaffold),
    ],
  );
}
```

- Rail 放在 Scaffold 外（§1.2 #9）。`_scaffoldKey` 是 `GlobalKey`，跨斷點時 Scaffold 的 element 會被搬移，不會重建。
- 8 個參數在 MainPage 出現兩次（Drawer 與 Rail，同一幀只建其中一個）。`DrawerWidget` 建構式是既有測試的契約，不能改成收 items，所以接受這 8 行重複。
- **測試**（macOS 覆寫，不註冊 `BannerADState`，比照既有 `main_page_test.dart`）：
  - 390：`Scaffold.drawer` 是 `DrawerWidget`；有 `Icons.menu`；沒有 `NavigationRail`。
  - 1280：有 `NavigationRail`；沒有 `Icons.menu`；`Scaffold.drawer` 為 null；搜尋鍵與 AI 鍵仍在。點 Rail 的「收藏」「設定」「探店筆記」會 push 對應的 stub route；點「定位重置」後 `_RecordingMainBloc.dispatched` 含 `Reset`；點「篩選」會 push `FilterPage` stub；點「美食地圖」時，訪客導向 `SignInPage` stub。
  - 840×640 與 915×412（android 覆寫，註冊永不完成的 `BannerADState`，比照既有測試）：7 項 Rail 不溢出。
  - **en 840×640（L7）**：`locale: const Locale('en')`，並 `await S.load(const Locale('en'))`（`mainNavItems` 讀 `S.current`）。Rail 寬 80，Rail 與主頁清單都沒有 overflow（`tester.takeException()` 為 null）。
  - 1280 縮到 390 再拉回 1280：沒有例外；清單捲動位置不變（以 `ScrollableState.position.pixels` 斷言），證明 `_scaffoldKey` 搬移了 element，沒有重建。
- 相關既有測試：`main_page_test.dart`、`drawer_widget_test.dart`、`main_page_content_widget_test.dart`、`load_more_indicator_visibility_test.dart`。

#### D1-1：詳情 BLoC 共用工廠（R-4）

```dart
// restaurant_detail_bloc.dart
/// routesTable 與雙欄內嵌共用的唯一建立點。
factory RestaurantDetailBloc.fromGetIt() =>
    RestaurantDetailBloc(repository: GetIt.I<RestaurantDetailRepository>());

// food_map_detail_bloc.dart
factory FoodMapDetailBloc.fromGetIt() =>
    FoodMapDetailBloc(repository: GetIt.I<FoodMapRepository>());

// routes_table.dart：兩個 create 改成 (_) => XxxBloc.fromGetIt()，route 名稱與 child 不變
```

- **測試**（`detail_bloc_factory_test.dart`，比照 `filter_page_test.dart:325` 的 routesTable 用法）：在 GetIt 註冊 mock repository，用 `routesTable[...]` 開啟兩個詳情 route（帶既有的 arguments），斷言 mock 收到載入呼叫。
- 相關既有測試：`restaurant_detail_page_test.dart`、`food_map_detail_page_test.dart`、`di_test.dart`。

#### D1-2：`RestaurantDetailPage` 內嵌

```dart
const RestaurantDetailPage({super.key}) : _embeddedSummary = null;
const RestaurantDetailPage._embedded(this._embeddedSummary, {super.key});

/// 雙欄右欄用的內嵌詳情。
///
/// 自帶 [RestaurantDetailBloc.fromGetIt] 建立的 BLoC，以餐廳 id 為 key，換選取即整棵重建。
/// 內嵌時不讀 ModalRoute（宿主 route 可能帶著 FCM 參數）、不顯示返回鍵、
/// 不載入也不扣插頁計數；收藏切換成功後把新的 entity 交給 [onFavorChanged]，
/// 宿主據此更新選取（詳情的收藏狀態只來自傳入的 entity）。
static Widget embedded({
  required RestaurantEntity summaryInfo,
  ValueChanged<RestaurantEntity>? onFavorChanged,
}) => BlocProvider<RestaurantDetailBloc>(
  key: ValueKey('restaurant_detail_${summaryInfo.id}'),
  create: (_) => RestaurantDetailBloc.fromGetIt(),
  child: BlocListener<RestaurantDetailBloc, RestaurantDetailState>(
    listener: (_, state) {
      if (state is ToggleFavorSuccess) {
        onFavorChanged?.call(state.summaryInfo);
      }
    },
    child: RestaurantDetailPage._embedded(summaryInfo),
  ),
);

final RestaurantEntity? _embeddedSummary;
```

State 只改 4 處：

```dart
bool get _isEmbedded => widget._embeddedSummary != null;

// didChangeDependencies：建構式參數優先，內嵌時不碰 ModalRoute
_summaryInfo = widget._embeddedSummary ??
    (ModalRoute.of(context)!.settings.arguments
            as Tuple2<RestaurantEntity, dynamic>)
        .item1;

// initState：插頁（R-13 定案）
if (!_isEmbedded &&
    platformCapabilities().ads &&
    AdCounterManager().decrementAndCheckShouldShowAd()) { ... }

// AppBar
automaticallyImplyLeading: !_isEmbedded,
leading: _isEmbedded ? null : IconButton(/* 原返回鍵不變 */),
```

- 宿主以新 entity 重建 `embedded()` 時 key 不變，`BlocProvider` 與詳情 State 都沿用。State 不覆寫 `didUpdateWidget`，所以不會重讀 entity，也不會重新載入；新 entity 只在右欄重建（拉寬恢復）時才被讀到。listener 以 `is` 判斷型別，不需要 `listenWhen` 與強制轉型。
- **測試**（`restaurant_detail_page_embedded_test.dart`；在 GetIt 註冊 mock 的 `RestaurantDetailRepository` 與 `ReviewSummaryRepository`）：
  1. **FCM 誤讀（R-1）**：push 一個帶 `Tuple2(fcmRestaurant, null)` arguments 的 host route，內容是 `RestaurantDetailPage.embedded(summaryInfo: picked)`。斷言 `fetchYelpRestaurantDetailInfo(picked.id)` 被呼叫 1 次，`fcm.id` 從未被呼叫。
  2. **返回鍵**：在可 pop 的 host route 中，沒有 `Icons.arrow_back`，也沒有 `BackButton`。
  3. **插頁（R-13）**：android 覆寫，`AdCounterManager().reset()`，依序內嵌 3 間不同的店（換 key），計數仍為 3。對照組：以 route 開一次，計數變成 2。
  4. **換選取**：換成另一間店後，舊 `RestaurantDetailBloc.isClosed == true`，新的 id 被載入。
  5. **通知**：點 `RestaurantHeadCell` 的收藏後，`onFavorChanged` 被呼叫 1 次，收到的 entity 與原本同 id、`favor` 相反。
  6. **AC-4**：在 1440×900 視窗中，把內嵌詳情放進 `SizedBox(width: 480)`（mock 詳情含 photos）。頁首寬 480、縮圖 150、沒有 overflow。
  7. **compact 回歸**：390 下以 route 開啟，有返回鍵；按下後回傳 `false`（收藏未變）。
  8. **宿主覆寫選取不重建**：host 在 callback 內 `setState` 換成新 entity 後，`RestaurantDetailBloc` 仍是同一個實例（`identical`），也沒有因覆寫多出 `fetchYelpRestaurantDetailInfo` 呼叫。
- 相關既有測試：`restaurant_detail_page_test.dart`、`ad_counter_manager_test.dart`、`restaurant_head_cell_test.dart`。

#### D1-3：`FoodMapDetailPage` 內嵌

```dart
const FoodMapDetailPage({super.key}) : _embeddedMap = null;
const FoodMapDetailPage._embedded(this._embeddedMap, {super.key});

/// 雙欄右欄用的內嵌詳情。自帶 [FoodMapDetailBloc.fromGetIt] 建立的 BLoC，以地圖 id 為 key；
/// 不讀 ModalRoute、不顯示返回鍵；地圖本身（左欄卡片顯示的名稱、筆數等）變更後呼叫 [onChanged]，
/// 讓宿主刷新左欄（等同現行「返回後 RefreshFoodMaps」）。
static Widget embedded({
  required FoodMapEntity map,
  VoidCallback? onChanged,
}) => BlocProvider<FoodMapDetailBloc>(
  key: ValueKey('food_map_detail_${map.id}'),
  create: (_) => FoodMapDetailBloc.fromGetIt(),
  child: BlocListener<FoodMapDetailBloc, FoodMapDetailState>(
    listenWhen: (previous, current) =>
        previous is FoodMapDetailLoaded &&
        current is FoodMapDetailLoaded &&
        previous.map != current.map,
    listener: (_, __) => onChanged?.call(),
    child: FoodMapDetailPage._embedded(map),
  ),
);

final FoodMapEntity? _embeddedMap;
```

- `didChangeDependencies`：`final args = widget._embeddedMap ?? ModalRoute.of(context)?.settings.arguments;`，後續的 `if (args is FoodMapEntity)` 不變。
- AppBar：`automaticallyImplyLeading: widget._embeddedMap == null`；`leading` 內嵌時為 null。
- `listenWhen` 只比 `map`（Equatable 深比較）。會觸發的是移除餐廳（`itemCount` 減 1，`food_map_detail_bloc.dart:230`）與匯入後的 `RefreshFoodMapDetail`（重新載入的 `map` 帶新的 `itemCount`；`_onRefresh` 不先 emit Loading，`:80–98`，Loaded → Loaded 成立）。投票、編輯短評只改 `items`；只換 feedback、重整後內容相同也都不觸發，左欄不會無謂刷新。
- **測試**（`food_map_detail_page_embedded_test.dart`；GetIt 註冊 mock 的 `FoodMapRepository`）：
  - 宿主 route 的 arguments 為 null 時，仍載入指定的地圖，不顯示 mapNotFound。
  - 沒有返回鍵。
  - 移除餐廳成功後，`onChanged` 被呼叫 1 次。
  - **匯入後（L2）**：mock 的 `fetchFoodMapDetail` 第二次回傳 `itemCount` 由 3 變 5 的地圖；對右欄 BLoC 送 `RefreshFoodMapDetail`（等同 `_openImportFavorites` 匯入成功後的動作；不經 #4 面板，所以不依賴 B2），`onChanged` 被呼叫 1 次。
  - 投票成功、下拉重整且內容未變時，都不呼叫 `onChanged`。
  - 換地圖時，舊 BLoC 已關閉。
- 相關既有測試：`food_map_detail_page_test.dart`、`food_map_detail_bloc_test.dart`。

#### D1-4：`NoteDetailPage` 內嵌

```dart
const NoteDetailPage({super.key, this.initialNote}) : _embedded = false;

/// 雙欄右欄用：以食記 id 為 key，換選取即整棵重建（舊影片 controller 隨之 dispose）。
NoteDetailPage.embedded({required UgcNoteEntity note})
  : initialNote = note,
    _embedded = true,
    super(key: ValueKey('note_detail_${note.id}'));

final bool _embedded;
// AppBar：automaticallyImplyLeading: !widget._embedded; leading 內嵌時為 null
```

- **測試**：
  - 在可 pop 的 host route 中沒有返回鍵；內容是傳入的 note。
  - 由影片 note 換成圖片 note 後，`NoteVideoPlayer` 為 findsNothing，代表已釋放（AC-9）。
- 相關既有測試：`note_detail_page_test.dart`（`NoteDetailPage(initialNote:)` 的語意不變）。

#### D2-1：`MasterDetailLayout` 與佔位文案

```dart
/// expanded（≥ 840）時並排「清單 | 詳情」，其餘寬度只顯示 [master]，與現狀相同。
///
/// - [master] 是宿主頁原本的整個 Scaffold，FAB、bottomNavigationBar、Banner 因此自動限縮在左欄。
/// - [master] 以 GlobalKey 掛載：跨越斷點時沿用同一個 element，清單捲動與本地狀態不重建。
/// - 不包 Scaffold：appRootBuilder 的透明 root Scaffold 已讓兩欄的 Scaffold 都成為巢狀，
///   SnackBar 只在視窗底部出現一次（R-11）。
/// - [detail] 為 null 時顯示佔位畫面。選取狀態由宿主 State 擁有。
class MasterDetailLayout extends StatefulWidget {
  const MasterDetailLayout({super.key, required this.master, this.detail});

  /// 左欄固定寬度：等於 macOS 最小視窗寬，四個清單元件都已在此寬度驗證過。
  static const double masterWidth = 360;

  final Widget master;
  final Widget? detail;

  @override
  State<MasterDetailLayout> createState() => _MasterDetailLayoutState();
}

class _MasterDetailLayoutState extends State<MasterDetailLayout> {
  final GlobalKey _masterKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final master = KeyedSubtree(key: _masterKey, child: widget.master);
    if (!context.isExpandedWidth) return master;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: MasterDetailLayout.masterWidth, child: master),
        const VerticalDivider(width: 1),
        Expanded(
          // 行動平台上，route 的 PrimaryScrollController 會被左右兩欄的主捲動同時接上；
          // 右欄斷開，點狀態列回頂只作用在左欄清單。
          child: PrimaryScrollController.none(
            child:
                widget.detail ??
                Material(
                  // root Scaffold 是透明的，佔位畫面需要自己的底色與文字樣式。
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: EmptyDataWidget(
                    icon: Icons.touch_app_outlined,
                    title: S.current.master_detail_placeholder,
                  ),
                ),
          ),
        ),
      ],
    );
  }
}
```

- arb 新增 `master_detail_placeholder`：zh_TW 為「從左側清單選擇一個項目以查看詳情」，en 為 "Select an item from the list to view details"。接著執行 `fvm dart run intl_utils:generate`。
- **測試**：
  - 390：只有 master；detail 沒有被 build（以 detail 上的 key 斷言 findsNothing）；沒有 `VerticalDivider`。
  - 1280：master 寬 360；detail 為 null 時顯示佔位文案；有 detail 時，detail 寬為 1280 − 361。
  - 跨斷點：master 是一個 stateful 計數器。在 1280 按 +1，縮到 390 再拉回 1280，計數仍為 1。detail 在 390 時被 dispose，拉回後重建（以 initState 計數斷言）。
  - **SnackBar（R-11）**：以 `MaterialApp(builder: appRootBuilder)` 建立並呼叫 `restoreGlobalHandlersOnTearDown()`（§4）。master 與 detail 都是 `Scaffold`，從 detail 內的 context 呼叫 `showAppSnackBar` 後，`find.byType(SnackBar)` 為 findsOneWidget，寬度為 1280。
  - **PrimaryScrollController（L1）**：預設的 android 平台下，master 與 detail 各放一個沒有指定 controller 的 `ListView`。`PrimaryScrollController.maybeOf(detail 的 context)` 為 null，`PrimaryScrollController.of(master 的 context).positions.length` 為 1。
  - 佔位畫面有不透明底色：包住佔位的 `Material.color` 等於 `scaffoldBackgroundColor`。
- 驗證：`fvm dart run intl_utils:generate && fvm flutter test test/component/master_detail_layout_test.dart`

#### D2-2：主頁雙欄（AC-7）

- `RestaurantInfoListWidget` 新增 `final ValueChanged<RestaurantEntity>? onSelect;`（具名、可選）。`InkWell.onTap` 開頭加上：

  ```dart
  final onSelect = widget.onSelect;
  if (onSelect != null) {
    onSelect(summaryInfo);
    return;
  }
  // 以下為原 pushNamedAndRemoveUntil，不變
  ```

- `MainPageContentWidget` 新增 `final ValueChanged<RestaurantEntity>? onSelectRestaurant;`，原樣傳給 `RestaurantInfoListWidget(onSelect:)`。
- `MainPage`：
  - 新增 `RestaurantEntity? _selectedRestaurant;`。
  - `build` 中加 `final isMasterDetail = isExpanded && _isListMode;`。
  - body 傳 `onSelectRestaurant: isMasterDetail ? _selectRestaurant : null`。
  - expanded 分支的 `Expanded(child: scaffold)` 改成：

    ```dart
    Expanded(
      child: isMasterDetail
          ? MasterDetailLayout(
              master: scaffold,
              detail: selected == null
                  ? null
                  : RestaurantDetailPage.embedded(
                      summaryInfo: selected,
                      onFavorChanged: _onEmbeddedFavorChanged,
                    ),
            )
          : scaffold, // 地圖模式不套雙欄（AC-7）
    ),
    ```

  - 新增 `void _onEmbeddedFavorChanged(RestaurantEntity updated) => setState(() => _selectedRestaurant = updated);`（§1.1 (3)）。
  - FCM（`handleNotificationData`）、搜尋、AI、地圖卡片仍整頁 push，不動。
- **測試**（macOS 覆寫，1280；GetIt 註冊詳情所需的 mock；`NavigatorObserver` 記錄 push 次數）：
  - 點清單第 1 間後，右欄出現 `RestaurantDetailPage`，push 次數為 0。
  - 點第 2 間後，右欄換成第 2 間，舊 BLoC 已關閉。
  - 未選取時顯示佔位文案。
  - 跨斷點：選取後縮到 390，沒有內嵌詳情、沒有自動 push；拉回 1280 後，右欄恢復同一間店並重新載入（fetch 次數為 2）。
  - 390：點擊會 push `RestaurantDetailPage` stub route（AC-1 回歸）。
  - **收藏狀態跨斷點（H1）**：右欄點收藏（mock 的 `toggleFavor` 回傳 `favor` 反轉的 entity）→ 縮到 390 → 拉回 1280：右欄愛心顯示切換後的狀態；再點一次，送進 `toggleFavor` 的 entity `favor` 為切換後的值，不會寫入反方向。
  - **SnackBar 位置（R-11）**：以 `MaterialApp(builder: appRootBuilder)` 建立（§4）。在右欄點收藏後只出現 1 條 SnackBar，`tester.getRect(find.byType(SnackBar))` 的 left 為 0、width 為 1280，橫跨 Rail、左欄與右欄。
  - 840×640（zh_TW 與 en 各一次，en 以 `S.load(const Locale('en'))` 載入）：Rail 寬 80、右欄寬 398；Rail、左欄、右欄（內嵌詳情已載入 mock 資料）都沒有 overflow。
- 相關既有測試：`main_page_test.dart`、`main_page_content_widget_test.dart`、`load_more_indicator_visibility_test.dart`、`main_bloc_load_more_test.dart`。

#### D2-3：收藏雙欄（AC-8）

- 新增 `RestaurantEntity? _selected;`。`_openDetail` 開頭加：

  ```dart
  if (context.isExpandedWidth) {
    setState(() => _selected = favorInfo);
    return;
  }
  ```

- 把 `_generateItinerary` 內的 `onFavorChanged` 區域函式抽成 `void _refreshFavorites()`，由食記巡禮與內嵌詳情共用（去重，行為不變）。
- 新增 `void _onEmbeddedFavorChanged(RestaurantEntity updated) { setState(() => _selected = updated); _refreshFavorites(); }`（§1.1 (3)）。
- `PopScope` 的 child 由 `Scaffold(...)` 改成 `MasterDetailLayout(master: Scaffold(...不變...), detail: selected == null ? null : RestaurantDetailPage.embedded(summaryInfo: selected, onFavorChanged: _onEmbeddedFavorChanged))`。`FavorCrawlBottomBar` 屬於左欄 Scaffold，自動落在左欄。
- **測試**（1280；以 `MockBloc` 模擬 FavorBloc）：
  - 點擊後右欄出現詳情，push 次數為 0；右欄沒有返回鍵。
  - 在右欄切換收藏後，FavorBloc 收到 `FetchFavorInfoEvent`。
  - FavorBloc 推入不含該店的 `Success` 後，右欄仍顯示該店。
  - **收藏狀態跨斷點（H1）**：右欄取消收藏 → 縮到 390 → 拉回 1280：右欄愛心為「未收藏」，再點一次送進 `toggleFavor` 的 entity `favor` 為 false。
  - 多選模式下點擊只切換勾選，右欄不變；`FavorCrawlBottomBar` 的 `right` ≤ 360。
  - **多選中切換收藏（L3，鎖定現行行為）**：先選 A，再進入多選並勾選 2 間。在右欄切換收藏後，以 `whenListen` 的 `StreamController` 依序推入 `InProgress`、`Success`：推入 `InProgress` 後左欄出現 `RestaurantItemSkeleton`，且多選已退出（`PopScope.canPop` 為 true、勾選 UI 消失）；推入 `Success` 後左欄恢復清單、仍是一般模式，右欄仍是 A。此行為列入 §7.2，不改 BLoC。
  - 跨斷點恢復選取。
  - 390 時 push 路徑與既有測試相同。
- 相關既有測試：`favor_page_test.dart`、`food_crawl_sheet_test.dart`。

#### D2-4：筆記雙欄（AC-9）

- `NoteMasonryCard` 新增 `final VoidCallback? onTap;`。`InkWell.onTap` 改為 `onTap ?? () => Navigator.of(context).pushNamed(NoteDetailPage.routeName, arguments: note)`。
- `NotesFeedPage`：
  - 新增 `UgcNoteEntity? _selected;`。
  - `build` 中加 `final selectInline = context.isExpandedWidth;`。
  - 卡片傳 `onTap: selectInline ? () => setState(() => _selected = note) : null`。
  - 回傳 `MasterDetailLayout(master: Scaffold(...不變...), detail: selected == null ? null : NoteDetailPage.embedded(note: selected))`。
- **測試**（1280）：
  - 點卡片後右欄顯示該 note，push 次數為 0；右欄沒有返回鍵。
  - 由影片 note 換成圖片 note 後，`NoteVideoPlayer` 為 findsNothing。
  - 瀑布流在左欄內仍是 2 欄且不溢出。
  - 點卡片標籤會以 `Dialog` 開啟摘要（B3）。
  - 跨斷點恢復選取。
  - 390 時 push 路徑與既有測試相同。
- 相關既有測試：`notes_feed_page_test.dart`、`note_detail_page_test.dart`。

#### D2-5：美食地圖雙欄（AC-10）

- 新增 `FoodMapEntity? _selected;`。`_openDetail` 開頭加同一種 guard（expanded 時 `setState` 後 return）。
- 選取失效清除（AC-10 刪除／退出、AC-6 恢復時改顯示佔位）：

  ```dart
  void _dropStaleSelection(FoodMapsState state) {
    final selected = _selected;
    if (selected == null || state is! FoodMapsLoaded) return;
    if (state.maps.any((m) => m.id == selected.id)) return;
    setState(() => _selected = null);
  }
  ```

  以 `BlocListener<FoodMapsBloc, FoodMapsState>(bloc: _bloc, listener: (_, s) => _dropStaleSelection(s), child: <原 BlocConsumer>)` 掛上，符合 §7.7：不在 build 裡改狀態。
- builder 回傳 `MasterDetailLayout(master: Scaffold(...不變...), detail: selected == null ? null : FoodMapDetailPage.embedded(map: selected, onChanged: () => _bloc.add(const RefreshFoodMaps())))`。「建立地圖」FAB 屬於左欄 Scaffold。
- **測試**（1280；使用真實 `FoodMapsBloc` 加 mock repository；GetIt 註冊同一個 mock 給 `FoodMapDetailBloc.fromGetIt()`）：
  - 點卡片後右欄出現詳情，push 次數為 0。
  - 在右欄移除餐廳後，`fetchMyFoodMaps` 再被呼叫一次。
  - **匯入後筆數（L2）**：對右欄 BLoC 送 `RefreshFoodMapDetail`，mock 回傳 `itemCount` 由 3 變 5；`fetchMyFoodMaps` 第二次回傳同步更新的地圖，左欄卡片顯示 `food_maps_item_count(5)` 的文案。在右欄投票則不觸發 `fetchMyFoodMaps`。
  - **右欄往下導覽（AC-6）**：在右欄點餐廳，push `RestaurantDetailPage` stub（push 次數 1）；pop 後仍是雙欄，右欄仍是同一張地圖（`ValueKey('food_map_detail_<id>')` 存在），`fetchFoodMapDetail` 次數不變（沒有重建或重新載入），左欄捲動位置不變。
  - 在左欄刪除正在顯示的地圖，成功後右欄改為佔位文案。
  - FAB 的 `right` ≤ 360。
  - feedback 的 SnackBar 只出現一次，寬度等於視窗寬（`MaterialApp(builder: appRootBuilder)`，§4）。
  - 跨斷點恢復選取；在 390 下刪除該地圖後拉回 1280，顯示佔位。
  - 390 時 push 加上返回後送 `RefreshFoodMaps` 的路徑不變。
- 相關既有測試：`food_maps_page_test.dart`、`food_maps_bloc_test.dart`。

#### D2-6：全量驗證與手動走查

```bash
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze                     # 0 issue
fvm flutter test                        # 既有約 712 個 + 新增，全數通過
fvm flutter build macos                 # D-9.8：每個 PR 在本機建置
git diff --diff-filter=M --name-only main -- test/   # 必須為空：既有測試檔零修改（AC-2）
git diff --relative --diff-filter=d --name-only main -- lib | xargs grep -l "dart:io"   # 新增或修改的檔案不得引入 dart:io（R-12）
```

- AC-12 手動走查清單：
  - macOS：360 → 599 → 600 → 839 → 840 → 1440 → 360。四頁各走一次，7 個面板各開一次，在 840×640 再檢查一次（zh_TW 與 en 各一次，確認 Rail label 折行）。
  - iPad：直向分別在 medium 與 expanded 各一台、橫向各一次，並在有選取時旋轉。
  - Android 橫放：915 與 780 各一台；檢查 Rail 捲動、軟鍵盤下的 #1／#3 Dialog；在雙欄連續切換店家時不會跳出插頁。
- 若走查發現問題，修正也算在本任務內；每項修正都附上對應的新測試。

---

## 4. 測試策略

- **寬度矩陣**：每個改版面的任務都覆蓋 390（compact）與 ≥ 840（1280，或依 AC 指定的 840×640、915×412、1440×900）。800×600 的 medium 由既有測試全量守住（AC-2）。
- **設定視窗**：一律用 `test/helpers/window_size.dart` 的 `setWindowSize`。**不可**用 `setSurfaceSize`（§1.4）。
- **既有測試零修改**：所有新測試都放新檔，D2-6 以 `git diff --diff-filter=M main -- test/` 為空作為驗收。既有測試是 compact／medium 契約的守門員，包括 route 路徑、`ModalRoute` arguments、pop 回傳值、sheet 參數。
- **平台**：
  - 斷點不分平台，expanded 測試不需要覆寫平台。
  - 例外：會建 `MainPage` 的測試沿用既有慣例覆寫 macOS，避開 `BannerADState`；需要 7 項 Rail 或驗證插頁計數時用 android，並註冊永不完成的 `BannerADState`。
- **R-10 回歸缺口**：四頁、7 個面板、Rail 都有各自的 expanded 測試檔（§3.2 表），沒有任何一頁的 expanded 只靠手動驗證。
- **SnackBar 測試**：凡是斷言 SnackBar 的新測試，一律以 `MaterialApp(builder: appRootBuilder)` 建立，並在第一次 `pumpWidget` **之前**呼叫 `restoreGlobalHandlersOnTearDown()`（A1；`inspector` 是延遲初始化的頂層 final，首次 build 時才改寫全域 handler）。少了 `appRootBuilder` 的 root Scaffold，並排的兩欄都會被當成 root，測試會看到兩條 SnackBar；這是測試環境的假象，不是產品行為。
- **字型**：flutter_test 預設的 FlutterTest 字型每個字的寬度等於字級，英文 label 比實機寬很多。C1 把 Rail label 寬固定，en 測試與實機的版面才會一致。
- **檔案位置**：元件測試放 `test/component/`，頁面測試放 `test/flow/<模組>/`，helper 放 `test/helpers/`。專案沒有 `test/features/component/` 這個目錄。

---

## 5. 破壞性分析

| 影響面 | 可能破壞 | 防護 |
| :--- | :--- | :--- |
| compact／medium 全部版面（AC-1、AC-2） | 任何分支漏判斷點 | 全部分流都經過 `isExpandedWidth`。compact 分支：<br>- `showAdaptiveSheet` 逐參數等同原呼叫<br>- `MasterDetailLayout` 只多一層 `KeyedSubtree`，render tree 不變<br>- `MainPage` 回傳同一個 Scaffold<br>既有約 712 個測試在 800 寬不經修改全數通過。 |
| 3 個詳情頁的 route 契約 | 參數讀取、pop 回傳值、BLoC 建立點 | 預設建構式與 route 路徑逐行不變；`routesTable` 只把 `create` 換成同等的 `fromGetIt()`。由 `restaurant_detail_page_test`、`food_map_detail_page_test`、`favor_page_test`、`food_crawl_sheet_test` 守住。 |
| FCM 冷啟動（R-1） | 內嵌詳情讀到推播那間店 | 內嵌時以 `??` 短路，不碰 ModalRoute。有專門測試（D1-2 #1）。 |
| 宿主頁被 pop（AC-6） | AppBar 自動補 `BackButton` | `automaticallyImplyLeading: false`。在可 pop 的 host 中斷言沒有 `BackButton`（D1-2、D1-3、D1-4、D2-3、D2-4）。 |
| 插頁廣告（R-13） | 雙欄切換觸發非預期插頁 | 內嵌不計次，有測試（D1-2 #3）；整頁 push 的入口計次不變（對照組測試）。 |
| SnackBar（R-11） | 以為需要外包 root Scaffold 而多加一層；或測試漏掉 `appRootBuilder`，誤判為兩條 | 產品沿用 `appRootBuilder` 的 root Scaffold，不新增任何層。測試一律用 `appRootBuilder`（§4）；D2-1、D2-2、D2-5 斷言只出現一次且寬度等於視窗寬。 |
| 右欄收藏狀態（H1） | 縮窄再拉寬後愛心回到舊值，再按一次寫入反方向 | `onFavorChanged` 交出新 entity，宿主覆寫選取。D1-2 #5、#8，D2-2、D2-3 的跨斷點愛心測試。 |
| 行動平台的主捲動 | 左右兩欄同時接上 route 的 `PrimaryScrollController`：點狀態列時兩欄一起回頂，存取 `position` 時觸發多重附著斷言 | 右欄以 `PrimaryScrollController.none` 隔開；D2-1 測試。 |
| `DrawerWidget` 重構 | 項目順序、文案、圖示走樣 | 建構式不變；`drawer_widget_test`、`main_page_test` 守住；C1 新增 `items` 的順序斷言。 |
| 7 個 sheet | 回傳值、關閉語意、巢狀導覽 | `show()` 簽名不變；B2–B6 逐一測試回傳契約、先 pop 再 push、巢狀 Dialog、站點返回同步。 |
| 跨斷點（R-5） | 狀態遺失、例外 | 選取存在宿主 State；左欄以 GlobalKey 保存；右欄重建後重新載入。每頁一個跨斷點測試。已開啟的 modal 不切換形式（以 route 型別判斷）。 |
| 矮視窗（R-8、R-14） | Rail 或 Dialog 溢出 | Rail 設 `scrollable: true`；#1 在可用高度低於 280 時整個面板可捲動；#4 在 Dialog 內補捲動。915×412 加狀態列與鍵盤的測試（#1 另含 4 行輸入）。 |
| Web 閘門（R-12） | 引入 `dart:io` | 新增檔案只依賴 `flutter/material`；D2-6 用 grep 檢查。 |
| 效能 | `MediaQuery.sizeOf` 讓頁面在每次視窗縮放時重建 | 只有視窗大小改變才會觸發，行動裝置上只發生在旋轉。屬於可接受的成本，不另寫 `InheritedModel`。 |

---

## 6. 回滾點

| 回滾點 | 時機 | 方式 | 影響 |
| :--- | :--- | :--- | :--- |
| **RB-0 緊急開關** | 任一階段上線後出現 expanded 專屬問題 | 把 `kExpandedWidthBreakpoint` 改成 `double.infinity`（1 行） | 所有 expanded 分支一次失效：雙欄、Rail、Dialog 全部回到現狀，其餘程式碼不動。 |
| RB-A | A 合併後 | revert A 的 PR | #1–#3 回到讀視窗寬。在 D 合併前沒有可見影響；D 合併後必須連同 D 一起回滾。 |
| RB-B | B 合併後 | revert 單一任務的 commit（B2–B6 各自獨立）；revert B1 時必須連同 B2–B6 | 對應的 sheet 回到 BottomSheet。 |
| RB-C | C 合併後 | revert C2 即恢復 Drawer；C1 是純重構，可以保留 | 主頁導覽回到 Drawer。 |
| RB-D1 | D1 合併後 | 新增的 API 在 D2 前沒有呼叫端，revert 無副作用；D2 已合併時，必須先 revert D2 | 沒有影響。 |
| RB-D2 | D2 合併後 | 依頁面 revert D2-2～D2-5（各自獨立）；D2-1 最後 revert | 對應頁面回到單欄 push。 |

---

## 7. 待使用者確認與已知限制

### 7.1 待確認

> ✅ 2026-12-08 使用者確認：以下四項全部採計畫預設（清單欄 360、沿用 `CupertinoActionSheet`、雙欄不計插頁、兩欄各自 AppBar 並排且 Rail label 折兩行）。

1. **清單欄寬固定 360**：理由見 §1.3 定案 1。若偏好較寬的清單，可改為 400，但 840 寬時主頁詳情欄會降到約 358。
2. **#7 導航選單外觀**：expanded 時沿用 iOS 風格的 `CupertinoActionSheet` 置中顯示，寬度上限 640。若希望改成 Material `SimpleDialog`，B6 約多 30 行。
3. **雙欄不另計插頁**：R-13 定案為內嵌不計次，而且不設替代時機。這代表 iPad 與大螢幕 Android 橫放在雙欄瀏覽時，插頁曝光會下降。請確認可以接受這個營收取捨。
4. **雙欄外觀**：
   - 左欄保留宿主原本的 AppBar，右欄詳情有自己的 AppBar，兩條 AppBar 並排。
   - 主頁 Rail 為全高，位於 AppBar 左側（M3 標準版型）。
   - 若希望 AppBar 橫跨兩欄，必須改用 §1.2 #2 方案 C，代價是逐頁搬移 FAB、底部列與 Banner。
   - Rail label 寬度上限 64：en 的較長 label（"favorite stores"、"Filter Rules"、"Foodie Notes"）會折成兩行，換來 Rail 寬固定 80、840 寬時主頁詳情欄維持 398。若偏好單行 label，Rail 在 macOS 會被撐到約 120，詳情欄降到約 358。

### 7.2 已知限制（本次不處理，由測試鎖定現況）

1. **主頁 A → B → A 的收藏狀態**：在右欄切換 A 的收藏後改選 B、再選回 A，選取取自左欄清單裡的 A，而清單沒有隨收藏切換更新，愛心會顯示舊值。現行 compact 從清單再次進入同一間店也是同樣行為（`restaurant_info_list_widget.dart:115–127` 不處理返回值），屬既有問題。修正需要讓 MainBloc 的清單吸收收藏變更，超出規格 §5.2「不改 BLoC」的範圍。
2. **收藏頁多選中切換收藏**：在右欄切換收藏會觸發 `FetchFavorInfoEvent`，FavorBloc 先 emit `InProgress`（`favor_bloc.dart:17–19`），左欄閃一次骨架；`_syncSelectionWithState` 也因狀態不是 `Success` 而退出多選（`favor_page.dart:85–90`）。compact 下多選時無法開詳情，所以這是雙欄才會出現的行為。要消除它需要靜默刷新的事件，屬 BLoC 變更；本次只以 D2-3 的測試鎖定現行行為。
3. **矮視窗加鍵盤的 AI 對話**：915×412、狀態列 24、鍵盤 200 時，Dialog 可用高度約 140，低於面板最小高度 280，整個面板改為可捲動，頁首（含關閉鍵）會被捲出畫面，點遮罩仍可關閉（B4）。若 B4 的矮視窗測試在實作時無法通過，AC-11「輸入列可見、不溢出」在此情境不成立，須在此改註記並回報。

---

## 8. 可選執行方式

1. **Subagent-Driven（本 session 逐批執行）**：依 Batch A → (B ∥ C) → D1 → D2 推進。批內並行的任務分派給不同 subagent，每個任務完成後由獨立 verifier 做兩階段驗收（先查規格符合度，再查程式碼品質），並暫停確認。適合需要逐個 review 的情況。
2. **Parallel Session**：STAGE 1 建好 worktree 後，B 與 C 各開一個 session 並行。D1 合併後，D2-2～D2-5 可再分成 4 個 session。適合想縮短工期的情況，但 `component_barrel.dart` 與 `main_page.dart` 必須遵守表內的先後順序。
