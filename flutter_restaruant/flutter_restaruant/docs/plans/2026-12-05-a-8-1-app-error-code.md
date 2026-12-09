# 實作計畫：A-8.1 以 `AppErrorCode` 終結餐廳詳情頁錯誤黑洞（併入 A-8.3 結案）

> 項目編號：**A-8.1**（A-8.3 併入結案）
> 建立日期：2026-12-05
> 關聯規格：[`docs/features/2026-12-05-a-8-1-app-error-code.md`](../features/2026-12-05-a-8-1-app-error-code.md)（下稱「規格」，§、AC、D、R、OQ 編號沿用規格）
> 實查基線：`main` @ `8ead77e2`（dry-run 數字量自 `7bb5b3ea`，T0 重新量測）
> 狀態：📝 待審（STAGE 0b）。規格 D-1～D-3 已由使用者確認，本計畫處理 OQ-1～OQ-4 與「怎麼做」。STAGE 0b 修正過 1 次，回應 plan-verifier 初審：OQ-1 明記刻意打破 `overview.md:62` 的「domain 不 import dio」不變式並由 T7b 同步兩份架構文件；T7a 縮回規格 §4.1 範圍；如實記載 Firestore 離線不拋錯的既有行為；`from` 的 `FormatException` 規則補 why 註解；收藏失敗的 bloc_test 改拋 `FirebaseException`；多行驗收不再依賴跨行 shell 變數

---

## 1. 目標

詳情頁的兩處 `on Exception catch (_)` 不再吞錯：

- **載入失敗**：bloc 以 `AppErrorCode.from(e)` 分類後發出 `Failure(code)`，頁面顯示該原因的多語系訊息與「重新嘗試」按鈕。
- **收藏失敗**：寫入拋錯時，bloc 發出 `ToggleFavorFailure` 後還原為切換前的 `Success`，頁面只跳 snackbar，不清空已載入的詳情。Firestore 離線時寫入通常不拋錯、只是等待，這個既有行為不在本項範圍（R-I）。
- **格式錯誤**：`YelpRestaurantDetailDto`、`YelpReviewDto` 開啟 `checked: true`，`TypeError` 變成可接住的 `CheckedFromJsonException`，歸為 `unexpected`，不再卡在 skeleton。
- 兩處 catch 都以全域 `logger.e(..., error: e, stackTrace: st)` 記錄；release 由 logger 預設的 `DevelopmentFilter` 略過。

Repository 介面、data layer、`pubspec.*` 一行不動（AC-6）。

---

## 2. 實作方向與 Trade-off

### 2.1 任務怎麼切

| 方向 | 作法 | 評估 |
|---|---|---|
| **A. 依層切，序列（採用）** | enum → l10n → DTO characterization → DTO checked → bloc → page → docs | 除了 T3、T4 共寫 #12、#13 兩個 DTO 測試檔（T4 只在檔尾追加，不改 T3 寫的內容），其餘任務的寫入檔案互不重疊；每個任務都有自己的紅燈與檢查點。依賴是單向的：page 需要 l10n 與新 state，bloc 的 AC-23 案例需要 DTO 已開 `checked` |
| B. 依使用者情境切 | 「載入失敗」「收藏失敗」「格式錯誤」三個垂直切片 | 三個切片都要寫 `restaurant_detail_bloc.dart`、`_state.dart`、`_page.dart`、兩份 ARB 與 `lib/generated`，同一檔案被三個任務各寫一次，review 時要拼回來，`lib/generated` 也會重產三次 |
| C. 一個任務做完 | 22 個檔案一次改完 | 約 900 行 diff，中途壞掉沒有檢查點；AC-22 要求「characterization 先於 annotation 變更」也無法用 commit 證明 |

**選 A。** AC-22 的順序要求（先寫 characterization 並通過，再改 annotation）剛好對應 T3 → T4 兩個 commit，`git log` 本身就是證據。

### 2.2 開放問題的決定

#### OQ-1：`AppErrorCode` 與 l10n extension 的位置 — 採規格建議 (a)

| 選項 | 評估 |
|---|---|
| **(a) `lib/domain/entities/app_error_code.dart`（採用）** | 與 `FoodMapErrorCode`、`AuthFailureReason` 同位置。`from` 需要 `import 'package:dio/dio.dart'`，**刻意打破** `docs/architecture/overview.md:62`（與 `file-reference.md:26`）記載的不變式「`lib/domain/` 全目錄**沒有** import `dio`…」。理由：只拿 `DioException`／`DioExceptionType`／`Response` 做型別比對來分類例外，不建立 client、不發起任何 I/O，業務契約仍不依賴網路技術；改成比對型別名稱字串，或在 data layer 先包一層，都只是把同一份依賴藏起來。T7b 把這個唯一例外寫進兩份架構文件。dio 已是直接相依，`pubspec` 不動 |
| (b) `lib/features/foundation/` | 這個目錄只放 UI 層的 `extension/`、`style/`。把「例外 → 分類」的業務規則放在 UI 目錄，層次錯位 |
| (c) `lib/api/` | 被 AC-6 排除：`lib/api` 只允許兩個 DTO 與其 `.g.dart` 有差異 |

- `AppErrorCode` 加進 `entities_barrel.dart` 的 export（附加在檔尾 :24 之後）。
- l10n extension 放 `lib/features/foundation/extension/app_error_code_l10n_extension.dart`，加進 `extension_barrel.dart`（依字母序放第一行）。`restaurant_detail_page.dart:5` 已 import 這個 barrel，頁面**不需新增 import**。

#### OQ-2：`EmptyDataWidget` 是否依 code 換圖示 — 不換

維持預設 `Icons.restaurant_outlined`。換圖示要多一個 `switch`，沒有人要求（YAGNI）。

#### OQ-3：收藏失敗後的頁面狀態 — 採規格建議 (a)

| 選項 | 評估 |
|---|---|
| **(a) 記下 `previous = state`，失敗時發 `ToggleFavorFailure` 再 `emit(previous)`（採用）** | 零額外請求；任何**會拋出的**寫入失敗都不會清空頁面，也不必重抓詳情（避開 R-1）。`emit(previous)` **不加 `if (previous is Success)`**：還原的就是切換前的狀態，沒有特殊情況。唯一入口 `RestaurantHeadCell` 只存在於 `Success` 畫面，所以實務上 `previous` 一定是 `Success` |
| (b) 比照成功路徑，listener 顯示 snackbar 後重發 `FetchDetailInfo` | 多一次 Yelp 請求；重抓若也失敗，頁面會落到載入失敗畫面，違反 AC-17（規格 R-1） |
| (c) 切換收藏不再發 `InProgress` | 連成功路徑的 skeleton 行為都改了，違反 AC-18 |

- 新 state 命名 `ToggleFavorFailure`，與既有 `ToggleFavorSuccess` 成對；**不帶欄位**（見 OQ-4）。
- 連續 emit 不會被 bloc 去重：序列是 `Success → InProgress → ToggleFavorFailure → Success`，相鄰兩個狀態都不相等。
- builder 把 `ToggleFavorFailure` 與 `ToggleFavorSuccess` 一樣視為過渡狀態、畫 skeleton。它與還原的 `Success` 在同一個 handler 內同步發出，實際上不會單獨成幀；列進 skeleton 條件只是保證它不會掉進 `else` 的 `EmptyDataWidget.withDefaults()`。
- **斷網不在本項解決範圍**：Firestore 離線時，`set()`／`delete()` 通常不拋錯，而是先寫入本機快取、等待伺服器確認，回傳的 `Future` 要到恢復連線才完成。所以斷網時按收藏，頁面仍可能停在 skeleton。這是既有行為，本項不處理（R-I）。`ToggleFavorFailure` 主要由 `permission-denied` 這類會立刻拋出的 `FirebaseException` 觸發。

#### OQ-4：收藏失敗 snackbar 的文字 — 採規格建議 (a)

新增專用 key `favorite_store_toggle_failed`。Firestore 失敗依 AC-9 幾乎都是 `unexpected`，用 code 的文案（「發生錯誤請再試一次」）資訊量太低。`ToggleFavorFailure` 因此不帶 code；原始例外照樣由 `logger.e` 記錄。

#### 其他細節決定

- **ARB key 前綴**：`app_error_*`（AC-11 建議值）。`unexpected` 沿用 `error_and_retry`。新 key 附加在兩份 ARB 的檔尾（基線 :249 `food_crawl_mode_drive` 之後）。
- **文案**（zh_TW 取自規格 §2.1 故事 1 的例句；6 個 code 彼此不同，由 l10n 測試斷言）：

| key | zh_TW | en |
|---|---|---|
| `app_error_timeout` | 伺服器回應逾時，請稍後再試 | The server took too long to respond. Please try again later. |
| `app_error_network` | 網路連線中斷，請檢查網路後再試 | No network connection. Please check your connection and try again. |
| `app_error_unauthorized` | 無法存取服務（授權失敗） | Unable to access the service (authorization failed). |
| `app_error_not_found` | 找不到這家店 | This restaurant could not be found. |
| `app_error_server` | 伺服器暫時無法使用，請稍後再試 | The server is temporarily unavailable. Please try again later. |
| （`unexpected` 沿用 `error_and_retry`） | 發生錯誤請再試一次 | Please retry again. |
| `favorite_store_toggle_failed` | 收藏更新失敗，請稍後再試 | Failed to update favorites. Please try again later. |

- `unauthorized` 採寬泛措辭，回應規格 R-6（Yelp 對未開通 Premium 的端點也回 403）。
- **5xx 規則寫法**：`Response.statusCode` 是 `int?`，relational pattern `>= 500 && < 600` 直接套在 nullable 上會編譯錯誤（dry-run 實際踩到：`unchecked_use_of_nullable_value`），所以改用 `final int code` 綁定加 `when` guard（§3.1）。

### 2.3 已核對的事實（scratch dry-run）

把專案目錄 rsync 到 scratchpad（排除 `build/`、`.dart_tool/`），`git init` 後把基線（`8ead77e2` 工作樹＋未追蹤的規格檔）commit 成 baseline，`flutter pub get --offline` 不改 `pubspec.lock`。依 §6 的任務順序實際執行全部程式碼片段（scratch 已刪除）：

