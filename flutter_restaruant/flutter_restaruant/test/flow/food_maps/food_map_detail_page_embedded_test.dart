import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

class _MockFoodMapRepository extends Mock implements FoodMapRepository {}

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
    note: '超推',
    addedAtMs: 300,
    votes: {},
  );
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
      () => mockRepo.fetchFoodMapDetail('map-a'),
    ).thenAnswer((_) async => (map: _Data.mapA, items: const [_Data.item1]));
    when(() => mockRepo.fetchFoodMapDetail('map-b')).thenAnswer(
      (_) async => (map: _Data.mapB, items: const <FoodMapItemEntity>[]),
    );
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
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  group('FoodMapDetailPage.embedded（D1-3 / AC-6、AC-10）', () {
    testWidgets('宿主 route arguments 為 null 時仍載入指定地圖且不顯示返回鍵', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                key: const Key('push_host'),
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          FoodMapDetailPage.embedded(map: _Data.mapA),
                    ),
                  );
                },
                child: const Text('Push Host'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('push_host')));
      await tester.pumpAndSettle();

      expect(find.text(_Data.mapA.title), findsOneWidget);
      expect(find.text(_Data.shop.name!), findsOneWidget);
      expect(
        find.text(foodMapErrorMessage(FoodMapErrorCode.mapNotFound)),
        findsNothing,
      );
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('移除餐廳成功與 RefreshFoodMapDetail 筆數變更（L2）會呼叫 onChanged', (
      tester,
    ) async {
      int changedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: FoodMapDetailPage.embedded(
            map: _Data.mapA,
            onChanged: () => changedCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(changedCount, 0);

      // 1. 移除餐廳 → itemCount 改變，觸發 onChanged 1 次
      await tester.tap(find.byKey(const Key('food_map_remove_r1')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('food_map_confirm_remove_item_btn')),
      );
      await tester.pumpAndSettle();
      expect(changedCount, 1);

      // 2. 匯入後 RefreshFoodMapDetail 回傳 itemCount = 5 → 觸發 onChanged 第 2 次
      when(() => mockRepo.fetchFoodMapDetail('map-a')).thenAnswer(
        (_) async => (
          map: _Data.mapA.copyWith(itemCount: 5),
          items: const [_Data.item1],
        ),
      );
      final bloc = BlocProvider.of<FoodMapDetailBloc>(
        tester.element(find.byType(FoodMapDetailPage)),
      );
      bloc.add(const RefreshFoodMapDetail(mapId: 'map-a'));
      await tester.pumpAndSettle();
      expect(changedCount, 2);
    });

    testWidgets('投票成功與重整但 map 內容未變時不呼叫 onChanged', (tester) async {
      int changedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: FoodMapDetailPage.embedded(
            map: _Data.mapA,
            onChanged: () => changedCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 投票只改 items，不改 map
      await tester.tap(find.byKey(const Key('food_map_upvote_r1')));
      await tester.pumpAndSettle();
      expect(changedCount, 0);

      // 下拉重整回傳相同 map，不觸發 onChanged
      final bloc = BlocProvider.of<FoodMapDetailBloc>(
        tester.element(find.byType(FoodMapDetailPage)),
      );
      bloc.add(const RefreshFoodMapDetail(mapId: 'map-a'));
      await tester.pumpAndSettle();
      expect(changedCount, 0);
    });

    testWidgets('換地圖時關閉舊 FoodMapDetailBloc 並載入新地圖', (tester) async {
      late StateSetter setHostState;
      FoodMapEntity current = _Data.mapA;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return FoodMapDetailPage.embedded(map: current);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final firstBloc = BlocProvider.of<FoodMapDetailBloc>(
        tester.element(find.byType(FoodMapDetailPage)),
      );
      expect(firstBloc.isClosed, isFalse);

      setHostState(() => current = _Data.mapB);
      await tester.pumpAndSettle();

      expect(firstBloc.isClosed, isTrue);
      verify(() => mockRepo.fetchFoodMapDetail('map-b')).called(1);
      expect(find.text(_Data.mapB.title), findsOneWidget);
    });

    testWidgets('初始載入回傳與傳入不同的 map（例如協作者新增餐廳）時呼叫 onChanged', (tester) async {
      int changedCount = 0;
      final updatedMapA = _Data.mapA.copyWith(itemCount: 4);
      when(
        () => mockRepo.fetchFoodMapDetail('map-a'),
      ).thenAnswer((_) async => (map: updatedMapA, items: const [_Data.item1]));

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: FoodMapDetailPage.embedded(
            map: _Data.mapA,
            onChanged: () => changedCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(changedCount, 1);
    });
  });
}
