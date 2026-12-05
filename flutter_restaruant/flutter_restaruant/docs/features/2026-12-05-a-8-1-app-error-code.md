# 功能規格：A-8.1 以 `AppErrorCode` 終結餐廳詳情頁錯誤黑洞（併入 A-8.3 結案）

- **日期**：2026-12-05
- **狀態**：📝 規格待審（STAGE 0a）
- **實查基線**：`main` @ `8ead77e2`（dry-run 數字量自 `7bb5b3ea`，T0 重新量測）（`flutter analyze` 基線：`No issues found!`）
- **需求來源**：gen-grill brief Q1–Q5，已放行（使用者確認方案抉擇＋brainstorm §A-8.1 文件背書；摘要見 §2.2）
- **修訂**：2026-12-05 併入原 OQ-5，Yelp 詳情與評論 DTO 改開 `checked: true`（見 §2.2、§3.7、D-3）
- **相關 brainstorm 項目**：`docs/brainstorm/2026-12-04-features-brainstorm.md` §8.3 [A-8.1]（L1580-1594）、[A-8.3]（L1767-1777）
- **相關規格**：`docs/features/2026-09-26-ai-error-handling-cleanup.md`（AI 流程的錯誤處理，範圍不同，不重疊）

---

## 1. 背景與問題

### 1.1 現況（實查）

**BLoC 吞錯**（`lib/flow/restaurant/bloc/restaurant_detail_bloc.dart`）

- `FetchDetailInfo`：:42-44 `on Exception catch (_) { emit(const Failure()); }`。
- `ToggleFavor`：:56-58 同一寫法，發出**同一個** `Failure`。
- 兩處都不記錄錯誤，也不保留例外內容。

**State 不帶原因**（`restaurant_detail_state.dart:50-55`）：`Failure` 沒有欄位。專案內只有 bloc 的兩處 `const Failure()` 建構它；`lib/`、`test/` 都沒有其他地方引用詳情頁的 `Failure`。

**頁面**（`lib/flow/restaurant/view/restaurant_detail_page.dart`）

- builder :169-204：`InProgress`／`ToggleFavorSuccess` 顯示 skeleton，`Success` 顯示 `ListView`，其餘狀態一律走 :202 `EmptyDataWidget.withDefaults()`。
- `withDefaults()` 會帶入 `empty_data_title`「目前無任何資料」與 `empty_data_subtitle`「試著調整關鍵字或過濾條件」，而且沒有傳 `onRetry`。載入失敗時，使用者看到的是一句誤導的「調整關鍵字」，也沒有重試按鈕。
- listener :154-168 只處理 `ToggleFavorSuccess`：更新 `_summaryInfo`、顯示 snackbar，再重新發出 `FetchDetailInfo`。

**收藏切換失敗會清空頁面**

- 唯一入口是 `RestaurantHeadCell`（`lib/features/component/cell/restaurant_detail/restaurant_head_cell.dart:59-66`），它只會出現在 `Success` 畫面中。
- `ToggleFavor` 先發 `InProgress`（整頁變成 skeleton），失敗時再發 `Failure`。結果是已經載入的詳情整頁被換成空畫面。
- 失敗來源是 `FavorDataSource.toggleFavor`（`lib/data_layer/datasources/favor_data_source.dart:105-128`）的 Firestore `set`／`delete`，會拋出 `FirebaseException`。

**錯誤來源（實查）**

| 來源 | 拋出 | 證據 |
|------|------|------|
| Yelp HTTP 失敗 | `DioException`，不做轉換 | `lib/domain/repositories/yelp_business_repository.dart:5` 的介面註解 |
| 非法 business id | `FormatException('Invalid Yelp business id', id)`，不發送請求 | `restaurant_detail_repo.dart:39-43` |
| 逾時 | `DioExceptionType.connectionTimeout`／`receiveTimeout` | `lib/api/dio/dio_client.dart:15-16` 已設定逾時 |
| 斷線 | `DioExceptionType.connectionError` | dio 5.11.1 `io_adapter.dart:113-135`：連線階段的 `SocketException` 轉成 `connectionError`；訊息含 `timed out` 時轉成 `connectionTimeout` |
| Yelp key 失效 | `badResponse` 401 | Remote Config 的 `yelp_api_auth_token` 未設定或錯誤時（brainstorm A-8.5 §邊界） |
| 收藏寫入 | `FirebaseException` | `favor_data_source.dart:122,124` |
| Yelp 回應欄位型別不符 | 現況：產生碼的 `as` 轉型拋出 `TypeError`（屬於 `Error`），穿過 bloc 的 `on Exception`。本項修改後改拋 `CheckedFromJsonException`（§3.7） | `yelp_restaurant_detail_dto.dart:9`、`yelp_review_dto.dart:6` 都沒有開 `checked`。retrofit 產生碼（`api_clz.g.dart:101-104`、`:129-132`）用 `on Object catch` 記錄後直接 `rethrow`，不改變例外型別 |

**兩個 Yelp DTO 的呼叫鏈（實查）**

