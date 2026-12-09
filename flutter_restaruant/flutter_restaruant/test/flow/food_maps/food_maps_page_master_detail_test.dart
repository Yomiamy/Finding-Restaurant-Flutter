import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show appRootBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_root.dart';
import '../../helpers/window_size.dart';

class _MockFoodMapRepository extends Mock implements FoodMapRepository {}

class _CountingNavigatorObserver extends NavigatorObserver {
  int pushCount = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      pushCount++;
    }
    super.didPush(route, previousRoute);
  }
}

class _Data {
  static const shop = RestaurantEntity(id: 'r1', name: '隱家拉麵', rating: 4.6);

  static const mapA = FoodMapEntity(
    id: 'map-a',
    title: '拉麵地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'AAAA1111',
    memberUids: ['u1'],
    memberNames: {'u1': 'Alice'},
    itemCount: 3,
    createdAtMs: 100,
    updatedAtMs: 100,
  );

  static const mapB = FoodMapEntity(
    id: 'map-b',
    title: '咖啡地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'BBBB2222',
    memberUids: ['u1'],
    memberNames: {'u1': 'Alice'},
    itemCount: 1,
    createdAtMs: 200,
    updatedAtMs: 200,
  );

  static const item1 = FoodMapItemEntity(
    restaurantId: 'r1',
    restaurant: shop,
    addedByUid: 'u1',
    addedByName: 'Alice',
    note: '必吃',
    addedAtMs: 300,
    votes: {},
  );

  static List<FoodMapEntity> manyMaps() => [
    mapA,
    ...List.generate(
      12,
      (i) => FoodMapEntity(
        id: 'map-extra-$i',
        title: '美食地圖 #$i',
        description: '',
        ownerUid: 'u1',
        ownerName: 'Alice',
        inviteCode: 'CODE000$i',
        memberUids: const ['u1'],
        memberNames: const {'u1': 'Alice'},
        itemCount: 1,
        createdAtMs: 300 + i,
        updatedAtMs: 300 + i,
      ),
    ),
  ];
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockFoodMapRepository mockRepo;

