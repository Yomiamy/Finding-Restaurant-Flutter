import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/app/constants/constants_barrel.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/manager/manager_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/signinup/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/splash/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/app_root.dart';
import '../../helpers/main_page.dart';

class _MockSignInRepository extends Mock implements SignInRepository {}

class _MockMainBloc extends MockBloc<MainEvent, MainState>
    implements MainBloc {}

class _Data {
  static const storeId = 'store-1';
  static const mail = 'user@example.com';
  static const passwd = 'passwd';
  static const user = UserEntity(type: AccountTypeModel.google, uid: 'uid-1');
}

/// 點推播冷啟動：Splash → （登入頁）→ 主頁 → 推播指定的餐廳詳情頁。
void main() {
  setUpAll(() => registerFallbackValue(AccountTypeModel.none));

  late _MockSignInRepository signInRepository;

  setUp(() {
    signInRepository = _MockSignInRepository();
    // 永不完成的初始化：廣告停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
  });

  tearDown(() async {
    FcmManager().initialArguments = null;
    await getIt.reset();
  });

  /// 主頁載入中有無限動畫，不能用 pumpAndSettle。
  Future<void> pumpTransitions(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// 從 Splash 啟動 App，回傳詳情頁收到的餐廳 id；沒開詳情頁則為 null。
  Future<String?> launch(
    WidgetTester tester, {
    required String? pushedStoreId,
    bool isGuest = false,
    UserEntity? autoSignInUser,
    Future<void> Function()? onSignInPage,
  }) async {
    SharedPreferences.setMockInitialValues({
      Constants.prefKeyGuestMode: isGuest,
    });
    await SignInManager().loadPrefs();
    FcmManager().initialArguments = pushedStoreId == null
        ? null
        : Tuple2<RestaurantEntity, dynamic>(
            RestaurantEntity(id: pushedStoreId),
            null,
          );

    when(
      () => signInRepository.signInUp(
        accountType: any(named: 'accountType'),
        isSignUp: any(named: 'isSignUp'),
        mail: any(named: 'mail'),
        passwd: any(named: 'passwd'),
      ),
    ).thenAnswer((invocation) async {
      final isAuto =
          invocation.namedArguments[#accountType] == AccountTypeModel.auto;
      return Tuple2(isAuto ? autoSignInUser : _Data.user, null);
    });
    final mainBloc = _MockMainBloc();
    whenListen(
      mainBloc,
      const Stream<MainState>.empty(),
      initialState: const MainInitial(),
    );

    String? openedStoreId;
    await withAppRootHandlers(() async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.delegate.supportedLocales,
          initialRoute: SplashPage.routeName,
          routes: {
            SplashPage.routeName: (_) => const SplashPage(),
            SignInPage.routeName: (_) => BlocProvider<SignInBloc>(
              create: (_) => SignInBloc(repository: signInRepository),
              child: const SignInPage(),
            ),
            MainPage.routeName: (_) => BlocProvider<MainBloc>.value(
              value: mainBloc,
              child: mainPageWithoutAnnouncement(),
            ),
            RestaurantDetailPage.routeName: (context) {
              final args =
                  ModalRoute.of(context)!.settings.arguments
                      as Tuple2<RestaurantEntity, dynamic>;
              openedStoreId = args.item1.id;
              return const Scaffold();
            },
          },
        ),
      );
      await pumpTransitions(tester);
      if (onSignInPage != null) {
        expect(find.byType(SignInPage), findsOneWidget);
        await onSignInPage();
        await pumpTransitions(tester);
      }

      expect(find.byType(MainPage, skipOffstage: false), findsOneWidget);
      expect(find.byType(SignInPage, skipOffstage: false), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
    return openedStoreId;
  }

  group('點推播冷啟動', () {
    testWidgets('已登入：自動登入後打開推播指定的餐廳', (tester) async {
      final opened = await launch(
        tester,
        pushedStoreId: _Data.storeId,
        autoSignInUser: _Data.user,
      );

      expect(opened, _Data.storeId);
      expect(FcmManager().initialArguments, isNull);
    });

    testWidgets('自動登入失敗、改以訪客繼續：仍打開推播指定的餐廳', (tester) async {
      final opened = await launch(
        tester,
        pushedStoreId: _Data.storeId,
        onSignInPage: () async {
          final guestButton = find.text(S.current.continue_as_guest);
          await tester.ensureVisible(guestButton);
          await tester.tap(guestButton);
        },
      );

      expect(opened, _Data.storeId);
      expect(SignInManager().isGuest, isTrue);
    });

    for (final (action, isSignUp) in [
      ('Email 登入', false),
      ('Email 註冊', true),
    ]) {
      testWidgets('自動登入失敗、改以 $action：仍打開推播指定的餐廳', (tester) async {
        final opened = await launch(
          tester,
          pushedStoreId: _Data.storeId,
          onSignInPage: () async {
            final fields = find.byType(TextFormField);
            await tester.enterText(fields.first, _Data.mail);
            await tester.enterText(fields.last, _Data.passwd);
            final button = find.text(
              isSignUp ? S.current.signup_title : S.current.signin_btn_title,
            );
            await tester.ensureVisible(button);
            await tester.tap(button);
          },
        );

        expect(opened, _Data.storeId);
        verify(
          () => signInRepository.signInUp(
            accountType: AccountTypeModel.mail,
            isSignUp: isSignUp,
            mail: _Data.mail,
            passwd: _Data.passwd,
          ),
        ).called(1);
      });
    }

    testWidgets('訪客：略過登入頁，直接打開推播指定的餐廳', (tester) async {
      final opened = await launch(
        tester,
        pushedStoreId: _Data.storeId,
        isGuest: true,
      );

      expect(opened, _Data.storeId);
    });
  });

  testWidgets('一般啟動：自動登入後停在主頁，不打開詳情頁', (tester) async {
    final opened = await launch(
      tester,
      pushedStoreId: null,
      autoSignInUser: _Data.user,
    );

    expect(opened, isNull);
  });
}
