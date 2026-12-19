import 'dart:async';

import 'package:flutter/material.dart';

import '../style/theme_size.dart';

extension BuildContextExtension on BuildContext {
  /// 視窗寬度是否達到 M3 expanded 斷點（≥ 840 logical px，即 [ThemeSize.size840]）。
  ///
  /// 這是全專案響應式版面分流的唯一門檻：只看視窗寬度，不分平台、不設高度門檻。
  /// 透過 `MediaQuery.sizeOf` 只訂閱尺寸變化。
  ///
  /// 緊急回滾時把這裡的 [ThemeSize.size840] 換成 `double.infinity`，
  /// 所有 expanded 分支即退回原本版面；不要改 `ThemeSize.size840` 本身，
  /// 它也可能被其他地方當作一般尺寸使用。
  bool get isExpandedWidth =>
      MediaQuery.sizeOf(this).width >= ThemeSize.size840;

  // shortcut: 依賴 showDialog 產生 DialogRoute；啟用 windowing 時需改用 InheritedWidget 標記
  /// 所在 modal 是否以 Dialog 呈現（由 `showAdaptiveSheet` 開啟時決定，之後不變）。
  bool get isInDialog => ModalRoute.of(this) is DialogRoute;

  /// 在本幀 build 結束後執行 [action]，且僅在 widget 仍掛載時執行。
  ///
  /// 包裝 `WidgetsBinding.instance.addPostFrameCallback` 與 `mounted` 檢查，
  /// 消除「排程 → 檢查 mounted」這組每次都要重寫的樣板。
  void runAfterFrame(VoidCallback action) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      action();
    });
  }

  /// 等待本幀 build 結束，可搭配 `await` 把 callback 拉平成直線程式碼。
  ///
  /// 若 widget 在該幀後已被 unmount，回傳 `false`；呼叫端據此提早返回：
  ///
  /// ```dart
  /// if (!await context.waitForFrame()) return;
  /// ```
  ///
  /// 注意：回傳 `true` 只保證「當下」仍掛載。之後每跨越一次 `await`，
  /// 都必須重新檢查 `mounted` 才可碰觸 `BuildContext`。
  Future<bool> waitForFrame() {
    // 已 unmount 就不會再有新的 frame，callback 永遠不觸發。
    // 必須在此提早返回，否則呼叫端會永久卡在 await。
    if (!mounted) return Future.value(false);

    final completer = Completer<bool>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      completer.complete(mounted);
    });
    return completer.future;
  }

  /// 顯示一則 Material 3 風格的 [SnackBar]。
  ///
  /// 會先清除當前顯示中的 SnackBar（[ScaffoldMessengerState.hideCurrentSnackBar]），
  /// 避免使用者連續操作時訊息堆疊等待。若查無 [ScaffoldMessenger] 則安全略過不崩潰。
  void showAppSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;

    final callerInset = MediaQuery.maybeViewInsetsOf(this)?.bottom ?? 0.0;
    final messengerInset =
        MediaQuery.maybeViewInsetsOf(messenger.context)?.bottom ?? 0.0;
    final bottomInset = callerInset > messengerInset
        ? callerInset
        : messengerInset;
    final keyboardIsOpen = bottomInset > 0.0;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
          action: action,
          behavior: keyboardIsOpen ? SnackBarBehavior.floating : null,
          margin: keyboardIsOpen ? EdgeInsets.only(bottom: bottomInset) : null,
        ),
      );
  }
}
