import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show appRootBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_root.dart';
import '../../helpers/window_size.dart';

class _MockFoodMapRepository extends Mock implements FoodMapRepository {}

class _MockFavorRepository extends Mock implements FavorRepository {}

class _Data {
  static const RestaurantEntity shop = RestaurantEntity(id: 'r1', name: '隱家拉麵');
  static const RestaurantEntity fav2 = RestaurantEntity(id: 'r2', name: '一蘭拉麵');

  static const FoodMapEntity map = FoodMapEntity(
    id: 'm1',
    title: '拉麵地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'ABCD2345',
    memberUids: ['u1'],
    memberNames: {'u1': 'Alice'},
    itemCount: 1,
    createdAtMs: 100,
    updatedAtMs: 100,
  );

  static const FoodMapItemEntity item = FoodMapItemEntity(
    restaurantId: 'r1',
    restaurant: shop,
    addedByUid: 'u1',
    addedByName: 'Alice',
    note: '',
    addedAtMs: 200,
    votes: {},
  );

  static List<RestaurantEntity> manyFavorites() =>
      List.generate(10, (i) => RestaurantEntity(id: 'fav_$i', name: '最愛餐廳 $i'));
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockFoodMapRepository mockFoodMapRepo;
  late _MockFavorRepository mockFavorRepo;

  setUp(() {
    mockFoodMapRepo = _MockFoodMapRepository();
    mockFavorRepo = _MockFavorRepository();
  });

  group('ImportFavoritesSheet 自適應呈現與回傳契約（B2 / #4）', () {
    for (final (label, windowSize, expectDialog) in const [
      ('expanded 1280', kExpandedWindow, true),
      ('compact 390', kCompactWindow, false),
    ]) {
      testWidgets('$label：匯入成功回傳 true、取消回傳 false、點遮罩回傳 null', (tester) async {
        setWindowSize(tester, windowSize);
        when(
          () => mockFavorRepo.fetchFavorInfos(),
        ).thenAnswer((_) async => const [_Data.shop, _Data.fav2]);
        when(
          () => mockFoodMapRepo.importRestaurants(
            mapId: 'm1',
            restaurants: const [_Data.fav2],
          ),
        ).thenAnswer((_) async => (addedCount: 1, skippedCount: 0));

        bool? result = false;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open_import_btn'),
                  onPressed: () async {
                    final bloc = ImportFavoritesBloc(
                      favorRepository: mockFavorRepo,
                      foodMapRepository: mockFoodMapRepo,
                      logger: Logger(level: Level.off),
                    );
                    result = await ImportFavoritesSheet.show(
                      context,
                      mapId: 'm1',
                      existingRestaurantIds: const {'r1'},
                      bloc: bloc,
                    );
                    await bloc.close();
                  },
                  child: const Text('Import'),
                ),
              ),
            ),
          ),
        );

        // 1. 匯入成功 → true
        await tester.tap(find.byKey(const Key('open_import_btn')));
        await tester.pumpAndSettle();
        expect(
          find.byType(Dialog),
          expectDialog ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(BottomSheet),
          expectDialog ? findsNothing : findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('import_favorite_tile_r2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('import_favorites_submit_btn')));
        await tester.pumpAndSettle();
        expect(result, isTrue);

        // 2. 按右上角關閉 → false
        await tester.tap(find.byKey(const Key('open_import_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(result, isFalse);

        // 3. 點擊遮罩 → null
        result = true;
        await tester.tap(find.byKey(const Key('open_import_btn')));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(result, isNull);
      });
    }

    testWidgets('矮視窗（915×412）加軟鍵盤下清單可捲動且不溢出（R-14）', (tester) async {
      setWindowSize(tester, kShortExpandedWindow);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);

      when(
        () => mockFavorRepo.fetchFavorInfos(),
      ).thenAnswer((_) async => _Data.manyFavorites());

      final bloc = ImportFavoritesBloc(
        favorRepository: mockFavorRepo,
        foodMapRepository: mockFoodMapRepo,
        logger: Logger(level: Level.off),
      );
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
                key: const Key('open_import_btn'),
                onPressed: () => ImportFavoritesSheet.show(
                  context,
                  mapId: 'm1',
                  existingRestaurantIds: const {},
                  bloc: bloc,
                ),
                child: const Text('Import'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_import_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AddToFoodMapSheet 自適應呈現與 SnackBar 流程（B2 / #3）', () {
    testWidgets('expanded（1280）下成功加入後先關閉 Dialog 再顯示單一 SnackBar', (
      tester,
    ) async {
      await withAppRootHandlers(() async {
        setWindowSize(tester, kExpandedWindow);

        when(
          () => mockFoodMapRepo.fetchMyFoodMaps(),
        ).thenAnswer((_) async => const [_Data.map]);
        when(
          () => mockFoodMapRepo.addRestaurant(
            mapId: 'm1',
            restaurant: _Data.shop,
            note: '',
          ),
        ).thenAnswer((_) async => (added: true, item: _Data.item));

        final bloc = AddToFoodMapBloc(
          repository: mockFoodMapRepo,
          logger: Logger(level: Level.off),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            builder: appRootBuilder,
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  key: const Key('open_add_btn'),
                  onPressed: () => AddToFoodMapSheet.show(
                    context,
                    restaurant: _Data.shop,
                    bloc: bloc,
                  ),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_add_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);

        await tester.tap(find.byKey(const Key('add_to_food_map_submit_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.text(S.current.food_maps_added_success('拉麵地圖')),
          findsOneWidget,
        );
      });
    });

    testWidgets('compact（390）維持 BottomSheet；矮視窗（915×412）加鍵盤不溢出', (
      tester,
    ) async {
      when(
        () => mockFoodMapRepo.fetchMyFoodMaps(),
      ).thenAnswer((_) async => const []);

      // 1. compact 390 → BottomSheet
      setWindowSize(tester, kCompactWindow);
      final compactBloc = AddToFoodMapBloc(
        repository: mockFoodMapRepo,
        logger: Logger(level: Level.off),
      );
      addTearDown(compactBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: const Key('open_add_btn'),
                onPressed: () => AddToFoodMapSheet.show(
                  context,
                  restaurant: _Data.shop,
                  bloc: compactBloc,
                ),
                child: const Text('Add'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_add_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);

      Navigator.of(tester.element(find.byType(AddToFoodMapSheet))).pop();
      await tester.pumpAndSettle();

      // 2. short expanded 915×412 + keyboard 200 → Dialog 無 overflow
      setWindowSize(tester, kShortExpandedWindow);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);

      final shortBloc = AddToFoodMapBloc(
        repository: mockFoodMapRepo,
        logger: Logger(level: Level.off),
      );
      addTearDown(shortBloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                key: const Key('open_add_short_btn'),
                onPressed: () => AddToFoodMapSheet.show(
                  context,
                  restaurant: _Data.shop,
                  bloc: shortBloc,
                ),
                child: const Text('AddShort'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_add_short_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
