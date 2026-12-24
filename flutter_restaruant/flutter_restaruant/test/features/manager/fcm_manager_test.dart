import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_restaruant/app/constants/constants_barrel.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
import 'package:flutter_restaruant/main.dart' show navigatorKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Data {
  static const storeId = 'store-1';
  static const messagingChannel = MethodChannel(
    'plugins.flutter.io/firebase_messaging',
  );
  static const localNotificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  static const localAuthChannel = MethodChannel(
    'plugins.flutter.io/local_auth',
  );
  static const pushData = {Constants.fcmNotificationPayloadKeyStoreId: storeId};
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    // SignInManager 建立時會查詢生物辨識能力。
    messenger.setMockMethodCallHandler(
      _Data.localAuthChannel,
      (call) async =>
          call.method == 'getAvailableBiometrics' ? <String>[] : false,
    );
  });

  /// 以指定的啟動來源執行 `FcmManager.init()`。
  ///
  /// [launchPayload] 是啟動 App 的本機通知 payload，[initialMessage] 是啟動 App
  /// 的系統推播資料；都不帶則為一般啟動。
  Future<void> initManager({
    String? launchPayload,
    Map<String, String>? initialMessage,
  }) async {
    messenger
      ..setMockMethodCallHandler(
        _Data.messagingChannel,
        (call) async =>
            call.method == 'Messaging#getInitialMessage' &&
                initialMessage != null
            ? {'data': initialMessage}
            : null,
      )
      ..setMockMethodCallHandler(
        _Data.localNotificationsChannel,
        (call) async => switch (call.method) {
          'initialize' => true,
          'getNotificationAppLaunchDetails' => {
            'notificationLaunchedApp': launchPayload != null,
            if (launchPayload != null)
              'notificationResponse': {
                'notificationId': 1,
                'notificationResponseType': 0,
                'payload': launchPayload,
              },
          },
          _ => null,
        },
      );
    await FcmManager().init();
  }

  tearDown(() {
    FcmManager().initialArguments = null;
    SignInManager().accountDto = null;
    messenger
      ..setMockMethodCallHandler(_Data.messagingChannel, null)
      ..setMockMethodCallHandler(_Data.localNotificationsChannel, null);
  });

  group('冷啟動', () {
    String? launchedStoreId() =>
        (FcmManager().initialArguments?.item1 as RestaurantEntity?)?.id;

    test('點本機通知啟動：記下通知指定的餐廳', () async {
      await initManager(launchPayload: jsonEncode(_Data.pushData));

      expect(launchedStoreId(), _Data.storeId);
    });

    test('點系統推播啟動：記下推播指定的餐廳', () async {
      await initManager(initialMessage: _Data.pushData);

      expect(launchedStoreId(), _Data.storeId);
    });

    test('本機通知沒有帶餐廳：不記錄', () async {
      await initManager(launchPayload: jsonEncode(<String, String>{}));

      expect(FcmManager().initialArguments, isNull);
    });

    test('一般啟動：不記錄', () async {
      await initManager();

      expect(FcmManager().initialArguments, isNull);
    });
  });

  group('從背景點推播', () {
    /// 停在 [currentPage] 時點推播，回傳點擊後堆疊中唯一頁面收到的餐廳 id。
    Future<String?> tapPushOn(
      WidgetTester tester, {
      required String currentPage,
      required String expectedPage,
    }) async {
      await initManager();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          initialRoute: SplashPage.routeName,
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Text(settings.name!),
          ),
        ),
      );
      // ignore: unawaited_futures
      navigatorKey.currentState!.pushReplacementNamed(currentPage);
      await tester.pumpAndSettle();

      // 每次 init() 都會再註冊一個 listener，所以這裡會連續觸發多次；
      // 每次都清空堆疊，不影響最後的結果。
      await messenger.handlePlatformMessage(
        _Data.messagingChannel.name,
        _Data.messagingChannel.codec.encodeMethodCall(
          const MethodCall('Messaging#onMessageOpenedApp', {
            'data': _Data.pushData,
          }),
        ),
        (_) {},
      );
      await tester.pumpAndSettle();

      final page = find.text(expectedPage);
      expect(page, findsOneWidget);
      expect(find.byType(Text, skipOffstage: false), findsOneWidget);
      final arguments =
          ModalRoute.of(tester.element(page))!.settings.arguments
              as Tuple2<RestaurantEntity, dynamic>?;
      return arguments?.item1.id;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await SignInManager().loadPrefs();
    });

    testWidgets('停在登入頁：留在登入頁並帶上餐廳，不越過登入進主頁', (tester) async {
      final storeId = await tapPushOn(
        tester,
        currentPage: SignInPage.routeName,
        expectedPage: SignInPage.routeName,
      );

      expect(storeId, _Data.storeId);
    });

    testWidgets('已登入：堆疊只留一個帶著餐廳的主頁', (tester) async {
      SignInManager().accountDto = AccountModel(
        type: AccountType.google,
        uid: 'uid-1',
      );

      final storeId = await tapPushOn(
        tester,
        currentPage: MainPage.routeName,
        expectedPage: MainPage.routeName,
      );

      expect(storeId, _Data.storeId);
    });

    testWidgets('訪客：堆疊只留一個帶著餐廳的主頁', (tester) async {
      await SignInManager().markAsGuest();

      final storeId = await tapPushOn(
        tester,
        currentPage: MainPage.routeName,
        expectedPage: MainPage.routeName,
      );

      expect(storeId, _Data.storeId);
    });
  });
}
