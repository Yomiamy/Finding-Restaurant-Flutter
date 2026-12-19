import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/flow/favor/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/favor/view/favor_crawl_bottom_bar.dart';
import 'package:flutter_restaruant/flow/favor/view/favor_page.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockFavorBloc extends MockBloc<FavorEvent, FavorState>
    implements FavorBloc {}

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockReviewSummaryRepository extends Mock
    implements ReviewSummaryRepository {}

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
  static const shopA = RestaurantEntity(
    id: 'fav-a',
    name: '收藏餐廳 A',
    rating: 4.5,
    favor: true,
  );
  static const shopB = RestaurantEntity(
    id: 'fav-b',
    name: '收藏餐廳 B',
    rating: 4.3,
    favor: true,
  );

  static RestaurantDetailEntity detailOf(String id, String name) =>
      RestaurantDetailEntity(
        id: id,
        name: name,
        imageUrl: 'https://example.com/$id.jpg',
        rating: 4.5,
        reviewCount: 20,
        hours: const [],
      );

  static const emptyReviews = ReviewEntity(total: 0, reviews: []);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  late _MockFavorBloc mockFavorBloc;
  late _MockRestaurantDetailRepository mockDetailRepo;
  late _MockReviewSummaryRepository mockReviewSummaryRepo;

  setUpAll(() {
    registerFallbackValue(const FetchFavorInfoEvent());
    registerFallbackValue(const RestaurantEntity(id: '', name: ''));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, (methodCall) async {
          if (methodCall.method == 'getAvailableBiometrics') {
            return <String>[];
          }
          return null;
        });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(localAuthChannel, null);
  });

  setUp(() async {
    await GetIt.I.reset();
    mockFavorBloc = _MockFavorBloc();
    when(() => mockFavorBloc.isClosed).thenReturn(false);

    mockDetailRepo = _MockRestaurantDetailRepository();
    mockReviewSummaryRepo = _MockReviewSummaryRepository();
    GetIt.I.registerSingleton<RestaurantDetailRepository>(mockDetailRepo);
    GetIt.I.registerSingleton<ReviewSummaryRepository>(mockReviewSummaryRepo);

    when(() => mockDetailRepo.fetchYelpRestaurantDetailInfo(any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments.first as String;
      return _Data.detailOf(id, id == _Data.shopA.id ? '詳情 A' : '詳情 B');
    });
    when(
      () => mockDetailRepo.fetchYelpRestaurantReviewInfo(any()),
    ).thenAnswer((_) async => _Data.emptyReviews);
    when(() => mockDetailRepo.toggleFavor(any())).thenAnswer((inv) async {
      final entity = inv.positionalArguments.first as RestaurantEntity;
      return entity.copyWith(favor: !entity.favor);
    });
  });

  tearDown(() async {
    SignInManager().accountDto = null;
    await SignInManager().clearGuestFlag();
    await GetIt.I.reset();
  });

  Widget buildApp(
    FavorBloc bloc, {
    NavigatorObserver? observer,
    bool pushOntoHost = false,
  }) {
    final page = BlocProvider<FavorBloc>.value(
      value: bloc,
      child: const FavorPage(),
    );
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      navigatorObservers: [if (observer != null) observer],
      routes: {
        RestaurantDetailPage.routeName: (ctx) => Scaffold(
          body: ElevatedButton(
            key: const Key('pop_detail_true'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Pop True'),
          ),
        ),
      },
      home: pushOntoHost
          ? Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('open_favor'),
                  onPressed: () => Navigator.of(
                    context,
                  ).push<void>(MaterialPageRoute<void>(builder: (_) => page)),
                  child: const Text('Open Favor'),
                ),
              ),
            )
          : page,
    );
  }

  group('FavorPage master-detail（D2-3 / AC-6、AC-8、H1、L3）', () {
    testWidgets('expanded（1280）：點擊顯示右欄不 push 且無返回鍵；取消收藏後送出刷新、左欄移除但右欄仍保留顯示', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'u1',
        account: 'alice@example.com',
      );
      try {
        setWindowSize(tester, kExpandedWindow);
        final observer = _CountingNavigatorObserver();
        final stream = StreamController<FavorState>.broadcast();
        addTearDown(stream.close);
        whenListen(
          mockFavorBloc,
          stream.stream,
          initialState: const Success(favorInfos: [_Data.shopA, _Data.shopB]),
        );

        await tester.pumpWidget(
          buildApp(mockFavorBloc, observer: observer, pushOntoHost: true),
        );
        await tester.tap(find.byKey(const Key('open_favor')));
        await tester.pumpAndSettle();
        observer.pushCount = 0;

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();

        expect(observer.pushCount, 0);
        expect(find.byType(RestaurantDetailPage), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(RestaurantDetailPage),
            matching: find.byIcon(Icons.arrow_back),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(RestaurantDetailPage),
            matching: find.byType(BackButton),
          ),
          findsNothing,
        );

        // 在右欄取消收藏
        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();

        // initState 1 次 + 取消收藏觸發刷新 1 次 = 2 次
        verify(() => mockFavorBloc.add(const FetchFavorInfoEvent())).called(2);

        // 左欄移除 shopA，右欄維持顯示詳情 A
        stream.add(const Success(favorInfos: [_Data.shopB]));
        await tester.pumpAndSettle();
        expect(find.text(_Data.shopA.name!), findsNothing);
        expect(find.byType(RestaurantDetailPage), findsOneWidget);
        expect(find.text('詳情 A'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('收藏狀態跨斷點（H1）：右欄取消收藏 → 縮 390 → 拉回 1280 保持未收藏狀態', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'u1',
        account: 'alice@example.com',
      );
      try {
        setWindowSize(tester, kExpandedWindow);
        whenListen(
          mockFavorBloc,
          const Stream<FavorState>.empty(),
          initialState: const Success(favorInfos: [_Data.shopA]),
        );

        await tester.pumpWidget(buildApp(mockFavorBloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.favorite), findsOneWidget);

        // 取消收藏 true → false
        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);

        // 縮到 390 再拉回 1280
        setWindowSize(tester, kCompactWindow);
        await tester.pumpAndSettle();
        expect(find.byType(RestaurantDetailPage), findsNothing);

        setWindowSize(tester, kExpandedWindow);
        await tester.pumpAndSettle();
        expect(find.byType(RestaurantDetailPage), findsOneWidget);
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);

        // 再次點擊應以 favor == false 送入 toggleFavor
        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();

        final captured = verify(
          () => mockDetailRepo.toggleFavor(captureAny()),
        ).captured;
        expect(captured.length, 2);
        expect((captured[0] as RestaurantEntity).favor, isTrue);
        expect((captured[1] as RestaurantEntity).favor, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets(
      '多選模式：點擊左欄只勾選不改右欄、FavorCrawlBottomBar 限縮在左欄（right ≤ 360）；多選中右欄切換收藏鎖定現行行為（L3）',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        SignInManager().accountDto = AccountModel(
          type: AccountType.google,
          uid: 'u1',
          account: 'alice@example.com',
        );
        try {
          setWindowSize(tester, kExpandedWindow);
          final stream = StreamController<FavorState>.broadcast();
          addTearDown(stream.close);
          whenListen(
            mockFavorBloc,
            stream.stream,
            initialState: const Success(favorInfos: [_Data.shopA, _Data.shopB]),
          );

          await tester.pumpWidget(buildApp(mockFavorBloc));
          await tester.pumpAndSettle();

          // 先選 A
          await tester.tap(find.text(_Data.shopA.name!));
          await tester.pumpAndSettle();
          expect(find.text('詳情 A'), findsOneWidget);

          // 進入多選模式
          await tester.tap(find.byIcon(Icons.auto_awesome));
          await tester.pumpAndSettle();
          expect(find.byType(FavorCrawlBottomBar), findsOneWidget);
          expect(
            tester.getRect(find.byType(FavorCrawlBottomBar)).right,
            lessThanOrEqualTo(360.0),
          );

          // 點左欄 A、B 只切換勾選，右欄仍是詳情 A
          await tester.tap(find.text(_Data.shopA.name!));
          await tester.pump();
          await tester.tap(find.text(_Data.shopB.name!));
          await tester.pump();
          expect(find.text('詳情 A'), findsOneWidget);
          expect(find.text('詳情 B'), findsNothing);

          // L3：多選中在右欄切換收藏，依序推入 InProgress → Success
          await tester.tap(
            find.descendant(
              of: find.byType(RestaurantHeadCell),
              matching: find.byType(InkWell),
            ),
          );
          await tester.pumpAndSettle();

          stream.add(const InProgress());
          await tester.pump();
          await tester.pump();
          expect(find.byType(RestaurantItemSkeleton), findsWidgets);
          expect(find.byType(FavorCrawlBottomBar), findsNothing);
          final popScope = tester.widget<PopScope<Object?>>(
            find.ancestor(
              of: find.byType(MasterDetailLayout),
              matching: find.byWidgetPredicate((w) => w is PopScope),
            ),
          );
          expect(popScope.canPop, isTrue);

          stream.add(const Success(favorInfos: [_Data.shopA, _Data.shopB]));
          await tester.pumpAndSettle();
          expect(find.byType(FavorCrawlBottomBar), findsNothing);
          expect(find.text('詳情 A'), findsOneWidget);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    testWidgets('compact（390）：點擊 push 路由，返回 true 後送出 FetchFavorInfoEvent', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kCompactWindow);
        whenListen(
          mockFavorBloc,
          const Stream<FavorState>.empty(),
          initialState: const Success(favorInfos: [_Data.shopA]),
        );

        await tester.pumpWidget(buildApp(mockFavorBloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pop_detail_true')), findsOneWidget);

        await tester.tap(find.byKey(const Key('pop_detail_true')));
        await tester.pumpAndSettle();

        verify(() => mockFavorBloc.add(const FetchFavorInfoEvent())).called(2);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('外部刷新移除已選餐廳時同步 _selected.favor 為 false 且保留右欄與更新已掛載詳情', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kExpandedWindow);
        final stream = StreamController<FavorState>.broadcast();
        addTearDown(stream.close);
        whenListen(
          mockFavorBloc,
          stream.stream,
          initialState: const Success(favorInfos: [_Data.shopA, _Data.shopB]),
        );

        await tester.pumpWidget(buildApp(mockFavorBloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.favorite), findsOneWidget);

        // 模擬行程面板或 compact 返回後刷新清單，A 已不在收藏中
        stream.add(const Success(favorInfos: [_Data.shopB]));
        await tester.pumpAndSettle();

        // 右欄保留顯示 A，但愛心已同步成未收藏
        expect(find.text('詳情 A'), findsOneWidget);
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);

        // 縮到 390 再拉回 1280，依然維持未收藏狀態
        setWindowSize(tester, kCompactWindow);
        await tester.pumpAndSettle();
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
