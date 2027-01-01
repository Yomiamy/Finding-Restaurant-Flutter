import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/data_layer/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/app_root.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

class _MockMainBloc extends MockBloc<MainEvent, MainState>
    implements MainBloc {}

class _Data {
  static const text = '系統維護中';
}

/// 鎖住 `main.dart` 的公告接線：掛載真實的 `FindingRestaruantApp`。
///
/// `main()` 需要真實的 Firebase，無法在測試中執行；它在 `runApp` 前的抓取
/// 以直接呼叫 `check()` 重現。
void main() {
  late _MockRemoteConfig rc;

  setUpAll(() {
    setupInjection();
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: Duration.zero,
        minimumFetchInterval: Duration.zero,
      ),
    );
  });
  tearDownAll(getIt.reset);

  /// 平台覆蓋與全域錯誤 handler 都要在測試本體內還原。
  Future<void> runOn(
    TargetPlatform platform,
    Future<void> Function() body,
  ) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await withAppRootHandlers(body);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  /// 外層 `Theme` 決定 `PlatformApp` 走哪個分支（同 `app_theme_platform_test`）。
  Future<void> pumpApp(WidgetTester tester, TargetPlatform platform) =>
      tester.pumpWidget(
        Theme(
          data: ThemeData(platform: platform),
          child: const FindingRestaruantApp(),
        ),
      );

  /// 推進換頁動畫與抓取結果。Splash 的進度條不會停，不能用 `pumpAndSettle`。
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  /// 清空堆疊進主頁。不走 `routesTable`：真實的 `MainBloc` 會呼叫定位與 FCM。
  Future<void> goToMainPage(WidgetTester tester) async {
    final mainBloc = _MockMainBloc();
    whenListen(
      mainBloc,
      const Stream<MainState>.empty(),
      initialState: const Success(
        summaryInfos: [RestaurantEntity(id: '1', name: 'Restaurant')],
      ),
    );
    unawaited(
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider<MainBloc>.value(
            value: mainBloc,
            child: const MainPage(),
          ),
        ),
        (_) => false,
      ),
    );
    await pumpFrames(tester);
    expect(find.byType(MainPage), findsOneWidget);
  }

  setUp(() {
    getIt.pushNewScope();
    // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
  });
  tearDown(getIt.popScope);

  group('Remote Config 有公告', () {
    setUp(() {
      rc = _MockRemoteConfig();
      when(() => rc.getString(any())).thenReturn('');
      when(() => rc.getString('announcement_text')).thenReturn(_Data.text);
      when(() => rc.setConfigSettings(any())).thenAnswer((_) async {});
      when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);
      // 在新的 scope 蓋掉正式註冊，popScope 即還原。
      getIt.pushNewScope();
      getIt.registerSingleton<AnnouncementRepository>(
        AnnouncementRepo(config: AiModelConfig(remoteConfig: rc)),
      );
    });
    tearDown(getIt.popScope);

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      testWidgets('啟動前的抓取已完成：公告仍會出現（$platform）', (tester) async {
        await runOn(platform, () async {
          await getIt<AnnouncementRepository>().check();

          await pumpApp(tester, platform);
          await pumpFrames(tester);
          await goToMainPage(tester);

          expect(
            find.byType(
              platform == TargetPlatform.iOS ? CupertinoApp : MaterialApp,
            ),
            findsOneWidget,
          );
          expect(find.text(_Data.text), findsOneWidget);
          // main 那次的結果沒有人接收，由 bloc 再查一次。
          verify(() => rc.fetchAndActivate()).called(2);
        });
      });
    }

    testWidgets('停在登入頁時不顯示；進主頁後等抓取完成才出現，且只抓一次', (tester) async {
      await runOn(TargetPlatform.android, () async {
        // 在測試本體內建立，tester.pump 才推得動。
        final fetch = Completer<bool>();
        when(() => rc.fetchAndActivate()).thenAnswer((_) => fetch.future);
        unawaited(getIt<AnnouncementRepository>().check());

        await pumpApp(tester, TargetPlatform.android);
        await pumpFrames(tester);
        expect(find.byType(SplashPage), findsNothing);
        expect(find.byType(SignInPage), findsOneWidget);

        await goToMainPage(tester);
        expect(find.byType(AnnouncementView), findsNothing);

        fetch.complete(true);
        await pumpFrames(tester);

        expect(find.text(_Data.text), findsOneWidget);
        verify(() => rc.fetchAndActivate()).called(1);
      });
    });

    testWidgets('開啟商店失敗時看得到提示，按返回會關閉公告', (tester) async {
      await runOn(TargetPlatform.android, () async {
        const channel = MethodChannel('plugins.flutter.io/url_launcher');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (_) async => false);
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await pumpApp(tester, TargetPlatform.android);
        await pumpFrames(tester);
        await goToMainPage(tester);

        await tester.tap(find.text(S.current.announcement_open_store));
        await pumpFrames(tester);
        expect(
          find.text(S.current.announcement_open_store_failed).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.semantics.byLabel(S.current.announcement_open_store_failed),
          findsOne,
        );

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(AnnouncementView), findsNothing);
        expect(find.byType(MainPage), findsOneWidget);
      });
    });

    testWidgets('關閉公告後重新啟動，設定沒撤下就再次顯示', (tester) async {
      await runOn(TargetPlatform.android, () async {
        await pumpApp(tester, TargetPlatform.android);
        await pumpFrames(tester);
        await goToMainPage(tester);
        await tester.tap(find.text(S.current.announcement_close));
        await pumpFrames(tester);
        expect(find.byType(AnnouncementView), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await pumpApp(tester, TargetPlatform.android);
        await pumpFrames(tester);
        await goToMainPage(tester);

        expect(find.text(_Data.text), findsOneWidget);
      });
    });

    for (final (name, blocking) in const [('公告', ''), ('阻擋', 'true')]) {
      testWidgets('$name顯示期間移除主頁橫幅並保留空白，消失後恢復', (tester) async {
        await runOn(TargetPlatform.android, () async {
          when(
            () => rc.getString('announcement_blocking'),
          ).thenReturn(blocking);
          final fetch = Completer<bool>();
          when(() => rc.fetchAndActivate()).thenAnswer((_) => fetch.future);
          await pumpApp(tester, TargetPlatform.android);
          await pumpFrames(tester);
          await goToMainPage(tester);
          expect(find.byType(BannerAD), findsOneWidget);

          fetch.complete(true);
          await pumpFrames(tester);
          expect(find.text(_Data.text), findsOneWidget);
          expect(find.byType(BannerAD), findsNothing);
          expect(
            tester.getSize(find.byKey(MainBannerSlot.placeholderKey)).height,
            50,
          );

          // 阻擋不能關閉，改成撤下公告後重新檢查。
          when(() => rc.getString('announcement_text')).thenReturn('');
          await tester.tap(
            find.text(
              blocking.isEmpty
                  ? S.current.announcement_close
                  : S.current.announcement_recheck,
            ),
          );
          await pumpFrames(tester);
          expect(find.byType(AnnouncementView), findsNothing);
          expect(find.byType(BannerAD), findsOneWidget);
        });
      });
    }
  });

  testWidgets('Firebase 未初始化時不顯示任何畫面、不拋錯', (tester) async {
    await runOn(TargetPlatform.android, () async {
      // 不替換註冊：預設實例取用 FirebaseRemoteConfig.instance 時會拋錯。
      unawaited(getIt<AnnouncementRepository>().check());

      await pumpApp(tester, TargetPlatform.android);
      await pumpFrames(tester);
      await goToMainPage(tester);

      expect(find.byType(AnnouncementView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
