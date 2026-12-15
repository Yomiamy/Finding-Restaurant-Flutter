# 實作計畫：AdMob「無發布商內容畫面放送廣告」違規修正

> 建立日期：2026-12-13
> 關聯規格：[`docs/features/2026-12-13-admob-no-content-screens.md`](../features/2026-12-13-admob-no-content-screens.md)（下稱「規格」，§、AC、OQ 編號沿用規格）
> 實查基線：`main` @ `e69cc0a`
> 狀態：✅ 計畫已確認（STAGE 0b，2026-12-13）。規格已確認；OQ-1 已決定 (b)：沒有內容時保留 50dp 空白、不放廣告；§8.1 的 R-1 已由使用者接受。
> 初審：plan-verifier 初審 REVISE（2 個致命缺陷），修正 1 次後複審 READY。
> dry-run：本計畫的程式與測試已在 `e69cc0a` 的拋棄式 worktree 完整跑過一次：`flutter analyze` 無問題、`flutter test` 全綠（+794；基線 765 加本計畫新增 29）。下文程式碼即 dry-run 的最終版本。

---

## 1. 目標

- **詳情頁插頁廣告**：進頁時只預載，**不在載入完成時顯示**。使用者以任何方式離開詳情頁、且離開當下畫面顯示的是詳情內容（`Success`）時，才顯示已載入好的廣告，蓋在返回後的上一頁上。不攔截返回，iOS 滑動返回照常可用。
- **主頁底部橫幅**：只在主頁顯示餐廳列表或地圖時建立 `BannerAD`；載入中、錯誤頁、空列表時只保留 50dp 空白（OQ-1 (b)）。「有沒有內容」由內容區與廣告位**共用同一個追蹤物件**判斷，兩者不可能不一致（AC-10）。

`BannerAD` 元件、`AdCounterManager`、`AppOpenAD`、`pubspec.*` 一行不動（規格 §4.2）。

---

## 2. 實作方向與 Trade-off

### 2.1 插頁廣告何時顯示

| 方向 | 作法 | 評估 |
|---|---|---|
| **A. `PopScope(canPop: true)` ＋ `onPopInvokedWithResult` 在 `didPop` 時顯示（採用）** | 不攔截返回；三種返回方式都會觸發 `onPopInvokedWithResult(didPop: true)`，此時才呼叫 `showIfReady()` | `canPop` 保持 `true`，`ModalRoute.popDisposition` 不是 `doNotPop`，`CupertinoPageRoute` 的滑動手勢不受影響。dry-run 以 widget 測試實證：AppBar 返回、Android 系統返回（`handlePopRoute`）、iOS 左緣滑動三種方式都立即離開並顯示一次廣告 |
| B. `PopScope(canPop: false)` 攔截，先顯示廣告、關閉後再 pop | PR #205 的做法 | iOS 滑動返回被停用，違反 AC-3（規格 §5 已知風險） |
| C. 在 `State.dispose()` 顯示 | 不需 `PopScope` | `dispose` 也會在 `pushReplacement`、整棵樹拆掉（登出、App 結束）時執行，不只代表「使用者離開」；時機在轉場動畫結束後，不是自然的轉場點 |

**選 A。**

#### 「離開時是否有內容」用哪個狀態判斷 — 離開當下的 `_bloc.state is Success`

- 規格 AC-2 寫「曾經進入 `Success`」。本計畫採更嚴格的判斷：**離開當下**畫面是 `Success` 才顯示。
- 差別只在一種情況：詳情曾顯示過、使用者按收藏後畫面進入 skeleton（`InProgress`／`ToggleFavor*`），在 skeleton 還沒結束時離開。依 AC-1 的精神（skeleton 期間不顯示廣告），這時不顯示比較保守；從錯誤頁（例如收藏後重抓失敗）離開也不顯示。
- 好處是不需要額外的「曾經成功」旗標（少一個狀態欄位）。

### 2.2 插頁廣告元件 `IntersitialAD` 的 API

- `load()`（載入完成即 `show()`）改為 `preload()`（只保存）＋ `showIfReady()`（已載入才顯示，回傳是否顯示）＋ `dispose()`（釋放未顯示的廣告；之後才載入完成的廣告也直接釋放）。
- 全螢幕回呼沿用 `InterstitialADState.adListener`（關閉或顯示失敗時 `dispose`），`interstitial_ad_state.dart` **不改**。PR #205 為了「關閉後再 pop」加的 `createAdListener(onClosed:)` 在方向 A 用不到（YAGNI）。
- 為了可測試，建構子多一個具名參數 `loader`，預設值是 `InterstitialAd.load` 的 tear-off（靜態方法 tear-off 是常數，可當預設值）。正式呼叫點不需傳。
- 類別名 `IntersitialAD` 的拼字錯誤沿用，不在本項改名（改名會動到 `lib`／`test` 兩個引用檔與多份文件，且與本次違規無關；never break userspace、YAGNI）。
- 載入失敗原本用 `debugPrint`，改寫的這段依 `flutter-styles.md` §Y.3 改用 `logger`（`static final Logger _logger`）。

### 2.3 詳情頁如何替換廣告（測試接縫）

| 方向 | 評估 |
|---|---|
| **A. `RestaurantDetailPage` 建構子加 `interstitialAdFactory`，預設值為靜態方法 `createInterstitialAd`（採用）** | 9 個進入點與 `main.dart` 的路由都是 `const RestaurantDetailPage()`，不需修改；測試直接傳入假的工廠 |
| B. 註冊到 `getIt` | 要改 `main.dart` 的 DI，現有詳情頁測試（以 macOS 關閉廣告）不受影響，但多一個全域註冊點；比 A 多動一個檔 |

### 2.4 主頁橫幅判斷「有沒有內容」

| 方向 | 評估 |
|---|---|
| **A. 抽出 `MainContentTracker`，`MainPageContentWidget` 與新的 `MainBannerSlot` 共用同一個實例（採用）** | 單一事實來源，AC-10 由結構保證。tracker 對同一個狀態只套用一次（`identical` 檢查），也順帶修掉一個既有問題：載入更多失敗後若父層重繪（例如切換搜尋列），內容區會以同一個 `Failure` 再跑一次 builder、把列表清空變成錯誤頁。dry-run 實證舊程式在這個情境會顯示錯誤頁（見 T4 測試） |
| B. 廣告位自己複製一份判斷邏輯（PR #205 的 `MainContentPresence`） | 兩份邏輯各自以自己的重繪時機套用狀態；上述「父層重繪」情境下內容區變錯誤頁、廣告位仍顯示橫幅，正好違反 AC-10 |
| D. 改 `MainBloc`：載入更多失敗時改發帶著畫面上列表的狀態（例如 `LoadMoreFailure(summaryInfos: …)`），UI 不再需要記住歷史列表 | 從資料模型根本解決，但 `main_bloc.dart:107-111` 的 `ToggleFavorSuccess` 同樣依賴 UI 記住的歷史列表，D 仍得保留追蹤物件；而且要改 bloc 的狀態類別與既有 bloc 測試，超出規格 §4.2 的範圍。可另立 issue |
| C. 內容區用 callback 回報有無內容給 `MainPage`，`MainPage` `setState` | build 期間不能 `setState` 父層，需要 post-frame callback，時序更難測 |

**選 A。** `MainPageContentWidget` 的新參數 `contentTracker` 是選填，未提供時自己建立一個，所以 6 個既有測試的內容與斷言不改（`dart format` 只重排格式，見 T4）。

#### 廣告位的元件形式

- 依 `flutter-styles.md` 的「抽 Widget 類別、不寫 `_buildX()` helper」，新增 `MainBannerSlot`（`StatelessWidget`；PR 審查後改為 `StatefulWidget`，見 §11），放在 `lib/flow/main/view/main_banner_slot.dart`。
- 沒有內容時回傳 `SizedBox(height: ThemeSize.space50)`（帶 `placeholderKey` 供測試），**不建立** `BannerAD`，而不是用 `Offstage` 把已載入的廣告藏起來。內容再出現時 `BannerAD` 重新建立、重新載入一則廣告。
- 平台沒有廣告能力時 `MainPage` 照舊傳 `null`，不建立 `MainBannerSlot`（AC-11）。