- `YelpRestaurantDetailDto`：`APIClz.business` → `RestaurantDetailRepo.fetchYelpRestaurantDetailInfo`。這個方法有三個呼叫端：`RestaurantDetailBloc`（:23-24）、`NoteRestaurantSheetBloc`（`note_restaurant_sheet_bloc.dart:93`）、`FoodCrawlRepo._fetchDetailsSafely`（`food_crawl_repo.dart:101`）。
- `YelpReviewDto`：`APIClz.review` → `RestaurantDetailRepo.fetchYelpRestaurantReviewInfo`，唯一的呼叫端是 `RestaurantDetailBloc`（:25-26）。評論摘要（`ReviewSummaryCard`）使用的是詳情頁 `Success` 狀態裡已經解析好的 `state.reviewInfo.reviews`（`restaurant_detail_page.dart:194`、`review_summary_card.dart:46,58`），本身不解析 `YelpReviewDto`。

**可沿用的既有慣例**

- 錯誤碼 enum 放在 `lib/domain/entities/`：`FoodMapErrorCode`（`food_map_exception.dart`）、`AuthFailureReason`（`auth_failure_reason.dart`）。
- enum 轉多語系的寫法：用 extension 搭配窮盡式 `switch`，例如 `AuthFailureL10n`（`lib/flow/signinup/view/auth_failure_l10n_extension.dart`），測試是 `test/auth_failure_l10n_test.dart`；`food_maps_page.dart:17` 則是頂層函式加 `switch`。
- `EmptyDataWidget`（`lib/features/component/empty_data_widget.dart:10-18`）的建構子已經支援 `title`、`subtitle`、`icon`、`onRetry`、`retryText`。傳入 `onRetry` 就會顯示按鈕，文字預設為 `empty_data_retry`（「重新嘗試」／「Retry」）。**不需要修改這個元件。**
- Logger：全域 `logger`（`lib/api/api_clz.dart:190`，`Logger()`）。`favor_data_source.dart` 與 `sign_in_manager.dart` 的錯誤路徑都使用 `logger.e(..., error: e, stackTrace: st)`。logger 2.8.0 的預設 filter 是 `DevelopmentFilter`（原始碼註明「In release mode ALL logs are omitted」），而且 `lib/` 內沒有任何地方覆寫 `defaultFilter` 或傳入 `filter:`。
- snackbar：`context.showAppSnackBar`（`lib/features/foundation/extension/snackbar_extension.dart`）。
- ARB：`lib/l10n/intl_en.arb`、`intl_zh_TW.arb`；產生器是 `intl_utils`（`pubspec.yaml` 的 `flutter_intl`，輸出到 `lib/generated`）。已經有 `error_and_retry`、`empty_data_retry`、`favorite_store_add`、`favorite_store_remove`。
- DTO 的 `checked: true`：`lib/api/dto` 已有 12 個 DTO 採用 `@JsonSerializable(checked: true, fieldRename: FieldRename.snake)`，例如 `yelp_review_highlight_dto.dart:6`、`yelp_service_offerings_dto`、`yelp_autocomplete_term_dto`、`yelp_engagement_metric_dto`。它們在 `test/api/dto/*_test.dart` 都有一個「型別不符時拋出 CheckedFromJsonException」的案例。`yelp_autocomplete`、`yelp_category`、`yelp_event` 三個 repository 的介面文件也寫明「回應格式不符時拋 `CheckedFromJsonException`」；`RestaurantDetailRepository` 的介面則沒有這段文件。
- json_annotation 4.12.0（`pubspec.lock`）：`$checkedNew`（`checked_helpers.dart:52-57`）與 `$checkedConvert`（:89-90）都用不帶 `on` 的 `catch (error, stack)`，把任何錯誤包成 `CheckedFromJsonException`；這個類別 `implements Exception`（:97）。巢狀 DTO 的 `fromJson` 是在外層 `$checkedConvert` 的 closure 內執行的，所以巢狀 DTO 拋出的錯誤也會被包住。

**既有測試**

- `test/flow/restaurant/restaurant_detail_page_test.dart`：4 個 test，全部走成功路徑。
- `test/component/restaurant_head_cell_test.dart`：mock 的 `toggleFavor` 都會成功。
- `test/data_layer/restaurant_detail_repo_test.dart`：mock 的是 `APIClz`（:6），不會經過產生碼的 JSON 解析。
- `test/api/dto/yelp_restaurant_detail_dto_test.dart`：只涵蓋 7 個後來新增的欄位，沒有測巢狀欄位，也沒有型別不符的案例。`YelpReviewDto` 沒有 DTO 測試。
- **沒有 `RestaurantDetailBloc` 的單元測試。**

**未實作確認**：`lib/`、`test/` 內沒有 `Result<`、`AppException`、`AppErrorCode`、`ErrorHandlingInterceptor`；`docs/features`、`docs/plans` 沒有對應的規格。

### 1.2 為什麼是問題

- **使用者分不出原因**：沒網路、逾時、金鑰失效、店家不存在，畫面都一樣，還顯示「試著調整關鍵字」這種錯誤指引。
- **沒有出路**：失敗後只能返回上一頁再進來。
- **收藏失敗把整頁炸掉**：只是一次 Firestore 寫入失敗，卻讓已經載入的內容消失。
- **格式錯誤卡在 skeleton**：Yelp 回應的欄位型別不符時，拋出的 `TypeError` 會穿過 `on Exception`，頁面一直停在 `InProgress` 的 skeleton，連錯誤畫面都看不到。
- **除錯沒有線索**：`catch (_)` 丟掉了例外與 stack trace。