| 檢查 | 結果 |
|---|---|
| 基線 `flutter analyze` | `No issues found!` |
| 基線 `flutter test` | `+739: All tests passed!`（N0 = 739） |
| 基線 `dart run intl_utils:generate` 後 `git status --porcelain` | 無輸出（檔案 mtime 確實更新；**AC-7 的基線疑慮解除**） |
| 基線 `dart run build_runner build --delete-conflicting-outputs` 後 `git status --porcelain` | 無輸出。會印出 `The version constraint "^4.9.0" on json_annotation allows versions before 4.12.0` 警告，基線就有、不影響產出，不處理（AC-6 禁止改 `pubspec`） |
| 本計畫要改的 7 個手寫檔，基線 `dart format --set-exit-if-changed` | `0 changed`，每個任務都可整檔 `dart format` |
| T1 紅 → 綠 | 紅：`Error: Undefined name 'AppErrorCode'.`；綠：10 個 test |
| T2 紅 → 綠 | 紅：`The getter 'localizedMessage' isn't defined for the type 'AppErrorCode'.`；綠：2 個 test；`lib/generated` 只有 `l10n.dart`、`messages_en.dart`、`messages_zh_TW.dart` 變動，`messages_all.dart` 不變 |
| T3 | characterization 在**改 annotation 前**即綠（detail 3 個含既有 2 個、review 1 個） |
| T4 紅 → 綠 | 紅：4 個型別不符案例都是 `threw _TypeError:<type 'String' is not a subtype of type 'num?' in type cast>`；改 annotation 並跑 `build_runner` 後 8 個全綠，characterization 未改一字 |
| T4 `build_runner` 影響範圍（R-10） | `git status` 只有 `yelp_restaurant_detail_dto.{dart,g.dart}`、`yelp_review_dto.{dart,g.dart}` 4 個檔；兩個 `.dart` 的 `-U0` diff 恰好 4 行（AC-6 第 8 條） |
| T5 紅 → 綠 | 紅：`No named parameter with the name 'code'.`；綠：7 個 test。修正後的版本（收藏失敗改拋 `FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')`）另開一份 scratch 重跑，結果同為 7 個全綠，analyze 零問題 |
| AC-23 與 T4 的依賴 | 在 T5 完成的狀態下把 `lib/api` stash 回基線：bloc test `+5 -2`（兩個格式錯誤案例紅）；還原後 7 個全綠 |
| T6 紅 → 綠 | 紅：`+4 -3`（3 個新 widget test 找不到文字）；綠：`test/flow/restaurant/` ＋ `restaurant_head_cell_test.dart` 共 22 個全綠 |
| T7a、T7b 文件替換 | 在 scratch 照兩個任務的表格實作後，各驗收 grep 的預期值全中；`git diff --numstat`：brainstorm 9／7、`file-reference.md` 5／3、`overview.md` 1／1 |
| 全部完成後 | `flutter analyze`：`No issues found!`；`flutter test`：`+767: All tests passed!`（+28）；15 個手寫 `.dart` 檔 `dart format` `0 changed` |
| AC-3／AC-4／AC-5 指令 | 都無輸出 |
| AC-6 第 6 條 | 無輸出 |
| AC-7 | **未 commit 時**會列出 3 個 `M lib/generated/...`（與 HEAD 比較，屬預期）；commit 後重跑 `intl_utils:generate`，`git status --porcelain lib/generated` 無輸出。commit 後重跑 `build_runner` 也無差異 |
| R-9 受連帶影響的流程 | `note_restaurant_sheet_bloc_test`、`food_crawl` 測試在全套 767 個中全綠 |

---

## 3. 資料結構與最終程式碼

### 3.1 `lib/domain/entities/app_error_code.dart`（新增）

```dart
import 'package:dio/dio.dart';

/// 跨流程共用的錯誤分類碼，供表現層對應多語系訊息。
///
/// [notFound] 目前是詳情流程專屬語意：[FormatException] 歸為 [notFound]，
/// 文案為「找不到這家店」。其他流程套用前須重新檢視（規格 R-5）。
enum AppErrorCode {
  timeout,
  network,
  unauthorized,
  notFound,
  server,
  unexpected;

  /// 將例外分類為 [AppErrorCode]，由上而下取第一個命中的規則。
  ///
  /// 純函式：不做 I/O、不記錄 log。`CheckedFromJsonException` 刻意不拆
  /// `innerError`，以免內層的 [FormatException] 被誤報為 [notFound]。
  static AppErrorCode from(Object error) => switch (error) {
    DioException(
      type: DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout,
    ) =>
      timeout,
    DioException(type: DioExceptionType.connectionError) => network,
    DioException(response: Response(statusCode: 401 || 403)) => unauthorized,
    DioException(response: Response(statusCode: 404)) => notFound,
    DioException(response: Response(statusCode: final int code))
        when code >= 500 && code < 600 =>
      server,
    // Sole source today: RestaurantDetailRepo._validateBusinessId (spec R-5).
    FormatException() => notFound,
    _ => unexpected,
  };
}
```

`switch` 的 7 個 case 與規格 AC-9 表格的 7 列一一對應，順序相同：**表格就是程式碼**。`CheckedFromJsonException` 沒有專屬 case，自然落到 `_`。

`entities_barrel.dart` 檔尾新增：

```dart
export 'app_error_code.dart';
```

### 3.2 `lib/features/foundation/extension/app_error_code_l10n_extension.dart`（新增）

```dart
import '../../../domain/entities/entities_barrel.dart';
import '../../../generated/l10n.dart';

extension AppErrorCodeL10n on AppErrorCode {
  String get localizedMessage => switch (this) {
    AppErrorCode.timeout => S.current.app_error_timeout,
    AppErrorCode.network => S.current.app_error_network,
    AppErrorCode.unauthorized => S.current.app_error_unauthorized,
    AppErrorCode.notFound => S.current.app_error_not_found,
    AppErrorCode.server => S.current.app_error_server,
    AppErrorCode.unexpected => S.current.error_and_retry,
  };
}
```

`extension_barrel.dart` 改為（新增第一行，其餘不動）：

```dart
export 'app_error_code_l10n_extension.dart';
export 'double_extension.dart';
export 'snackbar_extension.dart';
export 'widget_extension.dart';
```

### 3.3 `restaurant_detail_state.dart`

`Failure`（基線 :50-55）改為：

```dart
class Failure extends RestaurantDetailState {
  final AppErrorCode code;

  const Failure({required this.code});

  @override
  List<Object> get props => [code];

  @override
  String toString() => 'Fail get detail info: ${code.name}';
}
```

檔尾（`ToggleFavorSuccess` 之後）新增：

```dart
class ToggleFavorFailure extends RestaurantDetailState {
  const ToggleFavorFailure();

  @override
  String toString() => 'Toggle favor failure';
}
```

`AppErrorCode` 經由 bloc 既有的 `entities_barrel` import（`part of` 共用）取得，不需新增 import。

### 3.4 `restaurant_detail_bloc.dart`

`FetchDetailInfo` 的 catch（基線 :42-44）：

```dart
      } on Exception catch (e, st) {
        logger.e('Failed to fetch restaurant detail', error: e, stackTrace: st);
        emit(Failure(code: AppErrorCode.from(e)));
      }
```

`ToggleFavor` handler（基線 :47-59）改為：

```dart
    on<ToggleFavor>((event, emit) async {
      // Restored on failure so a failed write never wipes the loaded page.
      final previous = state;
      try {
        emit(const InProgress());

        final RestaurantEntity updated = await _detailRepository.toggleFavor(
          event.summaryInfo,
        );

        emit(ToggleFavorSuccess(summaryInfo: updated));
      } on Exception catch (e, st) {
        logger.e('Failed to toggle favorite', error: e, stackTrace: st);
        emit(const ToggleFavorFailure());
        emit(previous);
      }
    });
```

`logger` 是 `lib/api/api_clz.dart:190` 的全域 `Logger()`，bloc 已 import `api_barrel.dart`（:5），不需新增 import。

### 3.5 `restaurant_detail_page.dart`

只動 `BlocConsumer`（基線 :154-204）三處：

```dart
          listener: (context, state) {
            if (state is ToggleFavorFailure) {
              context.showAppSnackBar(S.current.favorite_store_toggle_failed);
            }
            if (state is ToggleFavorSuccess) {
              // ……基線 :156-166 原樣不動
            }
          },
          builder: (context, state) {
            if (state is InProgress ||
                state is ToggleFavorSuccess ||
                state is ToggleFavorFailure) {
              return const RestaurantDetailSkeleton();
            } else if (state is Success) {
              // ……基線 :173-200 原樣不動
            } else if (state is Failure) {
              return EmptyDataWidget(
                title: state.code.localizedMessage,
                onRetry: () => _bloc.add(FetchDetailInfo(id: _summaryInfo.id!)),
              );
            } else {
              return EmptyDataWidget.withDefaults();
            }
          },
```

- 用 `EmptyDataWidget` **建構子**而不是 `withDefaults()`，所以不會帶入「目前無任何資料」「試著調整關鍵字或過濾條件」（D-2）。
- `_summaryInfo.id!` 沿用基線 :40、:166 的既有寫法：`didChangeDependencies` 已用同一個值發出第一次 `FetchDetailInfo`。
- `else` 分支（`RestaurantDetailInitial`）維持 `withDefaults()`，不在本項範圍。

### 3.6 兩個 DTO

`lib/api/dto/yelp_restaurant_detail_dto.dart:9` 與 `lib/api/dto/yelp_review_dto.dart:6`：

```dart
@JsonSerializable(checked: true, fieldRename: FieldRename.snake)
```

`.g.dart` 一律由 `build_runner` 產生，不手改。

### 3.7 資料流

```text
Repository（介面不變，失敗丟例外）
        │ DioException / FormatException / FirebaseException / CheckedFromJsonException
        ▼
RestaurantDetailBloc：on Exception catch (e, st)
        ├─ logger.e(英文訊息, error: e, stackTrace: st)      // release：DevelopmentFilter 全略過
        ├─ FetchDetailInfo → emit(Failure(code: AppErrorCode.from(e)))
        └─ ToggleFavor     → emit(ToggleFavorFailure()) → emit(previous)
        ▼
RestaurantDetailPage
        ├─ builder：Failure → EmptyDataWidget(title: code.localizedMessage, onRetry → FetchDetailInfo(同一 id))
        └─ listener：ToggleFavorFailure → showAppSnackBar(favorite_store_toggle_failed)
```

資料只有一個方向：例外 → `AppErrorCode`（純函式）→ state → 字串（extension）。沒有任何一層回頭修改上一層。

---

## 4. 檔案異動表

行數取自 scratch dry-run 的 `git diff --stat`。