### 2.5 任務怎麼切

依元件切成 5 個寫入任務，每個任務都能獨立通過 analyze 與 test：

- T1 換掉 `IntersitialAD` 的 API。詳情頁唯一的呼叫點同時改成 `..preload()`（一行），否則編譯失敗。T1 commit 之後到 T2 之前，插頁只預載、不顯示：不違規，只是暫時沒有插頁收益；另外這段期間預載好的廣告沒有被保留參照，不會被釋放（該 commit 上不符合 AC-7，T2 補上 `dispose`）。branch 不會在中間發版，所以只影響中間 commit。
- T2 詳情頁離開時顯示。
- T3 `MainContentTracker`（純邏輯）。
- T4 內容區改用 tracker。
- T5 廣告位 `MainBannerSlot` 與 `MainPage` 接線。

### 2.6 已核對的事實（dry-run）

- `InterstitialAd.load` 的簽章（google_mobile_ads 9.1.0）：`static Future<void> load({required String adUnitId, required AdRequest request, required InterstitialAdLoadCallback adLoadCallback})`；`show()`、`dispose()` 都回傳 `Future<void>`。
- `PopScope(canPop: true)` 下 iOS 左緣滑動仍會 pop，`onPopInvokedWithResult` 收到 `didPop: true`。`Navigator.pop()`（AppBar 按鈕）與 `handlePopRoute()`（Android 系統返回）也一樣。
- **測試陷阱 1**：`AppThemeData.materialLight` 是 `static final`，第一次被讀取時以當下的 `defaultTargetPlatform` 建立 `ThemeData.platform`。同一個測試檔裡較早的 android 測試先讀到它，之後的 iOS 測試就會拿到 android 的轉場（沒有滑動手勢）。所以 T2 的測試 host **不設 `theme`**。
- **iOS 滑動測試是代理驗證**：測試 host 是 `MaterialApp`＋iOS 平台（`MaterialPageRoute` 搭配 Cupertino 轉場），正式 iOS 走 `main.dart:122` 的 `CupertinoApp`／`CupertinoPageRoute`。兩者的滑動返回由同一段 `CupertinoRouteTransitionMixin` 控制，`canPop: true` 時都不會停用，所以以前者代理。
- **測試陷阱 2**：滑動測試要分兩段移動。第一段只用來贏得手勢競爭（被 touch slop 吃掉），第二段才計入拖曳距離；單段 400px 只拖到 37.5%，放開後會彈回。
- **測試陷阱 3**：`RestaurantDetailSkeleton` 有無限循環的 shimmer，載入中的測試不能用 `pumpAndSettle`；而且 bloc 的 handler 在等永不完成的 future 時，tearDown 的 `bloc.close()` 會一直等，所以測試結尾要讓 future 完成。
- **測試陷阱 4**：`debugDefaultTargetPlatformOverride` 必須在測試本體內還原（`try/finally`），放在 `tearDown` 會被框架判為「測試改了 debug 變數」而失敗。這和既有詳情頁測試的寫法一致。
- `dart format` 只對本任務寫入的檔案執行：這版 SDK 對整個 `lib/` 執行會改到 20 多個無關檔案。
- 基線 `main` @ `e69cc0a`：`flutter analyze` 無問題；`flutter test` 的 N0 由 T0 實測記錄（實測 765：`main` @ `e69cc0a` 全綠 +765）。

---

## 3. 檔案異動表

| # | 檔案 | 類型 | 任務 |
|---|---|---|---|
| 1 | `lib/features/component/ad/interstitial_ad.dart` | 改寫 | T1 |
| 2 | `test/component/ad/interstitial_ad_test.dart` | 新增 | T1 |
| 3 | `lib/flow/restaurant/view/restaurant_detail_page.dart` | 修改 | T1（1 行）、T2 |
| 4 | `test/flow/restaurant/restaurant_detail_page_interstitial_test.dart` | 新增 | T2 |
| 5 | `lib/flow/main/view/main_content_tracker.dart` | 新增 | T3 |
| 6 | `test/flow/main/view/main_content_tracker_test.dart` | 新增 | T3 |
| 7 | `lib/flow/main/view/view_barrel.dart` | 修改 | T3、T5 |
| 8 | `lib/flow/main/view/main_page_content_widget.dart` | 修改 | T4 |
| 9 | `test/flow/main/view/main_page_content_widget_test.dart` | 修改（新增 1 個測試；`dart format` 另重排 3 段既有程式碼，純格式） | T4 |
| 10 | `lib/flow/main/view/main_banner_slot.dart` | 新增 | T5 |
| 11 | `test/flow/main/view/main_banner_slot_test.dart` | 新增 | T5 |
| 12 | `lib/flow/main/view/main_page.dart` | 修改 | T5 |
| 13 | `test/flow/main/view/main_page_test.dart` | 修改 | T5 |

**不動**：`interstitial_ad_state.dart`、`banner_ad.dart`、`banner_ad_state.dart`、`ad_counter_manager.dart`、`app_open_ad*.dart`、`main.dart`、`pubspec.yaml`、`pubspec.lock`、既有 `restaurant_detail_page_test.dart`。

---

## 4. 破壞性分析

- `IntersitialAD.load()` 移除、建構子不再是 `const`：全 repo 只有 `restaurant_detail_page.dart:55` 一個呼叫點（`grep -rn "IntersitialAD(" lib test`），T1 同步修改。
- `RestaurantDetailPage` 建構子多一個有預設值的選填參數：既有的 `const RestaurantDetailPage()` 全部照常編譯。
- `MainPageContentWidget` 建構子多一個選填參數：既有呼叫點照常。行為差異只有「同一個狀態重繪不再重複套用」，即 §2.4 的問題修正。
- `main_page_test.dart` 的 android 測試原本斷言 `MainInitial` 時有 `BannerAD`；這正是本次要改掉的違規行為，T5 改成斷言只有空白佔位。
- **PR #203（開啟中）**也改 `main_page.dart`、`view_barrel.dart`、`restaurant_detail_page.dart`。較晚合併的一方要解衝突；`restaurant_detail_page.dart` 的 `build` 因為包了一層 `PopScope` 整段縮排，衝突會比較大，review 時建議用 `git diff -w`。

---

## 5. 任務

### 5.0 共通流程

**執行目錄**：STAGE 1 建立的 worktree 內的 `flutter_restaruant/flutter_restaruant`。每個任務先做目錄檢查，任一項不符就停止回報：

```bash
git rev-parse --show-prefix     # 預期：flutter_restaruant/flutter_restaruant/
git branch --show-current       # 預期：STAGE 1 建立的 feature branch（不是 main）
```

本次執行環境沒有安裝 `rtk`，指令不加前綴；在有 `rtk` 的環境依 `rtk-rules.md` 加 `rtk proxy`。改檔用 Edit／Write 工具。

**每個寫入任務**：

1. 目錄檢查。
2. 先寫測試，執行確認紅燈（各任務註明紅燈的樣子）。
3. 實作。
4. 驗收：

   ```bash
   dart format <本任務寫入的 .dart 檔>
   flutter analyze                                   # 預期：No issues found!
   flutter test <本任務的測試檔> 2>&1 | tail -1      # 預期：All tests passed!
   flutter test 2>&1 | tail -1                       # 預期：All tests passed!，通過數 = N0 + 累計增量
   git checkout pubspec.lock                         # pub get 會改到 lock，還原
   { git diff --name-only --relative HEAD; git ls-files --others --exclude-standard; } | sort
                                                     # 預期：恰好是本任務的「寫入檔案」
   ```

5. 驗收通過後由 workflow 以 gen-commit 提交，再暫停給使用者確認。

### 5.1 任務總表

