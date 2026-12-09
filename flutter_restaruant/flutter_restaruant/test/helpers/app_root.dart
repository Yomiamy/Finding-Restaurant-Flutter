import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// `appRootBuilder` 在 debug 下會初始化 inspector 並改寫全域錯誤 handler；
/// 測試結束時還原（同 `snackbar_extension_test.dart:125–134` 的寫法）。
///
/// 必須在第一次 `pumpWidget` 之前呼叫：`inspector` 是延遲初始化的頂層 final
/// （`lib/features/utils/inspector/inspector.dart:23`），在 `appRootBuilder` 首次 build
/// 時（`main.dart:155`）才改寫 handler，之後才記錄就會把改寫後的值當成原值。
///
/// 回傳的還原函式應於 `testWidgets` 本體結束前呼叫（例如透過 [withAppRootHandlers]），
/// 因為 `TestWidgetsFlutterBinding._verifyErrorWidgetBuilderUnset` 會在 `addTearDown`
/// 之前檢查 `ErrorWidget.builder` 是否已還原。
VoidCallback restoreGlobalHandlersOnTearDown() {
  final errorWidgetBuilder = ErrorWidget.builder;
  final flutterOnError = FlutterError.onError;
  final platformOnError = PlatformDispatcher.instance.onError;
  void restore() {
    ErrorWidget.builder = errorWidgetBuilder;
    FlutterError.onError = flutterOnError;
    PlatformDispatcher.instance.onError = platformOnError;
  }

  addTearDown(restore);
  return restore;
}

/// 在保護區內執行使用 `appRootBuilder` 的測試本體，結束前立即還原全域錯誤 handler。
Future<void> withAppRootHandlers(Future<void> Function() body) async {
  final restore = restoreGlobalHandlersOnTearDown();
  try {
    await body();
  } finally {
    restore();
  }
}
