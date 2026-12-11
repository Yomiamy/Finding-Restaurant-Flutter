# 功能規格：UI-9.3 響應式版面（寬螢幕雙欄、NavigationRail、Sheet → Dialog）

- **建立日期**：2026-12-07
- **負責角色**：Flutter UI/UX 專家
- **狀態**：規劃中 (Draft)。開放問題已於 2026-12-07 全數決議；同日推翻「內容最大寬度」相關決議（見 §9 決議紀錄）
- **關聯**：
  - 需求來源：`docs/brainstorm/2026-12-04-features-brainstorm.md` §9.6 `UI-9.3`（第 2170 行）、effort 偏差提醒（第 2179 行）、§9.4 版面差距（第 2118 行）
  - 前置依賴：`A-9.6`（macOS 最小內容尺寸 360×640，`macos/Runner/MainFlutterWindow.swift:11`）、`UI-9.4`（`AppScrollBehavior`，已完成）
  - 相關但不在本範圍：`A-9.4`（深層連結：詳情頁只憑 `id` 自足渲染、`onGenerateRoute`）、`D-9.3`（不導入 `go_router`）
  - 執行環境實查：`fvm` 預設 Flutter 3.47.1（`pubspec.yaml` 要求 `flutter: '>=3.44.1'`；`.claude/rules/flutter-styles.md` 標示的 3.35 已過時）。本文引用的框架行為以 3.47.1 SDK 原始碼為準。

---

## 1. 需求背景與痛點 (Problem & Background)

### 1.1 現況與痛點（2026-12-07 實查）

- **版面全寬撐滿**：`lib/` 沒有任何 `LayoutBuilder` 斷點、沒有 `NavigationRail`、也沒有全域內容寬度上限；唯一的寬度上限是 `lib/flow/splash/view/splash_page.dart:108` 的局部 `ConstrainedBox(maxWidth: ThemeSize.size320)`。macOS 視窗拉到 1440 寬時，`RestaurantItemCell`、`FoodMapSummaryCard` 這類手機尺寸的卡片會被拉成 1440 寬的長條。本功能只透過雙欄化改善四個清單頁，其餘頁面維持撐滿（見 §5.3 已知取捨）。
- **寬度寫死成視窗寬**：有 7 處用 `MediaQuery` 取「視窗」寬度決定元件尺寸（見 §6.4）。元件一旦不再佔滿整個視窗，例如放進雙欄的右欄，尺寸就會算錯。例如詳情頁相簿縮圖的邊長是視窗寬 / 3.2，1440 寬時每張 450px。
- **導覽只有 Drawer**：主頁唯一的導覽是 `DrawerWidget`（`lib/flow/main/view/drawer_widget.dart`，7 項）。桌面上得先點漢堡鍵展開，點任一項時會先 `pop` 掉 Drawer，下一幀才執行動作。
- **清單進詳情一律整頁 `push`**：寬螢幕上清單和詳情無法並排，想看下一間店就得先返回。
- **Sheet 從底部升起**：6 個 `showModalBottomSheet` 在 M3 預設下，寬度已被框架限制在 640（Flutter 3.47.1 `material/bottom_sheet.dart:1489` 的 `_BottomSheetDefaultsM3.constraints = BoxConstraints(maxWidth: 640)`，本專案 `useMaterial3: true`）。但面板仍貼在底部、高度佔視窗 88%，桌面使用者得把視線移到螢幕底部。`RestaurantInfoCell` 的 `showCupertinoModalPopup` → `CupertinoActionSheet` 寬度在直向時取視窗寬、橫向時取視窗高（SDK `cupertino/dialog.dart:1331`），1440×900 視窗下會是約 900 寬的貼底選單。

> **brief Q1 描述更正**：BottomSheet 並不是「滿寬」，M3 已經限寬 640。真正的痛點是「貼在底部、高 88%」的呈現方式，跟寬度無關。這項更正**不影響範圍**（仍做 Sheet → Dialog）。

### 1.2 目標 (Goals)

1. 視窗寬 < 840 時與現狀完全一致，不分平台；compact（< 600）與 medium（600–839）都不變。
2. expanded（≥ 840）：四個清單頁改為 master-detail 雙欄；主頁以 `NavigationRail` 取代 Drawer；7 個 sheet 改以 Dialog 呈現。
3. 拿掉「元件寬度 = 視窗寬度」的假設，讓會被內嵌進右欄的元件改用所在容器的寬度排版。

### 1.3 使用者故事 (User Stories)

- **US-1**：身為 macOS 使用者，我把視窗拉到 1440 寬瀏覽主頁時，希望左邊是餐廳清單、右邊直接顯示我點選的餐廳詳情。換一間店只要點左邊，不必來回返回。
- **US-2**：身為 macOS 使用者，我在收藏、探店筆記、美食地圖頁也能用同樣的雙欄方式瀏覽。
- **US-3**：身為 macOS 使用者，寬螢幕主頁的導覽功能常駐在左側，不必先打開抽屜。
- **US-4**：身為 macOS 使用者，打開 AI 美食家、菜單辨識、食記巡禮等面板時，面板出現在視窗中央，而不是從螢幕底部升起。
- **US-5**：身為桌面使用者，在四個清單頁上，卡片限縮在左欄，不會被拉成 1440 寬的長條。
- **US-6**：身為手機直向使用者（視窗寬 < 600），我的介面與操作完全不變。
- **US-7**：身為 iPad 或 Android 橫放使用者，寬度達到 expanded 時，我得到與桌面相同的版面，而且畫面不溢出、不崩壞。

---

## 2. 需求 Brief（gen-grill 審核）

- **Q1 問題定義**：macOS 視窗拉寬時（日後 Web 亦同），所有頁面都撐滿全寬：列表／卡片被拉長、BottomSheet 從底部展開、Drawer 導覽在桌面上不順手。
- **Q2 觸發場景**：macOS 使用者把視窗從 800 拉到 1440 寬瀏覽主頁、收藏、筆記、美食地圖，或開啟 AI 美食家／菜單辨識／食記巡禮等 Sheet。
- **Q3 成功標準**：依 M3 window size class 斷點。< 600 compact 完全維持現狀（手機零變化）；600–839 medium 也維持單欄現狀，僅受最大寬度約束；≥ 840 expanded 時：
  - (a) 主頁、收藏（`FavorPage`）、筆記（`NotesFeedPage`）、美食地圖（`FoodMapsPage`）四個清單頁採 master-detail 雙欄：左欄清單，右欄內嵌詳情（`RestaurantDetailPage`／`NoteDetailPage`／`FoodMapDetailPage`）；點擊時切換右欄，不 push
  - (b) 主頁以 `NavigationRail` 取代 Drawer
  - (c) 7 個 BottomSheet 改以 Dialog 呈現
  - (d) ~~內容最大寬度一律生效~~ → **使用者決議移除（2026-12-07）**，移到 §5.2 範圍外並附理由，見 §9 決議 6
  - 驗收：macOS 拖拉視窗 360→1440 實測 + widget test 覆蓋窄／寬兩種寬度。
- **Q4 範圍邊界**：`NavigationRail` 僅放主頁，7 項行為不變（篩選、列表／地圖切換、定位重置三個動作照常執行；收藏、美食地圖、探店筆記、設定照常 push）。不做常駐 Shell、不重構路由、不導入 `go_router`（專案決議用內建 `onGenerateRoute`）。Web 不驗證（Broker 前置未完成）。< 600 的版面不動。
- **Q5 既有覆蓋實查**：無 `NavigationRail`、無 `LayoutBuilder` 斷點、無全域 maxWidth（只有 `splash_page.dart:108` 的局部 `ConstrainedBox`）。導覽為 7 項 Drawer。BottomSheet 有：`ai_foodie_sheet`、`food_crawl_sheet`、`add_to_food_map_sheet`、`import_favorites_sheet`、`note_restaurant_summary_sheet`、`menu_vision_sheet`（`showModalBottomSheet`），以及 `restaurant_info_cell` 的 `showCupertinoModalPopup`。`MediaQuery` 用在 11 個檔案。macOS 最小視窗為 360×640。