| # | 檔案 | 類型 | 預估行數 | 任務 |
|---|---|---|---|---|
| 1 | `lib/domain/entities/app_error_code.dart` | 新增 | +32 | T1 |
| 2 | `lib/domain/entities/entities_barrel.dart` | 修改 | +1 | T1 |
| 3 | `test/domain/entities/app_error_code_test.dart` | 新增 | +122 | T1 |
| 4 | `lib/l10n/intl_en.arb` | 修改 | +7 / −1 | T2 |
| 5 | `lib/l10n/intl_zh_TW.arb` | 修改 | +7 / −1 | T2 |
| 6 | `lib/generated/l10n.dart` | 產生 | +60 | T2 |
| 7 | `lib/generated/intl/messages_en.dart` | 產生 | +18 | T2 |
| 8 | `lib/generated/intl/messages_zh_TW.dart` | 產生 | +12 | T2 |
| 9 | `lib/features/foundation/extension/app_error_code_l10n_extension.dart` | 新增 | +13 | T2 |
| 10 | `lib/features/foundation/extension/extension_barrel.dart` | 修改 | +1 | T2 |
| 11 | `test/features/foundation/extension/app_error_code_l10n_extension_test.dart` | 新增 | +55 | T2 |
| 12 | `test/api/dto/yelp_restaurant_detail_dto_test.dart` | 修改 | 約 +56（T3）、約 +22（T4） | T3、T4 |
| 13 | `test/api/dto/yelp_review_dto_test.dart` | 新增 | 約 +37（T3）、約 +21（T4） | T3、T4 |
| 14 | `lib/api/dto/yelp_restaurant_detail_dto.dart` | 修改 | +1 / −1 | T4 |
| 15 | `lib/api/dto/yelp_restaurant_detail_dto.g.dart` | 產生 | 99 行變動 | T4 |
| 16 | `lib/api/dto/yelp_review_dto.dart` | 修改 | +1 / −1 | T4 |
| 17 | `lib/api/dto/yelp_review_dto.g.dart` | 產生 | +18 / −9 | T4 |
| 18 | `lib/flow/restaurant/bloc/restaurant_detail_state.dart` | 修改 | +14 / −2 | T5 |
| 19 | `lib/flow/restaurant/bloc/restaurant_detail_bloc.dart` | 修改 | +9 / −4 | T5 |
| 20 | `test/flow/restaurant/restaurant_detail_bloc_test.dart` | 新增 | +185 | T5 |
| 21 | `lib/flow/restaurant/view/restaurant_detail_page.dart` | 修改 | +11 / −1 | T6 |
| 22 | `test/flow/restaurant/restaurant_detail_page_test.dart` | 修改 | +124 | T6 |
| 23 | `docs/brainstorm/2026-12-04-features-brainstorm.md` | 文件 | 2 行新增、7 行修改 | T7a |
| 24 | `docs/architecture/file-reference.md` | 文件 | 2 行新增、3 行修改 | T7b |
| 25 | `docs/architecture/overview.md` | 文件 | 1 行修改（:62） | T7b |

手寫程式碼（不含測試、產生碼、文件）合計約 **+97 / −11 行**。

**不動**：`lib/domain/repositories`、`lib/data_layer`、`lib/api`（除 #14～#17）、`pubspec.yaml`、`pubspec.lock`、`EmptyDataWidget`、`RestaurantHeadCell`、`test/component/restaurant_head_cell_test.dart`、`docs/architecture/data-flow.md`（只描述 `MainBloc` 的收藏流程與搜尋的 `Failure`，沒有詳情頁錯誤路徑）。

規格與本計畫的「狀態」列由 workflow 收尾時更新，不列入任務。

---

## 5. 破壞性分析

### 5.1 `Failure` 建構子改為 `required code`（規格 R-2）

在專案目錄執行：

```bash
rtk proxy git grep -n -E "\bFailure\(" 8ead77e2 -- lib/flow/restaurant lib/features/component test/flow/restaurant test/component
```

只有 `restaurant_detail_bloc.dart:43`、`:57` 兩處 `const Failure()`，都由 T5 改寫。其他名為 `*Failure(` 的是別的 bloc 的 state（例如 `ReviewSummaryFailure`），名稱不同。`required` 參數保證漏改就編譯失敗，T5 的 `flutter analyze` 就是完整性檢查。

### 5.2 間接影響（不寫入，但要保持綠燈）

| 位置 | 影響 | 結論 |
|---|---|---|
| `NoteRestaurantSheetBloc`（`note_restaurant_sheet_bloc.dart:93`、catch 在 :113） | 詳情 DTO 格式錯誤由 `TypeError` 變成 `CheckedFromJsonException`，改被 `on Exception` 接住，發出 `NoteRestaurantSheetFailure` | 修正方向上的行為變化（規格 R-9），dry-run 全綠 |
| `FoodCrawlRepo._fetchDetailsSafely`（`food_crawl_repo.dart:101-103`） | 同上，該店降級為 null、行程照常產生 | 同上 |
| `test/component/restaurant_head_cell_test.dart` | `toggleFavor` 都成功，走 `ToggleFavorSuccess` | 不改，原樣通過（AC-18） |
| `lib/domain` 首次 import `dio` | 只在 `app_error_code.dart`；`overview.md:62`、`file-reference.md:26` 的「domain 不 import dio」敘述因此失真 | 刻意例外（OQ-1），T7b 同步兩份文件；dio 已是直接相依；沒有 layer lint，dry-run analyze 零問題 |
| `extension_barrel.dart` 新增 export | 所有 import 這個 barrel 的檔案都看得到 `AppErrorCode.localizedMessage` | 既有的 `AuthFailureL10n.localizedMessage` 掛在不同型別上，不衝突 |

---

## 6. 任務拆分

### 6.0 共通流程

**執行目錄**：STAGE 1 會從 `8ead77e2` 建立專屬的 worktree 與 feature branch，並把規格與本計畫 commit 進去。

- **所有指令都在 `<worktree>/flutter_restaruant/flutter_restaruant` 執行**。git root 在它的上兩層。
- subagent 的 cwd 每次呼叫都會重設，所以每次 Bash 呼叫都要先 `cd` 到這個目錄。
- 在錯的目錄執行時，「預期：無輸出」的 grep 會因為路徑不存在而**假通過**；落在原始 checkout 時 analyze／test 也會假綠。所以每個任務的第一組指令都是目錄檢查，**任一項不符就停止並回報**：

  ```bash
  rtk proxy git rev-parse --show-prefix   # 預期：flutter_restaruant/flutter_restaruant/
  rtk proxy git branch --show-current     # 預期：STAGE 1 建立的 feature branch（不是 feature/integrated_with_zero_inspector_kit／main）
  ```

**比對基準**：與基線比較一律用 `8ead77e2`（規格 AC 指令的基準）。任務之間以上一個任務的 commit（`HEAD`）為基準。`git diff --name-only` 從子目錄執行時輸出的是 **git root 相對路徑**，本計畫一律加 `--relative`，輸出才會是 `lib/...` 形式。

**證據指令一律加 `rtk proxy`**（analyze、test 結尾行、git diff／status、grep），避免被 hook 壓縮成摘要。

**編輯方式**：一律使用 Edit／Write 工具改檔，不用 `sed`／`echo >`／heredoc（專案規則 `rtk-rules.md`）。`.g.dart` 與 `lib/generated` 只能由產生器寫入。

**每個寫入任務都照這個流程**（文件任務 T7a、T7b 沒有測試與 `.dart` 檔，只做第 1 步目錄檢查加上各自的驗收區塊，第 2～4 步不適用）：

1. 目錄檢查（見上）。
2. **先寫測試**，執行後確認紅燈（訊息見各任務）。T3 例外：characterization 測試在改動前就應該是綠的。
3. 實作。
4. 驗收：

   ```bash
   rtk dart format <本任務寫入的手寫 .dart 檔>    # 不要對 .g.dart、lib/generated 執行
   rtk proxy flutter analyze                        # 預期：No issues found!
   rtk proxy flutter test <本任務的測試檔> 2>&1 | tail -1    # 預期：All tests passed!
   rtk proxy flutter test 2>&1 | tail -1            # 預期：All tests passed!，通過數 = 各任務列出的值
   { rtk proxy git diff --name-only --relative HEAD; rtk proxy git ls-files --others --exclude-standard; } | sort
                                                    # 預期：恰好是本任務「寫入檔案」列出的路徑
   ```

5. 驗收通過後由 workflow commit（gen-commit）。subagent 不自行 commit。

通過數以 T0 記錄的 N0 為準。dry-run 的 N0 = 739；若 T0 的 N0 不同，後續各任務的預期值一律改為「N0 ＋ 表中的增量」。

### 6.1 任務總表

| 編號 | 名稱 | 微／非微 | 寫入檔案 | 前置 | 測試數（增量） | 預估 |
|---|---|---|---|---|---|---|
| T0 | 基線 | —（不寫入） | 無 | — | N0 = 739 | 5 分 |
| T1 | `AppErrorCode` enum ＋ `from` | [非微任務] | #1～#3 | T0 | 749（+10） | 5 分 |
| T2 | 多語系 key ＋ `AppErrorCodeL10n` | [非微任務] | #4～#11 | T1 | 751（+2） | 5 分 |
| T3 | DTO characterization 測試 | [非微任務] | #12、#13 | T0 | 753（+2） | 4 分 |
| T4 | 兩個 DTO 開 `checked: true` | [非微任務] | #12～#17 | T3 | 757（+4） | 5 分 |
| T5 | bloc 與 state | [非微任務] | #18～#20 | T1、T4 | 764（+7） | 5 分 |
| T6 | 詳情頁失敗、重試、收藏失敗 | [非微任務] | #21、#22 | T2、T5 | 767（+3） | 5 分 |
| T7a | brainstorm 同步 | [微任務] | #23 | T6 | 767（0） | 3 分 |
| T7b | 架構文件同步（`file-reference.md`、`overview.md`） | [非微任務] | #24、#25 | T6 | 767（0） | 3 分 |
| T8 | 全域驗收（規格 §3.1 全部指令） | —（不寫入） | 無 | T7a、T7b | 767 | 5 分 |

判準：[微任務] = 單檔、≤20 行、無公共 API 變更。T1、T2、T5 新增或改變公共 API（`AppErrorCode`、`S` getter、`Failure` 建構子、`ToggleFavorFailure`），其餘程式任務與 T7b 都寫 2 個以上的檔案。

---

### T0：基線（5 分）

