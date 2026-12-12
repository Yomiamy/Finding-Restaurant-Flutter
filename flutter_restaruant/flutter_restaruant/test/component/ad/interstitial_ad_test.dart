import 'package:flutter_restaruant/features/component/ad/interstitial_ad.dart';
import 'package:flutter_restaruant/features/component/ad/interstitial_ad_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

class _MockInterstitialAd extends Mock implements InterstitialAd {}

void main() {
  group('IntersitialAD', () {
    test('尚未載入時不顯示，也不呼叫 onClosed', () {
      final ad = IntersitialAD(adState: InterstitialADState());
      var closed = false;

      expect(ad.isReady, isFalse);
      expect(ad.showIfReady(onClosed: () => closed = true), isFalse);
      expect(closed, isFalse);
    });

    test('dispose 後仍可安全呼叫 showIfReady', () {
      final ad = IntersitialAD(adState: InterstitialADState())..dispose();

      expect(ad.isReady, isFalse);
      expect(ad.showIfReady(onClosed: () {}), isFalse);
    });
  });

  group('InterstitialADState.createAdListener', () {
    late _MockInterstitialAd mockAd;

    setUp(() {
      mockAd = _MockInterstitialAd();
      when(() => mockAd.dispose()).thenAnswer((_) async {});
    });

    test('使用者關閉廣告時釋放廣告並呼叫 onClosed', () {
      var closed = false;
      final listener = InterstitialADState().createAdListener(
        onClosed: () => closed = true,
      );

      listener.onAdDismissedFullScreenContent?.call(mockAd);

      verify(() => mockAd.dispose()).called(1);
      expect(closed, isTrue);
    });

    test('廣告顯示失敗時也釋放廣告並呼叫 onClosed，避免卡在詳情頁', () {
      var closed = false;
      final listener = InterstitialADState().createAdListener(
        onClosed: () => closed = true,
      );

      listener.onAdFailedToShowFullScreenContent?.call(
        mockAd,
        AdError(0, 'domain', 'message'),
      );

      verify(() => mockAd.dispose()).called(1);
      expect(closed, isTrue);
    });
  });
}