> **決議後的修訂**：
> 1. brief Q3 的「手機零變化」改以寬度定義，不分平台（§9 決議 1）。
> 2. 「medium 受最大寬度約束」連同 (d) 一併移除，medium 改為完全維持現狀（§9 決議 6）。
>
> 兩者合起來：**視窗寬 < 840 一律與現狀一致**，只有 expanded 會改變版面。

---

## 3. 斷點與行為矩陣

| 寬度類別 | 視窗寬度（logical px） | 典型裝置／情境 | 主頁導覽 | 四個清單頁 | 7 個 Sheet |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **compact** | < 600 | 所有手機直向、macOS 窄視窗、iPad 分割畫面的窄側 | Drawer（現狀） | 點擊 push（現狀） | BottomSheet／Cupertino popup（現狀） |
| **medium** | 600–839 | 部分 Android 手機橫放、iPad 直向（mini、11 吋等）、Android 平板直向、macOS 中等視窗 | Drawer（現狀） | 點擊 push（現狀） | BottomSheet（現狀） |
| **expanded** | ≥ 840 | 大螢幕 Android 手機橫放、iPad 13 吋直向、所有 iPad 橫向、macOS 寬視窗 | `NavigationRail` | master-detail | 置中 Dialog（寬度上限 640） |

- 版面骨架**只看視窗寬度**（`MediaQuery.sizeOf`），不分平台，也不設高度門檻（§9 決議 1）。斷點只決定用哪一種骨架；會內嵌進右欄的元件，內部尺寸改取所在容器的寬度（AC-4）。
- compact 與 medium 行為相同。保留兩個類別名稱，只是為了對齊 M3 用語與 brief 原文。
- 所有頁面都不設內容寬度上限（§9 決議 6）。非雙欄頁在寬視窗下照現狀撐滿。

---

## 4. 驗收條件 (Acceptance Criteria)

### AC-1：視窗寬 < 600 零行為變化（必過）

「零變化」以視窗寬度定義，不以裝置類型定義（§9 決議 1）。不論平台，視窗寬度 < 600 時，下列各項都必須與 `main` 分支現狀一致：

- 主頁 `Scaffold.drawer` 為 `DrawerWidget`，AppBar 左側為 `Icons.menu`，畫面上沒有 `NavigationRail`。
- 四個清單頁點擊項目時，仍以既有的 `pushNamed`／`pushNamedAndRemoveUntil` 進入詳情頁。路由名稱、`arguments` 型別、返回值語意都不變：`FavorPage` 讀 `bool?`，`FoodMapsPage` 返回後送 `RefreshFoodMaps`。
- 7 個入口仍以 `showModalBottomSheet`／`showCupertinoModalPopup` 呈現，參數不變：`isScrollControlled`、`useSafeArea`、`DraggableScrollableSheet` 的 0.88／0.5／0.95、`FractionallySizedBox` 的 0.88。
- 在 360、390、430 寬下，§6.4 #1–#3 的元件量測值與改動前一致。
- **驗證**：新增 compact 寬度（建議 390×844）的 widget test 斷言上述結構；既有測試全數通過（約 712 個，以 `testWidgets`／`test`／`blocTest` 呼叫數計，2026-12-07 實查）。

### AC-2：medium（600–839）完全維持現狀（必過）

- 視窗寬度 600–839 時，不論平台，行為與 AC-1 完全相同：Drawer、push、BottomSheet，沒有內容寬度上限，版面與現狀逐項一致（§9 決議 6）。
- 合起來的結果是：**寬 < 840 時版面與現狀完全一致**。會因本功能改變版面的行動裝置，只有進入 expanded 的那些，這是已接受的後果：
  - Android 手機未鎖方向，橫放時寬度約 640–930dp。寬度 ≥ 840 的大螢幕機種會進入 expanded，此時高度只有約 360–412dp；寬度 600–839 的機種維持現狀。
  - iPad 支援四個方向（`ios/Runner/Info.plist:269–275`）。直向時 13 吋機種（1024–1032pt）進入 expanded，mini 與 11 吋等機種（744–834pt）維持現狀；橫向一律進入 expanded。
  - Android 平板與摺疊機展開態同理。
  - iPhone 鎖直向（`ios/Runner/Info.plist:265–268`），寬度恆 < 600，不受影響。
- 既有測試的預設畫面 800×600 落在 medium，因此本功能不會改變它們看到的版面。既有測試必須**不經修改**全數通過。

### AC-3：已移除

原「內容最大寬度 W」已由使用者於 2026-12-07 決議移除（§9 決議 6）。保留此編號，是為了讓 AC-4 之後的編號與先前的討論對得上。

### AC-4：內嵌元件不得假設視窗寬度

- §6.4 表中 #1–#3（`RestaurantDetailPage` 內的頁首圖、相簿縮圖與詳情骨架）改用所在容器的寬度。這是雙欄內嵌的前提：右欄寬度小於視窗寬度。
- #4–#7 不在必要範圍。它們不是只在全寬頁面出現，就是已被父層約束截斷，理由見 §6.4。
- **驗證**：視窗 1440 寬、把 `RestaurantDetailPage` 放進寬 480 的容器時，頁首圖寬度為 480，相簿縮圖邊長依容器寬度計算（不得等於 1440 / 3.2），且沒有 RenderFlex overflow。compact 下的數值與現狀一致（AC-1）。

### AC-5：主頁 NavigationRail（expanded）

- 視窗 ≥ 840 時，主頁左側顯示 `NavigationRail`。項目的圖示、文案、順序與 `DrawerWidget` 完全一致：
  1. 篩選
  2. 列表／地圖切換：僅在 `platformCapabilities().mapMode` 為 true 時出現，文案隨 `isListMode` 切換
  3. 定位重置
  4. 收藏
  5. 美食地圖
  6. 探店筆記
  7. 設定
- 點擊行為與 Drawer 的對應項相同：
  - 篩選：push `FilterPage`，並套用回傳的 `FilterConfigs`。
  - 列表／地圖切換：執行 `_toggleViewMode`。
  - 定位重置：送出 `Reset`。
  - 收藏、探店筆記、設定：push。
  - 美食地圖：訪客導向 `SignInPage`，已登入則 push `FoodMapsPage`。
  - 點擊前不需關閉任何面板，因為沒有 Drawer 可 pop。
- Rail 沒有選取中狀態，因為所有項目都是動作（`selectedIndex` 為 null）。
- expanded 下 AppBar 不顯示漢堡鍵，`Scaffold.drawer` 為 null；搜尋與 AI 按鈕保留。
- 840×640（macOS 最小高度）下 Rail 不溢出。
- Android 手機橫放進入 expanded 時（例如 915×412dp，扣除狀態列與 AppBar 後可用高度約 300），Rail 可捲動、不溢出。

### AC-6：master-detail 通則（expanded，四頁共通）

- 版面為左欄清單、右欄詳情。右欄還沒有選取時顯示佔位畫面，文案走多語系（`S.current.xxx`）。
- 點擊左欄項目時，右欄切換為該項詳情，`Navigator` 的路由堆疊深度不變（不 push）。
- 右欄詳情不顯示返回鍵，右欄內的任何操作都不得 pop 掉宿主頁面。
- 切換選取時，前一項詳情的 BLoC 與資源（例如影片控制器）會被釋放，新詳情以新的 BLoC 從頭載入，不會出現前一項的殘留資料。
- 從右欄詳情再往下的導覽，維持現有的 push，或依 AC-11 改成 Dialog。涵蓋 `PhotoViewer`、`SignInPage`、從詳情開出的面板，以及美食地圖詳情內點餐廳。返回後回到雙欄畫面，選取不變。
- 選取會一直保留，直到資料失效。清單重新載入不會清掉右欄，因為詳情會自行載入、不依賴清單；美食地圖被刪除或退出時例外，見 AC-10。
- **跨越斷點時**（§9 決議 4）：
  - 從 expanded 縮到 < 840（包含行動裝置旋轉）：退回單欄清單，選取保留在記憶體中，不自動 push 詳情。
  - 再拉寬到 ≥ 840：右欄恢復顯示原本的選取；若該選取已失效（例如地圖已被刪除），改顯示佔位畫面。恢復的是「選取」，詳情內容可以重新載入；是否保留先前的載入結果由 STAGE 0b 決定。
  - 過程中不得拋出例外。
