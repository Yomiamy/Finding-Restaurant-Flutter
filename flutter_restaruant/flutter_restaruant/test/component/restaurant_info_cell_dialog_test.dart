import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_info_cell.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/window_size.dart';

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  const sampleDetail = RestaurantDetailEntity(
    name: 'Test Restaurant',
    rating: 4.5,
    reviewCount: 88,
    coordinates: RestaurantCoordinatesEntity(
      latitude: 25.0339,
      longitude: 121.5644,
    ),
    hours: [RestaurantHoursEntity(isOpenNow: true, open: [])],
  );

  Widget buildApp() {
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      home: const Scaffold(
        body: RestaurantInfoCell(detailInfo: sampleDetail, staticMapUrl: ''),
      ),
    );
  }

  group('RestaurantInfoCell 導航選單自適應呈現（B6 / #7）', () {
    testWidgets(
      'expanded（1280×800）：以 DialogRoute 置中顯示 CupertinoActionSheet（寬 ≤ 640），取消與點遮罩皆可關閉',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpWidget(buildApp());

        await tester.tap(find.byType(FadeInImage));
        await tester.pumpAndSettle();

        final sheetFinder = find.byType(CupertinoActionSheet);
        expect(sheetFinder, findsOneWidget);

        final route = ModalRoute.of(tester.element(sheetFinder));
        expect(route, isA<DialogRoute<void>>());

        final rect = tester.getRect(sheetFinder);
        expect(rect.width, lessThanOrEqualTo(640.0));
        expect(rect.center.dy, closeTo(400.0, 50.0));

        // 點擊「取消」關閉
        await tester.tap(find.text(S.current.cancel));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoActionSheet), findsNothing);

        // 再次開啟後點擊遮罩關閉
        await tester.tap(find.byType(FadeInImage));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoActionSheet), findsOneWidget);

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoActionSheet), findsNothing);
      },
    );

    testWidgets('compact（390×844）：維持 CupertinoModalPopupRoute', (tester) async {
      setWindowSize(tester, kCompactWindow);
      await tester.pumpWidget(buildApp());

      await tester.tap(find.byType(FadeInImage));
      await tester.pumpAndSettle();

      final sheetFinder = find.byType(CupertinoActionSheet);
      expect(sheetFinder, findsOneWidget);
      final route = ModalRoute.of(tester.element(sheetFinder));
      expect(route, isA<CupertinoModalPopupRoute<dynamic>>());
    });
  });
}
