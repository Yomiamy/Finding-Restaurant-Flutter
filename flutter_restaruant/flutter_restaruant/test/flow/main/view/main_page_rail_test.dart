import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/flow/favor/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/filter/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/food_maps_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/notes/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/settings/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../helpers/main_page.dart';
import '../../../helpers/window_size.dart';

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

List<RestaurantEntity> _sampleRestaurants(int count) => List.generate(
  count,
  (i) => RestaurantEntity(id: 'rest_$i', name: '餐廳 $i', rating: 4.5),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const localAuthChannel = MethodChannel('plugins.flutter.io/local_auth');

  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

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

  Map<String, WidgetBuilder> stubRoutes() => {
    FavorPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('FavorStub')),
    SettingsPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('SettingsStub')),
    NotesFeedPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('NotesStub')),
    FilterPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('FilterStub')),
    SignInPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('SignInStub')),
    FoodMapsPage.routeName: (_) =>
        Scaffold(appBar: AppBar(), body: const Text('FoodMapsStub')),
  };

  testWidgets('compact（390）下顯示 DrawerWidget 與漢堡鍵，不顯示 NavigationRail', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      setWindowSize(tester, kCompactWindow);
      await S.load(const Locale('zh', 'TW'));
      final bloc = _RecordingMainBloc(
        initialState: const Success(summaryInfos: []),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: BlocProvider<MainBloc>.value(
            value: bloc,
            child: mainPageWithoutAnnouncement(),
          ),
        ),
      );

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.drawer, isA<DrawerWidget>());
      expect(find.byIcon(Icons.menu), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('expanded（1280）下顯示 NavigationRail、無漢堡鍵與 Drawer，各項點擊觸發對應動作', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    SignInManager().accountDto = null;
    addTearDown(() async {
      SignInManager().accountDto = null;
      await SignInManager().clearGuestFlag();
    });

    try {
      setWindowSize(tester, kExpandedWindow);
      await S.load(const Locale('zh', 'TW'));
      final bloc = _RecordingMainBloc(
        initialState: const Success(summaryInfos: []),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          routes: stubRoutes(),
          home: BlocProvider<MainBloc>.value(
            value: bloc,
            child: mainPageWithoutAnnouncement(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.drawer, isNull);
      expect(find.byIcon(Icons.menu), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byKey(const Key('main_page_search_button')), findsOneWidget);
      expect(find.byKey(const Key('ai_foodie_button')), findsOneWidget);

      // 定位重置 → Reset
      bloc.dispatched.clear();
      await tester.tap(find.text(S.current.map_my_loc_title));
      await tester.pump();
      expect(bloc.dispatched, contains(Reset));

      // 收藏 / 設定 / 探店筆記 / 篩選 / 訪客美食地圖
      for (final (label, stubText) in [
        (S.current.favorite_stores, 'FavorStub'),
        (S.current.settings_title, 'SettingsStub'),
        (S.current.notes_feed_title, 'NotesStub'),
        (S.current.filter_rules, 'FilterStub'),
        (S.current.food_maps_title, 'SignInStub'),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text(stubText), findsOneWidget);
        Navigator.of(tester.element(find.text(stubText))).pop();
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android 840×640 與 915×412 下 7 項 Rail 皆不溢出', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
    addTearDown(getIt.reset);

    try {
      await S.load(const Locale('zh', 'TW'));
      final bloc = _RecordingMainBloc(
        initialState: const Success(summaryInfos: []),
      );
      addTearDown(bloc.close);

      for (final size in const [Size(840, 640), kShortExpandedWindow]) {
        setWindowSize(tester, size);
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: BlocProvider<MainBloc>.value(
              value: bloc,
              child: mainPageWithoutAnnouncement(),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('en 語系 840×640 下 Rail 寬固定 80 且無 overflow（L7）', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
    addTearDown(getIt.reset);

    try {
      setWindowSize(tester, const Size(840, 640));
      await S.load(const Locale('en'));
      final bloc = _RecordingMainBloc(
        initialState: Success(summaryInfos: _sampleRestaurants(5)),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: BlocProvider<MainBloc>.value(
            value: bloc,
            child: mainPageWithoutAnnouncement(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byType(NavigationRail)).width, 80.0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('跨斷點 1280 → 390 → 1280：_scaffoldKey 保留清單捲動位置且無例外', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      setWindowSize(tester, kExpandedWindow);
      await S.load(const Locale('zh', 'TW'));
      final bloc = _RecordingMainBloc(
        initialState: Success(summaryInfos: _sampleRestaurants(25)),
      );
      addTearDown(bloc.close);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: BlocProvider<MainBloc>.value(
            value: bloc,
            child: mainPageWithoutAnnouncement(),
          ),
        ),
      );
      await tester.pump();

      final listScrollable = find.descendant(
        of: find.byType(MainPageContentWidget),
        matching: find.byType(Scrollable),
      );
      await tester.drag(listScrollable, const Offset(0, -300));
      await tester.pumpAndSettle();

      final scrolledPixels = tester
          .state<ScrollableState>(listScrollable)
          .position
          .pixels;
      expect(scrolledPixels, greaterThan(0));

      // 縮窄到 390
      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsNothing);
      expect(
        tester.state<ScrollableState>(listScrollable).position.pixels,
        scrolledPixels,
      );
      expect(tester.takeException(), isNull);

      // 拉回 1280
      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(
        tester.state<ScrollableState>(listScrollable).position.pixels,
        scrolledPixels,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
