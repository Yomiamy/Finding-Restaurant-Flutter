import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../app/constants/constants_barrel.dart';

class InterstitialADState {
  String? get interstitialAdUnitId =>
      defaultTargetPlatform == TargetPlatform.android
      ? Constants.adAndroidInterstitialId
      : Constants.adIosInterstitialId;

  /// 建立全螢幕回呼：廣告關閉或顯示失敗時釋放廣告並呼叫 [onClosed]。
  FullScreenContentCallback<InterstitialAd> createAdListener({
    VoidCallback? onClosed,
  }) {
    return FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (InterstitialAd ad) =>
          debugPrint('$ad onAdShowedFullScreenContent.'),
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        debugPrint('$ad onAdDismissedFullScreenContent.');
        ad.dispose();
        onClosed?.call();
      },
      onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
        debugPrint('$ad onAdFailedToShowFullScreenContent: $error');
        ad.dispose();
        onClosed?.call();
      },
      onAdImpression: (InterstitialAd ad) =>
          debugPrint('$ad impression occurred.'),
    );
  }
}
