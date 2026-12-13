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

    unawaited(_load(adUnitId));
  }

  /// 廣告已載入時顯示並回傳 true；尚未載入時回傳 false，之後也不會補顯示。
  ///
  /// 顯示後廣告交給 [InterstitialADState.adListener]，關閉或顯示失敗時由它釋放；
  /// [InterstitialAd.show] 本身拋出錯誤時，這裡直接釋放。
  bool showIfReady() {
    final ad = _ad;
    if (ad == null) return false;

    _ad = null;
    unawaited(_show(ad));
    return true;
  }

  /// 釋放尚未顯示的廣告；之後才載入完成的廣告也會直接釋放。
  void dispose() {
    _isDisposed = true;
    unawaited(_ad?.dispose());
    _ad = null;
  }

  Future<void> _load(String adUnitId) async {
    try {
      await _loader(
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
      );
    } on Exception catch (error, stackTrace) {
      _logger.w(
        'InterstitialAd load threw',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _show(InterstitialAd ad) async {
    try {
      await ad.show();
    } on Exception catch (error, stackTrace) {
      _logger.w(
        'InterstitialAd show threw',
        error: error,
        stackTrace: stackTrace,
      );
      unawaited(ad.dispose());
    }
  }
}