| 任務 | 內容 | 寫入檔案 | 新增測試 | 累計通過數 | 前置 |
|---|---|---|---|---|---|
| T0 | 基線 | — | — | N0 | — |
| T1 | `IntersitialAD` 改為預載／就緒才顯示 | #1 #2 #3（1 行） | +7 | N0+7 | T0 |
| T2 | 詳情頁離開時才顯示插頁 | #3 #4 | +10 | N0+17 | T1 |
| T3 | `MainContentTracker` | #5 #6 #7 | +6 | N0+23 | T0 |
| T4 | 內容區改用 tracker | #8 #9 | +1 | N0+24 | T3 |
| T5 | `MainBannerSlot` 與 `MainPage` 接線 | #10 #11 #7 #12 #13 | +5 | N0+29 | T4 |
| T6 | 全域驗收 | — | — | N0+29 | T2、T5 |

---

### T0：基線

```bash
git rev-parse --show-prefix                                  # 預期：flutter_restaruant/flutter_restaruant/
git merge-base --is-ancestor e69cc0a HEAD; echo $?           # 預期：0
git diff --stat e69cc0a HEAD -- lib test pubspec.yaml         # 預期：無輸出（只多了 docs）
flutter pub get && git checkout pubspec.lock
flutter analyze                                              # 預期：No issues found!
flutter test 2>&1 | tail -1                                  # 預期：All tests passed!，記錄通過數為 N0（實測 765）
grep -rn "IntersitialAD(" lib test                           # 預期：只有 restaurant_detail_page.dart 一行
```

任一項不符就停止回報。不寫檔、不 commit。

---

### T1：`IntersitialAD` 改為預載、就緒才顯示（約 5 分）

- **寫入檔案**：`lib/features/component/ad/interstitial_ad.dart`、`test/component/ad/interstitial_ad_test.dart`、`lib/flow/restaurant/view/restaurant_detail_page.dart`（只改 1 行呼叫）
- **對應 AC**：AC-1（不再載入即顯示）、AC-5、AC-7、AC-12

**步驟 1：寫測試（紅燈）**

建立 `test/component/ad/interstitial_ad_test.dart`：

```dart
import 'package:flutter_restaruant/features/component/ad/ad_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

class _MockInterstitialAd extends Mock implements InterstitialAd {}

/// 記下 [IntersitialAD.preload] 交出的回呼，由測試決定何時「載入完成」。
class _FakeLoader {
  int calls = 0;
  InterstitialAdLoadCallback? callback;

  Future<void> call({
    required String adUnitId,
    required AdRequest request,
    required InterstitialAdLoadCallback adLoadCallback,
  }) async {
    calls++;
    callback = adLoadCallback;
  }
}

void main() {
  late _FakeLoader loader;
  late _MockInterstitialAd ad;
  late IntersitialAD interstitial;

  setUp(() {
    loader = _FakeLoader();
    ad = _MockInterstitialAd();
    when(() => ad.show()).thenAnswer((_) async {});
    when(() => ad.dispose()).thenAnswer((_) async {});
    interstitial = IntersitialAD(
      adState: InterstitialADState(),
      loader: loader.call,
    );
  });

  group('IntersitialAD', () {
    test('載入完成時只保存廣告，不會自動顯示', () {
      interstitial.preload();
      loader.callback!.onAdLoaded(ad);

      expect(loader.calls, 1);
      verifyNever(() => ad.show());
    });

    test('尚未載入時 showIfReady 回傳 false', () {
      interstitial.preload();

      expect(interstitial.showIfReady(), isFalse);
    });

    test('已載入時 showIfReady 顯示一次並回傳 true，之後回傳 false', () {
      interstitial.preload();
      loader.callback!.onAdLoaded(ad);

      expect(interstitial.showIfReady(), isTrue);
      expect(interstitial.showIfReady(), isFalse);
      verify(() => ad.show()).called(1);
    });

    test('載入失敗時 showIfReady 回傳 false', () {
      interstitial.preload();
      loader.callback!.onAdFailedToLoad(
        LoadAdError(3, 'domain', 'no fill', null),
      );

      expect(interstitial.showIfReady(), isFalse);
    });

    test('dispose 釋放尚未顯示的廣告', () {
      interstitial.preload();
      loader.callback!.onAdLoaded(ad);

      interstitial.dispose();

      verify(() => ad.dispose()).called(1);
      expect(interstitial.showIfReady(), isFalse);
    });

    test('dispose 之後才載入完成的廣告會直接釋放，不會顯示', () {
      interstitial.preload();
      interstitial.dispose();
      loader.callback!.onAdLoaded(ad);

      verify(() => ad.dispose()).called(1);
      expect(interstitial.showIfReady(), isFalse);
      verifyNever(() => ad.show());
    });

    test('已顯示的廣告不由 dispose 釋放，交給全螢幕回呼處理', () {
      interstitial.preload();
      loader.callback!.onAdLoaded(ad);
      interstitial.showIfReady();

      interstitial.dispose();

      verifyNever(() => ad.dispose());
    });
  });
}
```

紅燈：`flutter test test/component/ad/interstitial_ad_test.dart` 編譯失敗（`No named parameter with the name 'loader'`、`preload`／`showIfReady`／`dispose` 不存在）。

**步驟 2：實作**

以下列內容取代 `lib/features/component/ad/interstitial_ad.dart` 全檔：

```dart
import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:logger/logger.dart';

import 'interstitial_ad_state.dart';

/// 載入插頁廣告的函式簽章，與 [InterstitialAd.load] 相同；測試時以假的實作替換。
typedef InterstitialAdLoader =
    Future<void> Function({
      required String adUnitId,
      required AdRequest request,
      required InterstitialAdLoadCallback adLoadCallback,
    });

/// 插頁廣告：先預載，由頁面在離開時呼叫 [showIfReady] 顯示。
///
/// AdMob 政策不允許插頁在頁面載入中、錯誤頁或剛載入完成時突然出現，
/// 所以載入完成時只保存廣告，不會自動顯示。
class IntersitialAD {
  static final Logger _logger = Logger();

  final InterstitialADState adState;
  final InterstitialAdLoader _loader;
  InterstitialAd? _ad;
  bool _isDisposed = false;

  IntersitialAD({
    required this.adState,
    InterstitialAdLoader loader = InterstitialAd.load,
  }) : _loader = loader;

  /// 開始預載；載入完成只保存廣告，不顯示。
  void preload() {
    final adUnitId = adState.interstitialAdUnitId;
    if (adUnitId == null) return;

    unawaited(
      _loader(
        adUnitId: adUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            if (_isDisposed) {
              ad.dispose();
              return;
            }
            ad.fullScreenContentCallback = adState.adListener;
            _ad = ad;
          },
          onAdFailedToLoad: (LoadAdError error) {
            _logger.w('InterstitialAd failed to load: $error');
          },
        ),
      ),
    );
  }

  /// 廣告已載入時顯示並回傳 true；尚未載入時回傳 false，之後也不會補顯示。
  ///
  /// 顯示後廣告交給 [InterstitialADState.adListener]，關閉或顯示失敗時由它釋放。
  bool showIfReady() {
    final ad = _ad;
    if (ad == null) return false;

    _ad = null;
    unawaited(ad.show());
    return true;
  }

  /// 釋放尚未顯示的廣告；之後才載入完成的廣告也會直接釋放。
  void dispose() {
    _isDisposed = true;
    unawaited(_ad?.dispose());
    _ad = null;
  }
}
```

`lib/flow/restaurant/view/restaurant_detail_page.dart` 的唯一呼叫點（:55）：

```dart
// 改前
      IntersitialAD(adState: InterstitialADState()).load();
// 改後
      IntersitialAD(adState: InterstitialADState()).preload();
```

（T1 與 T2 之間插頁只預載、不顯示；T2 接上顯示時機。）

**步驟 3：驗收**：§5.0，累計 N0+7。另外：

```bash
grep -rn "\.load()" lib/flow/restaurant lib/features/component/ad/interstitial_ad.dart   # 預期：無輸出
grep -n "ad.show()" lib/features/component/ad/interstitial_ad.dart                       # 預期：只在 showIfReady 內 1 處
```

---

### T2：詳情頁離開時才顯示插頁（約 5 分）

- **寫入檔案**：`lib/flow/restaurant/view/restaurant_detail_page.dart`、`test/flow/restaurant/restaurant_detail_page_interstitial_test.dart`
- **對應 AC**：AC-1～AC-7、AC-12、AC-14

