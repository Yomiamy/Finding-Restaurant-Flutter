import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'interstitial_ad_state.dart';

/// 插頁廣告：先預載、只在自然轉場點顯示。
///
/// AdMob 政策不允許插頁在頁面載入中或剛載入完時突然跳出，
/// 也不允許出現在沒有內容的畫面上。因此載入完成時「不」自動顯示，
/// 由頁面在轉場點（例如離開詳情頁返回列表時）呼叫 [showIfReady]。
class IntersitialAD {
  final InterstitialADState adState;

  InterstitialAd? _ad;
  bool _isDisposed = false;

  IntersitialAD({required this.adState});

  /// 廣告是否已載入、可在轉場點顯示。
  bool get isReady => _ad != null;

  /// 預載廣告；載入完成只保存並呼叫 [onLoaded]，不會顯示。
  void preload({VoidCallback? onLoaded}) {
    final adUnitId = adState.interstitialAdUnitId;
    if (adUnitId == null) return;

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          if (_isDisposed) {
            ad.dispose();
            return;
          }
          _ad = ad;
          onLoaded?.call();
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  /// 廣告已載入時顯示並回傳 true；使用者關閉（或顯示失敗）後呼叫 [onClosed]。
  ///
  /// 尚未載入時回傳 false，且之後也不會補顯示。
  bool showIfReady({required VoidCallback onClosed}) {
    final ad = _ad;
    if (ad == null) return false;

    _ad = null;
    ad.fullScreenContentCallback = adState.createAdListener(onClosed: onClosed);
    ad.show();
    return true;
  }

  /// 釋放尚未顯示的廣告；之後才載入完成的廣告也會直接釋放。
  void dispose() {
    _isDisposed = true;
    _ad?.dispose();
    _ad = null;
  }
}
