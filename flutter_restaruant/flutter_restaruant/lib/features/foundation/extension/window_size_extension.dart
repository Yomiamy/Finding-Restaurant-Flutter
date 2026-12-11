import 'package:flutter/widgets.dart';

/// M3 expanded 寬度斷點（logical px）。
///
/// 全專案響應式版面分流的唯一門檻；只看視窗寬度，不分平台、不設高度門檻。
/// 緊急回滾時改為 `double.infinity` 即可讓所有 expanded 分支退回現狀。
const double kExpandedWidthBreakpoint = 840;

/// 視窗寬度斷點判定的唯一來源。
extension WindowSizeExtension on BuildContext {
  /// 視窗寬度是否達到 expanded 門檻（≥ 840 logical px）。
  ///
  /// 透過 `MediaQuery.sizeOf` 只訂閱尺寸變化，不分平台。
  bool get isExpandedWidth =>
      MediaQuery.sizeOf(this).width >= kExpandedWidthBreakpoint;
}