- **插頁廣告（暫定方向，細節由 STAGE 0b 決定）**：內嵌於右欄的 `RestaurantDetailPage` 不載入插頁廣告，也不扣 `AdCounterManager` 計數；整頁 push 的詳情維持現行規則（每 3 次載入一次）。雙欄下是否改用其他時機計次，由 STAGE 0b 決定。背景見 §6.2 第 6 點與 R-13。

### AC-7：主頁

- 只有列表模式套用 master-detail。地圖模式（僅 Android／iOS）不套用，`MapWidget` 卡片維持 push，地圖照現狀撐滿主體區域。
- 以下入口仍整頁 push `RestaurantDetailPage`，不改成右欄：
  - FCM 推播（`main_page.dart:282`）
  - 搜尋建議（`restaurant_search_delegate.dart:224`）
  - AI 美食家比較卡片
  - 食記巡禮站點
  - 筆記餐廳摘要

### AC-8：收藏（FavorPage）

- 在右欄切換收藏狀態後，左欄收藏清單重新載入，效果等同現行 `needRefresh` 為 true。
- 若被取消收藏的店正是右欄的選取項：左欄移除該項，右欄維持顯示，使用者可以再次收藏。
- 多選模式（食記巡禮）下，點擊左欄只切換勾選，不改變右欄；`FavorCrawlBottomBar` 不遮住右欄內容。
- 從 `FoodCrawlSheet`（expanded 時為 Dialog）點站點仍整頁 push 詳情，返回後的收藏同步行為不變。

### AC-9：探店筆記（NotesFeedPage）

- 右欄顯示 `NoteDetailPage`，沿用既有的 `initialNote` 建構式參數。
- 切換到另一則食記時，前一則影片停止播放並釋放，不殘留聲音。
- 瀑布流維持 2 欄，在左欄寬度內排版不溢出。
- 食記卡片與詳情頁的餐廳標籤所開啟的摘要面板，呈現方式依 AC-11。

### AC-10：美食地圖（FoodMapsPage）

- 右欄顯示 `FoodMapDetailPage`。
- 在右欄投票、移除餐廳、匯入收藏、編輯短評後，左欄卡片的計數（成員數、餐廳數）在操作完成後更新，效果等同現行「返回後 `RefreshFoodMaps`」。
- 在左欄刪除或退出右欄正在顯示的地圖，成功後右欄回到佔位畫面。
- 「建立地圖」FAB 不遮住右欄內容。
- 在右欄點餐廳時，整頁 push `RestaurantDetailPage`（行為不變）。

### AC-11：Sheet → Dialog（expanded）

適用以下 7 個入口：

| # | 元件 | 開啟入口 |
| :---: | :--- | :--- |
| 1 | `AiFoodieSheet.show` | 主頁 AppBar 的 AI 按鈕 |
| 2 | `FoodCrawlSheet.show` | `FavorPage` 多選後產生行程 |
| 3 | `AddToFoodMapSheet.show` | `RestaurantDetailPage` AppBar |
| 4 | `ImportFavoritesSheet.show` | `FoodMapDetailPage` AppBar 與空畫面 |
| 5 | `NoteRestaurantSummarySheet.show` | 瀑布流卡片標籤、`NoteDetailPage` 標籤 |
| 6 | `MenuVisionSheet.show` | `RestaurantDetailPage` AppBar |
| 7 | `RestaurantInfoCell` 導航選單（`showCupertinoModalPopup`） | 詳情頁靜態地圖縮圖 |

- 呈現方式依**開啟當下**的視窗寬度判定：expanded 為置中 Dialog，compact／medium 維持現狀（AC-1、AC-2）。
- 各 sheet 公開的 `show(...)` 靜態方法簽名不變，呼叫端不需修改。
- **尺寸**：Dialog 寬度上限 640，與 M3 bottom sheet 預設上限一致（§9 決議 2；這屬於 Dialog 本身，不是頁面寬度上限）。高度分兩類：
  - 原本用 0.88 比例的（#1、#2、#6）：高度不超過「視窗高 × 0.88」。
  - 原本依內容自適應的（#3、#4、#5、#7）：依內容高度呈現，超出時可捲動。
- **外觀**：不顯示拖曳把手，Dialog 四角皆為圓角（原本只有上緣圓角）。
- **回傳契約不變**：
  - `ImportFavoritesSheet.show` 回傳 `Future<bool?>`：匯入成功為 `true`、取消為 `false`、點遮罩為 `null`。
  - `AddToFoodMapSheet` 成功後先關閉，再以 SnackBar 提示。
  - `FoodCrawlSheet` 從站點進詳情、返回後的收藏同步（`SyncFoodCrawlStopFavorEvent`、`onFavorChanged`）不變。
  - `NoteRestaurantSummarySheet` 進詳情前先關閉自己。
- **關閉**：點遮罩即關閉，等同現行的下滑關閉。
- **含輸入框的面板**（#1 AI 對話、#3 新建地圖與備註）：
  - 輸入列不被鍵盤遮住，實體鍵盤 Enter 送出（UI-9.4）的行為不變。
  - Android 手機橫放進入 expanded（高度約 400dp）並彈出軟鍵盤時，輸入列仍可見，Dialog 不溢出。
- **導航選單（#7）**：expanded 下改為置中 Dialog，選項（路線導航、街景、取消）與行為不變。
- **巢狀 Dialog**：從 Dialog 內開出的 `DecisionRouletteDialog`（260×260）仍可正常開啟。
- **跨斷點**：面板開啟期間，若視窗縮放或裝置旋轉跨越斷點，面板維持開啟時的呈現形式直到關閉，過程中不溢出、不拋例外。

### AC-12：縮放、旋轉與裝置實測（手動）

- **macOS**：以 `flutter run -d macos` 啟動，視窗寬度依序拖拉 360 → 599 → 600 → 839 → 840 → 1440 → 360。
  - 主頁、收藏、筆記、美食地圖各走一次，7 個面板各開一次。
  - 全程不得出現 RenderFlex overflow 條紋，debug console 不得有 exception。
  - < 840 的每個寬度下，版面與現狀一致。
  - 高度維持最小值 640，在 840 寬時再檢查一次。
- **iPad（實機或模擬器）**：
  - 至少涵蓋一台直向落在 medium 的機型（例如 iPad 11 吋，應與現狀一致），以及一台直向落在 expanded 的機型（例如 iPad 13 吋）。
  - 直向、橫向各走一次上述四頁與 7 個面板。
  - 在雙欄有選取時旋轉裝置，確認 AC-6 的跨斷點行為。
  - 不得有 overflow 或 exception。
- **Android 手機橫放（實機或模擬器）**：
  - 至少涵蓋一台橫放落在 expanded 的機型（例如寬約 915dp），以及一台落在 medium 的機型（例如寬約 780dp，應與現狀一致）。
  - 檢查四頁、7 個面板、Rail 捲動（AC-5），以及彈出軟鍵盤時的 #1／#3 Dialog（AC-11）。
  - 不得有 overflow 或 exception。
- **行動裝置的廣告**：在有廣告能力的裝置（iPad、Android）上，於雙欄右欄連續切換店家時，不會跳出插頁廣告。依 AC-6 的暫定方向，細節依 STAGE 0b 定案。