**步驟 1：寫測試（紅燈）**

建立 `test/flow/restaurant/restaurant_detail_page_interstitial_test.dart`（10 個測試：進頁只預載；AppBar 返回顯示一次且 `needRefresh` 回傳值不變；Android 系統返回；iOS 滑動返回；載入中離開不顯示並釋放；看過詳情後按收藏、骨架屏還在時離開不顯示（驗證 §2.1 的從嚴判斷）；錯誤頁離開不顯示；廣告未就緒照常離開且不補顯示；頻率每 3 次預載一次；macOS 不建立也不消耗計數）：

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockReviewSummaryRepository extends Mock
    implements ReviewSummaryRepository {}

/// 記錄詳情頁怎麼使用插頁廣告的假廣告；不碰 AdMob platform channel。
class _FakeInterstitialAd implements IntersitialAD {
  _FakeInterstitialAd({this.isReady = true});

  final bool isReady;
  int preloadCount = 0;
  int showCount = 0;
  int disposeCount = 0;

  @override
  InterstitialADState get adState => InterstitialADState();

  @override
  void preload() => preloadCount++;

  @override
  bool showIfReady() {
    if (!isReady) return false;
    showCount++;
    return true;
  }

  @override
  void dispose() => disposeCount++;
}

class _Data {
  static const String id = 'biz-ad';

  static const RestaurantEntity summary = RestaurantEntity(
    id: id,
    name: '廣告測試餐廳',
    favor: false,
  );

  static const RestaurantDetailEntity detail = RestaurantDetailEntity(
    id: id,
    name: '廣告測試餐廳',
    imageUrl: 'https://example.com/rest.jpg',
    rating: 4.2,
    reviewCount: 15,
    hours: <RestaurantHoursEntity>[],
  );

