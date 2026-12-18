import 'package:flutter/material.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/foundation/extension/extension_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/window_size.dart';

void main() {
  const topRoundedShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
  );

  group('showAdaptiveSheet & AdaptiveSheetContext.isInDialog', () {
    testWidgets('compact（390）下開啟 ModalBottomSheet 且 isInDialog 為 false', (
      tester,
    ) async {
      setWindowSize(tester, kCompactWindow);
      bool? capturedIsInDialog;
      ModalRoute<dynamic>? capturedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showAdaptiveSheet<void>(
                    context,
                    useSafeArea: true,
                    shape: topRoundedShape,
                    builder: (sheetContext) {
                      capturedIsInDialog = sheetContext.isInDialog;
                      capturedRoute = ModalRoute.of(sheetContext);
                      return const Text('sheet-body');
                    },
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(capturedIsInDialog, isFalse);
      expect(capturedRoute, isA<ModalBottomSheetRoute<void>>());
      final route = capturedRoute! as ModalBottomSheetRoute<void>;
      expect(route.isScrollControlled, isTrue);
      expect(route.useSafeArea, isTrue);

      final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
      expect(sheet.shape, topRoundedShape);
    });

    testWidgets(
      'expanded（1280）下開啟固定寬 640、四角 28 圓角的 Dialog 且 isInDialog 為 true',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        bool? capturedIsInDialog;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showAdaptiveSheet<void>(
                      context,
                      shape: topRoundedShape,
                      builder: (dialogContext) {
                        capturedIsInDialog = dialogContext.isInDialog;
                        return const Text('x');
                      },
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(capturedIsInDialog, isTrue);

        final dialogMaterialFinder = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Material),
        );
        expect(
          tester.getSize(dialogMaterialFinder.first).width,
          kAdaptiveDialogMaxWidth,
        );
        expect(kAdaptiveDialogMaxWidth, 640);

        // AC-11：傳入上緣圓角 shape 時，Dialog 仍採 M3 四角 28 圓角與 antiAlias 裁切
        final dialogMaterial = tester.widget<Material>(
          dialogMaterialFinder.first,
        );
        expect(
          dialogMaterial.shape,
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(28)),
          ),
        );
        expect(dialogMaterial.clipBehavior, Clip.antiAlias);
      },
    );

    testWidgets('839 與 840 斷點邊界正確分流', (tester) async {
      for (final (width, expectDialog) in const [
        (839.0, false),
        (840.0, true),
      ]) {
        setWindowSize(tester, Size(width, 800));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showAdaptiveSheet<void>(
                    context,
                    builder: (_) => const SizedBox(height: 40),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(
          find.byType(Dialog),
          expectDialog ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(BottomSheet),
          expectDialog ? findsNothing : findsOneWidget,
        );

        // 關閉面板後再測下一組
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('回傳值契約：pop(42) 回傳 42，點擊遮罩回傳 null', (tester) async {
      setWindowSize(tester, kExpandedWindow);
      int? poppedResult = -1;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  poppedResult = await showAdaptiveSheet<int>(
                    context,
                    builder: (dialogContext) => ElevatedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(42),
                      child: const Text('confirm-42'),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('confirm-42'));
      await tester.pumpAndSettle();
      expect(poppedResult, 42);

      // 再次開啟並點擊遮罩關閉
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(poppedResult, isNull);
    });

    testWidgets('跨斷點：開啟後縮放視窗不切換呈現形式且不拋例外', (tester) async {
      // 1280 開 Dialog 後縮到 390，維持 Dialog
      setWindowSize(tester, kExpandedWindow);
      bool? latestIsInDialog;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showAdaptiveSheet<void>(
                  context,
                  builder: (modalContext) {
                    // 訂閱視窗寬度變化以觸發重建
                    MediaQuery.sizeOf(modalContext);
                    latestIsInDialog = modalContext.isInDialog;
                    return const SizedBox(height: 60, child: Text('modal'));
                  },
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(latestIsInDialog, isTrue);

      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(latestIsInDialog, isTrue);
      expect(tester.takeException(), isNull);

      Navigator.of(tester.element(find.text('modal'))).pop();
      await tester.pumpAndSettle();

      // 390 開 BottomSheet 後拉到 1280，維持 BottomSheet
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(latestIsInDialog, isFalse);

      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(latestIsInDialog, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}