### AC-13：自動化驗證

- widget test 覆蓋兩種寬度（compact 建議 390×844，expanded 建議 1280×800）：
  - **主頁**：compact 有 Drawer、沒有 Rail；expanded 有 Rail、沒有漢堡鍵，點擊 Rail 項目會觸發對應的 callback。
  - **四個清單頁**：compact 點擊後 push 路由；expanded 點擊後右欄出現對應詳情、路由堆疊不變，切換選取後顯示新項目。
  - **7 個面板**：compact 為 BottomSheet（#7 為 `CupertinoActionSheet`），expanded 為 Dialog；並測試回傳契約（`ImportFavoritesSheet` 的 `bool?`）。
  - **AC-4**：容器寬度量測。
- **矮視窗**：補一組 915×412 的尺寸（模擬 Android 手機橫放），驗證主頁 Rail 與 #1 Dialog 不溢出。
- **跨斷點**：surface 從 1280 寬縮到 390，再放回 1280，選取能恢復（AC-6）。
- **插頁計數**：內嵌詳情不扣插頁計數。斷言細節待 STAGE 0b 定案規則後補上。
- **全專案**：既有測試不經修改全數通過，`flutter analyze` 零 issue，`flutter build macos` 成功（依 D-9.8，macOS 由每個 PR 在本機建置驗收）。斷點不分平台，因此 expanded 測試不需要覆寫目標平台。

---

## 5. 範圍邊界 (Scope)

### 5.1 範圍內

- 斷點判定：只看寬度，不分平台；只有 expanded 會改變版面。
- §6.4 #1–#3 的寬度假設修正，作為雙欄內嵌的前提。
- 主頁 expanded 時的 `NavigationRail`。
- 四個清單頁 expanded 時的 master-detail，以及三個詳情頁為了內嵌所需的調整，包括內嵌模式的插頁廣告行為（細節由 STAGE 0b 決定）。
- 7 個 sheet 在 expanded 時改以 Dialog 呈現，寬度上限 640。
- 對應的多語系佔位文案（`intl_en.arb`、`intl_zh_TW.arb`）。
- 行動裝置進入 expanded 時的 overflow 驗證（iPad、Android 橫放，AC-12）。

### 5.2 範圍外

- **brief Q3 (d)「內容最大寬度一律生效」：使用者決議移除（2026-12-07，§9 決議 6）**。理由是兩側留白不好看，尤其 `PhotoViewer` 會出現黑邊、地圖畫布被裁窄，使用者寧可維持原樣撐滿。所有頁面都不設內容寬度上限。
- `NavigationRail` 只放主頁。不做常駐 Shell：從 Rail 進入收藏等頁面後是整頁顯示，頁面內沒有 Rail。
- 不重構路由：`routesTable` 既有 12 個 route 名稱，以及各 `pushNamed` 呼叫點的 `arguments` 契約都不變。不加 `onGenerateRoute`（屬 A-9.4），不導入 `go_router`（D-9.3）。
- 不做 Web 驗證（Broker 前置未完成）。但共用程式碼不得引入 `dart:io`，確保 E-9.2 的 `build web` 閘門仍能通過。
- < 840 的版面不動（compact 與 medium 皆然）。
- 不做平台閘門，也不設高度門檻（§9 決議 1）。
- 不做左欄選取項目高亮（§9 決議 5）。
- 其他不做的項目：
  - 讓詳情頁只憑 id 渲染（A-9.4）
  - 可拖曳調整清單欄寬
  - 三欄版面
  - 以鍵盤導覽清單
  - `FilterPage`／`SettingsPage` 雙欄化
  - 深色模式
- 不改任何 BLoC 的事件、狀態與資料層。
- 不調整 macOS 最小視窗尺寸，也不改 iOS／Android 的方向設定。

### 5.3 已知取捨（已接受）

- **非雙欄頁在寬視窗下會被拉長**：`SplashPage`、`PhotoViewer`，以及整頁 push 的詳情頁，在 1440 寬的 macOS 視窗下內容照現狀撐滿。這是 §9 決議 6 的直接結果，code review 不應視為 bug。`SettingsPage`、`FilterPage`、`SignInPage` 已由決議 7 改為底色延伸（內容置中限寬，底色與 AppBar 鋪滿）。
- **`FilterPage` 兩側空白滾輪不捲動**（決議 7）：限寬包含捲動區，macOS 寬視窗下游標在兩側底色上滾動時表單不捲；`SettingsPage` 捲動區維持全寬、兩側可捲。要統一須把限寬移進 `SingleChildScrollView` 並另外限寬底部按鈕，複雜度不值得。
- **地圖卡片換比例的動畫中途改寬度**（決議 8）：點 marker 後 300ms 內改視窗寬度，卡片可能停在相鄰頁，需再滑一次。

---

## 6. 實查盤點與影響分析

### 6.1 路由進入方式與 BLoC 建立點

`lib/main.dart:111` 只設定了 `routes: routesTable`，目前沒有 `onGenerateRoute`。頁面級 BLoC 全部在 `lib/app/routes/routes_table.dart` 以 `BlocProvider` 建立，route pop 時一併關閉。

| 頁面 | routesTable | BLoC 建立點 | 參數取得方式 | 返回鍵 | 呼叫端依賴的返回值 | 進入點 |
| :--- | :---: | :--- | :--- | :--- | :--- | :--- |
| `RestaurantDetailPage` | :31 | `BlocProvider<RestaurantDetailBloc>`；`initState` 取得 bloc，並依廣告能力扣插頁計數 | `didChangeDependencies` 以 `ModalRoute.of(context)!.settings.arguments as Tuple2<RestaurantEntity, dynamic>` 讀取（強制非 null 加強轉），`_isInit` 保證只讀一次 | `Navigator.pop(needRefresh)`，`needRefresh` = 收藏狀態是否改變 | `FavorPage._openDetail`（null 視同 true）；`FoodCrawlSheet._openRestaurantDetail`（true／null 分流） | 主頁列表 `restaurant_info_list_widget.dart:123`、地圖卡片 `map_widget.dart:213`、FCM `main_page.dart:282`、收藏 `favor_page.dart:171`、搜尋 `restaurant_search_delegate.dart:224`、AI `ai_foodie_sheet.dart:96`、食記巡禮 `food_crawl_sheet.dart:117`、筆記摘要 `note_restaurant_summary_sheet.dart:177`、美食地圖詳情 `food_map_detail_page.dart:164` |
| `NoteDetailPage` | :56 | 無 BLoC | `widget.initialNote ?? ModalRoute arguments`（`UgcNoteEntity`），**已有建構式參數** | `Navigator.pop()` | 無 | `notes_feed_page.dart:130`（寫死在 `NoteMasonryCard` 內） |
| `FoodMapDetailPage` | :61 | `BlocProvider<FoodMapDetailBloc>` | `didChangeDependencies` 讀 `ModalRoute` arguments（`FoodMapEntity`，沒有 `!`；缺參數時顯示 mapNotFound） | `Navigator.pop()` | `FoodMapsPage` 返回後一律送 `RefreshFoodMaps` | `food_maps_page.dart:61` |

宿主頁面：`MainPage`（:27，`MainBloc`）、`FavorPage`（:38，`FavorBloc`）、`NotesFeedPage`（:52，`NotesFeedBloc`）、`FoodMapsPage`（:57，`FoodMapsBloc`）。

### 6.2 「詳情頁內嵌右欄」受影響的假設

