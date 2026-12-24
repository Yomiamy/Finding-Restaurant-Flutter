import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_restaruant/app/constants/constants_barrel.dart';
import 'package:flutter_restaruant/data_layer/models/model_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show navigatorKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockSignInRepository extends Mock implements SignInRepository {}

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
  static const user = UserEntity(type: AccountTypeModel.google, uid: 'uid-1');
  static AccountModel get account =>
      AccountModel(type: AccountType.google, uid: 'uid-1');
  static const pushData = {Constants.fcmNotificationPayloadKeyStoreId: storeId};
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  setUpAll(() async {
    registerFallbackValue(AccountTypeModel.none);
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
    // 每次 init() 都會再註冊一個 listener，所以這裡會連續觸發多次；
    // 每次的結果都相同，不影響最後的狀態。
    Future<void> tapPush() => messenger.handlePlatformMessage(
      _Data.messagingChannel.name,
      _Data.messagingChannel.codec.encodeMethodCall(
        const MethodCall('Messaging#onMessageOpenedApp', {
          'data': _Data.pushData,
        }),
      ),
      (_) {},
    );

    String? storeIdOf(WidgetTester tester, Finder page) =>
        (ModalRoute.of(tester.element(page))!.settings.arguments
                as Tuple2<RestaurantEntity, dynamic>?)
            ?.item1
            .id;

    /// 停在主頁時點推播，回傳點擊後堆疊中唯一的主頁收到的餐廳 id。
    Future<String?> tapPushOnMain(WidgetTester tester) async {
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
      navigatorKey.currentState!.pushReplacementNamed(MainPage.routeName);
      await tester.pumpAndSettle();

      await tapPush();
      await tester.pumpAndSettle();

      expect(find.byType(Text, skipOffstage: false), findsOneWidget);
      return storeIdOf(tester, find.text(MainPage.routeName));
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await SignInManager().loadPrefs();
    });

    for (final (moment, delay) in [
      ('立刻', const Duration(milliseconds: 100)),
      ('稍後', const Duration(seconds: 2)),
    ]) {
      testWidgets('登入進行中點推播、$moment登入成功：進主頁並帶上這次的餐廳', (tester) async {
        final signIn = Completer<Tuple2<UserEntity?, AuthFailureReason?>>();
        final repository = _MockSignInRepository();
        when(
          () => repository.signInUp(
            accountType: any(named: 'accountType'),
            isSignUp: any(named: 'isSignUp'),
            mail: any(named: 'mail'),
            passwd: any(named: 'passwd'),
          ),
        ).thenAnswer(
          (invocation) async =>
              // 沒有既有憑證，自動登入失敗；等待中的是使用者按下的 Google 登入。
              invocation.namedArguments[#accountType] == AccountTypeModel.auto
              ? const Tuple2(null, null)
              : await signIn.future,
        );
        await initManager();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.delegate.supportedLocales,
            routes: {
              SplashPage.routeName: (_) => const Scaffold(),
              SignInPage.routeName: (_) => BlocProvider<SignInBloc>(
                create: (_) => SignInBloc(repository: repository),
                child: const SignInPage(),
              ),
              MainPage.routeName: (_) => const Text(MainPage.routeName),
            },
          ),
        );
        // 登入頁帶著較早一則推播的餐廳。
        // ignore: unawaited_futures
        navigatorKey.currentState!.pushReplacementNamed(
          SignInPage.routeName,
          arguments: const Tuple2<RestaurantEntity, dynamic>(
            RestaurantEntity(id: 'older-store'),
            null,
          ),
        );
        await tester.pumpAndSettle();
        final signInPage = tester.state(find.byType(SignInPage));
        BlocProvider.of<SignInBloc>(
          signInPage.context,
        ).add(GoogleSignInEvent());
        // 登入中有無限動畫，之後不能用 pumpAndSettle。
        await tester.pump();

        await tapPush();
        await tester.pump();
        await tester.pump(delay);
        // 仍是同一個登入頁：使用者輸入到一半的內容不會消失。
        expect(tester.state(find.byType(SignInPage)), same(signInPage));

        SignInManager().accountDto = _Data.account;
        signIn.complete(const Tuple2(_Data.user, null));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(SignInPage, skipOffstage: false), findsNothing);
        expect(storeIdOf(tester, find.text(MainPage.routeName)), _Data.storeId);
        expect(FcmManager().initialArguments, isNull);
      });
    }

    testWidgets('已登入：堆疊只留一個帶著餐廳的主頁', (tester) async {
      SignInManager().accountDto = _Data.account;

      expect(await tapPushOnMain(tester), _Data.storeId);
    });

    testWidgets('訪客：堆疊只留一個帶著餐廳的主頁', (tester) async {
      await SignInManager().markAsGuest();

      expect(await tapPushOnMain(tester), _Data.storeId);
    });
  });
}
