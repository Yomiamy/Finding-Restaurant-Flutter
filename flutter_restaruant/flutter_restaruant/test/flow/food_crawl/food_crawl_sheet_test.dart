import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/food_crawl/food_crawl_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/restaurant_detail_page.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFoodCrawlBloc extends MockBloc<FoodCrawlEvent, FoodCrawlState>
    implements FoodCrawlBloc {}

class _Data {
  static final DateTime date = DateTime(2026, 11, 28);
  static const String startTime = '11:00';

  static const RestaurantEntity r1 = RestaurantEntity(
    id: 'biz-1',
    name: '晨光早午餐',
    rating: 4.5,
    categories: [RestaurantCategoryEntity(title: '早午餐')],
    location: RestaurantLocationEntity(address1: '台北市大安區忠孝東路1號'),
    coordinates: RestaurantCoordinatesEntity(
      latitude: 25.0418,
      longitude: 121.5435,
    ),
    favor: true,
  );

  static const RestaurantEntity r2 = RestaurantEntity(
    id: 'biz-2',
    name: '巷口手沖咖啡',
    rating: 4.8,
    categories: [RestaurantCategoryEntity(title: '咖啡館')],
    location: RestaurantLocationEntity(address1: '台北市大安區敦化南路20號'),
    coordinates: RestaurantCoordinatesEntity(
      latitude: 25.0442,
      longitude: 121.5489,
    ),
  );

  static const FoodCrawlItineraryEntity itinerary = FoodCrawlItineraryEntity(
    title: '大安區午後巡禮',
    summary: '早午餐接手沖咖啡的順路路線',
    stops: [
      FoodCrawlStopEntity(
        restaurantId: 'biz-1',
        startTime: '11:00',
        endTime: '12:30',
        reason: '適合開啟一天活力',
        recommendedOrder: '松露炒蛋',
        transitToNext: FoodCrawlTransitEntity(
          mode: FoodCrawlTransitMode.walk,
          durationMinutes: 8,
          distanceLabel: '約 550m',
          note: '步行約 8 分鐘',
        ),
      ),
      FoodCrawlStopEntity(
        restaurantId: 'biz-2',
        startTime: '12:45',
        endTime: '14:15',
        reason: '午後悠閒喝咖啡',
        recommendedOrder: '耶加雪菲手沖',
        hoursWarning: '建議出發前確認營業',
      ),
    ],
    tips: ['週末建議提早訂位'],
  );

  static final FoodCrawlSuccess successState = FoodCrawlSuccess(
    itinerary: itinerary,
    selectedDate: date,
    restaurantsById: const {'biz-1': r1, 'biz-2': r2},
  );
}

