import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/flow/ai_foodie/ai_foodie_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/main_page.dart';

/// 只記錄派發事件、不執行任何邏輯的 MainBloc。
///
/// bloc 的 `add()` 在 debug 下斷言 handler 已註冊，故以 `on<MainEvent>` 吃掉
/// 所有事件（geolocator／FCM／Yelp 皆不會被觸及）；`onEvent` 於 `add()` 內
/// 同步呼叫，記錄不需等待事件迴圈。
class _RecordingMainBloc extends Bloc<MainEvent, MainState>
    implements MainBloc {
  _RecordingMainBloc({MainState initialState = const MainInitial()})
    : super(initialState) {
    on<MainEvent>((_, __) {});
  }

  final List<Type> dispatched = [];

  @override
  void onEvent(MainEvent event) {
    super.onEvent(event);
    dispatched.add(event.runtimeType);
  }
}

class _MockAiFoodieRepository extends Mock implements AiFoodieRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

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
  Future<_RecordingMainBloc> pumpMainPage(WidgetTester tester) async {
    final bloc = _RecordingMainBloc();
    // 不可在測試本體 await close()：已註冊 handler 的 bloc 在 fake async 下會卡住。
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: BlocProvider<MainBloc>.value(
          value: bloc,
          child: mainPageWithoutAnnouncement(),
        ),
      ),
    );
    return bloc;
  }

  testWidgets('macOS：不取 BannerADState、廣告條不佔位、不派發 NotificationSetup', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      // 刻意不註冊 BannerADState：MainPage 若仍向 getIt 取用會拋 StateError
      // ——main.dart 在同一平台略過了註冊（規格 §5.3）。
      final bloc = await pumpMainPage(tester);

      // initState 先於 build：即使 build 拋錯，派發紀錄仍可斷言。
      expect(bloc.dispatched, [FetchSearchInfo]);
      expect(tester.takeException(), isNull);
      expect(find.byType(BannerAD), findsNothing);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
        isNull,
      );

      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('android：載入中只留廣告位空白、NotificationSetup 照常先於 FetchSearchInfo', (
    tester,
  ) async {
    // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
    addTearDown(getIt.reset);

    final bloc = await pumpMainPage(tester);

    expect(bloc.dispatched, [NotificationSetup, FetchSearchInfo]);
    // MainInitial 是載入中：不建立 BannerAD，只保留 50dp 空白。
    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('android：有餐廳列表時列表與底部橫幅一起出現', (tester) async {
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
    addTearDown(getIt.reset);
    final bloc = _RecordingMainBloc(
      initialState: const Success(
        summaryInfos: <RestaurantEntity>[
          RestaurantEntity(id: '1', name: 'Restaurant'),
        ],
      ),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: BlocProvider<MainBloc>.value(
          value: bloc,
          child: mainPageWithoutAnnouncement(),
        ),
      ),
    );

    expect(find.byType(RestaurantInfoListWidget), findsOneWidget);
    expect(find.byType(BannerAD), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('AI 覓食助理拿到的候選店家與畫面上的清單一致，含載入更多成功與失敗後', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    const page1 = [RestaurantEntity(id: '1', name: 'A')];
    const page2 = [...page1, RestaurantEntity(id: '2', name: 'B')];
    final repository = _MockAiFoodieRepository();
    when(repository.getInitialSuggestions).thenAnswer((_) async => []);
    getIt.registerSingleton<AiFoodieRepository>(repository);
    addTearDown(getIt.reset);

    try {
      for (final (states, expected)
          in <(List<MainState>, List<RestaurantEntity>)>[
            ([const Success(summaryInfos: page1)], page1),
            ([const LoadMoreInProgress(summaryInfos: page1)], page1),
            ([LoadMoreSuccess(summaryInfos: page2)], page2),
            (
              [const LoadMoreInProgress(summaryInfos: page1), const Failure()],
              page1,
            ),
          ]) {
        final bloc = _RecordingMainBloc(initialState: states.first);
        addTearDown(bloc.close);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            home: BlocProvider<MainBloc>.value(
              value: bloc,
              child: mainPageWithoutAnnouncement(),
            ),
          ),
        );
        for (final state in states.skip(1)) {
          bloc.emit(state);
          await tester.pump();
        }

        await tester.tap(find.byKey(const Key('ai_foodie_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          tester
              .widget<AiFoodieSheet>(find.byType(AiFoodieSheet))
              .candidateRestaurants,
          expected,
          reason: '$states',
        );
        await tester.pumpWidget(const SizedBox());
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('MainPage AppBar renders search button with search icon', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      await pumpMainPage(tester);

      expect(find.byKey(const Key('main_page_search_button')), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets(
    'Drawer Food Maps redirects unauthenticated/guest user to SignInPage',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      SignInManager().accountDto = null;
      addTearDown(() async {
        SignInManager().accountDto = null;
        await SignInManager().clearGuestFlag();
      });

      try {
        final bloc = _RecordingMainBloc(
          initialState: const Success(summaryInfos: <RestaurantEntity>[]),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            routes: {
              SignInPage.routeName: (_) =>
                  const Scaffold(body: Text('SignInStub')),
              FoodMapsPage.routeName: (_) =>
                  const Scaffold(body: Text('FoodMapsStub')),
            },
            home: BlocProvider<MainBloc>.value(
              value: bloc,
              child: mainPageWithoutAnnouncement(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(ListTile, S.current.food_maps_title),
        );
        await tester.pumpAndSettle();

        expect(find.text('SignInStub'), findsOneWidget);
        expect(find.text('FoodMapsStub'), findsNothing);
        await tester.pumpWidget(const SizedBox());
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('Drawer Food Maps navigates signed-in user to FoodMapsPage', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    SignInManager().accountDto = AccountModel(
      type: AccountType.google,
      uid: 'signed-in-uid',
      account: 'alice@example.com',
    );
    addTearDown(() async {
      SignInManager().accountDto = null;
      await SignInManager().clearGuestFlag();
    });

    try {
      final bloc = _RecordingMainBloc(
        initialState: const Success(summaryInfos: <RestaurantEntity>[]),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.delegate.supportedLocales,
          routes: {
            SignInPage.routeName: (_) =>
                const Scaffold(body: Text('SignInStub')),
            FoodMapsPage.routeName: (_) =>
                const Scaffold(body: Text('FoodMapsStub')),
          },
          home: BlocProvider<MainBloc>.value(
            value: bloc,
            child: mainPageWithoutAnnouncement(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(ListTile, S.current.food_maps_title),
      );
      await tester.pumpAndSettle();

      expect(find.text('FoodMapsStub'), findsOneWidget);
      expect(find.text('SignInStub'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