1. **參數來源失效**：內嵌時，`ModalRoute.of(context)` 拿到的是**宿主頁**的 route。
   - `RestaurantDetailPage` 以 `!` 加強轉讀參數，宿主 `MainPage` 的 arguments 通常是 null，會直接拋例外。
   - 更隱蔽的是 FCM 冷啟動：`fcm_manager.dart:50` 正是帶著 `Tuple2<RestaurantEntity, dynamic>` push `MainPage`。內嵌詳情若以 ModalRoute 作備援，會讀到推播的那間店，而不是使用者點的那間。
   - 因此內嵌模式只能使用建構式參數，不得退回讀取 ModalRoute。
   - `FoodMapDetailPage` 同理：宿主 arguments 為 null 時會顯示 mapNotFound。`NoteDetailPage` 已有 `initialNote`，影響最小。
2. **`_isInit` 一次性初始化**：三個詳情頁都在 `didChangeDependencies` 以 `_isInit` 只讀一次參數（符合 style guide §7.7）。右欄切換選取時，若只換參數、不換 State，畫面不會更新。因此切換時必須連同 BLoC 一起重建詳情子樹，並以選取項的 id 作為 key。
3. **BLoC 生命週期**：
   - 目前 `RestaurantDetailBloc`、`FoodMapDetailBloc` 由 `routesTable` 建立，隨 route pop 關閉。內嵌後沒有 route，BLoC 的建立與關閉必須移到右欄宿主，在切換選取與宿主 dispose 時關閉。
   - 若不這樣做，切換時舊 BLoC 會洩漏，`RestaurantHeadCell`（`restaurant_head_cell.dart:25`）的 `BlocProvider.of<RestaurantDetailBloc>` 也會找不到 provider。
   - `routesTable` 的建立點仍須保留，供 compact／medium 與其他 push 入口使用。這會讓同一頁面有兩個 BLoC 建立點，需要共用工廠避免分歧。
4. **返回鍵會 pop 掉宿主**：三個詳情頁的 AppBar 返回鍵都呼叫 `Navigator.of(context).pop(...)`。內嵌時這會 pop 掉宿主頁，例如從收藏頁直接回到主頁，因此內嵌模式必須隱藏返回鍵。其他 pop 呼叫（`RestaurantInfoCell` 導航選單、`AddToFoodMapSheet`、`MenuVisionSheet`）作用在自己開的 modal route 上，不受影響。
5. **返回值通道消失**：`FavorPage` 依詳情頁 pop 回傳的 `bool?` 決定是否重新載入收藏；`FoodMapsPage` 依「返回」這個時間點重新整理。內嵌沒有 pop，需要替代的通知管道（收藏變更、地圖內容變更）。
6. **插頁廣告計數**：`RestaurantDetailPage.initState` 每建立一次就扣一次插頁計數（每 3 次載入一次插頁）。macOS／Web 沒有廣告能力，不受影響。但 §9 決議 1 採「只看寬度」，iPad（全部橫向與 13 吋直向）和大螢幕 Android 手機橫放都會進入 expanded，而這些裝置有廣告能力。照現狀，右欄每換一間店就計一次，插頁可能在使用者「點清單」時跳出，牴觸 `docs/features/2026-09-04-admob-placement-compliance.md` 對非預期插頁的整改方向。處理方向見 AC-6，細節由 STAGE 0b 決定。
7. **Scaffold 巢狀與跨欄元件**：
   - 詳情頁各有 `Scaffold` 加 `AppBar`，內嵌後成為宿主 Scaffold body 內的巢狀 Scaffold，框架允許這種用法。
   - `context.showAppSnackBar` 走根 `ScaffoldMessenger`（`main.dart:148`），SnackBar 會出現在整個視窗底部，而不是右欄。
   - 宿主的 FAB（`FoodMapsPage`）與 `bottomNavigationBar`（`FavorPage` 的 `FavorCrawlBottomBar`、`MainPage` 的 Banner）預設橫跨全寬，會壓到右欄。行動裝置進入 expanded 時，Banner 也會出現在雙欄版面底部。
8. **點擊導覽寫死在元件內**：主頁的 `RestaurantInfoListWidget` 與 `NoteMasonryCard` 直接在元件內呼叫 Navigator；`FavorPage`、`FoodMapsPage` 則集中在 State 的 `_openDetail`。前兩者要改為由外部注入點擊行為，expanded 時才能改成切換右欄。
9. **影片資源**：`NoteVideoPlayer` 於 `initState` 自動播放並循環。切換食記時舊 controller 必須 dispose，依第 2 點的重建方式即可滿足。
10. **與 A-9.4 的關係**：A-9.4 ① 要讓詳情頁只憑 id 自足渲染。本功能讓詳情頁接受建構式參數，方向一致，但不做 A-9.4（不改資料來源、不加 `onGenerateRoute`）。

### 6.3 7 個 Sheet 的呈現方式與改 Dialog 的差異

| # | 元件（檔案:行） | 目前呈現 | 高度策略 | 關閉／回傳 | 內部導覽 | 改 Dialog 的差異點 |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `AiFoodieSheet`（`ai_foodie_sheet.dart:32`） | `showModalBottomSheet(isScrollControlled, 透明背景)` | `DraggableScrollableSheet(0.88/0.5/0.95)`（:137），加拖曳把手與上緣圓角容器；訊息列表用 sheet 提供的 `ScrollController` 實作「捲到底」 | 關閉鍵 `pop`（:218），無回傳值 | 比較卡片 push 詳情（:96），詳情疊在 sheet 上方；狀態會觸發 `DecisionRouletteDialog` | `DraggableScrollableSheet` 在 Dialog 內無意義，且需要有界高度，必須改用自有的 `ScrollController`，讓「捲到底」與它脫鉤；移除把手。輸入列的 bottom padding 讀 `viewInsets`（:257），但 Dialog 會對子樹做 `MediaQuery.removeViewInsets`（SDK `material/dialog.dart:310`），所以在 Dialog 內這個值為 0，鍵盤改由 Dialog 本身處理 |
| 2 | `FoodCrawlSheet`（`food_crawl_sheet.dart:47`） | `showModalBottomSheet(isScrollControlled, useSafeArea, 透明)` | `FractionallySizedBox(heightFactor: 0.88)`（:171），加上緣圓角；內嵌 `ScaffoldMessenger`／`Scaffold`，SnackBar 顯示在 sheet 內 | 標頭關閉 `pop`（:186），無回傳值 | 點站點時 push 詳情並 await `bool?` 做收藏同步（:110–138）；以 `url_launcher` 外開 | `FractionallySizedBox` 只給高度比例；Dialog 的寬度約束為 min 280、max「視窗寬 − 80」（SDK 預設 `insetPadding` 40×24，`dialog.dart:32`），必須自行加上 640 上限。內嵌的 ScaffoldMessenger 在 Dialog 內照常運作 |
| 3 | `AddToFoodMapSheet`（`add_to_food_map_sheet.dart:25`） | `showModalBottomSheet(isScrollControlled, useSafeArea, surface, 上緣圓角 16)` | 依內容自適應：`SafeArea(top:false)`，bottom padding 加上 `viewInsets`（:119）；地圖清單 maxHeight 220（:300） | 成功時先取根 `ScaffoldMessenger`，再 `pop`，再顯示 SnackBar（:130–132）；取消時 `pop`（:244） | 未登入的導向由呼叫端在開啟前判斷 | 含 3 個 `TextField`；`viewInsets` 的情況同 #1。從右欄內嵌詳情開啟時，`showDialog` 預設 `useRootNavigator: true`，會掛在根 Navigator 上，不受右欄影響 |
| 4 | `ImportFavoritesSheet`（`import_favorites_sheet.dart:32`） | `showModalBottomSheet<bool>`，參數同 #3 | 依內容自適應；清單 maxHeight 320（:241） | 成功 `pop(true)`（:119）、取消 `pop(false)`（:153）、下滑關閉為 null；呼叫端只在 `== true` 時重新整理 | 無 | 必須保留 `Future<bool?>` 回傳型別與三種值的語意。清單 maxHeight 320 在 Android 橫放（高約 400）時會超過可用高度，需要可捲動 |
| 5 | `NoteRestaurantSummarySheet`（`note_restaurant_summary_sheet.dart:37`） | 參數同 #3 | `SafeArea(top:false)` 加 `SingleChildScrollView`，依內容自適應 | 關閉鍵 `pop`（:302） | 進詳情時先 pop 自身，再以同一個 Navigator push 詳情（:170–188） | 「先 pop 再 push」在 Dialog 中同樣成立；兩個入口在 expanded 時都位於雙欄頁內 |
| 6 | `MenuVisionSheet`（`menu_vision_sheet.dart:35`） | 參數同 #3，上緣圓角 24 | `FractionallySizedBox(heightFactor: 0.88)`（:94），header 加 `Expanded` 內容 | 關閉 `pop`（:229） | 選圖（macOS 只能選檔案；具相機的行動裝置保留拍照入口，A-9.6） | 寬度問題同 #2；`autoStartCapture` 在 Dialog 開啟後同樣會觸發 |
| 7 | `RestaurantInfoCell` 導航選單（`restaurant_info_cell.dart:65`） | `showCupertinoModalPopup` 加 `CupertinoActionSheet`（:217） | 選單寬度在直向時取視窗寬、橫向時取視窗高（SDK `cupertino/dialog.dart:1331`） | 各選項 `Navigator.pop(context)`（:225、:243、:263），pop 的是這個 popup 自己 | 外開 Google Maps 路線或街景 | 不是 Material sheet，改 Dialog 必須換元件，用哪個元件由 STAGE 0b 決定；pop 對象仍是自己，行為可以保留 |