### 1.3 【核心判斷】

**值得做。** 這是真實存在的使用者問題（Yelp key 經 Remote Config 下發，設定錯誤時就會 401，見 A-8.5），而解法只需要一個 enum 加一個純函式。

- **資料結構**：錯誤的「分類結果」是一個有 6 個值的 enum，由 `AppErrorCode.from(Object)` 從例外單向算出，再存進 state，由 UI 映射成多語系字串。Repository 介面不變，仍然是「失敗就丟例外」。
- **可消滅的複雜度**：brainstorm 原案的 `Result<T>`、`AppException` 類別階層與 Dio interceptor，三樣都不需要。分類集中在一個函式，攔截器要做的對應工作也由這個函式承擔。
- **最大破壞風險**：`ToggleFavor` 的失敗路徑改變後，頁面的最終狀態必須回到已載入的詳情（見 OQ-3）；成功路徑不得改變（AC-18）。

---

## 2. 使用者故事

### 2.1 故事

1. 身為**使用者**，詳情頁載入失敗時，我想看到具體原因（例如「網路連線中斷」「伺服器回應逾時」「找不到這家店」），並且可以按「重新嘗試」直接重載，不必退出頁面。
2. 身為**已登入使用者**，按收藏失敗時，我希望頁面維持原本的詳情內容，用 snackbar 告訴我沒有成功，愛心狀態也不能被改錯。
3. 身為**開發者**，我希望錯誤分類只有一個地方、有單元測試保護；日後其他約 30 處 catch 可以直接呼叫 `AppErrorCode.from`。
4. 身為**開發者**，debug 時我想在 log 看到原始例外與 stack trace；release 版不輸出任何內容。

### 2.2 需求 brief 摘要（gen-grill 已放行）

- **Q1 問題**：`RestaurantDetailBloc` 兩處 `on Exception catch (_)` 發出不帶原因的 `Failure`。頁面對 `Failure` 只顯示 `EmptyDataWidget.withDefaults()`，沒有原因也沒有重試。`ToggleFavor` 失敗會讓已載入的頁面變成空白。
- **Q2 場景**：從列表點進詳情時遇到斷線、逾時、401（Remote Config token 錯誤）、404 或非法 id。已登入使用者按收藏時 Firestore 寫入失敗。
- **Q3 成功標準**：
  - 載入失敗時顯示對應原因的多語系訊息（en、zh_TW）與重試按鈕。
  - 收藏失敗時不清空頁面，改用 snackbar 提示。
  - 分類集中在純函式 `AppErrorCode.from(Object)`，並有單元測試。
  - 錯誤有記錄，release 不輸出。
  - 既有測試全過，`flutter analyze` 沒有新增問題。
- **Q4 不做**：見 §4.2。
- **Q5 實查**：見 §1.1。
- **方案抉擇**：使用者選定「`AppErrorCode` enum」，不採用 brainstorm 原文的 `Result<T>`。
- **追加決定（STAGE 0a 修訂）**：原 OQ-5 併入本項。做法是讓 `YelpRestaurantDetailDto`、`YelpReviewDto` 開啟 `checked: true`，把格式錯誤變成可以接住的 `CheckedFromJsonException`。分類不新增規則，這個例外落入 `unexpected`。

---

## 3. 驗收條件

### 3.1 可機械驗證（必須全數通過）

```bash
flutter analyze
flutter test
rtk proxy grep -n "catch (_)" lib/flow/restaurant/bloc/restaurant_detail_bloc.dart
rtk proxy grep -rnE "Result<|AppException|ErrorHandlingInterceptor" lib
rtk proxy grep -rnE "defaultFilter|ProductionFilter" lib
git diff 8ead77e2 --stat -- lib/domain/repositories lib/data_layer pubspec.yaml pubspec.lock
git diff 8ead77e2 --name-only -- lib/api
git diff 8ead77e2 -U0 -- lib/api/dto/yelp_restaurant_detail_dto.dart lib/api/dto/yelp_review_dto.dart | rtk proxy grep -E '^[-+][^-+]'
dart run intl_utils:generate && git status --porcelain lib/generated
```

- **AC-1** `flutter analyze` 輸出 `No issues found!`（基線就是零問題）。
- **AC-2** `flutter test` 全綠。
- **AC-3** 第 3 條指令沒有輸出：詳情 bloc 不再有 `catch (_)`。
- **AC-4** 第 4 條指令沒有輸出：沒有引入 `Result<T>`、`AppException` 階層或錯誤攔截器。
- **AC-5** 第 5 條指令沒有輸出：logger 維持預設的 `DevelopmentFilter`，release 不輸出。
- **AC-6** repository 介面、data layer 與相依都不動；`lib/api` 只允許兩個 DTO 的 annotation 及其 `.g.dart` 有差異。
  - 第 6 條指令沒有輸出：`lib/domain/repositories`、`lib/data_layer`、`pubspec.yaml`、`pubspec.lock` 都沒有差異。
  - 第 7 條指令只列出 4 個檔案：`lib/api/dto/yelp_restaurant_detail_dto.dart`、`lib/api/dto/yelp_restaurant_detail_dto.g.dart`、`lib/api/dto/yelp_review_dto.dart`、`lib/api/dto/yelp_review_dto.g.dart`。
  - 第 8 條指令只輸出 4 行：兩行 `-@JsonSerializable(fieldRename: FieldRename.snake)` 和兩行 `+@JsonSerializable(checked: true, fieldRename: FieldRename.snake)`。也就是說，兩個 DTO 的 `.dart` 檔只改了 annotation。
