import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/food_crawl/food_crawl_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/restaurant_detail_page.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockFoodCrawlBloc extends MockBloc<FoodCrawlEvent, FoodCrawlState>
    implements FoodCrawlBloc {}

class _Data {
  static final DateTime date = DateTime(2026, 12, 8);
  static const String startTime = '11:00';

  static const RestaurantEntity r1 = RestaurantEntity(
    id: 'biz-1',
    name: '晨光早午餐',
    rating: 4.5,
    coordinates: RestaurantCoordinatesEntity(
      latitude: 25.0418,
      longitude: 121.5435,
    ),
    favor: true,
  );

  static const FoodCrawlItineraryEntity itinerary = FoodCrawlItineraryEntity(
    title: '大安區午後巡禮',
    summary: '順路路線',
    stops: [
      FoodCrawlStopEntity(
        restaurantId: 'biz-1',
        startTime: '11:00',
        endTime: '12:30',
        reason: '開啟一天活力',
        recommendedOrder: '松露炒蛋',
      ),
    ],
    tips: ['週末建議提早訂位'],
  );

  static final FoodCrawlSuccess successState = FoodCrawlSuccess(
    itinerary: itinerary,
    selectedDate: date,
    restaurantsById: const {'biz-1': r1},
  );
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockFoodCrawlBloc mockBloc;

  setUpAll(() {
    registerFallbackValue(
      const SyncFoodCrawlStopFavorEvent(restaurantId: 'biz-1'),
    );
  });

  setUp(() {
    mockBloc = _MockFoodCrawlBloc();
    when(() => mockBloc.isClosed).thenReturn(false);
    when(() => mockBloc.state).thenReturn(_Data.successState);
    whenListen(
      mockBloc,
      const Stream<FoodCrawlState>.empty(),
      initialState: _Data.successState,
    );
  });

  group('FoodCrawlSheet 自適應 Dialog 呈現（B5 / #2）', () {
    testWidgets(
      'expanded（1280）：以 640 寬無拖曳把手 Dialog 開啟，外開失敗時 SnackBar 顯示在 Dialog 內',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open_crawl_btn'),
                  onPressed: () => FoodCrawlSheet.show(
                    context,
                    restaurants: const [_Data.r1],
                    selectedDate: _Data.date,
                    startTime: _Data.startTime,
                    bloc: mockBloc,
                    onLaunchUri: (_) async => false,
                  ),
                  child: const Text('Open Crawl'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_crawl_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);

        final dialogMaterial = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Material),
        );
        expect(tester.getSize(dialogMaterial.first).width, 640.0);

        // 無 36×4 拖曳把手
        final handleFinder = find.descendant(
          of: find.byType(FoodCrawlSheet),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 36 &&
                w.constraints?.maxHeight == 4,
          ),
        );
        expect(handleFinder, findsNothing);

        await tester.tap(find.text(S.current.food_crawl_open_maps_btn));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(SnackBar),
          ),
          findsOneWidget,
        );
        expect(find.text(S.current.food_crawl_launch_failed), findsOneWidget);
      },
    );

    testWidgets(
      'expanded（1280）：點站點 push 詳情並於 pop(true) 與 pop(null) 返回時觸發 onFavorChanged',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        int favorChangedCount = 0;
        bool? nextPopValue = true;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            routes: {
              RestaurantDetailPage.routeName: (routeContext) => Scaffold(
                body: ElevatedButton(
                  key: const Key('pop_detail_stub_btn'),
                  onPressed: () => Navigator.of(routeContext).pop(nextPopValue),
                  child: const Text('Pop Detail'),
                ),
              ),
            },
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open_crawl_btn'),
                  onPressed: () => FoodCrawlSheet.show(
                    context,
                    restaurants: const [_Data.r1],
                    selectedDate: _Data.date,
                    startTime: _Data.startTime,
                    bloc: mockBloc,
                    onFavorChanged: () => favorChangedCount++,
                  ),
                  child: const Text('Open Crawl'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_crawl_btn')));
        await tester.pumpAndSettle();

        // 1. pop(true)
        await tester.tap(find.text('晨光早午餐'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pop_detail_stub_btn')));
        await tester.pumpAndSettle();
        expect(favorChangedCount, 1);

        // 2. pop(null)
        nextPopValue = null;
        await tester.tap(find.text('晨光早午餐'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pop_detail_stub_btn')));
        await tester.pumpAndSettle();
        expect(favorChangedCount, 2);

        verify(
          () => mockBloc.add(
            const SyncFoodCrawlStopFavorEvent(
              restaurantId: 'biz-1',
              knownFavor: false,
            ),
          ),
        ).called(1);
        verify(
          () => mockBloc.add(
            const SyncFoodCrawlStopFavorEvent(restaurantId: 'biz-1'),
          ),
        ).called(1);
      },
    );

    testWidgets('compact（390）維持 BottomSheet 與拖曳把手', (tester) async {
      setWindowSize(tester, kCompactWindow);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: const Key('open_crawl_btn'),
                onPressed: () => FoodCrawlSheet.show(
                  context,
                  restaurants: const [_Data.r1],
                  selectedDate: _Data.date,
                  startTime: _Data.startTime,
                  bloc: mockBloc,
                ),
                child: const Text('Open Crawl'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_crawl_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);

      final handleFinder = find.descendant(
        of: find.byType(FoodCrawlSheet),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.constraints?.maxWidth == 36 &&
              w.constraints?.maxHeight == 4,
        ),
      );
      expect(handleFinder, findsOneWidget);
    });
  });
}
