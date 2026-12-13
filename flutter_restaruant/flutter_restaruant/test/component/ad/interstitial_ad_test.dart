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

    test('載入時拋出錯誤不外洩，showIfReady 回傳 false', () async {
      final failing = IntersitialAD(
        adState: InterstitialADState(),
        loader:
            ({
              required String adUnitId,
              required AdRequest request,
              required InterstitialAdLoadCallback adLoadCallback,
            }) async => throw Exception('load failed'),
      );

      failing.preload();
      await pumpEventQueue();

      expect(failing.showIfReady(), isFalse);
    });

    test('顯示時拋出錯誤不外洩，並釋放廣告', () async {
      when(() => ad.show()).thenAnswer((_) async => throw Exception('show'));
      interstitial.preload();
      loader.callback!.onAdLoaded(ad);

      expect(interstitial.showIfReady(), isTrue);
      await pumpEventQueue();

      verify(() => ad.dispose()).called(1);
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