- **AC-7** 第 9 條指令沒有輸出：`lib/generated` 是由 ARB 產生的，沒有手改，也沒有漏產。

### 3.2 `AppErrorCode` 分類

- **AC-8** 新增 enum `AppErrorCode`，值恰好 6 個：`timeout`、`network`、`unauthorized`、`notFound`、`server`、`unexpected`。另外提供 `static AppErrorCode from(Object error)`（或等價的 factory，呼叫形式為 `AppErrorCode.from(e)`）。這是純函式：不做 I/O、不記錄 log、不依賴 `BuildContext`。
- **AC-9** 對應規則如下（依表格由上而下比對，取第一個命中的列）：

| # | 輸入 | 結果 |
|---|------|------|
| 1 | `DioException`，`type` ∈ {`connectionTimeout`, `sendTimeout`, `receiveTimeout`} | `timeout` |
| 2 | `DioException`，`type == connectionError` | `network` |
| 3 | `DioException`，`response?.statusCode` ∈ {401, 403} | `unauthorized` |
| 4 | `DioException`，`response?.statusCode == 404` | `notFound` |
| 5 | `DioException`，`response?.statusCode` 在 500–599 之間 | `server` |
| 6 | `FormatException` | `notFound` |
| 7 | 其他：其餘 `DioException`（例如 400、429、`cancel`、`badCertificate`、`unknown`、沒有 response）、`FirebaseException`、`CheckedFromJsonException`（Yelp 回應格式不符，見 §3.7）、其他 `Exception`、非 `Exception` 的 `Object` | `unexpected` |

  `CheckedFromJsonException` 不需要專屬規則：它既不是 `DioException`，也不是 `FormatException`，自然會落到第 7 列。`from` 不拆開它的 `innerError` 重新分類，否則內層若是 `FormatException`，就會被誤報成 `notFound`。

- **AC-10** 單元測試逐列覆蓋上表，至少包含：
  - 3 種 timeout、`connectionError`、401、403、404、500、503、599。
  - 邊界與落空情況：400、429、`badResponse` 但沒有 response、`cancel`、`unknown`。
  - `FormatException`、`CheckedFromJsonException`（用公開建構子直接建構即可）、一般 `Exception`、`StateError`（非 `Exception`）。

### 3.3 多語系

- **AC-11** 每個 `AppErrorCode` 都有多語系訊息，由**一個**窮盡式 `switch` 映射，沿用 `AuthFailureL10n` 的 extension 慣例。`unexpected` 可以沿用既有的 `error_and_retry`；其餘 5 個是新增的 key，en 與 zh_TW 兩份 ARB 都要有，而且 6 個 code 的文字彼此不同。key 以 snake_case 命名，前綴由計畫決定（建議 `app_error_*`）。
- **AC-12** l10n 測試比照 `test/auth_failure_l10n_test.dart`，分別在 zh_TW 與 en 下斷言 6 個 code 的實際字串。

### 3.4 載入失敗（`FetchDetailInfo`）

- **AC-13** `Failure` 帶有 `required AppErrorCode code`，並列入 `props`。`FetchDetailInfo` 失敗時依序發出 `[InProgress, Failure(code: AppErrorCode.from(e))]`。新增 `RestaurantDetailBloc` 的 `bloc_test`，至少覆蓋：
  - detail 拋出 `DioException` 401，得到 `unauthorized`。
  - detail 拋出 `FormatException`，得到 `notFound`。
  - detail 成功但 review 拋出 `connectionError`，得到 `network`。
- **AC-14** 在 `Failure` 狀態下，頁面顯示：
  - 標題：該 code 的多語系訊息。
  - 「重新嘗試」按鈕（`empty_data_retry`）。
  - **不顯示** `empty_data_title`「目前無任何資料」與 `empty_data_subtitle`「試著調整關鍵字或過濾條件」。

  驗證方式：widget test 在 zh_TW 下讓 mock 的 detail 拋出 401，斷言出現 unauthorized 訊息與重試按鈕，且不出現上述兩段預設文案。
- **AC-15** 按下重試後，bloc 收到 `FetchDetailInfo(id: <同一 id>)`。widget test 讓 mock 第一次拋錯、第二次成功；點擊重試並 `pumpAndSettle` 之後，畫面上出現店名與 `RestaurantHeadCell`，重試按鈕消失。

### 3.5 收藏切換失敗（`ToggleFavor`）

