import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_inspector_kit/flutter_inspector_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_inspector_kit/zero_inspector_kit.dart';

import '../../../main.dart' show navigatorKey;
import 'shared_preferences_source.dart';

export 'shared_preferences_source.dart';

/// Debug-only 除錯工具實例。release build 中恆為 `null`，
/// 所有引用點因此成為 dead code 而被 tree-shaking 移除。
///
/// 以下參數皆為使用者明確要求開啟的 debug-only 行為，整個建構子都在
/// `kDebugMode` 分支內，release 恆為 `null`，不影響 AC-9：
/// - `showNetworkNotification`：debug 時網路請求跳系統通知
/// - `navigatorKey`：沿用 app 既有的 `navigatorKey`，讓上述通知的
///   tap-to-open 能實際定位到 `NavigatorState` 開啟 dashboard（未設定時
///   為 no-op）
/// - `captureUncaughtErrors`：debug 時攔截未捕捉例外
/// - `captureLifecycleEvents`：debug 時記錄生命週期事件
/// - `redactSensitiveData: false`：debug 時匯出／分享／複製診斷內容不遮蔽
///   敏感欄位（畫面顯示本就不受此旗標影響）
final FlutterInspector? inspector = kDebugMode
    ? FlutterInspector(
        slowRequestThreshold: const Duration(seconds: 2),
        showNetworkNotification: true,
        navigatorKey: navigatorKey,
        captureUncaughtErrors: true,
        captureLifecycleEvents: true,
        redactSensitiveData: false,
      )
    : null;

/// 註冊 [SharedPreferences] 監看來源至除錯工具。
Future<void> registerSharedPreferencesSource([SharedPreferences? prefs]) async {
  if (!kDebugMode || inspector == null) return;
  final sharedPrefs = prefs ?? await SharedPreferences.getInstance();
  inspector!.registerKeyValueSource(SharedPreferencesSource(sharedPrefs));
}

/// 初始化 [ZeroInspectorKit] 並註冊 [SharedPreferences] 資料庫檢視器。
///
/// 僅於 [kDebugMode] 下生效；release build 直接返回，不執行任何初始化或磁碟操作。
Future<void> initZeroInspector() async {
  if (!kDebugMode) return;
  ZeroInspectorKit.init();
  final prefs = await SharedPreferences.getInstance();
  ZeroInspectorKit.registerSharedPrefs(SharedPreferencesAdapter(prefs));
}

/// 建立 [ZeroInspectorKit] 的 Dio 攔截器。
///
/// 將 Dio 的 [RequestOptions]、[Response] 與 [DioException] 轉換為
/// [InspectorDioInterceptor] 所需之 Map 結構。當底層 `HttpOverrides` 同時啟用時，
/// 內部會透過 `x-inspector-request-id` 自動關聯並去重。
Interceptor createZeroInspectorDioInterceptor() {
  final dioInterceptor = InspectorDioInterceptor();
  return InterceptorsWrapper(
    onRequest: (options, handler) {
      dioInterceptor.onRequest({
        'method': options.method,
        'url': options.uri.toString(),
        'headers': options.headers,
        'data': options.data,
      });
      handler.next(options);
    },
    onResponse: (response, handler) {
      dioInterceptor.onResponse({
        'statusCode': response.statusCode,
        'data': response.data,
        'requestOptions': {
          'headers': response.requestOptions.headers,
          'uri': response.requestOptions.uri,
        },
      });
      handler.next(response);
    },
    onError: (error, handler) {
      final response = error.response;
      dioInterceptor.onError({
        'message': error.message,
        'response': response == null
            ? null
            : {'statusCode': response.statusCode, 'data': response.data},
        'requestOptions': {
          'headers': error.requestOptions.headers,
          'uri': error.requestOptions.uri,
        },
      });
      handler.next(error);
    },
  );
}
