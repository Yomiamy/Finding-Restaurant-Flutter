import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/menu_vision/menu_vision_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