- **AC-16** `ToggleFavor` 失敗時，bloc **不發出** `Failure`（載入失敗專用），改用收藏專屬的失敗訊號（state 的名稱與形狀由計畫決定，見 OQ-3）。頁面的最終狀態必須是顯示已載入詳情的 `Success`。由 `bloc_test` 斷言發出的序列中沒有 `Failure`，且最後一個 state 是 `Success`。
- **AC-17** 頁面行為：
  - 顯示收藏失敗的多語系 snackbar（文字來源見 OQ-4）。
  - `pumpAndSettle` 後，`RestaurantHeadCell` 與店名仍在畫面上，且不出現 `EmptyDataWidget`。
  - 愛心圖示維持切換前的狀態（原本未收藏，就仍是 `Icons.favorite_border`）。

  驗證方式：widget test 以已登入、非訪客的身分操作，讓 mock 的 `toggleFavor` 拋出 `Exception`。
- **AC-18** 收藏**成功**路徑的行為不變：snackbar 文字依然是 `favorite_store_add`／`favorite_store_remove`，並重新抓取詳情。`test/component/restaurant_head_cell_test.dart` 原樣通過。

### 3.6 記錄與錯誤處理紀律

- **AC-19** 兩處 catch 都改為 `on Exception catch (e, st)`，以既有的全域 `logger`（`lib/api/api_clz.dart:190`）記錄並帶入 `error: e, stackTrace: st`。level 沿用專案錯誤路徑的慣例（`.e`）。訊息用英文（style guide §Y.4）。不使用 `print`／`debugPrint`，也不手動把 headers、token 或 `requestOptions` 拼進訊息字串。
- **AC-20** catch 子句維持 `on Exception`：不使用裸 `catch`，也不捕捉 `Error`（style guide §6.1）。

### 3.7 Yelp 回應格式不符（原 OQ-5）

- **AC-21** `lib/api/dto/yelp_restaurant_detail_dto.dart:9` 與 `lib/api/dto/yelp_review_dto.dart:6` 的 annotation 改為 `@JsonSerializable(checked: true, fieldRename: FieldRename.snake)`，寫法與 `yelp_review_highlight_dto.dart:6` 相同。兩者的 `.g.dart` 用 `build_runner` 重新產生，不手改。
  - 巢狀 DTO 不改，包括 `YelpReviewDetailDto`、`YelpRestaurantCategoryDto`、`YelpRestaurantLocationDto`、`YelpRestaurantCoordinatesDto`、`YelpRestaurantHoursDto`。它們的 `fromJson` 在外層 `$checkedConvert` 的 closure 內執行，錯誤一樣會被包住（§1.1）。這點由 AC-22 的巢狀案例證明。
- **AC-22** DTO 層測試，依 TDD 順序進行：
  1. **合法 JSON 的 characterization**：在改 annotation **之前**先寫好並通過；改完 annotation 後，測試不做任何修改也要照樣通過，以此證明合法輸入的解析結果與修改前相同。
     - `YelpRestaurantDetailDto`：擴充既有的 `test/api/dto/yelp_restaurant_detail_dto_test.dart`，用一份完整的 fixture 斷言全部 18 個欄位。巢狀的 `categories`、`location`、`coordinates`、`hours` 至少各斷言一個值，也要包含 `rating`、`review_count` 這類數值欄位。
     - `YelpReviewDto`：新增 `test/api/dto/yelp_review_dto_test.dart`，斷言 `total`、`possible_languages` 與 `reviews`。`reviews` 至少一筆，並涵蓋 `rating`、`user` 等巢狀欄位。
  2. **型別不符**：兩個 DTO 各至少兩個案例，`fromJson` 都要拋出 `CheckedFromJsonException`。
     - 頂層欄位：例如 detail 用 `{'rating': '4.5'}`，review 用 `{'total': '3'}`。
     - 巢狀欄位：例如 detail 用 `{'coordinates': {'latitude': 'x'}}`，review 用 `{'reviews': [{'rating': 'x'}]}`。

     寫法比照 `test/api/dto/yelp_service_offerings_dto_test.dart:31-36`。在改 annotation 之前，這組案例應該是紅燈（實際拋出的是 `TypeError`）。
- **AC-23** Yelp 詳情或評論回應的欄位型別不符時，`FetchDetailInfo` 依序發出 `[InProgress, Failure(code: AppErrorCode.unexpected)]`，不會停在 skeleton。
  - `bloc_test` 兩個案例：detail 拋出；detail 成功但 review 拋出。stub 拋出的例外要由真實 DTO 的 `fromJson` 搭配型別不符的 JSON 產生（例如 `YelpRestaurantDetailDto.fromJson({'rating': '4.5'})`），不要手動建構，讓測試綁定產生碼的實際行為。
  - 頁面：`Failure(unexpected)` 走的是 AC-14 的同一條呈現路徑：標題為 `unexpected` 的多語系訊息、顯示重試按鈕、不顯示兩段預設的空資料文案。這條路徑與 code 無關，因此不另外要求 widget test。
  - 不要求寫串起 `APIClz` 的整合測試。原因有二：`restaurant_detail_repo_test.dart:6` mock 的是 `APIClz`，碰不到產生碼的解析；retrofit 那一層（`api_clz.g.dart:101-104`、`:129-132`）只是 `on Object catch` 記錄後 `rethrow`，不會改變例外型別。AC-22 證明 DTO 這一側、AC-23 證明 bloc 這一側，合起來就涵蓋了整條呼叫鏈。