```bash
rtk proxy git rev-parse --show-prefix               # 預期：flutter_restaruant/flutter_restaruant/
rtk proxy git branch --show-current                 # 預期：STAGE 1 建立的 feature branch
rtk proxy git merge-base --is-ancestor 8ead77e2 HEAD; echo $?          # 預期：0
rtk proxy git diff --stat 8ead77e2 HEAD -- lib test pubspec.yaml pubspec.lock   # 預期：無輸出（只多了 docs）
rtk flutter pub get
rtk proxy git status --porcelain -- .               # 預期：無輸出（pub get 不改 pubspec.lock）
rtk proxy flutter analyze                           # 預期：No issues found!
rtk proxy flutter test 2>&1 | tail -1               # 預期：+739: All tests passed!，記錄 N0
rtk proxy dart run intl_utils:generate && rtk proxy git status --porcelain -- .
                                                    # 預期：無輸出（AC-7 基線）
rtk proxy dart run build_runner build --delete-conflicting-outputs 2>&1 | tail -1 && rtk proxy git status --porcelain -- .
                                                    # 預期：最後一行為 Built with build_runner…；git status 無輸出（R-10 基線）
```

**停止條件**：任一項不符就停止並回報實際輸出，不要繼續。基線本身不乾淨時，後續任務無法判斷差異是不是本次改動造成的。

不寫入任何檔案，不 commit。

---

### T1：`AppErrorCode` enum ＋ `from`（5 分）[非微任務]

- **寫入檔案（3 個）**：`lib/domain/entities/app_error_code.dart`、`lib/domain/entities/entities_barrel.dart`、`test/domain/entities/app_error_code_test.dart`
- **對應 AC**：AC-8、AC-9、AC-10

**步驟 1：寫測試（紅燈）**

建立 `test/domain/entities/app_error_code_test.dart`：

```dart
import 'package:dio/dio.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';

class _Data {
  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException dioOfType(DioExceptionType type) =>
      DioException(requestOptions: options, type: type);

  static DioException dioOfStatus(int statusCode) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
    ),
  );
}

void main() {
  group('AppErrorCode.from', () {
    test('三種逾時對應 timeout', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          AppErrorCode.from(_Data.dioOfType(type)),
          AppErrorCode.timeout,
          reason: '$type',
        );
      }
    });

    test('connectionError 對應 network', () {
      expect(
        AppErrorCode.from(_Data.dioOfType(DioExceptionType.connectionError)),
        AppErrorCode.network,
      );
    });

    test('401、403 對應 unauthorized', () {
      expect(
        AppErrorCode.from(_Data.dioOfStatus(401)),
        AppErrorCode.unauthorized,
      );
      expect(
        AppErrorCode.from(_Data.dioOfStatus(403)),
        AppErrorCode.unauthorized,
      );
    });

    test('404 對應 notFound', () {
      expect(AppErrorCode.from(_Data.dioOfStatus(404)), AppErrorCode.notFound);
    });

    test('500、503、599 對應 server', () {
      for (final code in [500, 503, 599]) {
        expect(
          AppErrorCode.from(_Data.dioOfStatus(code)),
          AppErrorCode.server,
          reason: '$code',
        );
      }
    });

    test('400、429、600 落入 unexpected', () {
      for (final code in [400, 429, 600]) {
        expect(
          AppErrorCode.from(_Data.dioOfStatus(code)),
          AppErrorCode.unexpected,
          reason: '$code',
        );
      }
    });

    test('badResponse 沒有 response、cancel、unknown 落入 unexpected', () {
      for (final type in [
        DioExceptionType.badResponse,
        DioExceptionType.cancel,
        DioExceptionType.unknown,
      ]) {
        expect(
          AppErrorCode.from(_Data.dioOfType(type)),
          AppErrorCode.unexpected,
          reason: '$type',
        );
      }
    });

    test('FormatException 對應 notFound', () {
      expect(
        AppErrorCode.from(
          const FormatException('Invalid Yelp business id', 'a/b'),
        ),
        AppErrorCode.notFound,
      );
    });

    test('CheckedFromJsonException 落入 unexpected，不拆 innerError', () {
      expect(
        AppErrorCode.from(
          CheckedFromJsonException(
            const {'rating': '4.5'},
            'rating',
            'YelpRestaurantDetailDto',
            'type mismatch',
          ),
        ),
        AppErrorCode.unexpected,
      );
    });

    test('一般 Exception 與非 Exception 的 StateError 落入 unexpected', () {
      expect(AppErrorCode.from(Exception('boom')), AppErrorCode.unexpected);
      expect(AppErrorCode.from(StateError('bug')), AppErrorCode.unexpected);
    });
  });
}
```

```bash
rtk proxy flutter test test/domain/entities/app_error_code_test.dart 2>&1 | grep -m1 "Error:"
                                          # 預期：Error: Undefined name 'AppErrorCode'.
```

**步驟 2：實作**

- 建立 `lib/domain/entities/app_error_code.dart`，內容見 §3.1。
- `entities_barrel.dart` 檔尾（基線 :24 之後）新增 `export 'app_error_code.dart';`。

**步驟 3：驗收**

§6.0 第 4 步，`dart format` 對象為本任務 3 個檔案。單檔 test 預期 `+10: All tests passed!`；全套預期 `+749`。另外確認純函式（AC-8）：

```bash
rtk proxy grep -n -E "logger|print|BuildContext|async|await" lib/domain/entities/app_error_code.dart
                                          # 預期：無輸出
```

---

### T2：多語系 key ＋ `AppErrorCodeL10n`（5 分）[非微任務]

- **寫入檔案（8 個）**：`lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb`、`lib/generated/l10n.dart`、`lib/generated/intl/messages_en.dart`、`lib/generated/intl/messages_zh_TW.dart`、`lib/features/foundation/extension/app_error_code_l10n_extension.dart`、`lib/features/foundation/extension/extension_barrel.dart`、`test/features/foundation/extension/app_error_code_l10n_extension_test.dart`
- **對應 AC**：AC-7、AC-11、AC-12（`favorite_store_toggle_failed` 供 AC-17 使用）

**步驟 1：寫測試（紅燈）**

建立 `test/features/foundation/extension/app_error_code_l10n_extension_test.dart`：

```dart
import 'dart:ui';

import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/foundation/extension/extension_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppErrorCodeL10n', () {
    test('zh_TW：6 個 code 各有訊息且彼此不同', () async {
      await S.load(const Locale('zh', 'TW'));

      expect(AppErrorCode.timeout.localizedMessage, '伺服器回應逾時，請稍後再試');
      expect(AppErrorCode.network.localizedMessage, '網路連線中斷，請檢查網路後再試');
      expect(AppErrorCode.unauthorized.localizedMessage, '無法存取服務（授權失敗）');
      expect(AppErrorCode.notFound.localizedMessage, '找不到這家店');
      expect(AppErrorCode.server.localizedMessage, '伺服器暫時無法使用，請稍後再試');
      expect(AppErrorCode.unexpected.localizedMessage, '發生錯誤請再試一次');
      expect(
        AppErrorCode.values.map((c) => c.localizedMessage).toSet(),
        hasLength(AppErrorCode.values.length),
      );
    });

    test('en：6 個 code 各有訊息且彼此不同', () async {
      await S.load(const Locale('en'));

      expect(
        AppErrorCode.timeout.localizedMessage,
        'The server took too long to respond. Please try again later.',
      );
      expect(
        AppErrorCode.network.localizedMessage,
        'No network connection. Please check your connection and try again.',
      );
      expect(
        AppErrorCode.unauthorized.localizedMessage,
        'Unable to access the service (authorization failed).',
      );
      expect(
        AppErrorCode.notFound.localizedMessage,
        'This restaurant could not be found.',
      );
      expect(
        AppErrorCode.server.localizedMessage,
        'The server is temporarily unavailable. Please try again later.',
      );
      expect(AppErrorCode.unexpected.localizedMessage, 'Please retry again.');
      expect(
        AppErrorCode.values.map((c) => c.localizedMessage).toSet(),
        hasLength(AppErrorCode.values.length),
      );
    });
  });
}
```

```bash
rtk proxy flutter test test/features/foundation/extension/app_error_code_l10n_extension_test.dart 2>&1 | grep -m1 "Error:"
                                          # 預期：The getter 'localizedMessage' isn't defined for the type 'AppErrorCode'.
```

**步驟 2：ARB 與產生碼**

兩份 ARB 的最後一個 key（基線 :249 `food_crawl_mode_drive`）行尾補逗號，之後新增 6 個 key，值見 §2.2 文案表。兩份 ARB 在基線**檔尾沒有換行**，保持原狀即可。en 改完後的檔尾：

```json
  "food_crawl_mode_drive": "Drive",
  "app_error_timeout": "The server took too long to respond. Please try again later.",
  "app_error_network": "No network connection. Please check your connection and try again.",
  "app_error_unauthorized": "Unable to access the service (authorization failed).",
  "app_error_not_found": "This restaurant could not be found.",
  "app_error_server": "The server is temporarily unavailable. Please try again later.",
  "favorite_store_toggle_failed": "Failed to update favorites. Please try again later."
}
```

zh_TW 改完後的檔尾：

```json
  "food_crawl_mode_drive": "車行",
  "app_error_timeout": "伺服器回應逾時，請稍後再試",
  "app_error_network": "網路連線中斷，請檢查網路後再試",
  "app_error_unauthorized": "無法存取服務（授權失敗）",
  "app_error_not_found": "找不到這家店",
  "app_error_server": "伺服器暫時無法使用，請稍後再試",
  "favorite_store_toggle_failed": "收藏更新失敗，請稍後再試"
}
```

```bash
rtk proxy dart run intl_utils:generate
rtk proxy git status --porcelain -- lib/generated
                                          # 預期：恰好 3 行 M：l10n.dart、intl/messages_en.dart、intl/messages_zh_TW.dart
```

**步驟 3：extension**

- 建立 `app_error_code_l10n_extension.dart`，內容見 §3.2。
- `extension_barrel.dart` 第一行新增 `export 'app_error_code_l10n_extension.dart';`。

**步驟 4：驗收**

§6.0 第 4 步，`dart format` 對象為 extension、barrel 與測試 3 個檔案（ARB、`lib/generated` 不 format）。單檔 test 預期 `+2`；全套預期 `+751`。

---

### T3：DTO characterization 測試（4 分）[非微任務]

- **寫入檔案（2 個）**：`test/api/dto/yelp_restaurant_detail_dto_test.dart`、`test/api/dto/yelp_review_dto_test.dart`
- **對應 AC**：AC-22 第 1 點
- **可與 T1、T2 並行**（見 §7），但同一個 worktree 內請序列執行。

本任務**不改任何 `lib/` 檔案**，測試寫完就應該是綠的：這是「改 annotation 前，合法輸入的解析結果」的快照。

