import 'package:flutter/material.dart';
import 'package:flutter_restaruant/features/foundation/extension/theme_extension.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ThemeContextExtension', () {
    testWidgets('getter 與 Theme.of(context) 回傳同一物件', (tester) async {
      late BuildContext captured;
      await tester.pumpWidget(
        Theme(
          // 非預設主題：確保比對對象是最近的 Theme 祖先，而非 fallback 主題。
          data: ThemeData(colorSchemeSeed: Colors.teal),
          child: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final theme = Theme.of(captured);
      expect(captured.theme, same(theme));
      expect(captured.colorScheme, same(theme.colorScheme));
      expect(captured.textTheme, same(theme.textTheme));
    });
  });
}