void main() {
  late _MockFoodCrawlBloc mockBloc;

  setUpAll(() {
    registerFallbackValue(
      GenerateFoodCrawlEvent(
        restaurants: const [_Data.r1, _Data.r2],
        date: _Data.date,
        startTime: _Data.startTime,
      ),
    );
    registerFallbackValue(const RetryFoodCrawlEvent());
  });

  setUp(() {
    mockBloc = _MockFoodCrawlBloc();
  });

  Widget buildApp(Widget home, {RouteFactory? onGenerateRoute}) {
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      onGenerateRoute: onGenerateRoute,
      home: home,
    );
  }

  group('FoodCrawlSheet Widget Tests', () {
    testWidgets('Initial 狀態渲染骨架屏並自動派發 GenerateFoodCrawlEvent', (tester) async {
      when(() => mockBloc.state).thenReturn(const FoodCrawlInitial());

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: FoodCrawlSheet(
              restaurants: const [_Data.r1, _Data.r2],
              selectedDate: _Data.date,
              startTime: _Data.startTime,
              bloc: mockBloc,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(FoodCrawlSkeleton), findsOneWidget);
      verify(
        () => mockBloc.add(
          GenerateFoodCrawlEvent(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        ),
      ).called(1);
    });

    testWidgets('Loading 狀態渲染 FoodCrawlSkeleton 與提示文案，不重複觸發生成事件', (
      tester,
    ) async {
      when(() => mockBloc.state).thenReturn(const FoodCrawlLoading());

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: FoodCrawlSheet(
              restaurants: const [_Data.r1, _Data.r2],
              selectedDate: _Data.date,
              startTime: _Data.startTime,
              bloc: mockBloc,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(FoodCrawlSkeleton), findsOneWidget);
      expect(find.text(S.current.food_crawl_loading_hint), findsOneWidget);
      verifyNever(() => mockBloc.add(any()));
    });

    testWidgets('Success 狀態完整渲染日期、各站時間、推薦品項、警示與站間交通，並支援雙外部匯出回呼', (
      tester,
    ) async {
      when(() => mockBloc.state).thenReturn(_Data.successState);
      final launchedUris = <Uri>[];

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: FoodCrawlSheet(
              restaurants: const [_Data.r1, _Data.r2],
              selectedDate: _Data.date,
              startTime: _Data.startTime,
              bloc: mockBloc,
              onLaunchUri: (uri) async {
                launchedUris.add(uri);
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('大安區午後巡禮'), findsOneWidget);
      expect(find.text('2026/11/28'), findsOneWidget);
      expect(find.text('早午餐接手沖咖啡的順路路線'), findsOneWidget);
      expect(find.text('週末建議提早訂位'), findsOneWidget);
      expect(find.text('11:00 - 12:30'), findsOneWidget);
      expect(find.text('晨光早午餐'), findsOneWidget);
      expect(
        find.text('${S.current.food_crawl_recommended_prefix}松露炒蛋'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.directions_walk), findsOneWidget);
      expect(find.textContaining('步行約 8 分鐘'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('巷口手沖咖啡'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('12:45 - 14:15'), findsOneWidget);
      expect(find.text('巷口手沖咖啡'), findsOneWidget);
      expect(find.text('建議出發前確認營業'), findsOneWidget);

      await tester.tap(find.text(S.current.food_crawl_open_maps_btn));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.food_crawl_add_calendar_btn));
      await tester.pumpAndSettle();

      expect(launchedUris, hasLength(2));
      expect(launchedUris[0].host, 'www.google.com');
      expect(launchedUris[0].path, '/maps/dir/');
      expect(launchedUris[1].host, 'calendar.google.com');
      expect(launchedUris[1].path, '/calendar/render');
    });

    testWidgets(
      '點擊站點導航至 RestaurantDetailPage，逐次驗證回返 null 與 true 觸發刷新、false 不觸發',
      (tester) async {
        when(() => mockBloc.state).thenReturn(_Data.successState);
        final receivedEntities = <RestaurantEntity>[];
        final popValues = <bool?>[null, true, false];
        const expectedCounts = <int>[1, 2, 2];
        var popIndex = 0;
        var favorRefreshCount = 0;

        await tester.pumpWidget(
          buildApp(
            Scaffold(
              body: FoodCrawlSheet(
                restaurants: const [_Data.r1, _Data.r2],
                selectedDate: _Data.date,
                startTime: _Data.startTime,
                bloc: mockBloc,
                onFavorChanged: () => favorRefreshCount++,
              ),
            ),
            onGenerateRoute: (settings) {
              if (settings.name == RestaurantDetailPage.routeName) {
                final tuple =
                    settings.arguments as Tuple2<RestaurantEntity, dynamic>;
                receivedEntities.add(tuple.item1);
                final popResult = popValues[popIndex++];
                return MaterialPageRoute<bool?>(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(context).pop(popResult),
                      child: const Text('PopDetail'),
                    ),
                  ),
                );
              }
              return null;
            },
          ),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < popValues.length; i++) {
          await tester.tap(find.text('晨光早午餐'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('PopDetail'));
          await tester.pumpAndSettle();
          expect(favorRefreshCount, expectedCounts[i]);
        }

        expect(receivedEntities, hasLength(3));
        expect(receivedEntities[0].favor, isTrue);
        // 第 1 次返回 null（不強制翻轉本地覆寫），第 2 次進入仍為 true 並返回 true（觸發翻轉）
        expect(receivedEntities[1].favor, isTrue);
        // 第 3 次重進同一站點應帶入更新後的 favor: false，避免傳入過期快照
        expect(receivedEntities[2].favor, isFalse);
      },
    );

    testWidgets(
      '經由 FoodCrawlSheet.show 開啟：點位不足、啟動回傳 false 與拋出 Exception 皆於 Sheet 內顯示 SnackBar',
      (tester) async {
        final partialState = FoodCrawlSuccess(
          itinerary: _Data.itinerary,
          selectedDate: _Data.date,
          restaurantsById: const {'biz-1': _Data.r1},
        );
        when(() => mockBloc.state).thenReturn(partialState);
        var launchAttempt = 0;

        await tester.pumpWidget(
          buildApp(
            Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => FoodCrawlSheet.show(
                    context,
                    restaurants: const [_Data.r1, _Data.r2],
                    selectedDate: _Data.date,
                    startTime: _Data.startTime,
                    bloc: mockBloc,
                    onLaunchUri: (_) async {
                      launchAttempt++;
                      if (launchAttempt == 1) {
                        return false;
                      }
                      throw Exception('platform launcher error');
                    },
                  ),
                  child: const Text('OpenSheet'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OpenSheet'));
        await tester.pumpAndSettle();

        // 1. Maps URI 為 null -> 顯示啟動失敗 SnackBar
        await tester.tap(find.text(S.current.food_crawl_open_maps_btn));
        await tester.pumpAndSettle();
        expect(find.text(S.current.food_crawl_launch_failed), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(FoodCrawlSheet),
            matching: find.byType(SnackBar),
          ),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // 2. Calendar 啟動回傳 false -> 顯示啟動失敗 SnackBar
        await tester.tap(find.text(S.current.food_crawl_add_calendar_btn));
        await tester.pumpAndSettle();
        expect(find.text(S.current.food_crawl_launch_failed), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // 3. Calendar 啟動拋出 Exception -> 安全降級顯示 SnackBar 不崩潰
        await tester.tap(find.text(S.current.food_crawl_add_calendar_btn));
        await tester.pumpAndSettle();
        expect(find.text(S.current.food_crawl_launch_failed), findsOneWidget);
      },
    );

    testWidgets('Failure 狀態顯示在地化提示（非原始例外）並依 canRetry 切換重試按鈕', (tester) async {
      when(() => mockBloc.state).thenReturn(
        const FoodCrawlFailure(
          errorMessage: 'Exception: secret internal stack',
          canRetry: true,
        ),
      );

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: FoodCrawlSheet(
              restaurants: const [_Data.r1, _Data.r2],
              selectedDate: _Data.date,
              startTime: _Data.startTime,
              bloc: mockBloc,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(S.current.food_crawl_failed_hint), findsOneWidget);
      expect(find.textContaining('secret internal stack'), findsNothing);
      expect(find.text(S.current.food_crawl_retry_btn), findsOneWidget);

      await tester.tap(find.text(S.current.food_crawl_retry_btn));
      verify(() => mockBloc.add(const RetryFoodCrawlEvent())).called(1);

      // canRetry == false 時隱藏重試按鈕（同時驗證 didUpdateWidget 切換 bloc）
      final nonRetryBloc = _MockFoodCrawlBloc();
      when(() => nonRetryBloc.state).thenReturn(
        const FoodCrawlFailure(errorMessage: 'invalid count', canRetry: false),
      );
      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: FoodCrawlSheet(
              restaurants: const [_Data.r1],
              selectedDate: _Data.date,
              startTime: _Data.startTime,
              bloc: nonRetryBloc,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(S.current.food_crawl_retry_btn), findsNothing);
    });
  });
}