**共通差異**：

- **開啟 API**：`showModalBottomSheet` 改為 `showDialog`。兩者預設都使用根 Navigator，從右欄內開啟不受巢狀影響。
- **形狀**：上緣圓角改為四角圓角，沒有拖曳把手，也沒有下滑關閉（改為點遮罩關閉）。
- **寬度**：bottom sheet 有 M3 預設的 640 上限，Dialog 沒有對應上限，必須自行設定 640（§9 決議 2）。
- **高度**：`FractionallySizedBox` 與 `DraggableScrollableSheet` 都假設父層給滿高度；Dialog 給的是鬆約束，比例高度會改以「視窗高 − 48」為基準。Android 手機橫放時，這個基準只剩約 350dp。
- **鍵盤**：Dialog 自行處理 `viewInsets`，並對子樹移除 insets。行動裝置進入 expanded 時，軟鍵盤也走這條路徑（AC-11）。
- **測試**：#1 的既有測試用 800×2000，#5 用 320×640 與 400×800，都不在 expanded，不受影響。目前沒有任何測試以 `find.byType(BottomSheet)` 做斷言。

### 6.4 寬度假設盤點（brainstorm 第 2179 行所列項目的實際位置）

移除內容最大寬度後（§9 決議 6），只有**會被內嵌進右欄**的元件需要改用容器寬度；只出現在整頁路由中的元件，其容器寬度就等於視窗寬度，不必修改。

**`MediaQuery` 視窗寬度用法（7 處）**

| # | 位置 | 寫法 | 會進右欄嗎 | 處置 |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `features/component/cell/restaurant_detail/restaurant_head_cell.dart:35,41,43,45` | 頁首圖 `width`、`cacheWidth` = 視窗寬 | 會（`RestaurantDetailPage`）：圖寬會被父約束截斷，不會溢出，但 `cacheWidth` 仍以視窗寬解碼，浪費記憶體；錯誤佔位圖也一樣 | **必改**，改取容器寬（AC-4） |
| 2 | `features/component/cell/restaurant_detail/restaurant_image_cell.dart:22,53,55` | 縮圖邊長 = 視窗寬 / 3.2；`cacheWidth` = 視窗寬 | 會：1440 視窗下縮圖與列高都是 450px，在右欄內比例失衡 | **必改**，改取容器寬；compact 下數值須等同現狀（R-6） |
| 3 | `features/component/cell/restaurant_detail/restaurant_detail_skeleton.dart:16,136` | 骨架寬、縮圖 = 視窗寬 / 3.2 | 會：問題同 #2；檔頭註解要求骨架與實際 cell 的尺寸同步 | **必改**，與 #2 一起改 |
| 4 | `features/component/cell/main_page/restaurant_item_skeleton.dart:30,38` | `Skeleton` 寬 = 視窗寬（位於 `Expanded` 內） | 會出現在左欄（主頁、收藏的載入骨架），但已被 `Expanded` 截斷，實際無害 | 非必要，可順手改 |
| 5 | `flow/filter/view/segment_control_widget.dart:48` | `SizedBox` 寬 = 視窗寬（`filter_page.dart:97,182`） | 不會：`FilterPage` 一律整頁 push，容器寬即視窗寬 | 不需改 |
| 6 | `flow/signinup/view/sign_in_header_widget.dart:19` | 頁首圖寬 = 視窗寬 | 不會：`SignInPage` 一律整頁 push | 不需改 |
| 7 | `flow/photo_viewer/view/photo_viewer.dart:57-58` | 圖片寬高 = 視窗寬高（位於 `InteractiveViewer` 內） | 不會：`PhotoViewer` 一律整頁 push（包含從右欄詳情點相片） | 不需改 |

**非寬度用途的 `MediaQuery`（不屬寬度假設）**：`snackbar_extension.dart:17,19`、`ai_foodie_sheet.dart:257`、`add_to_food_map_sheet.dart:119` 讀的是 `viewInsets`（鍵盤），在 Dialog 中的行為見 §6.3；`main.dart:120` 只是註解。以上合計即 brief Q5 所列的 11 個檔案。

**固定寬度**

| # | 位置 | 寫法 | 結論 |
| :---: | :--- | :--- | :--- |
| 8 | `flow/ai_foodie/view/comparison_matrix_card.dart:87` | `SizedBox(width: 230)`，置於高 190 的橫向 `ListView` 內（:54–66） | 寬螢幕或 Dialog 下只是同一列露出更多張，不會溢出，**不需改**；Dialog 最小寬 280 > 230 |
| 9 | `flow/ai_foodie/view/decision_roulette_dialog.dart:160-161` | 260×260 轉盤，本來就是 `showDialog`（:26） | 不受 Sheet → Dialog 影響，**不需改** |
| 10 | `features/component/cell/restaurant_detail/review_summary_skeleton.dart:47` | `Skeleton(width: 260)` | 右欄寬度 ≥ 260 時沒有影響，**不需改** |

**`viewportFraction: 0.85`**

| # | 位置 | 結論 |
| :---: | :--- | :--- |
| 11 | `flow/main/view/map_widget.dart:36`（主頁地圖模式卡片）、`flow/food_maps/view/food_map_map_view.dart:84`（美食地圖的地圖模式） | `viewportFraction` 以 `PageView` 本身的寬度為基準，不讀 `MediaQuery`，所以**仍然成立、不需改**。兩者都只在 `platformCapabilities().mapMode` 為 true（Android／iOS）時出現。主頁地圖模式不套用雙欄（AC-7），expanded 下卡片寬 = 0.85 ×（視窗寬 − Rail 寬），偏寬但不溢出，列入已知取捨（§5.3）。`FoodMapMapView` 內嵌於右欄時，卡片寬 = 0.85 × 右欄寬，會自動縮窄；`restaurant_item_cell.dart:93` 註解所記的「窄卡片」設計前提仍然成立（`RatingStars` 不參與 flex 分配），右欄寬度遠大於手機直向寬度，不會溢出。 **更新（§9 決議 8）**：expanded 下改以卡片列實際寬度換算比例，見決議 8。 |

**框架層級的既有行為（只記錄，不修改）**：M3 BottomSheet 預設 maxWidth 640（SDK `material/bottom_sheet.dart:1489`）；`CupertinoActionSheet` 的寬度取視窗寬或視窗高（SDK `cupertino/dialog.dart:1331`）。

### 6.5 受影響的既有測試