  static const ReviewEntity emptyReviews = ReviewEntity(
    total: 0,
    reviews: <ReviewDetailEntity>[],
  );

  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException get unauthorized => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: 401),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');
  late _MockRestaurantDetailRepository repository;
  late List<_FakeInterstitialAd> createdAds;
  late List<Object?> popResults;
  late RestaurantDetailBloc detailBloc;

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, (methodCall) async {
          if (methodCall.method == 'getAvailableBiometrics') {
            return <String>[];
          }
          return null;
        });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, null);
  });

  setUp(() async {
    await GetIt.I.reset();
    GetIt.I.registerSingleton<ReviewSummaryRepository>(
      _MockReviewSummaryRepository(),
    );
    repository = _MockRestaurantDetailRepository();
    createdAds = [];
    popResults = [];
    // 計數歸 1：下一次進詳情頁就會預載插頁廣告。
    AdCounterManager().reset();
    AdCounterManager()
      ..decrementAndCheckShouldShowAd()
      ..decrementAndCheckShouldShowAd();
  });

  tearDown(() async {
    AdCounterManager().reset();
    await GetIt.I.reset();
  });

  void givenDetailLoads() {
    when(
      () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
    ).thenAnswer((_) async => _Data.detail);
    when(
      () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
    ).thenAnswer((_) async => _Data.emptyReviews);
  }

  Widget buildHostApp({bool adIsReady = true}) {
    final bloc = RestaurantDetailBloc(repository: repository);
    addTearDown(bloc.close);
    detailBloc = bloc;

    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      routes: {
        RestaurantDetailPage.routeName: (_) =>
            BlocProvider<RestaurantDetailBloc>.value(
              value: bloc,
              child: RestaurantDetailPage(
                interstitialAdFactory: () {
                  final ad = _FakeInterstitialAd(isReady: adIsReady);
                  createdAds.add(ad);
                  return ad;
                },
              ),
            ),
      },
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const Key('open_detail_btn'),
              onPressed: () async {
                final result = await Navigator.of(context).pushNamed(
                  RestaurantDetailPage.routeName,
                  arguments: const Tuple2<RestaurantEntity, dynamic>(
                    _Data.summary,
                    null,
                  ),
                );
                popResults.add(result);
              },
              child: const Text('Open Detail'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openDetail(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('open_detail_btn')));
    await tester.pumpAndSettle();
  }

  Future<void> tapAppBarBack(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
  }

  group('RestaurantDetailPage 插頁廣告', () {
    testWidgets('進頁時只預載，顯示詳情時不顯示廣告', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());

      await openDetail(tester);

      expect(find.byType(RestaurantHeadCell), findsOneWidget);
      expect(createdAds, hasLength(1));
      expect(createdAds.single.preloadCount, 1);
      expect(createdAds.single.showCount, 0);
    });

    testWidgets('從詳情內容按 AppBar 返回：立刻離開、回傳值不變、廣告顯示一次', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      await tapAppBarBack(tester);

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(popResults, [false]);
      expect(createdAds.single.showCount, 1);
      expect(createdAds.single.disposeCount, 1);
    });

    testWidgets('從詳情內容按 Android 系統返回：離開並顯示廣告', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 1);
    });

    testWidgets('iOS 從左緣滑動返回照常可用，離開後顯示廣告', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        givenDetailLoads();
        await tester.pumpWidget(buildHostApp());
        await openDetail(tester);

        // 第一段移動只用來贏得手勢競爭，之後再拖過半個螢幕寬才會完成返回。
        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(50, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(500, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.byType(RestaurantDetailPage), findsNothing);
        expect(createdAds.single.showCount, 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('載入中離開：不顯示廣告，未顯示的廣告被釋放', (tester) async {
      final pending = Completer<RestaurantDetailEntity>();
      when(
        () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
      ).thenAnswer((_) => pending.future);
      when(
        () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
      ).thenAnswer((_) async => _Data.emptyReviews);
      await tester.pumpWidget(buildHostApp());
      await tester.tap(find.byKey(const Key('open_detail_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RestaurantDetailSkeleton), findsOneWidget);
      expect(createdAds.single.showCount, 0);

      // 骨架屏有無限循環的 shimmer 動畫，不能用 pumpAndSettle。
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);

      // 讓 bloc 的事件處理結束，tearDown 的 bloc.close() 才不會一直等待。
      pending.complete(_Data.detail);
      await tester.pump();
    });

    testWidgets('看過詳情後按收藏、骨架屏還在時離開：不顯示廣告', (tester) async {
      givenDetailLoads();
      final pendingToggle = Completer<RestaurantEntity>();
      when(
        () => repository.toggleFavor(_Data.summary),
      ).thenAnswer((_) => pendingToggle.future);
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);
      expect(find.byType(RestaurantHeadCell), findsOneWidget);

      detailBloc.add(const ToggleFavor(summaryInfo: _Data.summary));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RestaurantDetailSkeleton), findsOneWidget);

      // 骨架屏有無限循環的 shimmer 動畫，不能用 pumpAndSettle。
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);

      // 讓 bloc 的事件處理結束，tearDown 的 bloc.close() 才不會一直等待。
      pendingToggle.complete(_Data.summary.copyWith(favor: true));
      await tester.pump();
    });

    testWidgets('錯誤頁離開：不顯示廣告', (tester) async {
      when(
        () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
      ).thenThrow(_Data.unauthorized);
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      expect(find.byType(EmptyDataWidget), findsOneWidget);
      expect(createdAds.single.showCount, 0);

      await tapAppBarBack(tester);

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
    });

    testWidgets('廣告還沒載入好：照常離開，之後也不補顯示', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp(adIsReady: false));
      await openDetail(tester);

      await tapAppBarBack(tester);
      await tester.pump(const Duration(seconds: 5));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(popResults, [false]);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);
    });

    testWidgets('頻率不變：每進詳情頁 3 次才預載一次', (tester) async {
      givenDetailLoads();
      AdCounterManager().reset();
      await tester.pumpWidget(buildHostApp());

      for (var i = 0; i < 3; i++) {
        await openDetail(tester);
        await tapAppBarBack(tester);
      }

      expect(createdAds, hasLength(1));
      expect(createdAds.single.showCount, 1);
    });

    testWidgets('無廣告能力的平台不建立廣告，也不消耗計數', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        givenDetailLoads();
        await tester.pumpWidget(buildHostApp());

        await openDetail(tester);
        await tapAppBarBack(tester);

        expect(createdAds, isEmpty);
        expect(AdCounterManager().interstitialAdCountDown, 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
```

紅燈：編譯失敗（`No named parameter with the name 'interstitialAdFactory'`）。

**步驟 2：實作**（`lib/flow/restaurant/view/restaurant_detail_page.dart`，依序 5 處 Edit）

(1) 類別欄位與建構子（依成員順序：常數、實例變數、建構子、公開方法）：

```dart
// 改前
  static const routeName = '/RestaurantDetailPage';

  const RestaurantDetailPage({super.key});
// 改後
  static const routeName = '/RestaurantDetailPage';

  /// 建立插頁廣告；正式環境用預設值，測試時替換成假的廣告。
  final IntersitialAD Function() interstitialAdFactory;

  const RestaurantDetailPage({
    super.key,
    this.interstitialAdFactory = createInterstitialAd,
  });

  /// [interstitialAdFactory] 的預設值。
  static IntersitialAD createInterstitialAd() =>
      IntersitialAD(adState: InterstitialADState());
```

(2) State 欄位，接在 `bool _initialFavorState = false;` 之後：

```dart
  /// 預載中的插頁廣告；只在離開已顯示詳情的頁面時顯示，見 [_onPopInvoked]。
  IntersitialAD? _interstitialAd;
```

(3) `initState` 的預載（取代 T1 的那一行與上方註解），並在 `initState` 之後新增 `dispose`：

```dart
    // 插頁廣告（Android／iOS 皆有）：每進詳情頁 3 次預載一次，離開時才顯示。
    // 無廣告能力的平台不載入、也不消耗計數（&& 短路）。
    if (platformCapabilities().ads &&
        AdCounterManager().decrementAndCheckShouldShowAd()) {
      _interstitialAd = widget.interstitialAdFactory()..preload();
    }
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    super.dispose();
  }
```

(4) 私有方法，接在 `_onAddToFoodMap` 之後、`build` 之前：

```dart
  /// 頁面已經離開（任何返回方式）且離開時顯示的是詳情內容，才顯示插頁廣告。
  ///
  /// 不攔截返回（canPop 保持 true），iOS 滑動返回手勢因此照常可用；
  /// 廣告蓋在返回後的上一頁上。載入中、錯誤頁離開，或廣告還沒載入好，都不顯示。
  void _onPopInvoked(bool didPop, Object? result) {
    if (!didPop || _bloc.state is! Success) return;
    _interstitialAd?.showIfReady();
  }
```

(5) `build` 外層包一層 `PopScope`（`canPop` 用預設的 `true`）：

```dart
// 改前
    return Scaffold(
      appBar: AppBar(
      ...
    );
// 改後
    return PopScope<Object?>(
      onPopInvokedWithResult: _onPopInvoked,
      child: Scaffold(
        appBar: AppBar(
        ...
      ),
    );
```

改完執行 `dart format lib/flow/restaurant/view/restaurant_detail_page.dart`，`Scaffold` 內容整段多縮排一層，另有 2 行長度超過而被折行（`hours.first.open ?? …`、`onRetry: () => …`），這是格式化的結果，不是邏輯變更。

**步驟 3：驗收**：§5.0，累計 N0+17。另外：

```bash
grep -n "canPop: false" lib/flow/restaurant/view/restaurant_detail_page.dart     # 預期：無輸出（doc 註解提到 canPop，所以比對完整寫法）
git diff -w HEAD -- lib/flow/restaurant/view/restaurant_detail_page.dart | grep -c '^[-+][^-+]'
                                                                          # 預期：≤ 45（dry-run 為 40）
flutter test test/flow/restaurant/restaurant_detail_page_test.dart 2>&1 | tail -1   # 既有詳情頁測試不改、全綠
```

---

### T3：`MainContentTracker`（約 4 分）

- **寫入檔案**：`lib/flow/main/view/main_content_tracker.dart`、`test/flow/main/view/main_content_tracker_test.dart`、`lib/flow/main/view/view_barrel.dart`
- **對應 AC**：AC-8、AC-9、AC-10、AC-12

**步驟 1：寫測試（紅燈）**

建立 `test/flow/main/view/main_content_tracker_test.dart`：

```dart
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

/// 主頁「有沒有餐廳內容」的判斷，決定底部橫幅要不要出現。
void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  late MainContentTracker tracker;

  setUp(() => tracker = MainContentTracker());

  group('MainContentTracker.hasContent', () {
    test('載入中（MainInitial、InProgress、ResetSuccess）沒有內容', () {
      expect(tracker.hasContent(const MainInitial()), isFalse);
      expect(
        tracker.hasContent(const Success(summaryInfos: restaurants)),
        isTrue,
      );
      expect(tracker.hasContent(const InProgress()), isFalse);
      expect(tracker.hasContent(const ResetSuccess()), isFalse);
    });

    test('空列表沒有內容', () {
      expect(tracker.hasContent(const Success(summaryInfos: [])), isFalse);
    });

    test('首次載入失敗（錯誤頁）沒有內容', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));
      tracker.hasContent(const InProgress());

      expect(tracker.hasContent(const Failure()), isFalse);
    });

    test('有列表時有內容，載入更多中也有', () {
      expect(
        tracker.hasContent(const Success(summaryInfos: restaurants)),
        isTrue,
      );
      expect(
        tracker.hasContent(const LoadMoreInProgress(summaryInfos: restaurants)),
        isTrue,
      );
      expect(
        tracker.hasContent(LoadMoreSuccess(summaryInfos: restaurants)),
        isTrue,
      );
    });

    test('載入更多失敗時保留原列表，仍有內容；同一個失敗狀態重複判斷結果不變', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));
      tracker.hasContent(const LoadMoreInProgress(summaryInfos: restaurants));

      const failure = Failure();
      expect(tracker.hasContent(failure), isTrue);
      expect(tracker.hasContent(failure), isTrue);
      expect(tracker.summaryInfos, restaurants);
    });

    test('其他狀態（例如 ToggleFavorSuccess）沿用原列表', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));

      expect(tracker.hasContent(const ToggleFavorSuccess()), isTrue);
    });
  });
}
```

紅燈：編譯失敗（`MainContentTracker` 不存在）。

**步驟 2：實作**

建立 `lib/flow/main/view/main_content_tracker.dart`（`update` 的分支與 `main_page_content_widget.dart:53-70` 現有邏輯逐行相同，只多了 `identical` 檢查）：

```dart
import '../../../domain/entities/entities_barrel.dart';
import '../bloc/bloc_barrel.dart';

/// 依 [MainState] 追蹤主頁目前的餐廳清單，並回答畫面上有沒有餐廳內容。
///
/// [MainPageContentWidget] 與 [MainBannerSlot] 共用同一個實例，
/// 兩者對「現在有沒有內容」的判斷因此一定相同：底部橫幅不會出現在
/// 載入中、錯誤頁或空列表上（AdMob「無內容畫面」政策）。
///
/// 同一個狀態只套用一次：重繪時再傳入同一個狀態，清單不會改變。
class MainContentTracker {
  List<RestaurantEntity> _summaryInfos = const [];
  bool _wasLoadingMore = false;
  MainState? _lastState;

  /// 目前要顯示的餐廳清單。
  List<RestaurantEntity> get summaryInfos => _summaryInfos;

  /// [state] 是否為顯示載入骨架的狀態。
  static bool isLoading(MainState state) =>
      state is InProgress || state is MainInitial || state is ResetSuccess;