---

## 4. 範圍邊界

### 4.1 In Scope

- 新增 `AppErrorCode` enum 與 `from` 分類函式、它的 l10n 映射，以及兩份 ARB 的新 key 和重新產生的 `lib/generated`。
- `RestaurantDetailBloc` 的 `FetchDetailInfo` 與 `ToggleFavor` 兩處 catch、`restaurant_detail_state.dart`、`restaurant_detail_page.dart`。
- `YelpRestaurantDetailDto`、`YelpReviewDto` 的 `@JsonSerializable` 加上 `checked: true`（保留 `fieldRename: FieldRename.snake`），並用 `build_runner` 重新產生兩者的 `.g.dart`（原 OQ-5，§3.7）。
- 測試：
  - `AppErrorCode.from` 單元測試（含 `CheckedFromJsonException` 那一列）、l10n 測試。
  - `RestaurantDetailBloc` 的 `bloc_test`（含 AC-23 的格式錯誤案例）。
  - 在 `restaurant_detail_page_test.dart` 補上失敗、重試與收藏失敗的案例。
  - 兩個 DTO 的 characterization 與型別不符測試（AC-22）。
- **文件同步**（由實作計畫中的 docs 任務執行）：
  - brainstorm [A-8.1] 標記為已完成，並註明落地差異：採用 enum 加純函式，不採 `Result<T>`／`AppException`；只改詳情流程。
  - brainstorm [A-8.3] 標記為**併入 A-8.1 結案**：錯誤對應改由 `AppErrorCode.from` 承擔，不新增 interceptor。
  - 同檔 L1492（code review 表）與 L2005-2028（路線圖）提到 `Result`／攔截器的描述，是否一併加註由計畫決定。
  - `docs/architecture/file-reference.md` 補上新增檔案。

### 4.2 Out of Scope

- **Repository 介面與回傳型別**：不改，維持「失敗丟例外」（`yelp_business_repository.dart:5`）。不引入 `Result<T>`，不建 `AppException` 類別階層。`RestaurantDetailRepository` 的介面文件也不補上「格式不符時拋 `CheckedFromJsonException`」的說明，因為 AC-6 規定 `lib/domain/repositories` 不得有差異。
- **其他約 30 處 catch**（`ReviewSummaryBloc`、`MainBloc`、AI、FoodMap 等）：不在本項，日後各自套用 `AppErrorCode.from`。
- **Dio interceptor**：不新增，A-8.3 併入本項結案。
- **401 自動換 token**：不做（Yelp 使用固定 key，已排除）。
- **`FirebaseException` 細分**（例如 `permission-denied`、`unavailable`）：一律歸為 `unexpected`，等真的有需要時再擴充對應表。
- **`CheckedFromJsonException` 細分**：不新增專屬的 code 或文案，一律歸為 `unexpected`（AC-9 第 7 列）。
- **Yelp 回傳空 body**：retrofit 產生碼的 `_result.data!`（`api_clz.g.dart:101`、`:129`）在呼叫 `fromJson` 之前就會因 null check 拋出 `TypeError`，`checked` 管不到這裡，維持現狀（R-3）。本項不捕捉 `Error`。
- **其他沒有開 `checked` 的 DTO**：例如 `YelpSearchDto`（`yelp_business_repository.dart:6` 已註明它拋 `TypeError`），不在本項。兩個 DTO 底下的巢狀 DTO 也不改（理由見 AC-21）。
- **受連帶影響流程的錯誤處理**：`NoteRestaurantSheetBloc` 與 `FoodCrawlRepo` 的 catch 不改，它們的行為變化見 R-9。
- **`StateError('toggleFavor requires a signed-in user')`**（`favor_data_source.dart:110-112`）：這是程式 bug 的防線，屬於 `Error`，維持現狀。
- **`EmptyDataWidget` 元件本身**：不修改（已經支援所需參數）。
- **State 類別改名**（例如加上 `RestaurantDetail` 前綴）：不做。

---

## 5. 受影響檔案

| 類型 | 檔案 |
|------|------|
| 新增 | `AppErrorCode`（建議 `lib/domain/entities/app_error_code.dart`，並加進 `entities_barrel.dart` 的 export；位置見 OQ-1） |
| 新增 | `AppErrorCode` 的 l10n extension（建議 `lib/features/foundation/extension/app_error_code_l10n_extension.dart`，並加進 barrel；位置見 OQ-1） |
| 修改 | `lib/flow/restaurant/bloc/restaurant_detail_bloc.dart` |
| 修改 | `lib/flow/restaurant/bloc/restaurant_detail_state.dart` |
| 修改 | `lib/flow/restaurant/view/restaurant_detail_page.dart` |
| 修改 | `lib/l10n/intl_en.arb`、`lib/l10n/intl_zh_TW.arb` |
| 產生 | `lib/generated/l10n.dart`、`lib/generated/intl/messages_*.dart` |
| 修改 | `lib/api/dto/yelp_restaurant_detail_dto.dart`、`lib/api/dto/yelp_review_dto.dart`（只改 annotation） |
| 產生 | `lib/api/dto/yelp_restaurant_detail_dto.g.dart`、`lib/api/dto/yelp_review_dto.g.dart` |
| 新增 | `AppErrorCode.from` 單元測試、l10n 測試、`test/flow/restaurant/restaurant_detail_bloc_test.dart`、`test/api/dto/yelp_review_dto_test.dart` |
| 修改 | `test/flow/restaurant/restaurant_detail_page_test.dart`、`test/api/dto/yelp_restaurant_detail_dto_test.dart` |
| 文件 | `docs/brainstorm/2026-12-04-features-brainstorm.md`（[A-8.1]、[A-8.3]）、`docs/architecture/file-reference.md` |

