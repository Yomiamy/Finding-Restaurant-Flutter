import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/flow/favor/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockAutocompleteRepository extends Mock
    implements YelpAutocompleteRepository {}

class _MockMainBloc extends MockBloc<MainEvent, MainState>
    implements MainBloc {}

class _Data {
  static const notice = AnnouncementEntity(text: '系統維護中', isBlocking: false);
  static const blocking = AnnouncementEntity(text: '請更新', isBlocking: true);
  static const both = [('公告', notice), ('阻擋', blocking)];
  static const pushed = Tuple2<RestaurantEntity, dynamic>(
    RestaurantEntity(id: 'store-1'),
    null,
  );
}

/// 主頁的公告：何時出現、如何關閉，以及換頁時不會遺漏。
void main() {
  final navigatorKey = GlobalKey<NavigatorState>();
  late _MockAnnouncementRepository repo;
  late _MockMainBloc mainBloc;
  late Completer<AnnouncementEntity?> check;

  setUp(() {
    repo = _MockAnnouncementRepository();
    // 呼叫當下才建立：setUp 不在 FakeAsync 內，在這裡建立的 Completer 不受 pump 驅動。
    when(() => repo.check()).thenAnswer((_) => (check = Completer()).future);
    mainBloc = _MockMainBloc();
    whenListen(
      mainBloc,
      const Stream<MainState>.empty(),
      initialState: const Success(summaryInfos: []),
    );
    // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
  });
  tearDown(getIt.reset);

  /// App 啟動後停在登入頁；公告的 bloc 與 `main.dart` 一樣掛在 Navigator 之上。
  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    BlocProvider<AnnouncementBloc>(
      create: (_) =>
          AnnouncementBloc(repository: repo)
            ..add(const AnnouncementCheckRequested()),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        localizationsDelegates: const [S.delegate],
        supportedLocales: S.delegate.supportedLocales,
        home: const Scaffold(body: Text('登入頁')),
        routes: {
          MainPage.routeName: (_) => BlocProvider<MainBloc>.value(
            value: mainBloc,
            child: const MainPage(),
          ),
          FavorPage.routeName: (_) => const Scaffold(body: Text('收藏頁')),
          RestaurantDetailPage.routeName: (_) => const Scaffold(
            body: Column(children: [Text('詳情頁'), TextField()]),
          ),
        },
      ),
    ),
  );

  /// 登入成功與點推播的換頁方式：清空堆疊，建立新的主頁。
  Future<void> goToMainPage(WidgetTester tester, {Object? arguments}) async {
    unawaited(
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        MainPage.routeName,
        (_) => false,
        arguments: arguments,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MainPage, skipOffstage: false), findsOneWidget);
  }

  Future<void> completeCheck(
    WidgetTester tester,
    AnnouncementEntity? result,
  ) async {
    check.complete(result);
    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('進主頁才檢查：停在登入頁時不檢查也不顯示', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    verifyNever(() => repo.check());

    await goToMainPage(tester);
    verify(() => repo.check()).called(1);
    expect(find.byType(AnnouncementView), findsNothing);

    await completeCheck(tester, _Data.notice);
    expect(find.text(_Data.notice.text), findsOneWidget);
  });

  testWidgets('沒有公告時不顯示', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await completeCheck(tester, null);

    expect(find.byType(AnnouncementView), findsNothing);
  });

  for (final (name, announcement) in _Data.both) {
    group(name, () {
      testWidgets('置中顯示，點空白處不關閉', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, announcement);
        expect(
          tester.getCenter(
            find
                .descendant(
                  of: find.byType(Dialog),
                  matching: find.byType(Material),
                )
                .first,
          ),
          tester.getCenter(find.byType(MaterialApp)),
        );
        expect(find.byType(MainPage), findsOneWidget);
        // 螢幕閱讀器只讀得到公告，並會播報畫面名稱。
        expect(find.semantics.byLabel(S.current.main_page_title), findsNothing);
        expect(
          find.semantics.byPredicate((n) => n.flagsCollection.scopesRoute),
          findsOne,
        );

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(find.text(announcement.text), findsOneWidget);
      });

      testWidgets('顯示期間點推播重建主頁，仍只有一個', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, announcement);

        await goToMainPage(tester);

        expect(find.text(announcement.text), findsOneWidget);
        // 關掉就要回到主頁，底下不能還疊著一個。
        when(() => repo.check()).thenAnswer((_) async => null);
        await tapAndSettle(
          tester,
          announcement.isBlocking
              ? S.current.announcement_recheck
              : S.current.announcement_close,
        );
        expect(
          find.byType(AnnouncementView, skipOffstage: false),
          findsNothing,
        );
        expect(find.byType(MainPage), findsOneWidget);
      });

      testWidgets('顯示期間點推播開詳情頁，公告仍在最上層', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, announcement);

        await goToMainPage(tester, arguments: _Data.pushed);

        expect(find.text('詳情頁'), findsOneWidget);
        expect(find.text(announcement.text).hitTestable(), findsOneWidget);
      });

      testWidgets('登出回登入頁時不留在登入頁，重新進主頁再顯示', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, announcement);

        unawaited(
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('登入頁')),
            ),
            (_) => false,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AnnouncementView), findsNothing);

        await goToMainPage(tester);
        expect(find.text(announcement.text), findsOneWidget);
      });
    });
  }

  testWidgets('公告：返回鍵只關閉公告，這次啟動重建主頁也不再出現', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await completeCheck(tester, _Data.notice);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementView), findsNothing);
    expect(find.byType(MainPage), findsOneWidget);

    await goToMainPage(tester);
    expect(find.byType(AnnouncementView), findsNothing);
    verify(() => repo.check()).called(1);
  });

  testWidgets('阻擋：返回鍵不解除；重新檢查後仍需阻擋就留著，不需要才關閉', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await completeCheck(tester, _Data.blocking);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_Data.blocking.text), findsOneWidget);

    await tapAndSettle(tester, S.current.announcement_recheck);
    await completeCheck(tester, _Data.blocking);
    expect(find.text(_Data.blocking.text), findsOneWidget);

    await tapAndSettle(tester, S.current.announcement_recheck);
    await completeCheck(tester, null);
    expect(find.byType(AnnouncementView), findsNothing);
    expect(find.byType(MainPage), findsOneWidget);
  });

  /// 點推播重建主頁，停在換頁動畫途中：新舊主頁同時存在。
  Future<void> startRebuildingMainPage(WidgetTester tester) async {
    unawaited(
      navigatorKey.currentState?.pushNamedAndRemoveUntil(
        MainPage.routeName,
        (_) => false,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byType(MainPage, skipOffstage: false), findsNWidgets(2));
  }

  testWidgets('點推播換頁途中公告出現：只顯示一個', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await startRebuildingMainPage(tester);

    await completeCheck(tester, _Data.notice);
    expect(find.byType(AnnouncementDialog), findsOneWidget);

    await tapAndSettle(tester, S.current.announcement_close);
    expect(find.byType(AnnouncementDialog), findsNothing);
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets('阻擋：重新檢查途中點推播，換頁動畫未完就解除，不會多關掉主頁', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await completeCheck(tester, _Data.blocking);
    await tester.tap(find.text(S.current.announcement_recheck));
    await tester.pump();
    await startRebuildingMainPage(tester);

    await completeCheck(tester, null);

    expect(find.byType(AnnouncementDialog), findsNothing);
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets('點側邊選單的同時公告出現：選單頁在底下，公告在最上層', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.current.favorite_stores));
    await completeCheck(tester, _Data.blocking);

    expect(find.text('收藏頁'), findsOneWidget);
    expect(find.text(_Data.blocking.text).hitTestable(), findsOneWidget);
  });

  /// 進主頁後點搜尋；定位沒有回應，由主頁的 2 秒逾時接手。
  Future<void> tapSearchWithPendingLocation(WidgetTester tester) async {
    const geolocator = MethodChannel('flutter.baseflow.com/geolocator');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      geolocator,
      (_) => Completer<Object?>().future,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(geolocator, null));
    getIt.registerSingleton<YelpAutocompleteRepository>(
      _MockAutocompleteRepository(),
    );
    await pumpApp(tester);
    await goToMainPage(tester);
    await tester.tap(find.byKey(const Key('main_page_search_button')));
  }

  testWidgets('阻擋：重新檢查途中定位逾時，搜尋不打開，解除後回到主頁', (tester) async {
    await tapSearchWithPendingLocation(tester);
    await completeCheck(tester, _Data.blocking);
    await tester.tap(find.text(S.current.announcement_recheck));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await completeCheck(tester, null);

    expect(find.byType(AnnouncementView), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(MainPage), findsOneWidget);
  });

  for (final (name, announcement) in [('沒有公告', null), ..._Data.both]) {
    testWidgets('點搜尋後等定位時檢查完成（$name）：有公告就不打開搜尋', (tester) async {
      await tapSearchWithPendingLocation(tester);
      await completeCheck(tester, announcement);
      expect(find.byType(TextField), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final hasAnnouncement = announcement != null;
      expect(
        find.byType(TextField),
        hasAnnouncement ? findsNothing : findsOneWidget,
      );
      expect(
        find.byType(AnnouncementView).hitTestable(),
        hasAnnouncement ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('在其他頁打字時出現：鍵盤收起，關閉後內容與焦點都還在', (tester) async {
    await pumpApp(tester);
    await goToMainPage(tester);
    unawaited(
      navigatorKey.currentState?.pushNamed(RestaurantDetailPage.routeName),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '拉麵');
    expect(tester.testTextInput.isVisible, isTrue);

    await completeCheck(tester, _Data.notice);
    expect(find.text(_Data.notice.text), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    await tapAndSettle(tester, S.current.announcement_close);
    expect(find.text('詳情頁'), findsOneWidget);
    expect(find.text('拉麵'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
  });
}
