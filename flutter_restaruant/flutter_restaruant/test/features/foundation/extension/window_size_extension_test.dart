import 'package:flutter/widgets.dart';
import 'package:flutter_restaruant/features/foundation/extension/extension_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/window_size.dart';

void main() {
  group('BuildContextExtension.isExpandedWidth', () {
    Future<bool> readIsExpanded(WidgetTester tester, double width) async {
      setWindowSize(tester, Size(width, 800));
      late bool result;
      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: Builder(
            builder: (context) {
              result = context.isExpandedWidth;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return result;
    }

    for (final (width, expected) in const [
      (599.0, false),
      (600.0, false),
      (839.0, false),
      (840.0, true),
      (1440.0, true),
    ]) {
      testWidgets('視窗寬度 ${width.toInt()} 時回傳 $expected', (tester) async {
        expect(await readIsExpanded(tester, width), expected);
      });
    }

    test('常數 kExpandedWidthBreakpoint 為 840', () {
      expect(kExpandedWidthBreakpoint, 840);
    });
  });
}