- 預設測試畫面 800×600 落在 medium，而 medium 完全維持現狀（AC-2），所以**以預設尺寸執行的既有測試看到的版面不變**，應不經修改即全數通過。相對地，新版面（expanded）只能靠新增的測試覆蓋（R-10）。
- `test/flow/main/view/main_page_test.dart:167,221` 與 `drawer_widget_test.dart`：以 `Icons.menu`、`openDrawer` 驗證 Drawer；800 寬屬 medium，仍是 Drawer。
- `ai_foodie_sheet_keyboard_test.dart`、`ai_foodie_view_characterization_test.dart`：使用 800×2000（medium），sheet 不變。
- `note_restaurant_summary_sheet_test.dart`：使用 320×640 與 400×800（compact）。
- `restaurant_detail_page_test.dart:109–136`、`food_map_detail_page_test.dart:100`、`favor_page_test.dart:82`、`food_crawl_sheet_test.dart:296,376`：以 routes、`ModalRoute` arguments 與 pop 回傳值驗證。詳情頁改為可接受建構式參數後，route 路徑必須維持相容，這些測試是既有契約的守門員。
- `test/ad_counter_manager_test.dart`：內嵌模式不扣計數的規則定案後（AC-6），需確認既有計數語意沒有被改壞。
- 其他涉及的測試：`test/component/restaurant_info_cell_test.dart`、`favor_page_test.dart`、`notes_feed_page_test.dart`、`note_detail_page_test.dart`、`food_maps_page_test.dart`、`add_to_food_map_sheet_test.dart`、`import_favorites_sheet_test.dart`、`menu_vision_sheet_test.dart`、`menu_vision_sheet_camera_capability_test.dart`、`menu_vision_view_characterization_test.dart`、`restaurant_search_delegate_test.dart`。

### 6.6 受影響檔案清單（預估）

- **新增**（命名由 STAGE 0b 決定）：
  - 斷點判定的共用元件
  - master-detail 版面元件
  - Sheet／Dialog 分流呈現的 helper
  - 右欄佔位元件
  - `lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb` 新增佔位文案，並重新產生 `lib/generated/`
- **主頁與導覽**：`lib/flow/main/view/main_page.dart`、`main_page_content_widget.dart`、`restaurant_info_list_widget.dart`、`drawer_widget.dart`（讓 Rail 共用項目定義）。
- **清單宿主頁**：`lib/flow/favor/view/favor_page.dart`（含 `favor_crawl_bottom_bar.dart` 的位置）、`lib/flow/notes/view/notes_feed_page.dart`、`lib/flow/food_maps/view/food_maps_page.dart`。
- **詳情頁**：
  - `lib/flow/restaurant/view/restaurant_detail_page.dart`（含內嵌模式的插頁廣告行為）
  - `lib/flow/notes/view/note_detail_page.dart`
  - `lib/flow/food_maps/view/food_map_detail_page.dart`
  - `lib/app/routes/routes_table.dart`（共用 BLoC 建立工廠，route 名稱不變）
- **寬度假設**：§6.4 #1–#3（#4 可選）。
- **Sheet**：§6.3 的 7 個檔案。
- **測試**：§4 AC-13 要求新增的 widget test；§6.5 所列的既有測試只做回歸。
- **不動**：
  - `macos/Runner/MainFlutterWindow.swift`
  - `ios/Runner/Info.plist` 與 `AndroidManifest.xml` 的方向設定
  - `splash_page.dart`、`sign_in_page.dart`、`photo_viewer.dart`、`filter_page.dart`、`settings_page.dart`、`map_widget.dart`、`food_map_map_view.dart`
  - 資料層與所有 BLoC 的事件、狀態

---

## 7. 風險 (Risks)

| # | 等級 | 風險 | 說明與緩解 |
| :---: | :---: | :--- | :--- |
| R-1 | 高 | 詳情頁的參數來源與 pop 假設 | 見 §6.2 第 1、4 點。錯一處就會 crash，或整個宿主頁被 pop 掉。FCM 帶參數冷啟動的情境最隱蔽，需要專門的測試案例。 |
| R-2 | 高 | 工期低估 | 原估 2–3d。實查顯示 master-detail 要改 3 個詳情頁的契約、4 個宿主頁與 BLoC 生命週期；Sheet → Dialog 的 7 處各有不同的高度與回傳差異；§9 決議 1 又把驗證範圍擴大到 iPad 與 Android 橫放。移除 W（§9 決議 6）讓寬度修正縮減為 3 處，工作量略降，但不足以抵銷前述擴大。建議依 §8 拆分後，在 STAGE 0b 重新估算。 |
| R-3 | 中 | 只看寬度的後果（已接受） | §9 決議 1 不做平台閘門、不設高度門檻。大螢幕 Android 手機橫放、iPad 13 吋直向與所有 iPad 橫向都會進入 expanded（`ios/Runner/Info.plist:269–275`，`TARGETED_DEVICE_FAMILY = "1,2"`）；寬度 < 840 的行動裝置維持現狀。緩解：AC-12 納入 iPad 與 Android 橫放的 overflow 實測。另外，brainstorm 第 2118 行記「iOS 鎖直向」，與 Info.plist 的 iPad 設定不符；文件更正不在本規格範圍內。 |
| R-4 | 中 | BLoC 雙建立點分歧 | `routesTable` 與右欄宿主各建一份 BLoC，依賴注入參數可能逐漸不一致。需要共用工廠。 |
| R-5 | 中 | 跨越斷點時的狀態 | §9 決議 4 已定：退回單欄、保留選取、不自動 push，拉寬後恢復。仍有三項風險：(1) 行動裝置旋轉會頻繁跨越斷點，選取的保存與恢復必須穩定；(2) medium 下 push 的詳情頁，在拉寬或旋轉後仍疊在雙欄頁上方，屬可接受行為；(3) 已開啟的 modal 不會切換呈現形式。 |
| R-6 | 中 | 量測基準偏移 | 改用容器寬度時，若量測點選錯（例如在 `Padding(horizontal: 12)` 內量），compact 下的縮圖會少 24 / 3.2 ≈ 7.5px，違反 AC-1。量測點必須與現行的視窗寬度基準等值。 |
| R-7 | 中 | 宿主元件跨欄遮蔽 | 宿主 Scaffold 的 FAB 與 `bottomNavigationBar`（含行動裝置的 Banner）預設橫跨全寬，會壓到右欄（AC-8、AC-10）。 |
| R-8 | 中 | NavigationRail 高度不足 | 7 個項目在 840×640 下扣掉 AppBar 後空間很緊；Android 手機橫放進入 expanded 時，可用高度約 300，不能捲動就一定溢出。必須使用 `NavigationRail.scrollable`（SDK 3.47.1 `navigation_rail.dart:114`）或等效作法（AC-5）。 |
| R-9 | 低 | M3 語意不一致 | `NavigationRail` 是為「目的地」設計的，這裡的 7 項全是動作、沒有選取態，與 M3 指引不完全一致。brief 已決議採用，此處僅記錄。 |
| R-10 | 低 | 既有測試覆蓋不到新版面 | 既有測試都在 ≤ 800 寬執行，看到的版面完全不變。好處是不會被誤改；壞處是 expanded 的行為完全依賴 AC-13 新增的測試，任何一頁漏寫 expanded 測試就沒有回歸保護。 |
| R-11 | 低 | SnackBar 位置 | 右欄操作產生的 SnackBar 走根 messenger，會顯示在整個視窗底部，而非右欄。 |
| R-12 | 低 | Web 編譯閘門 | 本次不驗證 Web，但共用程式碼不得引入 `dart:io`，E-9.2 的 `build web` 閘門必須持續通過。 |
| R-13 | 高 | 插頁廣告在雙欄切換店家時計次 | iPad 與大螢幕 Android 手機橫放進入 expanded 後具備廣告能力。現行 `RestaurantDetailPage.initState` 每建立一次就扣一次插頁計數，右欄每換一間店就計一次，插頁可能在使用者點清單時跳出，有 AdMob 非預期插頁的政策風險（`docs/features/2026-09-04-admob-placement-compliance.md`）。**規格層處理方向**：內嵌模式不載入插頁、不扣計數；整頁 push 的詳情維持現行規則（AC-6）。**需在 STAGE 0b 決定的細節**：雙欄下是否改用其他時機計次（例如每次進入宿主頁計一次），以及計數判斷要放在哪一層。 |
| R-14 | 中 | 矮視窗下的 Dialog 與軟鍵盤 | Android 手機橫放的 expanded 高度只有約 360–412dp：0.88 比例的 Dialog 高約 300；彈出軟鍵盤後，AI 對話（#1）與新建地圖（#3）的可視區域會非常小；`ImportFavoritesSheet` 的清單 maxHeight 320 會超過可用高度。緩解：AC-11 要求輸入列可見、不溢出，並由 AC-12、AC-13 的矮視窗案例驗證。 |

