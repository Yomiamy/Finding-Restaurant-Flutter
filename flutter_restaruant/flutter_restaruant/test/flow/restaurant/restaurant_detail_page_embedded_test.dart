import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_head_cell.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_image_cell.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _MockReviewSummaryRepository extends Mock
    implements ReviewSummaryRepository {}

class _Data {
  static const fcmShop = RestaurantEntity(
    id: 'fcm-shop',
    name: '推播餐廳',
    favor: false,
  );
  static const shopA = RestaurantEntity(
    id: 'shop-a',
    name: '隱家拉麵',
    favor: false,
  );
  static const shopB = RestaurantEntity(
    id: 'shop-b',
    name: '一蘭拉麵',
    favor: true,
  );
  static const shopC = RestaurantEntity(
    id: 'shop-c',
    name: '山頭火拉麵',
    favor: false,
  );

  static RestaurantDetailEntity detailOf(
    String id,
    String name, {
    List<String> photos = const [],
  }) => RestaurantDetailEntity(
    id: id,
    name: name,
    imageUrl: 'https://example.com/$id.jpg',
    rating: 4.5,
    reviewCount: 20,
    photos: photos,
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
    AdCounterManager().reset();
    mockDetailRepo = _MockRestaurantDetailRepository();
    mockReviewSummaryRepo = _MockReviewSummaryRepository();
    GetIt.I.registerSingleton<RestaurantDetailRepository>(mockDetailRepo);
    GetIt.I.registerSingleton<ReviewSummaryRepository>(mockReviewSummaryRepo);

    when(() => mockDetailRepo.fetchYelpRestaurantDetailInfo(any())).thenAnswer((
      inv,
    ) async {
      final id = inv.positionalArguments.first as String;
      return _Data.detailOf(id, 'Name-$id');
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
    AdCounterManager().reset();
    await GetIt.I.reset();
  });

  group('RestaurantDetailPage.embedded（D1-2 / AC-6、AC-4、AC-8、R-1、R-13）', () {
    testWidgets('FCM 誤讀防護（R-1）：宿主 route 帶有 FCM Tuple2 參數時不誤讀，只載入指定店家', (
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
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('push_fcm_host'),
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        settings: const RouteSettings(
                          arguments: Tuple2<RestaurantEntity, dynamic>(
                            _Data.fcmShop,
                            null,
                          ),
                        ),
                        builder: (_) => RestaurantDetailPage.embedded(
                          summaryInfo: _Data.shopA,
                        ),
                      ),
                    );
                  },
                  child: const Text('Push Host'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('push_fcm_host')));
        await tester.pumpAndSettle();

        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).called(1);
        verifyNever(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.fcmShop.id!),
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('置於可 pop 的宿主路由中不顯示返回鍵（無 Icons.arrow_back 與 BackButton）', (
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
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('push_host'),
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => RestaurantDetailPage.embedded(
                          summaryInfo: _Data.shopA,
                        ),
                      ),
                    );
                  },
                  child: const Text('Push'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('push_host')));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.arrow_back), findsNothing);
        expect(find.byType(BackButton), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('插頁計數（R-13）：Android 內嵌連換 3 店不扣計數，對照組 route 開啟則扣 1', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        AdCounterManager().reset();
        expect(AdCounterManager().interstitialAdCountDown, 3);

        late StateSetter setHostState;
        RestaurantEntity current = _Data.shopA;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return RestaurantDetailPage.embedded(summaryInfo: current);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(AdCounterManager().interstitialAdCountDown, 3);

        setHostState(() => current = _Data.shopB);
        await tester.pumpAndSettle();
        expect(AdCounterManager().interstitialAdCountDown, 3);

        setHostState(() => current = _Data.shopC);
        await tester.pumpAndSettle();
        expect(AdCounterManager().interstitialAdCountDown, 3);

        // 對照組：以整頁 route 開啟一次，計數降為 2
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            routes: {
              RestaurantDetailPage.routeName: (_) =>
                  BlocProvider<RestaurantDetailBloc>(
                    create: (_) => RestaurantDetailBloc.fromGetIt(),
                    child: const RestaurantDetailPage(),
                  ),
            },
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('push_route'),
                  onPressed: () => Navigator.of(context).pushNamed(
                    RestaurantDetailPage.routeName,
                    arguments: const Tuple2<RestaurantEntity, dynamic>(
                      _Data.shopA,
                      null,
                    ),
                  ),
                  child: const Text('Push Route'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('push_route')));
        await tester.pumpAndSettle();
        expect(AdCounterManager().interstitialAdCountDown, 2);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('換選取時關閉舊 RestaurantDetailBloc 並載入新 id', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        late StateSetter setHostState;
        RestaurantEntity current = _Data.shopA;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return RestaurantDetailPage.embedded(summaryInfo: current);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final firstBloc = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );
        expect(firstBloc.isClosed, isFalse);

        setHostState(() => current = _Data.shopB);
        await tester.pumpAndSettle();

        expect(firstBloc.isClosed, isTrue);
        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopB.id!),
        ).called(1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('切換收藏後透過 onFavorChanged 交出新 entity，且宿主覆寫選取不重建 BLoC', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'u1',
        account: 'alice@example.com',
      );
      try {
        RestaurantEntity current = _Data.shopA;
        final received = <RestaurantEntity>[];

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: StatefulBuilder(
              builder: (context, setState) {
                return RestaurantDetailPage.embedded(
                  summaryInfo: current,
                  onFavorChanged: (updated) {
                    received.add(updated);
                    setState(() => current = updated);
                  },
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final blocBefore = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );

        await tester.tap(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(InkWell),
          ),
        );
        await tester.pumpAndSettle();

        expect(received.length, 1);
        expect(received.single.id, _Data.shopA.id);
        expect(received.single.favor, isTrue);

        final blocAfter = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );
        expect(identical(blocBefore, blocAfter), isTrue);
        // 1 次初始載入 + 1 次 ToggleFavorSuccess 後的重整，未因宿主 setState 額外重建載入
        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).called(2);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('AC-4：1440×900 視窗下內嵌於 480 容器，頁首寬 480、縮圖 150 且無 overflow', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, const Size(1440, 900));
        when(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).thenAnswer(
          (_) async => _Data.detailOf(
            _Data.shopA.id!,
            _Data.shopA.name!,
            photos: const [
              'https://example.com/p1.jpg',
              'https://example.com/p2.jpg',
            ],
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 480,
                height: 900,
                child: RestaurantDetailPage.embedded(summaryInfo: _Data.shopA),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final headImage = tester.widget<FadeInImage>(
          find.descendant(
            of: find.byType(RestaurantHeadCell),
            matching: find.byType(FadeInImage),
          ),
        );
        expect(headImage.width, 480.0);

        final firstThumb = tester.widget<FadeInImage>(
          find
              .descendant(
                of: find.byType(RestaurantImageCell),
                matching: find.byType(FadeInImage),
              )
              .first,
        );
        expect(firstThumb.width, closeTo(150.0, 0.001));
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('compact 回歸（390）：以 route 開啟有返回鍵且按下回傳 false', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        setWindowSize(tester, kCompactWindow);
        bool? poppedResult;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            routes: {
              RestaurantDetailPage.routeName: (_) =>
                  BlocProvider<RestaurantDetailBloc>(
                    create: (_) => RestaurantDetailBloc.fromGetIt(),
                    child: const RestaurantDetailPage(),
                  ),
            },
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  key: const Key('open_route'),
                  onPressed: () async {
                    poppedResult =
                        await Navigator.of(context).pushNamed(
                              RestaurantDetailPage.routeName,
                              arguments:
                                  const Tuple2<RestaurantEntity, dynamic>(
                                    _Data.shopA,
                                    null,
                                  ),
                            )
                            as bool?;
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_route')));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        expect(poppedResult, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('同 id 傳入更新後 summaryInfo 時同步收藏狀態且不重建 BLoC', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        late StateSetter setHostState;
        RestaurantEntity current = _Data.shopA.copyWith(favor: true);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return RestaurantDetailPage.embedded(summaryInfo: current);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final blocBefore = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );
        expect(find.byIcon(Icons.favorite), findsOneWidget);

        // 外部更新同 id entity 的 favor（operator == 仍相等）
        setHostState(() => current = _Data.shopA.copyWith(favor: false));
        await tester.pumpAndSettle();

        final blocAfter = BlocProvider.of<RestaurantDetailBloc>(
          tester.element(find.byType(RestaurantDetailPage)),
        );
        expect(identical(blocBefore, blocAfter), isTrue);
        expect(find.byIcon(Icons.favorite_border), findsOneWidget);
        verify(
          () => mockDetailRepo.fetchYelpRestaurantDetailInfo(_Data.shopA.id!),
        ).called(1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
