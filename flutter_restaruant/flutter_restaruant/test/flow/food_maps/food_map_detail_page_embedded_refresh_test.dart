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
  static const mapA = FoodMapEntity(
    id: 'map-a',
    title: '拉麵地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'AAAA1111',
    memberUids: ['u1'],
    memberNames: {'u1': 'Alice'},
    itemCount: 1,
    createdAtMs: 100,
    updatedAtMs: 100,
  );

  static const shop1 = RestaurantEntity(id: 'r1', name: '隱家拉麵');
  static const shop2 = RestaurantEntity(id: 'r2', name: '新開拉麵');

  static FoodMapItemEntity itemOf(RestaurantEntity shop) => FoodMapItemEntity(
    restaurantId: shop.id!,
    restaurant: shop,
    addedByUid: 'u1',
    addedByName: 'Alice',
    note: '',
    addedAtMs: 300,
    votes: const {},
  );
}

void main() {
  late _MockFoodMapRepository mockRepo;
  late FoodMapEntity hostMap;
  late StateSetter setHostState;

  setUp(() async {
    await GetIt.I.reset();
    mockRepo = _MockFoodMapRepository();
    GetIt.I.registerSingleton<FoodMapRepository>(mockRepo);
    when(() => mockRepo.currentUid).thenReturn('u1');
    when(() => mockRepo.fetchFoodMapDetail('map-a')).thenAnswer(
      (_) async => (map: _Data.mapA, items: [_Data.itemOf(_Data.shop1)]),
    );
    hostMap = _Data.mapA;
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  Future<void> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'TW'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        theme: AppThemeData.materialLight,
        home: StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return FoodMapDetailPage.embedded(map: hostMap);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('FoodMapDetailPage.embedded 同 id 宿主更新', () {
    testWidgets('宿主傳入同 id 但內容改變的 map 時重新載入右欄清單', (tester) async {
      await pumpHost(tester);
      expect(find.text(_Data.shop2.name!), findsNothing);

      final updated = _Data.mapA.copyWith(itemCount: 2, updatedAtMs: 200);
      when(() => mockRepo.fetchFoodMapDetail('map-a')).thenAnswer(
        (_) async => (
          map: updated,
          items: [_Data.itemOf(_Data.shop1), _Data.itemOf(_Data.shop2)],
        ),
      );

      setHostState(() => hostMap = updated);
      await tester.pumpAndSettle();

      expect(find.text(_Data.shop2.name!), findsOneWidget);
      verify(() => mockRepo.fetchFoodMapDetail('map-a')).called(2);
    });

    testWidgets('宿主傳入內容未變的 map 時保持靜默、不重新載入', (tester) async {
      await pumpHost(tester);

      setHostState(() => hostMap = _Data.mapA.copyWith());
      await tester.pumpAndSettle();

      verify(() => mockRepo.fetchFoodMapDetail('map-a')).called(1);
    });

    testWidgets('宿主傳入的 map 與 BLoC 目前已載入的相同時不重複抓取', (tester) async {
      await pumpHost(tester);

      // 自身變更讓 BLoC 先載入新 map，宿主重整左欄後才把同一份 map 傳下來。
      final updated = _Data.mapA.copyWith(itemCount: 2, updatedAtMs: 200);
      when(() => mockRepo.fetchFoodMapDetail('map-a')).thenAnswer(
        (_) async => (map: updated, items: [_Data.itemOf(_Data.shop1)]),
      );
      BlocProvider.of<FoodMapDetailBloc>(
        tester.element(find.byType(FoodMapDetailPage)),
      ).add(const RefreshFoodMapDetail(mapId: 'map-a'));
      await tester.pumpAndSettle();
      verify(() => mockRepo.fetchFoodMapDetail('map-a')).called(2);

      // 宿主仍持有舊 map 而重建時，第一道檢查須擋下，不得重抓。
      setHostState(() {});
      await tester.pumpAndSettle();
      verifyNever(() => mockRepo.fetchFoodMapDetail('map-a'));

      setHostState(() => hostMap = updated);
      await tester.pumpAndSettle();

      verifyNever(() => mockRepo.fetchFoodMapDetail('map-a'));
    });
  });
}