**步驟 1：擴充 `yelp_restaurant_detail_dto_test.dart`**

在 `_Data` 的 `business` 之後新增 `fullBusiness`（沿用 `business` 的 9 個欄位，補上其餘 9 個，合計 18 個）：

```dart
  static const Map<String, dynamic> fullBusiness = {
    ...business,
    'image_url': 'https://s3-media.yelpcdn.com/bphoto/o.jpg',
    'is_closed': false,
    'review_count': 5296,
    'rating': 4.5,
    'categories': [
      {'alias': 'newamerican', 'title': 'American (New)'},
    ],
    'location': {
      'address1': '800 N Point St',
      'city': 'San Francisco',
      'display_address': ['800 N Point St', 'San Francisco, CA 94109'],
    },
    'coordinates': {'latitude': 37.80587, 'longitude': -122.42058},
    'photos': ['https://s3-media.yelpcdn.com/bphoto/p1.jpg'],
    'hours': [
      {
        'is_open_now': false,
        'hours_type': 'REGULAR',
        'open': [
          {'is_overnight': false, 'start': '1730', 'end': '2200', 'day': 0},
        ],
      },
    ],
  };
```

在 `main()` 既有 group 之後新增：

```dart
  group('YelpRestaurantDetailDto characterization', () {
    test('完整測資 18 個欄位逐欄解析，含巢狀欄位', () {
      final dto = YelpRestaurantDetailDto.fromJson(_Data.fullBusiness);
      expect(dto.id, 'WavvLdfdP6g8aZTtbBQHTw');
      expect(dto.alias, 'gary-danko-san-francisco');
      expect(dto.name, 'Gary Danko');
      expect(dto.imageUrl, 'https://s3-media.yelpcdn.com/bphoto/o.jpg');
      expect(dto.isClosed, isFalse);
      expect(dto.url, 'https://www.yelp.com/biz/gary-danko-san-francisco');
      expect(dto.phone, '+14157492060');
      expect(dto.displayPhone, '(415) 749-2060');
      expect(dto.reviewCount, 5296);
      expect(dto.rating, 4.5);
      expect(dto.price, '\$\$\$\$');
      expect(dto.isClaimed, isTrue);
      expect(dto.transactions, ['pickup', 'delivery']);
      expect(dto.photos, ['https://s3-media.yelpcdn.com/bphoto/p1.jpg']);
      expect(dto.categories?.single.alias, 'newamerican');
      expect(dto.categories?.single.title, 'American (New)');
      expect(dto.location?.address1, '800 N Point St');
      expect(dto.location?.city, 'San Francisco');
      expect(dto.location?.displayAddress, [
        '800 N Point St',
        'San Francisco, CA 94109',
      ]);
      expect(dto.coordinates?.latitude, 37.80587);
      expect(dto.coordinates?.longitude, -122.42058);
      expect(dto.hours?.single.isOpenNow, isFalse);
      expect(dto.hours?.single.hoursType, 'REGULAR');
      expect(dto.hours?.single.open?.single.start, '1730');
      expect(dto.hours?.single.open?.single.day, 0);
    });
  });
```

**步驟 2：建立 `yelp_review_dto_test.dart`**

本任務**不** import `json_annotation`（還用不到，會觸發 `unused_import` warning）：

```dart
import 'package:flutter_restaruant/api/dto/dto_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

class _Data {
  static const Map<String, dynamic> reviews = {
    'total': 3,
    'possible_languages': ['en', 'zh'],
    'reviews': [
      {
        'id': 'r1',
        'rating': 5,
        'user': {'name': 'Alice', 'image_url': 'https://example.com/a.jpg'},
        'text': 'Great food.',
        'time_created': '2026-11-30 12:00:00',
        'url': 'https://www.yelp.com/biz/x?hrid=r1',
      },
    ],
  };
}

void main() {
  group('YelpReviewDto characterization', () {
    test('完整測資逐欄解析，含巢狀 reviews 與 user', () {
      final dto = YelpReviewDto.fromJson(_Data.reviews);
      expect(dto.total, 3);
      expect(dto.possibleLanguages, ['en', 'zh']);
      final review = dto.reviews?.single;
      expect(review?.id, 'r1');
      expect(review?.rating, 5.0);
      expect(review?.user?.name, 'Alice');
      expect(review?.user?.imageUrl, 'https://example.com/a.jpg');
      expect(review?.text, 'Great food.');
      expect(review?.timeCreated, '2026-11-30 12:00:00');
      expect(review?.url, 'https://www.yelp.com/biz/x?hrid=r1');
    });
  });
}
```

**步驟 3：驗收**

```bash
rtk proxy flutter test test/api/dto/yelp_restaurant_detail_dto_test.dart test/api/dto/yelp_review_dto_test.dart 2>&1 | tail -1
                                          # 預期：+4: All tests passed!（改 annotation 前就綠）
rtk proxy git diff --stat HEAD -- lib    # 預期：無輸出
```

其餘照 §6.0 第 4 步；全套預期 `+753`。

---

### T4：兩個 DTO 開 `checked: true`（5 分）[非微任務]

- **寫入檔案（6 個）**：`test/api/dto/yelp_restaurant_detail_dto_test.dart`、`test/api/dto/yelp_review_dto_test.dart`、`lib/api/dto/yelp_restaurant_detail_dto.dart`、`lib/api/dto/yelp_restaurant_detail_dto.g.dart`、`lib/api/dto/yelp_review_dto.dart`、`lib/api/dto/yelp_review_dto.g.dart`
- **對應 AC**：AC-6、AC-21、AC-22 第 2 點

**步驟 1：寫型別不符測試（紅燈）**

兩個測試檔都在 `flutter_test` import 之後新增 `import 'package:json_annotation/json_annotation.dart';`，並在 `main()` 的最後新增一個 group。**T3 寫的 characterization group 一字不改。**

`yelp_restaurant_detail_dto_test.dart`：

```dart
  group('YelpRestaurantDetailDto 型別不符', () {
    test('頂層欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpRestaurantDetailDto.fromJson(const {'rating': '4.5'}),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });

    test('巢狀欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpRestaurantDetailDto.fromJson(const {
          'coordinates': {'latitude': 'x'},
        }),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });
```

`yelp_review_dto_test.dart`：

```dart
  group('YelpReviewDto 型別不符', () {
    test('頂層欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpReviewDto.fromJson(const {'total': '3'}),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });

    test('巢狀欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpReviewDto.fromJson(const {
          'reviews': [
            {'rating': 'x'},
          ],
        }),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });
```

```bash
rtk proxy flutter test test/api/dto/yelp_restaurant_detail_dto_test.dart test/api/dto/yelp_review_dto_test.dart 2>&1 | grep -c "threw _TypeError"
                                          # 預期：4
```

**步驟 2：改 annotation 並重產**

- `yelp_restaurant_detail_dto.dart:9`、`yelp_review_dto.dart:6` 改為 `@JsonSerializable(checked: true, fieldRename: FieldRename.snake)`（§3.6）。巢狀 DTO 不改（AC-21）。

```bash
rtk proxy dart run build_runner build --delete-conflicting-outputs 2>&1 | tail -1
rtk proxy git status --porcelain -- lib
                                          # 預期：恰好 4 行 M：兩個 DTO 的 .dart 與 .g.dart（R-10）
```

若出現其他 `.g.dart` 差異：**停止並回報**，不要 `git checkout` 掉了事（T0 已證明基線重產無差異，出現漂移代表環境不同）。

**步驟 3：驗收**

```bash
rtk proxy flutter test test/api/dto/yelp_restaurant_detail_dto_test.dart test/api/dto/yelp_review_dto_test.dart 2>&1 | tail -1
                                          # 預期：+8: All tests passed!
rtk proxy git diff HEAD -U0 -- test/api/dto | rtk proxy grep -E '^-[^-]'
                                          # 預期：無輸出（characterization 未修改，AC-22）
rtk proxy git diff HEAD -U0 -- lib/api/dto/yelp_restaurant_detail_dto.dart lib/api/dto/yelp_review_dto.dart | rtk proxy grep -E '^[-+][^-+]'
                                          # 預期：恰好 4 行（兩行 -@JsonSerializable(fieldRename: …)、兩行 +@JsonSerializable(checked: true, …)）
```

其餘照 §6.0 第 4 步（`dart format` 只對兩個測試檔）；全套預期 `+757`。

---

### T5：bloc 與 state（5 分）[非微任務]

- **寫入檔案（3 個）**：`lib/flow/restaurant/bloc/restaurant_detail_state.dart`、`lib/flow/restaurant/bloc/restaurant_detail_bloc.dart`、`test/flow/restaurant/restaurant_detail_bloc_test.dart`
- **對應 AC**：AC-3、AC-13、AC-16、AC-18（bloc 層）、AC-19、AC-20、AC-23
- **前置**：T1（`AppErrorCode`）、T4（AC-23 的兩個案例需要 DTO 已開 `checked`；T4 未完成時這兩個案例會紅，dry-run 實測 `+5 -2`）

**步驟 1：寫測試（紅燈）**

建立 `test/flow/restaurant/restaurant_detail_bloc_test.dart`：