---

## 6. 風險

| # | 風險 | 影響 | 緩解 |
|---|------|------|------|
| R-1 | 收藏失敗後如果沿用成功路徑「重新抓詳情」，而失敗的原因正好是斷網，重抓也會失敗 | 頁面落到載入失敗畫面（雖然有重試），違反「不清空頁面」 | AC-16 要求最終狀態是 `Success`；OQ-3 的建議方案不需要重抓 |
| R-2 | `Failure` 新增 required 欄位 | 呼叫端編譯失敗 | 實查只有 bloc 兩處 `const Failure()`，測試沒有引用（§1.1）。編譯器會列出所有呼叫點 |
| R-3 | Yelp 回傳 2xx 但 body 為空時，retrofit 產生碼的 `_result.data!`（`api_clz.g.dart:101`、`:129`）在呼叫 `fromJson` 之前就拋出 null check `TypeError`，再以 `on Object catch` 記錄後 `rethrow`。`TypeError` 屬於 `Error`，會穿過 `on Exception` | 頁面停在 skeleton。這是**既有缺陷**；開了 `checked` 之後，這個缺陷的範圍縮小到只剩空 body 的情況 | 列為 Out of Scope。`checked` 只包住 `fromJson` 內部，管不到這裡。觸發條件是 2xx 且 body 為空，實務上罕見 |
| R-4 | 連線建立**之後**才中斷的 socket 錯誤，可能以 `DioExceptionType.unknown` 呈現 | 使用者看到 `unexpected`，而不是 `network` | dio 5.11.1 已把連線階段的 `SocketException` 轉成 `connectionError`（§1.1），主要的斷網情境都有涵蓋。接受 |
| R-5 | `FormatException` 一律對應到 `notFound` | 日後別的流程套用時，可能把真正的格式錯誤誤報成「找不到」 | 詳情流程中唯一的 `FormatException` 來源是 `_validateBusinessId`，語意正確。其他流程套用時再重新檢視。Yelp 回應的格式錯誤是 `CheckedFromJsonException`，不是 `FormatException`，也不拆 `innerError`（AC-9），所以不會被誤報成 `notFound` |
| R-6 | 403 歸為 `unauthorized`，但 Yelp 對「未開通 Premium 的端點」也回 403（`yelp_business_repository.dart:46,57,64`） | 文案可能不夠精準 | 詳情端點不需要 Premium；`unauthorized` 的文案採用「無法存取（授權失敗）」這類寬泛的措辭 |
| R-7 | debug log 中的 `DioException` 可能帶有請求資訊 | 只在 debug 時輸出 | release 由 `DevelopmentFilter` 全部略過（AC-5）；而 debug build 本來就掛了 zero_inspector，會顯示完整請求。接受 |
| R-8 | ARB 重新產生後，與其他分支的 `lib/generated` 衝突 | merge 衝突 | 衝突只發生在產生的檔案；合併後重跑 `intl_utils:generate` 即可 |
| R-9 | DTO 開 `checked` 的連帶影響：`YelpRestaurantDetailDto` 也經由 `fetchYelpRestaurantDetailInfo` 供 `NoteRestaurantSheetBloc`（`note_restaurant_sheet_bloc.dart:93`，catch 在 :113）與 `FoodCrawlRepo._fetchDetailsSafely`（`food_crawl_repo.dart:101-103`）使用 | 兩處都是 `on Exception catch`。格式錯誤原本以 `TypeError` 穿出去，修改後會被接住：筆記卡片改為發出 `NoteRestaurantSheetFailure`，美食行程則把該店降級為 null、行程照常產生。`YelpReviewDto` 只有 `RestaurantDetailBloc` 會解析，評論摘要使用的是 `Success` 裡已經解析好的 entity（§1.1），不受影響：評論回應格式錯誤時，詳情頁會進入 `Failure`，摘要卡片根本不會出現 | 這是修正方向上的行為變化，接受。兩處程式碼都不改（§4.2），既有測試由 AC-2 把關 |
| R-10 | 執行 `build_runner` 重新產生時，其他 `.g.dart` 可能因產生器或輸入的漂移而出現差異 | 無關的差異混進本項 | AC-6 第 7 條只允許 4 個檔案有差異；計畫中只保留兩個目標 `.g.dart` 的差異 |

---

## 7. 設計決策（trade-off，已定案）

### D-1 錯誤如何傳遞