  /// 依新狀態更新清單；與上一次傳入的是同一個狀態時不做任何事。
  void update(MainState state) {
    if (identical(state, _lastState)) return;
    _lastState = state;

    if (state is Success) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = false;
    } else if (state is LoadMoreSuccess) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = false;
    } else if (state is LoadMoreInProgress) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = true;
    } else if (state is InProgress) {
      _wasLoadingMore = false;
    } else if (state is Failure) {
      if (!_wasLoadingMore) {
        _summaryInfos = const [];
      }
      _wasLoadingMore = false;
    }
  }

  /// 套用 [state] 後，畫面是否顯示餐廳列表或地圖。
  bool hasContent(MainState state) {
    update(state);
    return !isLoading(state) && _summaryInfos.isNotEmpty;
  }
}
```

`view_barrel.dart` 依字母序加入（接在 `filter_tags_widget.dart` 之後）：

```dart
export 'main_content_tracker.dart';
```

**步驟 3：驗收**：§5.0，累計 N0+23。

---

### T4：內容區改用 tracker（約 4 分）

- **寫入檔案**：`lib/flow/main/view/main_page_content_widget.dart`、`test/flow/main/view/main_page_content_widget_test.dart`
- **對應 AC**：AC-10、AC-12；既有 6 個內容區測試的內容與斷言不改（僅格式化重排）且全綠

**步驟 1：寫測試（紅燈）**

在 `main_page_content_widget_test.dart` 的 `'MainPageContentWidget forwards all filter configs on ResetSuccess'` 測試（以 `testWidgets(` 換行開頭的最後一個）之前插入下列完整測試，其他既有程式碼一字不動：

```dart
  testWidgets('載入更多失敗後父層重繪，列表仍保留，與傳入的 contentTracker 判斷一致', (
    WidgetTester tester,
  ) async {
    const restaurants = [
      RestaurantEntity(id: '1', name: 'Existing Restaurant'),
    ];
    final bloc = _FakeMainBloc(const Success(summaryInfos: restaurants));
    final tracker = MainContentTracker();

    Widget buildApp() => MaterialApp(
      localizationsDelegates: const [S.delegate],
      supportedLocales: S.delegate.supportedLocales,
      home: BlocProvider<MainBloc>.value(
        value: bloc,
        child: Scaffold(
          body: MainPageContentWidget(
            filterConfigs: FilterConfigs(),
            isListMode: true,
            contentTracker: tracker,
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildApp());
    bloc.emit(const LoadMoreInProgress(summaryInfos: restaurants));
    await tester.pump();
    bloc.emit(const Failure());
    await tester.pump();

    // 父層重繪（例如切換搜尋列）會讓 builder 以同一個 Failure 再跑一次。
    await tester.pumpWidget(buildApp());

    expect(find.text('Existing Restaurant'), findsOneWidget);
    expect(find.byType(EmptyDataWidget), findsNothing);
    expect(tracker.hasContent(bloc.state), isTrue);

    await tester.pumpWidget(const SizedBox());
    await bloc.close();
  });
```

插入後執行 `dart format`：這版 SDK 的格式化會順帶重排同檔 3 段既有程式碼（`_ResetTestMainBloc` 的類別宣告、`'Old Restaurant'` 常值、`FetchSearchInfo` 的 `any(...)` 閉包縮排），純格式、沒有邏輯變更；6 個既有測試的內容與斷言不變。

紅燈：編譯失敗（`No named parameter with the name 'contentTracker'`）。dry-run 也確認：若只把參數加上、不改用 tracker，舊邏輯在「父層重繪」時會清空列表並顯示錯誤頁，這個測試會失敗。

**步驟 2：實作**（`main_page_content_widget.dart`）

- import：移除 `'../../../domain/entities/entities_barrel.dart'`（不再直接用 `RestaurantEntity`），加入 `import 'main_content_tracker.dart';`（排在 `map_widget.dart` 之前）。
- 建構子加選填參數，欄位接在 `isListMode` 之後：

```dart
  const MainPageContentWidget({
    super.key,
    required this.filterConfigs,
    required this.isListMode,
    this.contentTracker,
  });

  final FilterConfigs filterConfigs;
  final bool isListMode;

  /// 與底部廣告位共用的內容追蹤；未提供時元件自己建立一個。
  final MainContentTracker? contentTracker;
```

- State 的兩個欄位 `_summaryInfos`、`_wasLoadingMore` 換成：

```dart
  late final MainContentTracker _tracker =
      widget.contentTracker ?? MainContentTracker();
```

- builder 開頭 18 行的 `if (state is Success) …` 狀態更新鏈，以及接著的載入中判斷，換成：

```dart
        _tracker.update(state);
        final summaryInfos = _tracker.summaryInfos;

        if (MainContentTracker.isLoading(state)) {
```

- 其後 4 處 `_summaryInfos` 改為區域變數 `summaryInfos`。

**步驟 3：驗收**：§5.0，累計 N0+24。另外 `grep -n "_summaryInfos\|_wasLoadingMore" lib/flow/main/view/main_page_content_widget.dart` 預期無輸出。

---

### T5：`MainBannerSlot` 與 `MainPage` 接線（約 5 分）

- **寫入檔案**：`lib/flow/main/view/main_banner_slot.dart`、`test/flow/main/view/main_banner_slot_test.dart`、`lib/flow/main/view/view_barrel.dart`、`lib/flow/main/view/main_page.dart`、`test/flow/main/view/main_page_test.dart`
- **對應 AC**：AC-8、AC-9、AC-10、AC-11、AC-12、AC-14

**步驟 1：寫測試（紅燈）**

建立 `test/flow/main/view/main_banner_slot_test.dart`：

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 只用來推送狀態的 MainBloc：事件一律忽略。
class _StateMainBloc extends Bloc<MainEvent, MainState> implements MainBloc {
  _StateMainBloc(super.initialState) {
    on<MainEvent>((_, __) {});
  }

  /// 推送新狀態並等畫面更新完成。
  Future<void> pushAndSettle(WidgetTester tester, MainState state) async {
    emit(state);
    await tester.pumpAndSettle();
  }
}

void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  setUp(() {
    // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
  });

  tearDown(getIt.reset);

  Future<_StateMainBloc> pumpSlot(
    WidgetTester tester,
    MainState initialState,
  ) async {
    final bloc = _StateMainBloc(initialState);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<MainBloc>.value(
          value: bloc,
          child: Scaffold(
            bottomNavigationBar: MainBannerSlot(
              contentTracker: MainContentTracker(),
            ),
          ),
        ),
      ),
    );
    return bloc;
  }

  testWidgets('載入中不建立橫幅，只保留 50dp 空白', (tester) async {
    await pumpSlot(tester, const InProgress());

    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
    expect(
      tester.getSize(find.byKey(MainBannerSlot.placeholderKey)).height,
      50,
    );
  });

  testWidgets('錯誤頁與空列表不建立橫幅', (tester) async {
    final bloc = await pumpSlot(tester, const Failure());
    expect(find.byType(BannerAD), findsNothing);

    await bloc.pushAndSettle(tester, const Success(summaryInfos: []));
    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
  });

  testWidgets('有餐廳列表時顯示橫幅，重新載入時收回', (tester) async {
    final bloc = await pumpSlot(tester, const InProgress());

    await bloc.pushAndSettle(tester, const Success(summaryInfos: restaurants));
    expect(find.byType(BannerAD), findsOneWidget);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsNothing);

    await bloc.pushAndSettle(tester, const InProgress());
    expect(find.byType(BannerAD), findsNothing);
  });

  testWidgets('載入更多失敗、列表仍在時橫幅保留', (tester) async {
    final bloc = await pumpSlot(
      tester,
      const Success(summaryInfos: restaurants),
    );

    await bloc.pushAndSettle(
      tester,
      const LoadMoreInProgress(summaryInfos: restaurants),
    );
    await bloc.pushAndSettle(tester, const Failure());

    expect(find.byType(BannerAD), findsOneWidget);
  });
}
```

（推送狀態後用 `pumpAndSettle`：dry-run 中單一 `pump()` 偶爾還沒收到 bloc stream 的事件。佔位與 `BannerAD` 都沒有動畫，不會卡住。）

修改 `test/flow/main/view/main_page_test.dart`：

- android 測試改名並改斷言（`MainInitial` 是載入中）：

```dart
  testWidgets('android：載入中只留廣告位空白、NotificationSetup 照常先於 FetchSearchInfo', (
  ...
    expect(bloc.dispatched, [NotificationSetup, FetchSearchInfo]);
    // MainInitial 是載入中：不建立 BannerAD，只保留 50dp 空白。
    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
```

- 在 `'MainPage AppBar renders search button with search icon'` 之前新增：

```dart
  testWidgets('android：有餐廳列表時列表與底部橫幅一起出現', (tester) async {
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
    addTearDown(getIt.reset);
    final bloc = _RecordingMainBloc(
      initialState: const Success(
        summaryInfos: <RestaurantEntity>[
          RestaurantEntity(id: '1', name: 'Restaurant'),
        ],
      ),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: BlocProvider<MainBloc>.value(
          value: bloc,
          child: const MainPage(),
        ),
      ),
    );

    expect(find.byType(RestaurantInfoListWidget), findsOneWidget);
    expect(find.byType(BannerAD), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
```

紅燈：兩個測試檔都編譯失敗（`MainBannerSlot` 不存在）。新增的「有餐廳列表時」測試在舊程式下本來就會通過，它是回歸防護；真正的紅燈斷言是 android 測試的「載入中不建立 `BannerAD`」。

**步驟 2：實作**

建立 `lib/flow/main/view/main_banner_slot.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/di_barrel.dart';
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../bloc/bloc_barrel.dart';
import 'main_content_tracker.dart';

/// 主頁底部的廣告位。
///
/// 畫面有餐廳列表或地圖時顯示 [BannerAD]；載入中、錯誤頁、空列表時
/// 不建立廣告，只保留同樣 50dp 高的空白，內容出現時版面不會跳動。
class MainBannerSlot extends StatelessWidget {
  static const Key placeholderKey = Key('main_banner_placeholder');

  final MainContentTracker contentTracker;

  const MainBannerSlot({super.key, required this.contentTracker});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BlocBuilder<MainBloc, MainState>(
        builder: (context, state) => contentTracker.hasContent(state)
            ? BannerAD(adState: getIt<BannerADState>())
            : const SizedBox(key: placeholderKey, height: ThemeSize.space50),
      ),
    );
  }
}
```

`view_barrel.dart` 依字母序加入（接在 `filter_tags_widget.dart` 之後、`main_content_tracker.dart` 之前）：

```dart
export 'main_banner_slot.dart';
```

`main_page.dart`：

```dart
// import 區（接在 drawer_widget.dart 之後）
import 'main_banner_slot.dart';
import 'main_content_tracker.dart';

// State 欄位（接在 late MainBloc _mainBloc; 之後）
  final MainContentTracker _contentTracker = MainContentTracker();

// build
      body: MainPageContentWidget(
        filterConfigs: _configs,
        isListMode: _isListMode,
        contentTracker: _contentTracker,
      ),
      bottomNavigationBar: platformCapabilities().ads
          ? MainBannerSlot(contentTracker: _contentTracker)
          : null,
```

**步驟 3：驗收**：§5.0，累計 N0+29。另外 `grep -n "BannerAD(" lib/flow/main/view/main_page.dart` 預期無輸出（只在 `MainBannerSlot` 內建立）。

---

### T6：全域驗收

```bash
git rev-parse --show-prefix                       # 預期：flutter_restaruant/flutter_restaruant/
git status --porcelain -- .                       # 預期：無輸出（全部已 commit）
flutter analyze                                   # AC-13 預期：No issues found!
flutter test 2>&1 | tail -1                       # AC-13 預期：All tests passed!，N0+29（dry-run 794）
git checkout pubspec.lock
git diff e69cc0a --stat -- pubspec.yaml pubspec.lock lib/main.dart \
  lib/features/component/ad/interstitial_ad_state.dart lib/features/component/ad/banner_ad.dart \
  lib/features/manager/ad_counter_manager.dart test/flow/restaurant/restaurant_detail_page_test.dart
                                                  # 預期：無輸出（§3 不動清單）
grep -rn "canPop: false" lib/flow/restaurant      # 預期：無輸出
git log --oneline e69cc0a..HEAD                   # 預期：docs（規格／計畫）＋ T1～T5 各一個 commit
```

任一項不符：停止回報，不自行修補。

---

## 6. 任務依賴

```text
T0 ─┬─► T1 ─► T2 ──────────┐
    └─► T3 ─► T4 ─► T5 ────┴─► T6
```

兩條線寫入檔案不重疊，但同一個 worktree 內一律序列執行（§5.0 的「寫入檔案恰好等於清單」檢查需要）。建議順序：T0 → T1 → T2 → T3 → T4 → T5 → T6。

---

## 7. AC 對照表

| AC | 內容摘要 | 任務 | 驗證 |
|---|---|---|---|
| AC-1 | 載入中、錯誤頁不顯示插頁 | T1、T2 | `interstitial_ad_test`「載入完成時只保存」；詳情頁「進頁時只預載」「載入中離開」「按收藏、骨架屏還在時離開」「錯誤頁離開」 |
| AC-2 | 離開有內容的詳情頁才顯示，蓋在上一頁 | T2 | 「AppBar 返回…廣告顯示一次」（以離開當下的 `Success` 判斷，見 §2.1） |
| AC-3 | 三種返回立即離開，不攔截 | T2 | AppBar、Android 系統返回、iOS 滑動 3 個測試；T2／T6 grep 無 `canPop: false` |
| AC-4 | `needRefresh` 不變 | T2 | `popResults == [false]` |
| AC-5 | 未就緒照常離開、不補顯示 | T1、T2 | 單元「尚未載入」「載入失敗」；頁面「廣告還沒載入好」 |
| AC-6 | 每 3 次一次、無廣告平台不消耗 | T2 | 「頻率不變」「無廣告能力的平台」 |
| AC-7 | 未顯示的廣告會釋放 | T1、T2 | 單元 3 個 dispose 測試；頁面 `disposeCount == 1` |
| AC-8 | 主頁無內容不顯示橫幅 | T3、T5 | tracker 前 3 個測試；slot「載入中」「錯誤頁與空列表」；`main_page_test` android |
| AC-9 | 有列表（含載入更多中／失敗保留）顯示橫幅 | T3、T5 | tracker 後 3 個測試；slot 後 2 個；`main_page_test`「有餐廳列表時」 |
| AC-10 | 判斷與內容區一致 | T3、T4、T5 | 共用同一個 tracker 實例；T4「父層重繪」測試 |
| AC-11 | 無廣告平台 `bottomNavigationBar` 為 null | T5 | 既有 `main_page_test` macOS 測試原樣通過 |
| AC-12 | 每條 AC 有測試 | 全部 | 本表 |
| AC-13 | analyze、test 全綠 | 全部 | 每個任務 §5.0、T6 |
| AC-14 | 遵守 `.claude/rules` | 全部 | 抽出 `MainBannerSlot` 類別（無 `_buildX()`）、成員順序、`logger` 取代 `debugPrint`、相對 import、`final` 欄位 |

---

## 8. 風險

| # | 風險 | 影響 | 緩解 |
|---|---|---|---|
| R-1 | **插頁蓋在正在重新載入的上一頁上（使用者已接受，見 §8.1）** | 廣告在返回轉場時顯示，底下是上一頁。收藏頁 `favor_page.dart:166-178` 只要回傳值是 `null`（iOS 滑動、Android 系統返回）或 `true`（收藏有變）就重抓，畫面先變骨架列表（`:323-326`）；取消最後一筆收藏時重抓結果是 `Success([])`，畫面是空白列表。food crawl sheet（`food_crawl_sheet.dart:124-135`）返回時也會通知收藏頁重抓，但廣告底下直接是 sheet 本身，sheet 仍有內容。所以主要是從收藏頁進來的路徑上，廣告經常蓋在骨架畫面上 | 見 §8.1 |
| R-2 | PR #203 也改 `main_page.dart`、`view_barrel.dart`、`restaurant_detail_page.dart` | 合併衝突；#203 若改成 master-detail 窗格、詳情不再透過 route 離開，`onPopInvokedWithResult` 不會觸發，插頁就不會顯示（不違規，但少了收益） | 較晚合併的一方解衝突時，重新檢視插頁的觸發點（規格 §5） |
| R-3 | 主頁內容反覆出現／消失（例如下拉重新整理）時，`BannerAD` 每次重新建立、重新請求廣告 | 廣告請求數增加 | 符合政策優先；請求數不影響使用者體驗 |
| R-4 | `AppThemeData.materialLight` 依第一次讀取時的平台建立 | 只影響測試：同檔較早的 android 測試讓 iOS 測試拿不到滑動手勢 | T2 的測試 host 不設 `theme`（§2.6 陷阱 1）；正式 App 只在單一平台執行，不受影響 |
| R-5 | 「保留 50dp 空白」與「收起」的取捨 | 沒有內容時底部有一塊空白 | 使用者已決定 (b)（OQ-1） |
| R-6 | `MainContentTracker` 以 `identical` 判斷「同一個狀態」，而 `MainBloc` 發的 `const Failure()` 是共用物件 | 極少見：上一次套用的是載入更多失敗的 `Failure`，之後一次重新搜尋若 `InProgress` 與 `Failure` 落在同一幀被合併，tracker 會當成沒變，保留舊列表與橫幅、不顯示錯誤頁（舊程式會顯示錯誤頁）。不違反政策，AC-10 仍一致 | ~~接受並記錄~~ → 已在 PR #209 審查後修正：改在 listener 更新 tracker，見 §11 T7 |

### 8.1 待決事項 R-1：從收藏頁返回時，廣告底下是骨架畫面

- **事實**：§8 R-1。其他 7 個進入點（主頁列表、地圖、food map 等）返回後上一頁不重抓，廣告底下是有內容的畫面。
- **選項**：
  1. **接受（建議）**：插頁是使用者離開一個有內容的畫面時、在兩個內容頁之間的轉場點顯示的全螢幕廣告，這是 AdMob 建議的插頁位置；底下的重抓應該在廣告關閉前就完成（推測，未實測）。實作不變。
  2. **收藏頁只在收藏真的有變（回傳 `true`）時重抓**：`null` 不再視同要重抓，可消掉滑動返回的骨架畫面。代價：要改 `favor_page.dart` 一行判斷，超出規格 §4.2 範圍，而且原本「遇到 null 也重抓以防不一致」的保護會消失；收藏有變時仍會出現骨架畫面。
  3. **從收藏頁進入時不顯示插頁**：要在收藏頁的進入點傳旗標給詳情頁（多一個建構參數或 route 參數），並少掉這條路徑的收益。
- 本計畫照選項 1 撰寫；使用者在 STAGE 0b 暫停點選 2 或 3 時，退回修訂計畫。

**回退**：每個任務一個 commit。T2 可單獨 revert（回到「只預載不顯示」）；T5 可單獨 revert（回到橫幅常駐，即違規狀態）；T4 依賴 T3，T5 依賴 T4（單獨 revert T4 會讓 T5 編譯失敗）。

---

## 9. 執行方式

Subagent-driven、序列：依 T0 → T6，每個任務「目錄檢查 → 寫測試（紅）→ 實作 → 驗收」，不自行 commit；主流程核對檔案清單與累計通過數後以 gen-commit 提交，暫停給使用者確認，再進下一個任務。單一檔案且 20 行以內、不改公開 API 的任務（T1 的呼叫點、T3 的 barrel 行）由主流程直接改。

---

## 10. 退出標準

1. 規格 AC-1～AC-14 全部通過，T6 指令全部符合預期。
2. feature branch 上 T1～T5 各一個 commit，每個 commit 的檔案清單等於該任務的「寫入檔案」，且各自通過 analyze 與 test。
3. `flutter test` 通過數 = N0 + 29（§11 修訂後為 N0 + 36）。
4. §3 的「不動」清單沒有變動。
5. 新版本上架後，使用者到 AdMob 政策中心申請重新審查（規格 §4.2，不在本計畫範圍）。

---

## 11. PR #209 審查後修訂（STAGE 5，2026-12-13）

> 使用者在 2026-12-13 看過自動審查（Sourcery、CodeRabbit）的整理後，選擇「照這個修」。本節的設計取代 §2.4 中「tracker 在 build 時更新」的部分；其餘設計不變。

### 11.1 審查意見與處理

| 來源 | 位置 | 意見 | 處理 |
|---|---|---|---|
| Sourcery 🔴 | `interstitial_ad.dart` | 拿掉 `const` 建構子與 `load()` 會影響其他呼叫點 | 不改：`main` 上唯一呼叫點已在 T2 改掉；與 PR #203 的文字衝突由 R-2 處理 |
| Sourcery 🟡 | `interstitial_ad.dart` | `_loader` 與 `show()` 的 future 錯誤沒接住，顯示失敗不會釋放 | T8 |
| Sourcery 🟡 | `main_content_tracker.dart:40-44` | 載入更多中與失敗落在同一幀時，builder 只看到 `Failure`，把列表清空 | T7 |
| Sourcery 🟡、CodeRabbit Minor | `main_content_tracker.dart:25` | 重新搜尋的 `InProgress` 與 `const Failure()` 落在同一幀時被 `identical` 略過，顯示舊列表（R-6） | T7 |
| Sourcery ⚪ | `main_page_content_widget.dart`、`main_banner_slot.dart` | builder 改動 tracker，違反 `flutter-styles` 的 build 純函式原則 | T7 |
| Sourcery ⚪ | `restaurant_detail_page.dart` | `PopScope` 讓縮排變深 | 不改：純排版，超出範圍 |

### 11.2 T7：tracker 改在每次狀態轉換時更新

- **根因**：`BlocBuilder` 會合併同一幀內的多個狀態，builder 不一定看到每個中間狀態；tracker 卻依賴 builder 傳入的狀態序列。`BlocConsumer`／`BlocListener` 的 listener 由訂閱路徑對每次發出的狀態呼叫（flutter_bloc 9.1.1 `BlocConsumer` 在 `buildWhen` 中呼叫 listener），不受合併影響。
- **設計**：
  - `MainContentTracker.update` 保留 `identical` 檢查，作為「同一狀態連續傳入不重複套用」的保護（兩個共用者都會呼叫）。
  - `hasContent(state)` 改為只讀取，不再呼叫 `update`。
  - `MainPageContentWidget`：`initState` 以 `bloc.state` 初始化 tracker；`BlocConsumer.listener` 第一行呼叫 `update`；builder 只讀。
  - `MainBannerSlot` 改為 `StatefulWidget`：`initState` 以 `bloc.state` 初始化；`BlocBuilder` 換成 `BlocConsumer`，listener 呼叫 `update`；builder 只讀。單獨使用時（測試）也正確。
- **測試**（+5）：
  - `main_content_tracker_test`：既有 6 個改為先 `update` 再 `hasContent`；新增「重新搜尋的 InProgress 與同一個 Failure 都套用時顯示錯誤頁」「hasContent 只讀取」。
  - `main_page_content_widget_test`：新增「同一幀內連續收到多個狀態」群組 2 個測試（載入更多失敗仍保留列表、重新搜尋失敗顯示錯誤頁）。
  - `main_banner_slot_test`：新增「重新搜尋的載入中與失敗在同一幀發生，收回橫幅」。
- 寫入檔案：`main_content_tracker.dart`、`main_page_content_widget.dart`、`main_banner_slot.dart` 與上述 3 個測試檔。

### 11.3 T8：插頁載入與顯示的錯誤處理

- `preload` 改為 `unawaited(_load(adUnitId))`；`_load` 以 `on Exception catch` 包住 `_loader`（不捕捉 `Error`，依 flutter-styles §6.1），錯誤以 `logger.w` 記錄。
- `showIfReady` 改為 `unawaited(_show(ad))`；`_show` 以 `on Exception catch` 包住 `ad.show()`，拋出錯誤時記錄並釋放廣告（`show()` 正常回傳但顯示失敗時，仍由 `adListener.onAdFailedToShowFullScreenContent` 釋放）。
- 測試（+2）：`interstitial_ad_test` 新增「載入時拋出錯誤不外洩」「顯示時拋出錯誤不外洩，並釋放廣告」。
- 寫入檔案：`interstitial_ad.dart`、`interstitial_ad_test.dart`。

### 11.4 驗收

- `flutter analyze` 無問題；`flutter test` 全綠，通過數 = N0 + 36（801）。
- 每個任務一個 commit；回覆 7 則審查意見，修正項附 commit 短碼。