```dart
import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_restaruant/api/dto/dto_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _Data {
  static const String id = 'biz-1';

  static const RestaurantEntity summary = RestaurantEntity(
    id: id,
    name: 'Gary Danko',
    favor: false,
  );

  static const RestaurantDetailEntity detail = RestaurantDetailEntity(
    id: id,
    name: 'Gary Danko',
  );

  static const ReviewEntity reviews = ReviewEntity(
    total: 0,
    reviews: <ReviewDetailEntity>[],
  );

  static const Success loaded = Success(
    detailInfo: detail,
    reviewInfo: reviews,
    staticMapUrl: 'https://maps.example.com/static',
  );

  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException status(int code) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: code),
  );

  static DioException get offline => DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );
}

void main() {
  late _MockRestaurantDetailRepository repository;

  setUpAll(() => registerFallbackValue(_Data.summary));

  setUp(() => repository = _MockRestaurantDetailRepository());

  group('RestaurantDetailBloc FetchDetailInfo 失敗', () {
    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 拋 401 時發出 Failure(unauthorized)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenThrow(_Data.status(401));
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unauthorized),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 拋 FormatException 時發出 Failure(notFound)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenThrow(const FormatException('Invalid Yelp business id', 'x'));
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.notFound),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 成功但 review 斷線時發出 Failure(network)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer((_) async => _Data.detail);
        when(
          () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
        ).thenThrow(_Data.offline);
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.network),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 回應型別不符時發出 Failure(unexpected)，不停在 InProgress',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer(
          (_) async => RestaurantDetailEntity.fromDto(
            YelpRestaurantDetailDto.fromJson(const {'rating': '4.5'}),
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unexpected),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 成功但 review 回應型別不符時發出 Failure(unexpected)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer((_) async => _Data.detail);
        when(
          () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
        ).thenAnswer(
          (_) async => ReviewEntity.fromDto(
            YelpReviewDto.fromJson(const {'total': '3'}),
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unexpected),
      ],
    );
  });

  group('RestaurantDetailBloc ToggleFavor', () {
    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      '成功時發出 InProgress 與 ToggleFavorSuccess（行為不變）',
      build: () {
        when(
          () => repository.toggleFavor(any()),
        ).thenAnswer((_) async => _Data.summary.copyWith(favor: true));
        return RestaurantDetailBloc(repository: repository);
      },
      seed: () => _Data.loaded,
      act: (bloc) => bloc.add(const ToggleFavor(summaryInfo: _Data.summary)),
      expect: () => [
        const InProgress(),
        ToggleFavorSuccess(summaryInfo: _Data.summary.copyWith(favor: true)),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      '失敗時發出 ToggleFavorFailure 後還原為切換前的 Success，不發 Failure',
      build: () {
        when(() => repository.toggleFavor(any())).thenThrow(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      seed: () => _Data.loaded,
      act: (bloc) => bloc.add(const ToggleFavor(summaryInfo: _Data.summary)),
      expect: () => [
        const InProgress(),
        const ToggleFavorFailure(),
        _Data.loaded,
      ],
      verify: (bloc) => expect(bloc.state, same(_Data.loaded)),
    );
  });
}
```

說明：

- AC-23 的兩個案例用真實 DTO 的 `fromJson` 產生例外，並包在 `fromDto` 裡，與 `RestaurantDetailRepo`／`ReviewEntity` 的實際呼叫形狀相同，綁定產生碼的行為。
- `expect` 列出完整序列，所以「序列中沒有 `Failure`、最後是 `Success`」（AC-16）由清單本身證明；`verify` 再確認最終 state 就是切換前那個實例。
- 收藏失敗拋的是 Firestore 實際會丟的 `FirebaseException`；`code` 取 `permission-denied`，這是會立刻拋出的錯誤（離線時不會拋，見 §2.2 OQ-3 與 R-I）。`firebase_core` 是直接相依，`test/data_layer/datasources/ai_model_config_test.dart` 已有同樣的 import 與建構寫法。

```bash
rtk proxy flutter test test/flow/restaurant/restaurant_detail_bloc_test.dart 2>&1 | grep -m1 "Error:"
                                          # 預期：Error: No named parameter with the name 'code'.
```

**步驟 2：實作**

照 §3.3 改 state、§3.4 改 bloc。

**步驟 3：驗收**

§6.0 第 4 步。單檔 test 預期 `+7`；全套預期 `+764`。另外確認 AC-3、AC-19、AC-20：