| 選項 | 內容 | 評估 |
|------|------|------|
| **(a) `AppErrorCode` enum ＋ `from(Object)` 純函式（採用，使用者選定）** | Repository 照舊丟例外，由 bloc 的 catch 分類 | 新增的概念只有一個 enum。Repository 介面零變動，其他約 30 處 catch 日後可以逐一套用 |
| (b) `sealed class Result<T>` ＋ `AppException` 階層（brainstorm 原案） | Repository 改為回傳 `Result` | 要改介面與所有呼叫端，也違反既有的「失敗丟例外」慣例。為了一個頁面動到整個 data 層，複雜度與問題不成比例 |
| (c) Dio `ErrorHandlingInterceptor`（A-8.3） | 在網路層把錯誤轉型 | 只看得到 `DioException`，`FormatException`／`FirebaseException` 仍然要另外處理，結果分類邏輯散在兩處 |

### D-2 載入失敗的 UI 元件

| 選項 | 內容 | 評估 |
|------|------|------|
| **(a) 沿用 `EmptyDataWidget` 的建構子（採用）** | 傳入 `title` 與 `onRetry` | 元件已經支援，零修改。注意要用建構子而不是 `withDefaults()`，否則會帶入「試著調整關鍵字」的副標題 |
| (b) 新增 `ErrorStateWidget` | 專用的錯誤元件 | 與 (a) 功能重複，YAGNI |

### D-3 Yelp 回應格式錯誤如何變成可接住的例外（原 OQ-5）

| 選項 | 內容 | 評估 |
|------|------|------|
| **(a) 兩個 DTO 開 `checked: true`（採用，使用者選定）** | 產生碼把格式錯誤包成 `CheckedFromJsonException` | 沿用 12 個 DTO 的既有慣例。只改兩行 annotation，加上重新產生的程式碼；bloc 的 `on Exception` 不用動 |
| (b) 在 repository 邊界把 `TypeError` 轉型 | 在 `RestaurantDetailRepo` 用 `on TypeError` 接住，再包成 `Exception` | 捕捉 `Error` 違反 style guide §6.1，而且要改 data layer |
| (c) bloc 改成捕捉 `Object` | 連 `Error` 一起接住 | 違反 §6.1（AC-20），會把程式 bug 也吞成 `unexpected` |

---

## 8. 開放問題（交 STAGE 0b planner 決定）

- **OQ-1 `AppErrorCode` 與 l10n extension 的位置**
  - (a) **建議** `lib/domain/entities/app_error_code.dart`：與 `FoodMapErrorCode`、`AuthFailureReason` 的位置一致。`from` 需要 `import 'package:dio/dio.dart'`，而目前 `lib/domain` 還沒有 dio import；不過 domain 已經依賴 `api/dto`（例如 `yelp_business_repository.dart:1`），依 brainstorm A-8.2 的「Infra ← Domain」裁定，這個方向的依賴是允許的。
  - (b) `lib/features/foundation/`：brainstorm 原案的位置，但這個目錄目前只有 `extension/`、`style/` 這類 UI 層的東西。
  - l10n extension 建議放在 `lib/features/foundation/extension/`，方便其他流程重用；`AuthFailureL10n` 放在 flow 內，是因為它只有登入流程使用。
- **OQ-2 `EmptyDataWidget` 能否承載**：**已實查解答**。可以，見 D-2。剩下的小問題是要不要依 code 換圖示（例如 `network` 用 `Icons.wifi_off`）。建議不換（YAGNI），維持預設圖示。
- **OQ-3 收藏失敗後的頁面狀態**（AC-16 只鎖住結果，不鎖住做法）
  - (a) **建議**：handler 在發出 `InProgress` 之前先記下 `state`；失敗時先發出收藏失敗的 state（供 listener 顯示 snackbar），再重新發出原本的 `Success`。不需要額外的網路請求，斷網時也能維持頁面（避開 R-1）。
  - (b) 比照成功路徑：listener 顯示 snackbar 後重新發出 `FetchDetailInfo`。改動最小，但會多一次 Yelp 請求，而且會踩到 R-1。
  - (c) 切換收藏時不再發出 `InProgress`：連成功路徑的 skeleton 行為都會改變，超出範圍。
- **OQ-4 收藏失敗 snackbar 的文字**
  - (a) **建議**：新增專用的 key（例如 `favorite_store_toggle_failed`：「收藏更新失敗，請稍後再試」）。依 AC-9，Firestore 的失敗幾乎都會歸為 `unexpected`，用 code 的文案資訊量太低。若採用 (a)，收藏失敗的 state 可以不帶 code（YAGNI），log 仍然記錄原始例外。
  - (b) 直接用 `AppErrorCode` 的文案：不需要新 key，但大多會顯示成泛用的錯誤訊息。
- **OQ-5 `TypeError` 讓頁面卡在 skeleton**：**已決定，併入本項**。
  - 做法：兩個 DTO 開 `checked: true`（D-3、§3.7）。分類不新增規則，`CheckedFromJsonException` 落入 `unexpected`（AC-9）。
  - 剩下的缺口是空 body 的 null check `TypeError`，列為 Out of Scope（R-3）。