  setUp(() async {
    await GetIt.I.reset();
    mockRepo = _MockFoodMapRepository();
    GetIt.I.registerSingleton<FoodMapRepository>(mockRepo);

    when(() => mockRepo.currentUid).thenReturn('u1');
    when(
      () => mockRepo.fetchMyFoodMaps(),
    ).thenAnswer((_) async => const [_Data.mapA, _Data.mapB]);
    when(
      () => mockRepo.fetchFoodMapDetail('map-a'),
    ).thenAnswer((_) async => (map: _Data.mapA, items: const [_Data.item1]));
    when(
      () => mockRepo.removeRestaurant(mapId: 'map-a', restaurantId: 'r1'),
    ).thenAnswer((_) async {});
    when(
      () => mockRepo.setVote(
        mapId: 'map-a',
        restaurantId: 'r1',
        vote: FoodMapVote.up,
      ),
    ).thenAnswer((_) async {});
    when(() => mockRepo.deleteFoodMap('map-a')).thenAnswer((_) async {});
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Widget buildApp(
    FoodMapsBloc bloc, {
    NavigatorObserver? observer,
    TransitionBuilder? builder,
  }) {
    return MaterialApp(
      builder: builder,
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      navigatorObservers: [if (observer != null) observer],
      routes: {
        FoodMapDetailPage.routeName: (ctx) => Scaffold(
          body: ElevatedButton(
            key: const Key('pop_map_detail_stub'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Pop Map Detail'),
          ),
        ),
        RestaurantDetailPage.routeName: (ctx) => Scaffold(
          body: ElevatedButton(
            key: const Key('pop_rest_detail_stub'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Pop Rest Detail'),
          ),
        ),
      },
      home: BlocProvider<FoodMapsBloc>.value(
        value: bloc,
        child: const FoodMapsPage(),
      ),
    );
  }

  group('FoodMapsPage master-detail（D2-5 / AC-6、AC-10、L2、R-11）', () {
    testWidgets(
      'expanded（1280）：點擊顯示右欄不 push、FAB 限縮在左欄（right ≤ 360）；移除餐廳與匯入（L2）刷新左欄筆數，投票不刷新',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        final observer = _CountingNavigatorObserver();
        final bloc = FoodMapsBloc(
          repository: mockRepo,
          logger: Logger(level: Level.off),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc, observer: observer));
        await tester.pumpAndSettle();

        expect(
          tester.getRect(find.byKey(const Key('food_maps_create_btn'))).right,
          lessThanOrEqualTo(360.0),
        );

        await tester.tap(find.byKey(const Key('food_map_card_map-a')));
        await tester.pumpAndSettle();
        expect(observer.pushCount, 0);
        expect(find.byType(FoodMapDetailPage), findsOneWidget);
        verify(() => mockRepo.fetchMyFoodMaps()).called(1);

        // 1. 投票不觸發 fetchMyFoodMaps
        await tester.tap(find.byKey(const Key('food_map_upvote_r1')));
        await tester.pumpAndSettle();
        verifyNever(() => mockRepo.fetchMyFoodMaps());

        // 2. 匯入後 RefreshFoodMapDetail（itemCount 3 → 5）刷新左欄顯示 5 筆
        final mapWith5 = _Data.mapA.copyWith(itemCount: 5);
        when(
          () => mockRepo.fetchFoodMapDetail('map-a'),
        ).thenAnswer((_) async => (map: mapWith5, items: const [_Data.item1]));
        when(
          () => mockRepo.fetchMyFoodMaps(),
        ).thenAnswer((_) async => [mapWith5, _Data.mapB]);

        final detailBloc = BlocProvider.of<FoodMapDetailBloc>(
          tester.element(find.byType(FoodMapDetailPage)),
        );
        detailBloc.add(const RefreshFoodMapDetail(mapId: 'map-a'));
        await tester.pumpAndSettle();

        verify(() => mockRepo.fetchMyFoodMaps()).called(1);
        expect(find.text(S.current.food_maps_item_count(5)), findsOneWidget);

        // 3. 移除餐廳亦觸發 fetchMyFoodMaps
        await tester.tap(find.byKey(const Key('food_map_remove_r1')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('food_map_confirm_remove_item_btn')),
        );
        await tester.pumpAndSettle();
        verify(() => mockRepo.fetchMyFoodMaps()).called(1);
      },
    );

    testWidgets('右欄往下導覽（AC-6）：點餐廳 push 後返回仍為雙欄、同張地圖不重載且左欄捲動位置不變', (
      tester,
    ) async {
      setWindowSize(tester, kExpandedWindow);
      when(
        () => mockRepo.fetchMyFoodMaps(),
      ).thenAnswer((_) async => _Data.manyMaps());
      final observer = _CountingNavigatorObserver();
      final bloc = FoodMapsBloc(
        repository: mockRepo,
        logger: Logger(level: Level.off),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc, observer: observer));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('food_map_card_map-a')));
      await tester.pumpAndSettle();
      verify(() => mockRepo.fetchFoodMapDetail('map-a')).called(1);

      // 先捲動左欄
      final masterScroll = find
          .descendant(
            of: find.byType(RefreshIndicator).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(masterScroll, const Offset(0, -180));
      await tester.pumpAndSettle();
      final pixelsBefore = tester
          .state<ScrollableState>(masterScroll)
          .position
          .pixels;
      expect(pixelsBefore, greaterThan(0));

      // 點右欄餐廳 → push 1 次
      await tester.tap(find.byKey(const Key('food_map_item_card_r1')));
      await tester.pumpAndSettle();
      expect(observer.pushCount, 1);
      expect(find.byKey(const Key('pop_rest_detail_stub')), findsOneWidget);

      // pop 返回後仍維持同張地圖且無額外 fetchFoodMapDetail
      await tester.tap(find.byKey(const Key('pop_rest_detail_stub')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('food_map_detail_map-a')),
        findsOneWidget,
      );
      verifyNever(() => mockRepo.fetchFoodMapDetail('map-a'));
      expect(
        tester.state<ScrollableState>(masterScroll).position.pixels,
        pixelsBefore,
      );
    });

    testWidgets('刪除正在顯示的地圖後右欄回到佔位，且 feedback SnackBar 只出現 1 條全寬（AC-10、R-11）', (
      tester,
    ) async {
      await withAppRootHandlers(() async {
        setWindowSize(tester, kExpandedWindow);
        final bloc = FoodMapsBloc(
          repository: mockRepo,
          logger: Logger(level: Level.off),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc, builder: appRootBuilder));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('food_map_card_map-a')));
        await tester.pumpAndSettle();
        expect(find.byType(FoodMapDetailPage), findsOneWidget);

        // 左欄刪除 map-a
        await tester.tap(find.byKey(const Key('food_map_action_map-a')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('food_maps_confirm_delete_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(FoodMapDetailPage), findsNothing);
        expect(find.text(S.current.master_detail_placeholder), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(tester.getSize(find.byType(SnackBar)).width, 1280.0);
      });
    });

    testWidgets('跨斷點：1280→390→1280 恢復選取；390 下刪除後再拉回 1280 顯示佔位', (tester) async {
      setWindowSize(tester, kExpandedWindow);
      final bloc = FoodMapsBloc(
        repository: mockRepo,
        logger: Logger(level: Level.off),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('food_map_card_map-a')));
      await tester.pumpAndSettle();
      expect(find.byType(FoodMapDetailPage), findsOneWidget);

      // 縮 390 再拉回 1280 → 恢復選取
      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      expect(find.byType(FoodMapDetailPage), findsNothing);

      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.byType(FoodMapDetailPage), findsOneWidget);

      // 縮 390 並刪除 map-a → 再拉回 1280 應顯示佔位
      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('food_map_action_map-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('food_maps_confirm_delete_btn')));
      await tester.pumpAndSettle();

      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.byType(FoodMapDetailPage), findsNothing);
      expect(find.text(S.current.master_detail_placeholder), findsOneWidget);
    });

    testWidgets('compact（390）：點擊 push 路由，返回後送出 RefreshFoodMaps', (
      tester,
    ) async {
      setWindowSize(tester, kCompactWindow);
      final bloc = FoodMapsBloc(
        repository: mockRepo,
        logger: Logger(level: Level.off),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(buildApp(bloc));
      await tester.pumpAndSettle();
      verify(() => mockRepo.fetchMyFoodMaps()).called(1);

      await tester.tap(find.byKey(const Key('food_map_card_map-a')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pop_map_detail_stub')), findsOneWidget);

      await tester.tap(find.byKey(const Key('pop_map_detail_stub')));
      await tester.pumpAndSettle();
      verify(() => mockRepo.fetchMyFoodMaps()).called(1);
    });
  });
}