```bash
rtk proxy grep -n "catch (_)" lib/flow/restaurant/bloc/restaurant_detail_bloc.dart
                                          # 預期：無輸出（AC-3）
rtk proxy grep -n -E "catch|print|logger" lib/flow/restaurant/bloc/restaurant_detail_bloc.dart
                                          # 預期：恰好 4 行：2 行 `on Exception catch (e, st)`、2 行 `logger.e(`（訊息為英文，帶 error: e, stackTrace: st）
```

---

### T6：詳情頁失敗、重試、收藏失敗（5 分）[非微任務]

- **寫入檔案（2 個）**：`lib/flow/restaurant/view/restaurant_detail_page.dart`、`test/flow/restaurant/restaurant_detail_page_test.dart`
- **對應 AC**：AC-14、AC-15、AC-17、AC-18（頁面層）
- **前置**：T2（`localizedMessage`、`favorite_store_toggle_failed`）、T5（`Failure.code`、`ToggleFavorFailure`）

**步驟 1：寫測試（紅燈）**

`test/flow/restaurant/restaurant_detail_page_test.dart`：

1. 第一行（`package:flutter/foundation.dart` 之前，依字母序）新增 `import 'package:dio/dio.dart';`。
2. `_Data` 的 `emptyReviews` 之後新增：

   ```dart
     static final RequestOptions options = RequestOptions(path: '/v3/businesses');

     static DioException get unauthorized => DioException(
       requestOptions: options,
       type: DioExceptionType.badResponse,
       response: Response<dynamic>(requestOptions: options, statusCode: 401),
     );
   ```

3. 在 `group('RestaurantDetailPage Widget Tests', …)` 的最後一個 `testWidgets` 之後新增 3 個 test：

```dart
    testWidgets('載入失敗時顯示錯誤原因與重試按鈕，不顯示空資料預設文案', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        when(
          () => mockDetailRepository.fetchYelpRestaurantDetailInfo(
            'biz-empty-hours',
          ),
        ).thenThrow(_Data.unauthorized);

        final bloc = RestaurantDetailBloc(repository: mockDetailRepository);
        addTearDown(bloc.close);

        await tester.pumpWidget(
          buildHostApp(bloc: bloc, summaryInfo: _Data.summaryNotFavor),
        );
        await tester.tap(find.byKey(const Key('open_detail_btn')));
        await tester.pumpAndSettle();

        expect(find.text('無法存取服務（授權失敗）'), findsOneWidget);
        expect(find.text('重新嘗試'), findsOneWidget);
        expect(find.text('目前無任何資料'), findsNothing);
        expect(find.text('試著調整關鍵字或過濾條件'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('按重試以同一 id 重新載入並顯示詳情', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        when(
          () => mockDetailRepository.fetchYelpRestaurantDetailInfo(
            'biz-empty-hours',
          ),
        ).thenThrow(_Data.unauthorized);

        final bloc = RestaurantDetailBloc(repository: mockDetailRepository);
        addTearDown(bloc.close);

        await tester.pumpWidget(
          buildHostApp(bloc: bloc, summaryInfo: _Data.summaryNotFavor),
        );
        await tester.tap(find.byKey(const Key('open_detail_btn')));
        await tester.pumpAndSettle();

        when(
          () => mockDetailRepository.fetchYelpRestaurantDetailInfo(
            'biz-empty-hours',
          ),
        ).thenAnswer((_) async => _Data.detailEmptyHours);
        when(
          () => mockDetailRepository.fetchYelpRestaurantReviewInfo(
            'biz-empty-hours',
          ),
        ).thenAnswer((_) async => _Data.emptyReviews);

        await tester.tap(find.text('重新嘗試'));
        await tester.pumpAndSettle();

        verify(
          () => mockDetailRepository.fetchYelpRestaurantDetailInfo(
            'biz-empty-hours',
          ),
        ).called(2);
        expect(find.text('無營業時間餐廳'), findsOneWidget);
        expect(find.byType(RestaurantHeadCell), findsOneWidget);
        expect(find.text('重新嘗試'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('收藏切換失敗時顯示 snackbar，保留詳情與原本的愛心狀態', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        SignInManager().accountDto = AccountModel(
          type: AccountType.google,
          uid: 'u1',
          account: 'alice@example.com',
        );
        when(
          () => mockDetailRepository.fetchYelpRestaurantDetailInfo(
            'biz-empty-hours',
          ),
        ).thenAnswer((_) async => _Data.detailEmptyHours);
        when(
          () => mockDetailRepository.fetchYelpRestaurantReviewInfo(
            'biz-empty-hours',
          ),
        ).thenAnswer((_) async => _Data.emptyReviews);
        when(
          () => mockDetailRepository.toggleFavor(_Data.summaryNotFavor),
        ).thenThrow(Exception('firestore unavailable'));

        final bloc = RestaurantDetailBloc(repository: mockDetailRepository);
        addTearDown(bloc.close);

        await tester.pumpWidget(
          buildHostApp(bloc: bloc, summaryInfo: _Data.summaryNotFavor),
        );
        await tester.tap(find.byKey(const Key('open_detail_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.favorite_border));
        await tester.pumpAndSettle();

        expect(find.text('收藏更新失敗，請稍後再試'), findsOneWidget);
        expect(find.byType(RestaurantHeadCell), findsOneWidget);
        expect(find.text('無營業時間餐廳'), findsOneWidget);
        expect(find.byType(EmptyDataWidget), findsNothing);
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
```

說明：

- 測試以 zh_TW 執行（`buildHostApp` 的 `locale`），所以直接斷言中文字串。
- 重試測試在第一次失敗後**重新 stub** 為成功，不在 stub 裡放計數器；`verify(...).called(2)` 證明兩次都用同一個 id（AC-15）。
- 收藏測試以 `AccountModel` 登入（非訪客）；`toggleFavor` 用確切的 const 參數 stub，不需 `registerFallbackValue`。tearDown 既有的 `SignInManager().accountDto = null` 會還原登入狀態。

```bash
rtk proxy flutter test test/flow/restaurant/restaurant_detail_page_test.dart 2>&1 | tail -1
                                          # 預期：+4 -3: Some tests failed.（3 個新 test 紅、4 個既有 test 綠）
```

**步驟 2：實作**

照 §3.5 改 `restaurant_detail_page.dart`。不新增 import。

**步驟 3：驗收**

```bash
rtk proxy flutter test test/flow/restaurant/ test/component/restaurant_head_cell_test.dart 2>&1 | tail -1
                                          # 預期：+22: All tests passed!（AC-18：head cell 測試未修改照過）
rtk proxy git diff HEAD -U0 -- lib/flow/restaurant/view/restaurant_detail_page.dart | rtk proxy grep -E '^-[^-]'
                                          # 預期：恰好 1 行：- if (state is InProgress || state is ToggleFavorSuccess) {（成功路徑的 listener 未動）
```

其餘照 §6.0 第 4 步；全套預期 `+767`。

---

### T7a：brainstorm 同步（3 分）[微任務]

- **寫入檔案（1 個）**：`docs/brainstorm/2026-12-04-features-brainstorm.md`
- **對應**：規格 §4.1「文件同步」：[A-8.1] 標記完成並註明落地差異、[A-8.3] 標記併入 A-8.1 結案；外加規格 §4.1 交由計畫決定的兩處直接相關描述：:1492（code review 表）與 :2005-2028（路線圖）
- **可與 T7b 並行**（不同檔案）

行號為 `8ead77e2` 基線。用 Edit 工具逐處替換，由後往前改，前面的行號就不會移動。只換表中引用的那段文字，行首縮排、清單符號 `- ` 與同一行的其他文字一律保留：

| 基線行 | 改前 | 改後 |
|---|---|---|
| :2028 | `微訂位與候位排隊需要可分辨的網路錯誤，此時引入 **A-8.3 (Dio 錯誤對應攔截器)** 讓 BLoC 能區分逾時、伺服器錯誤與鑑權失敗。` | `**A-8.3 (Dio 錯誤對應攔截器)** 已於 2026-12-05 併入 A-8.1 結案：BLoC 以 `AppErrorCode.from` 區分逾時、伺服器錯誤與鑑權失敗，不新增攔截器。`（其後的全形括號「（原規劃的 401 自動換約……）」一字不改） |
| :2021 | `伴隨目前正在進行的離線快取與標籤過濾開發，同步落地 **A-8.1 (Dart 3 Sealed Result 體系)**，徹底終結網路層錯誤黑洞。`（`   - ` 之後的整段） | `**A-8.1** 已於 2026-12-05 完成：改以 `AppErrorCode` enum ＋ `AppErrorCode.from` 純函式終結詳情頁錯誤黑洞（未採 Sealed Result）。` |
| :2008 | `A-8.3 (Dio錯誤對應)` | `A-8.3 (併入 A-8.1 ✅)` |
| :2005 | `A-8.1 (Sealed Result)` | `A-8.1 (AppErrorCode ✅)` |
| :1767 後 | （新增一行） | `- **狀態**：✅ 已於 2026-12-05 併入 A-8.1 結案：逾時、斷線、鑑權失敗、404、5xx 的對應改由 `AppErrorCode.from` 承擔，不新增 `ErrorHandlingInterceptor`，`dio_client.dart` 不動。下方原提案保留供追溯。` |
| :1767 | `#### [A-8.3] 健全 Dio 錯誤對應攔截器 (逾時、錯誤對應)` | 行尾加 ` — ✅ 併入 A-8.1 結案 (2026-12-05)` |
| :1580 後 | （新增一行） | `- **狀態**：✅ 已於 2026-12-05 完成。落地差異：未採用下方原提案的 `Result<T>`／`AppException` 階層與 Repository 簽名變更，改以 `AppErrorCode` enum ＋ 純函式 `AppErrorCode.from(Object)`（`lib/domain/entities/app_error_code.dart`）在 bloc 的 catch 內分類，Repository 維持「失敗丟例外」。只改詳情流程：載入失敗顯示原因與重試，收藏失敗以 snackbar 提示並保留詳情；`YelpRestaurantDetailDto`、`YelpReviewDto` 開啟 `checked: true`，格式錯誤歸為 `unexpected`。其餘約 30 處 catch 日後各自套用。規格見 `docs/features/2026-12-05-a-8-1-app-error-code.md`。` |
| :1580 | `#### [A-8.1] 引入 Dart 3 `sealed class Result<T>` 與 `AppException` 階層` | 行尾加 ` — ✅ 已完成 (2026-12-05，改採 `AppErrorCode`)` |
| :1492 | 末欄 `**重構升級 (P0 - A-8.1)**<br>引入 Dart 3 `sealed class Result<T>` 與 `AppException` 階層。` | `**✅ 已完成 (P0 - A-8.1，2026-12-05)**<br>改以 `AppErrorCode` enum ＋ `AppErrorCode.from` 純函式分類例外，詳情頁顯示原因與重試；未引入 `Result<T>`／`AppException`。` |

PR 編號在 STAGE 6 開 PR 後已知時，可補進兩個標題的括號；本任務不等它。

**不改（不在規格 §4.1 範圍）**：

- :1461、:1462：對照組比較表，記錄的是當時的分析。
- :1497-1527：§8.2.1 對照組精華摘錄，包含 :1525 的 `RefreshTokenInterceptor` 刪除線與 :1526 的 `NetworkExceptionInterceptor`。
- [A-8.3] 區塊內原提案的 :1768-1777：`TokenRefreshInterceptor` 的命名與「自本項移除」措辭維持原樣，由新增的「狀態」列說明已併入結案。

**驗收**（每行都寫完整路徑，不依賴跨行 shell 變數）：

```bash
rtk proxy grep -n -E "^#### \[A-8\.(1|3)\]" docs/brainstorm/2026-12-04-features-brainstorm.md
        # 預期：2 行，分別以「— ✅ 已完成 (2026-12-05，改採 `AppErrorCode`)」「— ✅ 併入 A-8.1 結案 (2026-12-05)」結尾
rtk proxy grep -c "AppErrorCode" docs/brainstorm/2026-12-04-features-brainstorm.md
        # 預期：7（基線 0）
rtk proxy grep -c "TokenRefreshInterceptor" docs/brainstorm/2026-12-04-features-brainstorm.md
        # 預期：1（範圍外，與基線相同）
rtk proxy grep -c "已於 2026-10-22 移除" docs/brainstorm/2026-12-04-features-brainstorm.md
        # 預期：1（範圍外，與基線相同）
rtk proxy git diff --numstat --relative HEAD -- .
        # 預期：只有本檔一行，9 新增、7 刪除（7 行修改 ＋ 2 行新增）
```

---

### T7b：架構文件同步（3 分）[非微任務]

- **寫入檔案（2 個）**：`docs/architecture/file-reference.md`、`docs/architecture/overview.md`
- **對應**：規格 §4.1「`file-reference.md` 補上新增檔案」；OQ-1 刻意打破的「domain 不 import dio」不變式（`overview.md:62`、`file-reference.md:26`）改為記載唯一例外
- **可與 T7a 並行**

基線行號，用 Edit 工具。`file-reference.md` 由後往前改：

1. `file-reference.md:247`（`snackbar_extension.dart` 那一列）之後新增：

   ```markdown
   | [`lib/features/foundation/extension/app_error_code_l10n_extension.dart`](../../lib/features/foundation/extension/app_error_code_l10n_extension.dart) | `AppErrorCodeL10n` | 以窮盡式 `switch` 將 `AppErrorCode` 映射為多語系訊息（`unexpected` 沿用 `error_and_retry`）。 |
   ```

2. `file-reference.md:160`（`restaurant_detail_page.dart`）說明欄改為：`餐廳詳情頁。載入失敗以 `EmptyDataWidget` 顯示錯誤原因與重試；收藏失敗以 snackbar 提示並保留詳情。`
3. `file-reference.md:159`（`restaurant_detail_bloc.dart`）說明欄改為：`餐廳詳情頁業務邏輯。載入失敗以 `AppErrorCode.from` 分類後發出 `Failure(code)`；收藏失敗發出 `ToggleFavorFailure` 後還原為切換前的 `Success`。`
4. `file-reference.md:48`（`food_map_exception.dart`）之後新增：

   ```markdown
   | [`lib/domain/entities/app_error_code.dart`](../../lib/domain/entities/app_error_code.dart) | `AppErrorCode` | 跨流程共用錯誤分類列舉（`timeout`／`network`／`unauthorized`／`notFound`／`server`／`unexpected`）；`AppErrorCode.from(Object)` 為純函式，依 `DioException` 類型與狀態碼、`FormatException` 分類，其餘一律 `unexpected`。 |
   ```

5. `file-reference.md:26` 整行改為：

   ```markdown
   > ⚠️ **本層不依賴 I/O 技術**：全目錄無 `dio`、`cloud_firestore`、`retrofit` 等 import，唯一例外是 `entities/app_error_code.dart`：只拿 `DioException` 等型別分類例外，不發起任何 I/O（A-8.1）。
   ```

6. `overview.md:62` 整行改為：

   ```markdown
   - **不依賴 I/O 技術**：`lib/domain/` 除 `entities/app_error_code.dart` 外**沒有** import `dio`、`cloud_firestore`、`shared_preferences`、`retrofit`。這個唯一例外（A-8.1）只拿 `DioException`／`DioExceptionType`／`Response` 做型別比對來分類例外，不建立 client、不發起任何 I/O；業務契約仍獨立於任何網路／資料庫技術。
   ```

**驗收**（每行都寫完整路徑）：

```bash
rtk proxy grep -rln "package:dio" lib/domain
        # 預期：恰好 1 行 lib/domain/entities/app_error_code.dart（文件記載的唯一例外與程式一致）
rtk proxy grep -n "app_error_code.dart" docs/architecture/overview.md
        # 預期：1 行，行號 62
rtk proxy grep -c "app_error_code" docs/architecture/file-reference.md
        # 預期：3（:26 的例外說明 ＋ 兩列新檔案）
rtk proxy git diff --numstat --relative HEAD -- .
        # 預期：恰好 2 行：docs/architecture/file-reference.md 5 新增 3 刪除；docs/architecture/overview.md 1 新增 1 刪除
```

---

### T8：全域驗收（5 分）

在 T7a、T7b 都 commit 之後執行（AC-7 要求 `lib/generated` 已 commit）。即規格 §3.1 的 9 條指令，加上 `--relative` 讓路徑可直接比對：

```bash
rtk proxy git rev-parse --show-prefix                       # 預期：flutter_restaruant/flutter_restaruant/
rtk proxy git status --porcelain -- .                       # 預期：無輸出（全部已 commit）
rtk proxy flutter analyze                                   # AC-1 預期：No issues found!
rtk proxy flutter test 2>&1 | tail -1                       # AC-2 預期：+767: All tests passed!（N0 + 28）
rtk proxy grep -n "catch (_)" lib/flow/restaurant/bloc/restaurant_detail_bloc.dart          # AC-3 預期：無輸出
rtk proxy grep -rnE "Result<|AppException|ErrorHandlingInterceptor" lib                     # AC-4 預期：無輸出
rtk proxy grep -rnE "defaultFilter|ProductionFilter" lib                                    # AC-5 預期：無輸出
rtk proxy grep -rln "package:dio" lib/domain                  # 預期：恰好 1 行 lib/domain/entities/app_error_code.dart（與 T7b 記載的唯一例外一致）
rtk proxy git diff 8ead77e2 --stat -- lib/domain/repositories lib/data_layer pubspec.yaml pubspec.lock   # AC-6 預期：無輸出
rtk proxy git diff 8ead77e2 --name-only --relative -- lib/api
        # AC-6 預期：恰好 4 行：lib/api/dto/yelp_restaurant_detail_dto.dart、.g.dart、lib/api/dto/yelp_review_dto.dart、.g.dart
rtk proxy git diff 8ead77e2 -U0 -- lib/api/dto/yelp_restaurant_detail_dto.dart lib/api/dto/yelp_review_dto.dart | rtk proxy grep -E '^[-+][^-+]'
        # AC-6 預期：恰好 4 行（兩行 -、兩行 +，只差 checked: true）
rtk proxy dart run intl_utils:generate && rtk proxy git status --porcelain lib/generated     # AC-7 預期：無輸出
rtk proxy git log --oneline 8ead77e2..HEAD                  # 預期：docs（規格／計畫）＋ T1～T7b 各一個 commit，T3 在 T4 之前（AC-22 順序）
```

任一項不符：停止並回報，不自行修補。

---

## 7. 任務依賴與可並行性

```text
T0 ─┬─► T1 ─┬─► T2 ───────────────┐
    │       └──────────┐          │
    │                  ▼          ▼
    └─► T3 ─► T4 ───► T5 ───────► T6 ─┬─► T7a ─┬─► T8
                                      └─► T7b ─┘
```

- **T5 的前置是 T1 與 T4**；**T6 的前置是 T2 與 T5**。
- **可並行的組合**：
  - 線 A（T1 → T2）與線 B（T3 → T4）的寫入檔案完全不重疊（A：`lib/domain/entities`、`lib/features/foundation/extension`、ARB、`lib/generated`；B：`lib/api/dto`、`test/api/dto`）。
  - T7a 與 T7b 寫不同的文件檔。
- **同一個 worktree 內一律序列**：並行任務會互相看到對方寫到一半的檔案，§6.0 的「寫入檔案恰好等於本任務清單」檢查會失敗，analyze／test 結果也無法歸因。真要並行，必須分開 worktree（見 §10 選項 2）。
- **序列建議順序**：T0 → T1 → T2 → T3 → T4 → T5 → T6 → T7a → T7b → T8。

---

## 8. AC 對照表

| AC | 內容摘要 | 落實任務 | 驗證方式 |
|---|---|---|---|
| AC-1 | `flutter analyze` 零問題 | 全部 | 每個任務 §6.0、T8 |
| AC-2 | `flutter test` 全綠 | 全部 | 每個任務 §6.0、T8（767） |
| AC-3 | bloc 無 `catch (_)` | T5 | T5 步驟 3、T8 |
| AC-4 | 無 `Result<`／`AppException`／攔截器 | T1～T6（不引入） | T8 |
| AC-5 | 不覆寫 logger filter | T5（不引入） | T8 |
| AC-6 | repo 介面、data layer、相依不動；`lib/api` 只有 4 檔 | T4 | T4 步驟 2-3、T8 |
| AC-7 | `lib/generated` 由 ARB 產生 | T2 | T0（基線）、T2 步驟 2、T8 |
| AC-8 | enum 6 值 ＋ 純函式 `from` | T1 | T1 測試、T1 步驟 3 的 grep |
| AC-9 | 7 列對應規則 | T1 | `app_error_code_test.dart` |
| AC-10 | 測試逐列覆蓋 | T1 | 10 個 test 涵蓋規格列出的全部輸入（另含 600 邊界） |
| AC-11 | 一個窮盡式 `switch`、5 個新 key、文字彼此不同 | T2 | §3.2、l10n 測試的 `toSet()` 斷言 |
| AC-12 | zh_TW、en 斷言 6 個 code | T2 | `app_error_code_l10n_extension_test.dart` |
| AC-13 | `Failure(code)`、bloc_test 3 案例 | T5 | bloc test 第 1 組前 3 個 |
| AC-14 | 失敗畫面：訊息＋重試，無預設文案 | T6 | widget test「載入失敗時…」 |
| AC-15 | 重試以同一 id 重載 | T6 | widget test「按重試…」＋ `called(2)` |
| AC-16 | 收藏失敗不發 `Failure`，最終 `Success` | T5 | bloc test「失敗時發出 ToggleFavorFailure…」 |
| AC-17 | snackbar、保留詳情、愛心不變 | T2（key）、T6 | widget test「收藏切換失敗時…」 |
| AC-18 | 收藏成功路徑不變 | T5、T6 | bloc test「成功時…」、`restaurant_head_cell_test.dart` 原樣通過、T6 的 `-` 行檢查 |
| AC-19 | `on Exception catch (e, st)` ＋ `logger.e` 英文訊息 | T5 | T5 步驟 3 的 grep |
| AC-20 | 不用裸 `catch`、不捕捉 `Error` | T5 | 同上（只有 2 行 `on Exception`） |
| AC-21 | 兩個 DTO annotation ＋ 重產 `.g.dart` | T4 | T4 步驟 2-3 |
| AC-22 | characterization 先綠、型別不符先紅後綠 | T3、T4 | T3 步驟 3（改前即綠）、T4 步驟 1（4 個 `_TypeError`）、T4 的 `-` 行檢查、commit 順序 |
| AC-23 | 格式錯誤 → `Failure(unexpected)` | T4、T5 | bloc test 第 1 組後 2 個（真實 `fromJson` 產生例外） |

---

## 9. 風險

規格 R-1～R-10 的緩解方式不變；但 R-1 的緩解只對**會拋出**的收藏寫入失敗成立，斷網情境見 R-I。dry-run 已驗證 R-2（只有 2 個呼叫點）、R-9（相關測試全綠）、R-10（`build_runner` 只動 2 個 `.g.dart`）。本計畫另外補充：

| # | 風險 | 影響 | 緩解 |
|---|---|---|---|
| R-A | 5xx 規則若寫成 `Response(statusCode: >= 500 && < 600)`，`statusCode` 是 `int?`，編譯失敗 | T1 卡住 | dry-run 已踩到；§3.1 改用 `final int code` ＋ `when` |
| R-B | T5 早於 T4 執行 | AC-23 兩個案例紅（實測 `+5 -2`），會被誤判為 bloc 寫錯 | §6.1／§7 明訂 T5 前置含 T4 |
| R-C | 從子目錄執行 `git diff --name-only` 時輸出 git root 相對路徑；未 commit 時 AC-7 指令一定列出 `M lib/generated/…` | 驗收誤判 | 本計畫一律 `--relative`；AC-7 只在 T8（全部 commit 後）判定，T2 改看「恰好 3 個 M」 |
| R-D | `notFound` 的語意（`FormatException` → `notFound`）與文案「找不到這家店」都是詳情流程專屬 | 日後其他流程套用 `AppErrorCode` 時可能誤報或文案不貼切 | 本項只有詳情流程使用（YAGNI）；enum 的 doc 與 `FormatException` 那行的註解已寫明，套用到其他流程時與規格 R-5 一起重新檢視 |
| R-E | `logger.e` 在測試中會印出 PrettyPrinter 的錯誤框與 stack trace | 測試 log 變多 | 不影響結果；release 由 `DevelopmentFilter` 全略過（AC-5） |
| R-F | `emit(previous)` 不檢查型別 | 若日後在非 `Success` 畫面也能觸發 `ToggleFavor`，失敗後會還原成那個狀態 | 這正是「還原」的語意，不是 bug；目前唯一入口在 `Success` 畫面 |
| R-G | `build_runner` 的 json_annotation 版本約束警告 | 看似錯誤 | 基線就有，不影響產出；AC-6 禁止改 `pubspec`，不處理 |
| R-H | 在錯的目錄或分支執行 | grep 假通過、analyze／test 假綠 | §6.0 每個任務先做目錄與分支檢查 |
| R-I | Firestore 離線時 `set()`／`delete()` 通常不拋錯，而是等待伺服器確認 | 斷網按收藏，頁面仍可能停在 skeleton，`ToggleFavorFailure` 不會觸發 | 既有行為，範圍外，不宣稱已解決。本項只保證會拋出的失敗（如 `permission-denied`）不清空頁面 |
| R-J | `lib/domain` 首次出現 dio import，打破架構文件記載的不變式 | 讀文件的人誤以為 domain 仍完全不碰 dio | OQ-1 明記為刻意例外；T7b 同步 `overview.md:62`、`file-reference.md:26`；T7b 與 T8 以 `grep -rln "package:dio" lib/domain` 確認只有這一個檔 |

**未解（接受）**：規格 R-3（2xx 空 body 的 `_result.data!` `TypeError` 仍會卡 skeleton）、R-4（連線後才斷的 socket 錯誤顯示 `unexpected`）、本計畫 R-I（Firestore 離線時收藏停在 skeleton）。

**回退**：每個任務一個 commit。

- T7a、T7b、T6 可單獨 `git revert`。
- T5 依賴 T1、T4；T6 依賴 T2、T5。要回退前面的任務，必須先回退依賴它的任務。
- T4 回退後 T3 的 characterization 仍綠（它在改 annotation 前就綠）。

---

## 10. 執行方式

1. **Subagent-driven，序列（建議）**
   - 依 T0 → T1 → T2 → T3 → T4 → T5 → T6 → T7a → T7b → T8 的順序，每個任務派一個 subagent。
   - subagent 只負責「目錄檢查 → 寫測試（紅）→ 實作 → 驗收」，不 commit。
   - 主 agent 核對 §6.0 的檔案清單與累計測試數之後，交給 workflow commit，再派下一個任務。
   - 總計約 50 分鐘。每個任務的 diff 都小，review 成本低；AC-22 的順序由 commit 歷史證明。
2. **Parallel session**
   - 開兩個 worktree：線 A 執行 T1 → T2，線 B 執行 T3 → T4。兩線寫入檔案零重疊，合併不會衝突；但 `lib/generated` 只由線 A 產生，線 B 不得執行 `intl_utils:generate`。
   - 兩線合併回 feature branch 後，在同一個 session 以 `executing-plans` 序列執行 T5 → T6 → T7a∥T7b → T8。
   - 只省下約 10 分鐘，卻要多管一個 worktree 與一次合併；只在想縮短牆鐘時間時採用。

---

## 11. 退出標準

1. 規格 AC-1～AC-23 全部通過，T8 的指令全部符合預期。
2. feature branch 上 T1～T7b 各有一個 commit，每個 commit 的檔案清單恰好等於該任務的「寫入檔案」，且都能獨立通過 analyze 與 test；T3 的 commit 早於 T4。
3. `flutter test` 通過數 = N0 + 28（dry-run：767）。
4. `lib/domain/repositories`、`lib/data_layer`、`pubspec.yaml`、`pubspec.lock`、`EmptyDataWidget`、`RestaurantHeadCell`、`test/component/restaurant_head_cell_test.dart` 都沒有變動。
5. `lib/domain` 只有 `entities/app_error_code.dart` import dio，`docs/architecture/overview.md:62` 與 `file-reference.md:26` 都已記載這個唯一例外。
6. brainstorm 只改 T7a 表列的 9 行（[A-8.1]、[A-8.3] 與 :1492、:2005-2028），範圍外的措辭（例如 `TokenRefreshInterceptor`、「已於 2026-10-22 移除」）維持原樣。
