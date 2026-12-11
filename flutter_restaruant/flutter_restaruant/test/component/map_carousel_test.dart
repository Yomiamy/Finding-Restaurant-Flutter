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
        adaptMapCarouselController(controller, fraction: 0.85),
        same(controller),
      );
    });

    testWidgets('比例改變時換新 controller，舊的於下一幀才釋放', (tester) async {
      final old = PageController(viewportFraction: 0.85);
      final next = adaptMapCarouselController(old, fraction: 0.5);
      addTearDown(next.dispose);

      expect(next, isNot(same(old)));
      expect(next.viewportFraction, 0.5);
      // 換手當幀仍可用（PageView 尚未改掛新 controller）。
      expect(ChangeNotifier.debugAssertNotDisposed(old), isTrue);

      tester.binding.scheduleFrame();
      await tester.pump();
      expect(
        () => ChangeNotifier.debugAssertNotDisposed(old),
        throwsFlutterError,
      );
    });

    testWidgets('PageView 掛載中跨過斷點換比例，仍停在原頁且不多觸發 onPageChanged', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(600, 400);

      final changes = <int>[];
      final key = GlobalKey<_CarouselHarnessState>();
      await tester.pumpWidget(
        MaterialApp(
          home: _CarouselHarness(key: key, onPageChanged: changes.add),
        ),
      );
      key.currentState!.controller.jumpToPage(3);
      await tester.pumpAndSettle();
      expect(changes, [3]);

      tester.view.physicalSize = const Size(1200, 400);
      await tester.pumpAndSettle();

      final controller = key.currentState!.controller;
      expect(controller.viewportFraction, 1 / 3);
      expect(controller.page, 3);
      expect(changes, [3]);
      expect(tester.takeException(), isNull);
    });
  });
}

/// 與兩個地圖頁相同的結構：LayoutBuilder 內換 controller 後交給 PageView。
class _CarouselHarness extends StatefulWidget {
  const _CarouselHarness({super.key, required this.onPageChanged});

  final ValueChanged<int> onPageChanged;

  @override
  State<_CarouselHarness> createState() => _CarouselHarnessState();
}

class _CarouselHarnessState extends State<_CarouselHarness> {
  PageController controller = PageController(
    viewportFraction: kMapCarouselCompactFraction,
  );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      controller = adaptMapCarouselController(
        controller,
        fraction: mapCarouselFraction(
          expanded: MediaQuery.sizeOf(context).width >= 840,
          width: constraints.maxWidth,
        ),
      );
      return PageView.builder(
        controller: controller,
        itemCount: 10,
        onPageChanged: widget.onPageChanged,
        itemBuilder: (_, i) => Text('card $i'),
      );
    },
  );
}
