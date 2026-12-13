import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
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

/// 記錄詳情頁怎麼使用插頁廣告的假廣告；不碰 AdMob platform channel。
class _FakeInterstitialAd implements IntersitialAD {
  _FakeInterstitialAd({this.isReady = true});

  final bool isReady;
  int preloadCount = 0;
  int showCount = 0;
  int disposeCount = 0;

  @override
  InterstitialADState get adState => InterstitialADState();

  @override
  void preload() => preloadCount++;

  @override
  bool showIfReady() {
    if (!isReady) return false;
    showCount++;
    return true;
  }

  @override
  void dispose() => disposeCount++;
}

class _Data {
  static const String id = 'biz-ad';

  static const RestaurantEntity summary = RestaurantEntity(
    id: id,
    name: '廣告測試餐廳',
    favor: false,
  );

  static const RestaurantDetailEntity detail = RestaurantDetailEntity(
    id: id,
    name: '廣告測試餐廳',
    imageUrl: 'https://example.com/rest.jpg',
    rating: 4.2,
    reviewCount: 15,
    hours: <RestaurantHoursEntity>[],
  );

  static const ReviewEntity emptyReviews = ReviewEntity(
    total: 0,
    reviews: <ReviewDetailEntity>[],
  );

  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException get unauthorized => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: 401),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');
  late _MockRestaurantDetailRepository repository;
  late List<_FakeInterstitialAd> createdAds;
  late List<Object?> popResults;
  late RestaurantDetailBloc detailBloc;

  setUpAll(() {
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
    GetIt.I.registerSingleton<ReviewSummaryRepository>(
      _MockReviewSummaryRepository(),
    );
    repository = _MockRestaurantDetailRepository();
    createdAds = [];
    popResults = [];
    // 計數歸 1：下一次進詳情頁就會預載插頁廣告。
    AdCounterManager().reset();
    AdCounterManager()
      ..decrementAndCheckShouldShowAd()
      ..decrementAndCheckShouldShowAd();
  });

  tearDown(() async {
    AdCounterManager().reset();
    await GetIt.I.reset();
  });

  void givenDetailLoads() {
    when(
      () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
    ).thenAnswer((_) async => _Data.detail);
    when(
      () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
    ).thenAnswer((_) async => _Data.emptyReviews);
  }

  Widget buildHostApp({bool adIsReady = true}) {
    final bloc = RestaurantDetailBloc(repository: repository);
    addTearDown(bloc.close);
    detailBloc = bloc;

    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      routes: {
        RestaurantDetailPage.routeName: (_) =>
            BlocProvider<RestaurantDetailBloc>.value(
              value: bloc,
              child: RestaurantDetailPage(
                interstitialAdFactory: () {
                  final ad = _FakeInterstitialAd(isReady: adIsReady);
                  createdAds.add(ad);
                  return ad;
                },
              ),
            ),
      },
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const Key('open_detail_btn'),
              onPressed: () async {
                final result = await Navigator.of(context).pushNamed(
                  RestaurantDetailPage.routeName,
                  arguments: const Tuple2<RestaurantEntity, dynamic>(
                    _Data.summary,
                    null,
                  ),
                );
                popResults.add(result);
              },
              child: const Text('Open Detail'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openDetail(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('open_detail_btn')));
    await tester.pumpAndSettle();
  }

  Future<void> tapAppBarBack(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
  }

  group('RestaurantDetailPage 插頁廣告', () {
    testWidgets('進頁時只預載，顯示詳情時不顯示廣告', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());

      await openDetail(tester);

      expect(find.byType(RestaurantHeadCell), findsOneWidget);
      expect(createdAds, hasLength(1));
      expect(createdAds.single.preloadCount, 1);
      expect(createdAds.single.showCount, 0);
    });

    testWidgets('從詳情內容按 AppBar 返回：立刻離開、回傳值不變、廣告顯示一次', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      await tapAppBarBack(tester);

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(popResults, [false]);
      expect(createdAds.single.showCount, 1);
      expect(createdAds.single.disposeCount, 1);
    });

    testWidgets('從詳情內容按 Android 系統返回：離開並顯示廣告', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 1);
    });

    testWidgets('iOS 從左緣滑動返回照常可用，離開後顯示廣告', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        givenDetailLoads();
        await tester.pumpWidget(buildHostApp());
        await openDetail(tester);

        // 第一段移動只用來贏得手勢競爭，之後再拖過半個螢幕寬才會完成返回。
        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(50, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(500, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.byType(RestaurantDetailPage), findsNothing);
        expect(createdAds.single.showCount, 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('載入中離開：不顯示廣告，未顯示的廣告被釋放', (tester) async {
      final pending = Completer<RestaurantDetailEntity>();
      when(
        () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
      ).thenAnswer((_) => pending.future);
      when(
        () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
      ).thenAnswer((_) async => _Data.emptyReviews);
      await tester.pumpWidget(buildHostApp());
      await tester.tap(find.byKey(const Key('open_detail_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RestaurantDetailSkeleton), findsOneWidget);
      expect(createdAds.single.showCount, 0);

      // 骨架屏有無限循環的 shimmer 動畫，不能用 pumpAndSettle。
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);

      // 讓 bloc 的事件處理結束，tearDown 的 bloc.close() 才不會一直等待。
      pending.complete(_Data.detail);
      await tester.pump();
    });

    testWidgets('看過詳情後按收藏、骨架屏還在時離開：不顯示廣告', (tester) async {
      givenDetailLoads();
      final pendingToggle = Completer<RestaurantEntity>();
      when(
        () => repository.toggleFavor(_Data.summary),
      ).thenAnswer((_) => pendingToggle.future);
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);
      expect(find.byType(RestaurantHeadCell), findsOneWidget);

      detailBloc.add(const ToggleFavor(summaryInfo: _Data.summary));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RestaurantDetailSkeleton), findsOneWidget);

      // 骨架屏有無限循環的 shimmer 動畫，不能用 pumpAndSettle。
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);

      // 讓 bloc 的事件處理結束，tearDown 的 bloc.close() 才不會一直等待。
      pendingToggle.complete(_Data.summary.copyWith(favor: true));
      await tester.pump();
    });

    testWidgets('錯誤頁離開：不顯示廣告', (tester) async {
      when(
        () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
      ).thenThrow(_Data.unauthorized);
      await tester.pumpWidget(buildHostApp());
      await openDetail(tester);

      expect(find.byType(EmptyDataWidget), findsOneWidget);
      expect(createdAds.single.showCount, 0);

      await tapAppBarBack(tester);

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(createdAds.single.showCount, 0);
    });

    // 這裡只驗證「沒就緒就不顯示、離開時釋放」。離開後才載入完成也不補顯示，
    // 由 interstitial_ad_test.dart 的「dispose 之後才載入完成的廣告會直接釋放」保證。
    testWidgets('廣告還沒載入好：照常離開，之後也不補顯示', (tester) async {
      givenDetailLoads();
      await tester.pumpWidget(buildHostApp(adIsReady: false));
      await openDetail(tester);

      await tapAppBarBack(tester);
      await tester.pump(const Duration(seconds: 5));

      expect(find.byType(RestaurantDetailPage), findsNothing);
      expect(popResults, [false]);
      expect(createdAds.single.showCount, 0);
      expect(createdAds.single.disposeCount, 1);
    });

    testWidgets('頻率不變：每進詳情頁 3 次才預載一次', (tester) async {
      givenDetailLoads();
      AdCounterManager().reset();
      await tester.pumpWidget(buildHostApp());

      for (var i = 0; i < 3; i++) {
        await openDetail(tester);
        await tapAppBarBack(tester);
      }

      expect(createdAds, hasLength(1));
      expect(createdAds.single.showCount, 1);
    });

    testWidgets('無廣告能力的平台不建立廣告，也不消耗計數', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        givenDetailLoads();
        await tester.pumpWidget(buildHostApp());

        await openDetail(tester);
        await tapAppBarBack(tester);

        expect(createdAds, isEmpty);
        expect(AdCounterManager().interstitialAdCountDown, 1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
