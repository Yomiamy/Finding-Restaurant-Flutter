import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/app/routes/routes_table.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockReviewSummaryRepository extends Mock
    implements ReviewSummaryRepository {}

class _MockFoodMapRepository extends Mock implements FoodMapRepository {}

class _Data {
  static const restaurant = RestaurantEntity(id: 'rest-1', name: '隱家拉麵');

  static const restaurantDetail = RestaurantDetailEntity(
    id: 'rest-1',
    name: '隱家拉麵',
    rating: 4.5,
    reviewCount: 10,
    hours: [],
  );

  static const emptyReviews = ReviewEntity(total: 0, reviews: []);

  static const foodMap = FoodMapEntity(
    id: 'map-1',
    title: '拉麵地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'ABCD2345',
    memberUids: ['u1'],
    memberNames: {'u1': 'Alice'},
    itemCount: 0,
    createdAtMs: 100,
    updatedAtMs: 100,
  );
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockRestaurantDetailRepository mockDetailRepo;
  late _MockReviewSummaryRepository mockReviewSummaryRepo;
  late _MockFoodMapRepository mockFoodMapRepo;

  setUp(() async {
    await GetIt.I.reset();
    mockDetailRepo = _MockRestaurantDetailRepository();
    mockReviewSummaryRepo = _MockReviewSummaryRepository();
    mockFoodMapRepo = _MockFoodMapRepository();

    GetIt.I.registerSingleton<RestaurantDetailRepository>(mockDetailRepo);
    GetIt.I.registerSingleton<ReviewSummaryRepository>(mockReviewSummaryRepo);
    GetIt.I.registerSingleton<FoodMapRepository>(mockFoodMapRepo);

    when(
      () => mockDetailRepo.fetchYelpRestaurantDetailInfo('rest-1'),
    ).thenAnswer((_) async => _Data.restaurantDetail);
    when(
      () => mockDetailRepo.fetchYelpRestaurantReviewInfo('rest-1'),
    ).thenAnswer((_) async => _Data.emptyReviews);
    when(() => mockFoodMapRepo.currentUid).thenReturn('u1');
    when(() => mockFoodMapRepo.fetchFoodMapDetail('map-1')).thenAnswer(
      (_) async => (map: _Data.foodMap, items: <FoodMapItemEntity>[]),
    );
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  group('詳情 BLoC 共用工廠與 routesTable（D1-1 / R-4）', () {
    test('fromGetIt() 可建立對應的 RestaurantDetailBloc 與 FoodMapDetailBloc', () {
      final detailBloc = RestaurantDetailBloc.fromGetIt();
      final mapDetailBloc = FoodMapDetailBloc.fromGetIt();
      addTearDown(detailBloc.close);
      addTearDown(mapDetailBloc.close);

      expect(detailBloc, isA<RestaurantDetailBloc>());
      expect(mapDetailBloc, isA<FoodMapDetailBloc>());
    });

    testWidgets('routesTable 開啟 RestaurantDetailPage 透過共用工廠觸發詳情載入', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            routes: {
              RestaurantDetailPage.routeName:
                  routesTable[RestaurantDetailPage.routeName]!,
            },
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('push_rest_detail'),
                  onPressed: () => Navigator.of(context).pushNamed(
                    RestaurantDetailPage.routeName,
                    arguments: const Tuple2<RestaurantEntity, dynamic>(
                      _Data.restaurant,
                      null,
                    ),
                  ),
                  child: const Text('Push Detail'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('push_rest_detail')));
        await tester.pumpAndSettle();

        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo('rest-1'),
        ).called(1);
        verify(
          () => mockDetailRepo.fetchYelpRestaurantReviewInfo('rest-1'),
        ).called(1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('routesTable 開啟 FoodMapDetailPage 透過共用工廠觸發地圖詳情載入', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          routes: {
            FoodMapDetailPage.routeName:
                routesTable[FoodMapDetailPage.routeName]!,
          },
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('push_map_detail'),
                onPressed: () => Navigator.of(context).pushNamed(
                  FoodMapDetailPage.routeName,
                  arguments: _Data.foodMap,
                ),
                child: const Text('Push Map'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('push_map_detail')));
      await tester.pumpAndSettle();

      verify(() => mockFoodMapRepo.fetchFoodMapDetail('map-1')).called(1);
    });
  });
}
