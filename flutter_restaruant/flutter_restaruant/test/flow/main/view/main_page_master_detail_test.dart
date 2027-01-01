import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart'
    show RestaurantDetailBloc;
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show appRootBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_root.dart';
import '../../../helpers/main_page.dart';
import '../../../helpers/window_size.dart';

class _RecordingMainBloc extends Bloc<MainEvent, MainState>
    implements MainBloc {
  _RecordingMainBloc({required MainState initialState}) : super(initialState) {
    on<MainEvent>((_, __) {});
  }
}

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
    id: 'shop-a',
    name: '隱家拉麵',
    rating: 4.6,
    favor: false,
  );
  static const shopB = RestaurantEntity(
    id: 'shop-b',
    name: '一蘭拉麵',
    rating: 4.4,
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

  late _MockRestaurantDetailRepository mockDetailRepo;
  late _MockReviewSummaryRepository mockReviewSummaryRepo;

  setUpAll(() {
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
    mockDetailRepo = _MockRestaurantDetailRepository();
    mockReviewSummaryRepo = _MockReviewSummaryRepository();
    GetIt.I.registerSingleton<RestaurantDetailRepository>(mockDetailRepo);
    GetIt.I.registerSingleton<ReviewSummaryRepository>(mockReviewSummaryRepo);

    when(() => mockDetailRepo.fetchYelpRestaurantDetailInfo(any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments.first as String;
      return _Data.detailOf(id, id == _Data.shopA.id ? '隱家拉麵詳情' : '一蘭拉麵詳情');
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
    MainBloc bloc, {
    NavigatorObserver? observer,
    Locale locale = const Locale('zh', 'TW'),
    TransitionBuilder? builder,
  }) {
    return MaterialApp(
      builder: builder,
      locale: locale,
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      navigatorObservers: [if (observer != null) observer],
      routes: {
        RestaurantDetailPage.routeName: (_) =>
            const Scaffold(body: Text('DetailRouteStub')),
      },
      home: BlocProvider<MainBloc>.value(
        value: bloc,
        child: mainPageWithoutAnnouncement(),
      ),
    );
  }

  group('MainPage master-detail（D2-2 / AC-6、AC-7、AC-13、H1、R-11）', () {
    testWidgets('expanded（1280）：未選取顯示佔位；點擊第 1 與第 2 間店不 push 且切換時關閉舊 BLoC', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kExpandedWindow);
        await S.load(const Locale('zh', 'TW'));
        final observer = _CountingNavigatorObserver();
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: [_Data.shopA, _Data.shopB]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc, observer: observer));
        await tester.pumpAndSettle();

        expect(find.text(S.current.master_detail_placeholder), findsOneWidget);
        expect(find.byType(RestaurantDetailPage), findsNothing);

        // 點第 1 間店
        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        expect(observer.pushCount, 0);
        expect(find.byType(RestaurantDetailPage), findsOneWidget);
        expect(find.text('隱家拉麵詳情'), findsOneWidget);

        final firstDetailBloc = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );
        expect(firstDetailBloc.isClosed, isFalse);

        // 點第 2 間店
        await tester.tap(find.text(_Data.shopB.name!));
        await tester.pumpAndSettle();
        expect(observer.pushCount, 0);
        expect(firstDetailBloc.isClosed, isTrue);
        expect(find.text('一蘭拉麵詳情'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('跨斷點 1280 → 390 → 1280：縮窄不自動 push，拉回後恢復同一間店並重新載入', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kExpandedWindow);
        await S.load(const Locale('zh', 'TW'));
        final observer = _CountingNavigatorObserver();
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: [_Data.shopA, _Data.shopB]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc, observer: observer));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).called(1);

        // 縮到 390
        setWindowSize(tester, kCompactWindow);
        await tester.pumpAndSettle();
        expect(find.byType(RestaurantDetailPage), findsNothing);
        expect(observer.pushCount, 0);

        // 拉回 1280 → 恢復並重新載入（累計 2 次）
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpAndSettle();
        expect(find.byType(RestaurantDetailPage), findsOneWidget);
        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).called(1);

        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('收藏狀態跨斷點（H1）：右欄切換收藏 → 縮 390 → 拉回 1280 保持最新狀態不反轉', (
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
        await S.load(const Locale('zh', 'TW'));
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: [_Data.shopA]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();
        final detailFavBorder = find.descendant(
          of: find.byType(RestaurantHeadCell),
          matching: find.byIcon(Icons.favorite_border),
        );
        final detailFavFilled = find.descendant(
          of: find.byType(RestaurantHeadCell),
          matching: find.byIcon(Icons.favorite),
        );
        expect(detailFavBorder, findsOneWidget);

        // 切換收藏 false → true
        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();
        expect(detailFavFilled, findsOneWidget);

        // 縮到 390 再拉回 1280
        setWindowSize(tester, kCompactWindow);
        await tester.pumpAndSettle();
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpAndSettle();

        expect(detailFavFilled, findsOneWidget);

        // 再次點擊應以 favor == true 送入 toggleFavor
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
        expect((captured[0] as RestaurantEntity).favor, isFalse);
        expect((captured[1] as RestaurantEntity).favor, isTrue);

        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('SnackBar 位置（R-11）：右欄切換收藏僅出現 1 條且寬度為 1280、left 為 0', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'u1',
        account: 'alice@example.com',
      );
      try {
        await withAppRootHandlers(() async {
          setWindowSize(tester, kExpandedWindow);
          await S.load(const Locale('zh', 'TW'));
          final bloc = _RecordingMainBloc(
            initialState: const Success(summaryInfos: [_Data.shopA]),
          );
          addTearDown(bloc.close);

          await tester.pumpWidget(buildApp(bloc, builder: appRootBuilder));
          await tester.pumpAndSettle();

          await tester.tap(find.text(_Data.shopA.name!));
          await tester.pumpAndSettle();

          await tester.tap(
            find.descendant(
              of: find.byType(RestaurantHeadCell),
              matching: find.byType(InkWell),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SnackBar), findsOneWidget);
          final rect = tester.getRect(find.byType(SnackBar));
          expect(rect.left, 0.0);
          expect(rect.width, 1280.0);

          await tester.pumpWidget(const SizedBox());
        });
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('840×640（zh_TW 與 en）：Rail 寬 80、右欄寬 398 且皆無 overflow', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      getIt.registerSingleton<BannerADState>(
        BannerADState(Completer<InitializationStatus>().future),
      );
      try {
        for (final locale in const [Locale('zh', 'TW'), Locale('en')]) {
          setWindowSize(tester, const Size(840, 640));
          await S.load(locale);
          final bloc = _RecordingMainBloc(
            initialState: const Success(summaryInfos: [_Data.shopA]),
          );
          addTearDown(bloc.close);

          await tester.pumpWidget(buildApp(bloc, locale: locale));
          await tester.pump();

          await tester.tap(find.text(_Data.shopA.name!));
          await tester.pumpAndSettle();

          expect(tester.getSize(find.byType(NavigationRail)).width, 80.0);
          expect(
            tester.getSize(find.byType(RestaurantDetailPage)).width,
            398.0,
          );
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox());
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('compact（390）：點擊清單仍整頁 push RestaurantDetailPage（AC-1 回歸）', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kCompactWindow);
        await S.load(const Locale('zh', 'TW'));
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: [_Data.shopA]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();

        expect(find.text('DetailRouteStub'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('右欄切換收藏後再次點擊左欄同一列不覆寫新狀態，縮放後仍保留最新收藏', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'u1',
        account: 'alice@example.com',
      );
      try {
        setWindowSize(tester, kExpandedWindow);
        await S.load(const Locale('zh', 'TW'));
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: [_Data.shopA]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildApp(bloc));
        await tester.pumpAndSettle();

        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();

        // 切換收藏 false → true
        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();

        // 再點一次左欄同一列（清單內仍為 favor: false）
        await tester.tap(find.text(_Data.shopA.name!));
        await tester.pumpAndSettle();

        // 縮到 390 再拉回 1280，仍應保留 favor: true
        setWindowSize(tester, kCompactWindow);
        await tester.pumpAndSettle();
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byIcon(Icons.favorite),
          ),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
