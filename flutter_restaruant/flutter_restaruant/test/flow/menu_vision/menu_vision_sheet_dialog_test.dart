import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/menu_vision/menu_vision_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockMenuVisionRepository extends Mock implements MenuVisionRepository {}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  testWidgets(
    'expanded（1280×800）下以 Dialog 開啟、高度 ≤ 704 且 autoStartCapture 照常觸發',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        setWindowSize(tester, kExpandedWindow);
        final repo = _MockMenuVisionRepository();
        when(() => repo.captureImage()).thenAnswer((_) async => null);

        final bloc = MenuVisionBloc(repository: repo);
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open_menu_vision_btn'),
                  onPressed: () => MenuVisionSheet.show(
                    context,
                    restaurantTitle: '一風堂',
                    bloc: bloc,
                    autoStartCapture: true,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_menu_vision_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);

        final dialogMaterial = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Material),
        );
        final size = tester.getSize(dialogMaterial.first);
        expect(size.width, 640.0);
        expect(size.height, lessThanOrEqualTo(800 * 0.88));

        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        verify(() => repo.captureImage()).called(1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('compact（390）下維持 BottomSheet', (tester) async {
    setWindowSize(tester, kCompactWindow);
    final repo = _MockMenuVisionRepository();
    final bloc = MenuVisionBloc(repository: repo);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'TW'),
        localizationsDelegates: delegates,
        supportedLocales: S.delegate.supportedLocales,
        theme: AppThemeData.materialLight,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              key: const Key('open_menu_vision_btn'),
              onPressed: () => MenuVisionSheet.show(context, bloc: bloc),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open_menu_vision_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('矮視窗（915×412 Android 橫向）：Initial 與 Failure 狀態於 Dialog 內皆不溢出', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      setWindowSize(tester, const Size(915, 412));
      final repo = _MockMenuVisionRepository();
      final bytes = Uint8List.fromList([1, 2, 3]);
      when(() => repo.pickImageFromGallery()).thenAnswer((_) async => bytes);
      when(
        () => repo.analyzeMenuImageBytes(bytes),
      ).thenThrow(Exception('timeout'));

      final bloc = MenuVisionBloc(repository: repo);
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: const Key('open_menu_vision_btn'),
                onPressed: () => MenuVisionSheet.show(
                  context,
                  restaurantTitle: '一風堂',
                  bloc: bloc,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_menu_vision_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byKey(const Key('take_photo_button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 切換到含 retry_photo_button 的 Failure 狀態，也不得溢出
      bloc.add(const CaptureAndAnalyzeMenu(source: ImageSource.gallery));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retry_photo_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
