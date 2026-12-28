import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/data_layer/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/app_root.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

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
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

    testWidgets('啟動前的抓取進行中：Splash 照常換到登入頁，完成後公告出現，且只抓一次', (tester) async {
      await runOn(TargetPlatform.android, () async {
        // 在測試本體內建立，tester.pump 才推得動。
        final fetch = Completer<bool>();
        when(() => rc.fetchAndActivate()).thenAnswer((_) => fetch.future);
        unawaited(getIt<AnnouncementRepository>().check());

        await pumpApp(tester, TargetPlatform.android);
        await pumpFrames(tester);

        expect(find.byType(SplashPage), findsNothing);
        expect(find.byType(SignInPage), findsOneWidget);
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

        await tester.tap(find.text(S.current.announcement_open_store));
        await pumpFrames(tester);
        expect(
          find.text(S.current.announcement_open_store_failed).hitTestable(),
          findsOneWidget,
        );

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(AnnouncementView), findsNothing);
        expect(find.byType(SignInPage), findsOneWidget);
      });
    });
  });

  testWidgets('Firebase 未初始化時不顯示任何畫面、不拋錯', (tester) async {
    await runOn(TargetPlatform.android, () async {
      // 不替換註冊：預設實例取用 FirebaseRemoteConfig.instance 時會拋錯。
      unawaited(getIt<AnnouncementRepository>().check());

      await pumpApp(tester, TargetPlatform.android);
      await pumpFrames(tester);

      expect(find.byType(AnnouncementGate), findsOneWidget);
      expect(find.byType(AnnouncementView), findsNothing);
      expect(find.byType(SignInPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
