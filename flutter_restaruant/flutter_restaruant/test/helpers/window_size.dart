import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const Size kCompactWindow = Size(390, 844);
const Size kExpandedWindow = Size(1280, 800);
const Size kShortExpandedWindow = Size(915, 412);

/// 以 logical px 設定測試視窗。必須改 `tester.view`：
/// `binding.setSurfaceSize` 只改 render 約束、不改 MediaQuery，斷點讀不到。
void setWindowSize(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}
