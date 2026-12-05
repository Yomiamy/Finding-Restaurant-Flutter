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
