import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/favor/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/favor/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/restaurant_detail_page.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavorBloc extends MockBloc<FavorEvent, FavorState>
    implements FavorBloc {}

class _Data {
  static RestaurantEntity store(int index) => RestaurantEntity(
    id: 'biz-$index',
    name: '最愛餐廳 $index',
    rating: 4.5,
    reviewCount: 20,
    price: r'$$',
    categories: const [RestaurantCategoryEntity(title: '美食')],
    location: RestaurantLocationEntity(address1: '台北市大安區 $index 號'),
    favor: true,
  );

  static final List<RestaurantEntity> fiveStores = List.generate(
    5,
    (i) => store(i + 1),
  );
}

void main() {
  late _MockFavorBloc mockFavorBloc;

  setUpAll(() {
    registerFallbackValue(const FetchFavorInfoEvent());
  });

  setUp(() {
    mockFavorBloc = _MockFavorBloc();
    when(() => mockFavorBloc.isClosed).thenReturn(false);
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
      home: BlocProvider<FavorBloc>.value(value: mockFavorBloc, child: home),
    );
  }

  group('FavorPage AI 美食巡禮入口與多選模式 Widget Tests', () {
    testWidgets('一般模式點擊項目正常跳轉 RestaurantDetailPage（零回歸）', (tester) async {
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: _Data.fiveStores.take(2).toList()));
      final visited = <RestaurantEntity>[];

      await tester.pumpWidget(
        buildApp(
          const FavorPage(),
          onGenerateRoute: (settings) {
            if (settings.name == RestaurantDetailPage.routeName) {
              final args =
                  settings.arguments as Tuple2<RestaurantEntity, dynamic>;
              visited.add(args.item1);
              return MaterialPageRoute<bool?>(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('BackToFavor'),
                  ),
                ),
              );
            }
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('最愛餐廳 1'));
      await tester.pumpAndSettle();

      expect(visited, [_Data.fiveStores.first]);
      await tester.tap(find.text('BackToFavor'));
      await tester.pumpAndSettle();
      // initState 1 次 + 返回後刷新 1 次
      verify(() => mockFavorBloc.add(const FetchFavorInfoEvent())).called(2);
    });

    testWidgets('收藏僅 1 家時點擊入口顯示提示 SnackBar 且不進入多選模式', (tester) async {
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: [_Data.store(1)]));

      await tester.pumpWidget(buildApp(const FavorPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();

      expect(find.text(S.current.food_crawl_min_favors_hint), findsOneWidget);
      expect(find.byType(FavorCrawlBottomBar), findsNothing);
    });

    testWidgets('進入多選模式：1 間停用按鈕、2~4 間啟用、第 5 間攔截提示、取消後還原跳轉', (tester) async {
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: _Data.fiveStores));
      var detailOpened = false;

      await tester.pumpWidget(
        buildApp(
          const FavorPage(),
          onGenerateRoute: (settings) {
            if (settings.name == RestaurantDetailPage.routeName) {
              detailOpened = true;
              return MaterialPageRoute<bool?>(
                builder: (_) => const Scaffold(body: Text('Detail')),
              );
            }
            return null;
          },
        ),
      );
      await tester.pumpAndSettle();

      // 進入多選
      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_selection_title(0)),
        findsOneWidget,
      );
      expect(find.byType(FavorCrawlBottomBar), findsOneWidget);
      expect(
        find.text(S.current.food_crawl_select_at_least_two),
        findsOneWidget,
      );

      // 勾選第 1 間 -> 仍停用且顯示「請至少選擇 2 間餐廳」
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_selection_title(1)),
        findsOneWidget,
      );
      expect(
        find.text(S.current.food_crawl_select_at_least_two),
        findsOneWidget,
      );
      final disabledBtn = tester.widget<FilledButton>(
        find.bySubtype<FilledButton>(),
      );
      expect(disabledBtn.onPressed, isNull);
      expect(detailOpened, isFalse);

      // 勾選第 2~4 間 -> 啟用並顯示「生成巡禮行程」
      await tester.tap(find.text('最愛餐廳 2'));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_selection_title(2)),
        findsOneWidget,
      );
      expect(find.text(S.current.food_crawl_generate_btn), findsOneWidget);
      final enabledBtn = tester.widget<FilledButton>(
        find.bySubtype<FilledButton>(),
      );
      expect(enabledBtn.onPressed, isNotNull);

      await tester.tap(find.text('最愛餐廳 3'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('最愛餐廳 4'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('最愛餐廳 4'));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_selection_title(4)),
        findsOneWidget,
      );

      // 嘗試勾選第 5 間 -> 攔截並顯示上限提示，維持 4 間
      await tester.scrollUntilVisible(
        find.text('最愛餐廳 5'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('最愛餐廳 5'));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_max_selection_hint),
        findsOneWidget,
      );
      expect(
        find.text(S.current.food_crawl_selection_title(4)),
        findsOneWidget,
      );

      // 點擊取消退出多選並還原點擊跳轉行為
      await tester.tap(find.byTooltip(S.current.cancel));
      await tester.pumpAndSettle();
      expect(find.byType(FavorCrawlBottomBar), findsNothing);
      expect(find.text(S.current.favorite_stores), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.pumpAndSettle();
      expect(detailOpened, isTrue);
    });

    testWidgets('多選模式下 PopScope 系統返回鍵優先退出多選而不 pop FavorPage', (tester) async {
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: _Data.fiveStores.take(3).toList()));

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
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BlocProvider<FavorBloc>.value(
                        value: mockFavorBloc,
                        child: const FavorPage(),
                      ),
                    ),
                  );
                },
                child: const Text('PushFavor'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('PushFavor'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.pumpAndSettle();
      expect(find.byType(FavorCrawlBottomBar), findsOneWidget);

      // 模擬系統返回鍵
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // 仍停留在 FavorPage，但已退出多選模式
      expect(find.byType(FavorPage), findsOneWidget);
      expect(find.byType(FavorCrawlBottomBar), findsNothing);
      expect(find.text(S.current.favorite_stores), findsOneWidget);
    });

    testWidgets('多選期間最愛清單刷新後有效筆數降為 < 2 時自動退出多選模式', (tester) async {
      final controller = StreamController<FavorState>.broadcast();
      final initialState = Success(
        favorInfos: _Data.fiveStores.take(3).toList(),
      );
      whenListen(mockFavorBloc, controller.stream, initialState: initialState);

      await tester.pumpWidget(buildApp(const FavorPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.pumpAndSettle();
      expect(find.byType(FavorCrawlBottomBar), findsOneWidget);

      // 刷新後只剩 1 間
      controller.add(Success(favorInfos: [_Data.store(1)]));
      await tester.pumpAndSettle();

      expect(find.byType(FavorCrawlBottomBar), findsNothing);
      expect(find.text(S.current.favorite_stores), findsOneWidget);

      await controller.close();
    });

    testWidgets('點擊生成巡禮行程正確帶入所選 2 間餐廳、日期、起始時間與刷新回呼', (tester) async {
      final duplicatedList = [
        _Data.store(1),
        _Data.store(1),
        _Data.store(2),
        _Data.store(3),
      ];
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: duplicatedList));

      List<RestaurantEntity>? capturedRestaurants;
      DateTime? capturedDate;
      String? capturedStartTime;
      VoidCallback? capturedOnFavorChanged;

      await tester.pumpWidget(
        buildApp(
          FavorPage(
            onOpenFoodCrawl:
                ({
                  required context,
                  required restaurants,
                  required date,
                  required startTime,
                  required onFavorChanged,
                }) {
                  capturedRestaurants = restaurants;
                  capturedDate = date;
                  capturedStartTime = startTime;
                  capturedOnFavorChanged = onFavorChanged;
                },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();

      await tester.tap(find.text('最愛餐廳 1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('最愛餐廳 2'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(S.current.food_crawl_generate_btn));
      await tester.pumpAndSettle();

      final restaurants = capturedRestaurants;
      expect(restaurants, isNotNull);
      expect(restaurants?.map((r) => r.id).toList(), ['biz-1', 'biz-2']);
      expect(capturedDate, DateUtils.dateOnly(DateTime.now()));
      expect(capturedStartTime, '11:00');
      expect(capturedOnFavorChanged, isNotNull);

      // 觸發 onFavorChanged 會重新派發 FetchFavorInfoEvent
      capturedOnFavorChanged?.call();
      verify(() => mockFavorBloc.add(const FetchFavorInfoEvent())).called(2);
    });

    testWidgets('刷新後部分已選店家被移除但總有效數仍 ≥ 2 時保留多選模式並同步剪除失效選取', (tester) async {
      final controller = StreamController<FavorState>.broadcast();
      whenListen(
        mockFavorBloc,
        controller.stream,
        initialState: Success(favorInfos: _Data.fiveStores.take(3).toList()),
      );

      await tester.pumpWidget(buildApp(const FavorPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.tap(find.text('最愛餐廳 2'));
      await tester.pumpAndSettle();
      expect(
        find.text(S.current.food_crawl_selection_title(2)),
        findsOneWidget,
      );

      // 刷新後 biz-1 被移除，剩 biz-2 與 biz-3（有效數仍為 2）
      controller.add(Success(favorInfos: [_Data.store(2), _Data.store(3)]));
      await tester.pumpAndSettle();

      expect(find.byType(FavorCrawlBottomBar), findsOneWidget);
      expect(
        find.text(S.current.food_crawl_selection_title(1)),
        findsOneWidget,
      );
      expect(
        find.text(S.current.food_crawl_select_at_least_two),
        findsOneWidget,
      );

      await controller.close();
    });

    testWidgets('多選項目向無障礙服務公開 selected 與 enabled 語意狀態', (tester) async {
      final stores = [
        _Data.store(1),
        _Data.store(2),
        const RestaurantEntity(id: '  ', name: '無效 ID 餐廳', favor: true),
      ];
      when(() => mockFavorBloc.state).thenReturn(Success(favorInfos: stores));

      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(buildApp(const FavorPage()));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
        await tester.pumpAndSettle();

        final row1Finder = find.ancestor(
          of: find.text('最愛餐廳 1'),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.selected != null,
          ),
        );
        final invalidRowFinder = find.ancestor(
          of: find.text('無效 ID 餐廳'),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.selected != null,
          ),
        );

        expect(
          tester.widget<Semantics>(row1Finder).properties.selected,
          isFalse,
        );
        expect(tester.widget<Semantics>(row1Finder).properties.enabled, isTrue);
        expect(
          tester.widget<Semantics>(invalidRowFinder).properties.selected,
          isFalse,
        );
        expect(
          tester.widget<Semantics>(invalidRowFinder).properties.enabled,
          isFalse,
        );

        await tester.tap(find.text('最愛餐廳 1'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<Semantics>(row1Finder).properties.selected,
          isTrue,
        );
      } finally {
        handle.dispose();
      }
    });

    testWidgets('底部操作列可變更出發日期與起始時間，並將變更後的值傳遞至 onOpenFoodCrawl', (tester) async {
      when(
        () => mockFavorBloc.state,
      ).thenReturn(Success(favorInfos: _Data.fiveStores.take(2).toList()));

      DateTime? capturedDate;
      String? capturedStartTime;

      await tester.pumpWidget(
        buildApp(
          FavorPage(
            onOpenFoodCrawl:
                ({
                  required context,
                  required restaurants,
                  required date,
                  required startTime,
                  required onFavorChanged,
                }) {
                  capturedDate = date;
                  capturedStartTime = startTime;
                },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(S.current.food_crawl_tooltip));
      await tester.pumpAndSettle();

      // 選擇隔天日期（處理跨月邊界）
      final today = DateUtils.dateOnly(DateTime.now());
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      await tester.tap(find.textContaining(S.current.food_crawl_date_label));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      if (tomorrow.month != today.month) {
        final dialogContext = tester.element(find.byType(DatePickerDialog));
        await tester.tap(
          find.byTooltip(
            MaterialLocalizations.of(dialogContext).nextMonthTooltip,
          ),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('${tomorrow.day}').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('確定'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);

      final expectedDateLabel =
          '${tomorrow.year.toString().padLeft(4, '0')}/'
          '${tomorrow.month.toString().padLeft(2, '0')}/'
          '${tomorrow.day.toString().padLeft(2, '0')}';
      expect(find.textContaining(expectedDateLabel), findsOneWidget);

      // 切換時間選擇器為輸入模式並填入 下午 6:30（18:30）
      await tester.tap(
        find.textContaining(S.current.food_crawl_start_time_label),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('下午'));
      await tester.pumpAndSettle();
      final timeInputs = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(timeInputs.at(0), '6');
      await tester.enterText(timeInputs.at(1), '30');
      await tester.tap(find.text('確定'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(find.textContaining('18:30'), findsOneWidget);

      // 勾選 2 間並觸發生成，確認變更後的日期與時間皆傳遞至 onOpenFoodCrawl
      await tester.tap(find.text('最愛餐廳 1'));
      await tester.tap(find.text('最愛餐廳 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.food_crawl_generate_btn));
      await tester.pumpAndSettle();

      expect(capturedDate, tomorrow);
      expect(capturedStartTime, '18:30');
    });
  });
}
