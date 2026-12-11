import 'package:flutter/material.dart';
import 'package:flutter_restaruant/features/component/map_carousel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapCarouselFraction', () {
    test('非 expanded 一律維持 0.85', () {
      for (final width in <double>[360, 800, 2000]) {
        expect(mapCarouselFraction(expanded: false, width: width), 0.85);
      }
    });

    test('expanded 以 360 卡寬換算，夾在 1/3～0.85 之間', () {
      // 760：約 2 張
      expect(mapCarouselFraction(expanded: true, width: 760), 360 / 760);
      // 1134（平板橫向扣 Rail）與超寬視窗：上限 3 張
      expect(mapCarouselFraction(expanded: true, width: 1134), 1 / 3);
      expect(mapCarouselFraction(expanded: true, width: 3000), 1 / 3);
      // 右欄很窄時不超過原本的 0.85
      expect(mapCarouselFraction(expanded: true, width: 400), 0.85);
    });
  });

  group('adaptMapCarouselController', () {
    testWidgets('比例不變時沿用同一個 controller', (tester) async {
      final controller = PageController(viewportFraction: 0.85);
      addTearDown(controller.dispose);
      expect(
        adaptMapCarouselController(controller, fraction: 0.85, page: 2),
        same(controller),
      );
    });

    testWidgets('比例改變時換新 controller，停在原頁並於下一幀釋放舊的', (tester) async {
      final old = PageController(viewportFraction: 0.85);
      final next = adaptMapCarouselController(old, fraction: 0.5, page: 3);
      addTearDown(next.dispose);

      expect(next, isNot(same(old)));
      expect(next.viewportFraction, 0.5);
      expect(next.initialPage, 3);
      // 換手當幀仍可用（PageView 尚未改掛新 controller）。
      expect(ChangeNotifier.debugAssertNotDisposed(old), isTrue);

      tester.binding.scheduleFrame();
      await tester.pump();
      expect(
        () => ChangeNotifier.debugAssertNotDisposed(old),
        throwsFlutterError,
      );
    });
  });
}