---

## 8. 建議拆分（不含任務清單）

依相依性與風險由低到高，建議拆成 4 個可以各自獨立合併的階段，每個階段一個 PR。**每個 PR 都必須滿足「寬 < 840 與現狀一致」**（AC-1、AC-2）。

1. **階段 A：斷點判定與內嵌元件寬度修正**（AC-1、AC-2、AC-4）。內容包括共用的斷點判定（只看寬度，只區分 < 840 與 ≥ 840），以及 §6.4 #1–#3 改用容器寬度。移除 W 之後這一段規模很小、零可見變化，是 B、C、D 的共同前置：B、C 需要斷點判定，D 需要 #1–#3 的寬度修正，少了它詳情頁放進右欄後尺寸就會算錯。若想減少 PR 數，#1–#3 也可以併入 D1，但斷點判定仍建議先行。
2. **階段 B：Sheet → Dialog**（AC-11）。與 C、D 互不相依，可與 C 平行進行。7 個 sheet 共用一個分流呈現的 helper，每個 sheet 只需調整高度策略與外殼。
3. **階段 C：主頁 NavigationRail**（AC-5，含矮視窗捲動）。規模小且獨立，可與 B 平行進行。
4. **階段 D：master-detail**（AC-6 至 AC-10），再細分兩段：
   - **D1**：讓三個詳情頁可以內嵌。內容包括建構式參數、內嵌模式不顯示返回鍵、內嵌模式的插頁廣告規則（R-13）、共用 BLoC 建立工廠、變更通知管道。compact 行為不變，可以先合併，由既有測試守住契約。
   - **D2**：四個宿主頁接上雙欄（主頁、收藏、筆記、美食地圖），並處理跨斷點時的選取保存與恢復（§9 決議 4）。可再依頁面拆成多個 PR。

每個階段都要做 AC-12 中與該階段相關的實測，包括 macOS、iPad 與 Android 橫放；最後一個階段做完整的 360 → 1440 走查與旋轉檢查。

開放問題已全數決議（§9）。仍待 STAGE 0b 定案的細節：
- 清單欄的寬度區間
- #7 的替代元件
- 內嵌模式的插頁計次規則
- 恢復右欄時是否保留先前的載入結果

---

## 9. 決議紀錄（2026-12-07）

本節集中記錄原開放問題 Q1–Q5 的決議，以及同日推翻決議 2、3 的決議 6。所有決議皆由使用者做出、經 coordinator 轉達；規格各節已依「最新有效」的決議改寫。

| # | 日期 | 問題 | 決議 | 狀態 | 原建議 | 對規格的影響 |
| :---: | :---: | :--- | :--- | :--- | :--- | :--- |
| 決議 1 | 2026-12-07 | 斷點適用的平台 | **只看視窗寬度**，不分平台、不設高度門檻 | 有效 | 寬度加平台閘門（僅 macOS／Web） | 「零變化」改以寬度定義（AC-1、AC-2）；大螢幕 Android 手機橫放與 iPad（13 吋直向、全部橫向）會進入 expanded；AC-5、AC-11 新增矮視窗條件；AC-12 新增 iPad 與 Android 橫放實測；新增插頁廣告風險 R-13（方向見 AC-6，細節由 STAGE 0b 決定）與矮視窗風險 R-14；AC-13 拿掉平台覆寫的條件 |
| 決議 2 | 2026-12-07 | W 與 Dialog 寬度上限 | 原決議：W = 720；Dialog 寬度上限 = 640 | **部分推翻**：W 由決議 6 移除；**Dialog 640 保留有效** | 相同 | 目前只剩 AC-11 的 Dialog 寬度上限 640（屬 Dialog 本身，不是頁面寬度上限） |
| 決議 3 | 2026-12-07 | W 的例外清單 | 原決議：一律套用 W，沒有例外 | **已推翻**（由決議 6 取代，因為 W 已不存在） | 地圖畫布與 `PhotoViewer` 排除 | 無，相關條文已刪除 |
| 決議 4 | 2026-12-07 | 從 expanded 縮窄時，右欄已有選取 | **退回單欄並保留選取，不自動 push；再拉寬時右欄恢復** | 有效 | 相同 | AC-6 的跨斷點條款；AC-13 的跨斷點測試；R-5 |
| 決議 5 | 2026-12-07 | 左欄選取項目高亮 | **本次不做** | 有效 | 相同 | 列入 §5.2 範圍外 |
| 決議 6 | 2026-12-07 | 推翻決議 2 的 W 與決議 3 | **完全拿掉內容最大寬度 W**，任何頁面都不設寬度上限，照現狀撐滿；brief Q3 (d) 移除。理由：兩側留白太醜，尤其 `PhotoViewer` 的黑邊與地圖被裁，寧可原樣顯示 | 有效 | （使用者主動推翻） | AC-3 刪除（保留編號）；AC-2 改為 medium 完全維持現狀，合計「寬 < 840 與現狀一致」；AC-4 縮減為 §6.4 #1–#3（只有雙欄內嵌需要）；§6.4 #5–#7 改為不需改、#11 仍成立；刪除原 R-15 與「既有測試被約束到 720」的說明，R-10 改寫為覆蓋缺口；新增 §5.3 已知取捨：非雙欄頁（設定、篩選、登入、Splash、PhotoViewer、整頁詳情）在 1440 寬時內容會被拉長；§8 階段 A 改名並縮小範圍 |
| 決議 7 | 2026-12-11 | 表單類非雙欄頁在寬視窗被拉長 | **底色延伸**：`SettingsPage`、`FilterPage` 內容置中限寬 640，`SignInPage` 表單限寬 480（頁首品牌圖維持全寬）；Scaffold 底色與 AppBar 照常鋪滿，兩側無邊界。`PhotoViewer`、`SplashPage`、整頁詳情頁維持決議 6 | 有效 | 相同（不採雙欄：這三頁沒有主從資料） | 與決議 6 的差別：W 是全域限寬、兩側露出空白；本決議只在頁面 body 內限寬，底色連續。§5.3 已知取捨移除這三頁；`ThemeSize` 新增 `size480`、`size640`；`filter_page_test`、`sign_in_page_test` 各新增寬視窗量測 |
| 決議 8 | 2026-12-11 | 地圖模式底部卡片在 expanded 被拉成 0.85 寬 | **expanded 時 `viewportFraction` = 360 ÷ 卡片列寬，夾在 1/3～0.85**（可見 2～3 張，卡寬不小於手機設計寬）；非 expanded 維持 0.85。主頁地圖模式與 `FoodMapMapView`（含右欄內嵌）共用 `map_carousel.dart`；比例改變時換新 `PageController` 並停在目前選取頁 | 有效 | （使用者提出） | §6.4 #11 更新；新增 `test/component/map_carousel_test.dart`；`GoogleMap` 無法在 widget test 渲染，兩個地圖頁本身靠實機驗證 |
