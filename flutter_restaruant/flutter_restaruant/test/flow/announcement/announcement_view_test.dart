import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show appRootBuilder;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_root.dart';
import '../../helpers/window_size.dart';

class _MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

class _Data {
  static const notice = AnnouncementVisible(
    AnnouncementEntity(text: '系統維護中', isBlocking: false),
  );
  static const blocking = AnnouncementVisible(
    AnnouncementEntity(text: '請更新到最新版本', isBlocking: true),
  );
  static const checking = AnnouncementVisible(
    AnnouncementEntity(text: '請更新到最新版本', isBlocking: true),
    isChecking: true,
  );
  static final longText = '很長的公告文字，中英文寫在同一則。' * 60;
}

void main() {
  late _MockAnnouncementBloc bloc;

  setUp(() => bloc = _MockAnnouncementBloc());

  // 版面取代 builder 的 child（Navigator）：與 App 內的掛載點一致，上方沒有 Overlay。
  Future<void> pumpView(
    WidgetTester tester,
    AnnouncementVisible state, {
    Future<bool> Function(Uri uri)? onLaunchUri,
  }) => tester.pumpWidget(
    MaterialApp(
      builder: (context, _) => appRootBuilder(
        context,
        BlocProvider<AnnouncementBloc>.value(
          value: bloc,
          child: AnnouncementView(state: state, onLaunchUri: onLaunchUri),
        ),
      ),
    ),
  );

  testWidgets(
    '公告：有關閉、沒有重新檢查；阻擋：有重新檢查、沒有關閉',
    (tester) => withAppRootHandlers(() async {
      await pumpView(tester, _Data.notice);

      expect(find.text(_Data.notice.announcement.text), findsOneWidget);
      expect(
        tester.getSemantics(find.text(S.current.announcement_title)),
        isSemantics(namesRoute: true, isHeader: true),
      );
      // 少了它，螢幕閱讀器不會播報畫面名稱。
      expect(
        find.semantics.byPredicate((n) => n.flagsCollection.scopesRoute),
        findsOne,
      );
      expect(find.text(S.current.announcement_recheck), findsNothing);
      await tester.tap(find.text(S.current.announcement_close));
      verify(() => bloc.add(const AnnouncementDismissed())).called(1);

      await pumpView(tester, _Data.blocking);

      expect(find.text(_Data.blocking.announcement.text), findsOneWidget);
      expect(find.text(S.current.announcement_close), findsNothing);
      await tester.tap(find.text(S.current.announcement_recheck));
      verify(() => bloc.add(const AnnouncementCheckRequested())).called(1);
    }),
  );

  testWidgets(
    'macOS：沒有商店按鈕',
    (tester) => withAppRootHandlers(() async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await pumpView(tester, _Data.notice);

        expect(find.text(S.current.announcement_close), findsOneWidget);
        expect(find.text(S.current.announcement_open_store), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }),
  );

  for (final (platform, url) in const [
    (
      TargetPlatform.android,
      'https://play.google.com/store/apps/details?id=com.yomi.flutter_restaruant',
    ),
    (TargetPlatform.iOS, 'https://apps.apple.com/app/id1490223710'),
  ]) {
    testWidgets(
      '前往商店：${platform.name} 開啟本 App 的商店頁',
      (tester) => withAppRootHandlers(() async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          final launched = <Uri>[];
          await pumpView(
            tester,
            _Data.blocking,
            onLaunchUri: (uri) async {
              launched.add(uri);
              return true;
            },
          );

          await tester.tap(find.text(S.current.announcement_open_store));
          await tester.pump();

          expect(launched, [Uri.parse(url)]);
          expect(find.byType(SnackBar), findsNothing);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      }),
    );
  }

  testWidgets(
    '開啟商店回傳 false 或拋 Exception 時顯示提示，畫面維持',
    (tester) => withAppRootHandlers(() async {
      var attempts = 0;
      await pumpView(
        tester,
        _Data.notice,
        onLaunchUri: (_) async {
          if (++attempts == 1) return false;
          throw Exception('launcher error');
        },
      );
      final failed = find.text(S.current.announcement_open_store_failed);

      for (final attempt in [1, 2]) {
        await tester.tap(find.text(S.current.announcement_open_store));
        await tester.pumpAndSettle();

        expect(attempts, attempt);
        expect(failed.hitTestable(), findsOneWidget);
        expect(find.text(_Data.notice.announcement.text), findsOneWidget);

        // 等提示消失，下一輪的斷言才不會撿到上一則。
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(failed, findsNothing);
      }
      verifyNever(() => bloc.add(const AnnouncementDismissed()));
    }),
  );

  testWidgets(
    '檢查中時重新檢查按鈕停用',
    (tester) => withAppRootHandlers(() async {
      await pumpView(tester, _Data.checking);

      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, S.current.announcement_recheck),
      );
      expect(button.enabled, isFalse);
    }),
  );

  Rect dialogRect(WidgetTester tester) => tester.getRect(
    find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first,
  );

  testWidgets(
    '短文字：高度隨內容縮小，寬螢幕上寬度為 480',
    (tester) => withAppRootHandlers(() async {
      setWindowSize(tester, kExpandedWindow);
      await pumpView(tester, _Data.notice);

      final dialog = dialogRect(tester);
      expect(dialog.width, ThemeSize.size480);
      expect(dialog.height, lessThan(kExpandedWindow.height / 2));
    }),
  );

  testWidgets(
    '長文字：不被瀏海與系統列遮住',
    (tester) => withAppRootHandlers(() async {
      setWindowSize(tester, kCompactWindow);
      const safeArea = FakeViewPadding(top: 59, bottom: 34);
      tester.view
        ..padding = safeArea
        ..viewPadding = safeArea;
      await pumpView(
        tester,
        AnnouncementVisible(
          AnnouncementEntity(text: _Data.longText, isBlocking: false),
        ),
      );

      final dialog = dialogRect(tester);
      expect(dialog.top, greaterThanOrEqualTo(59));
      expect(dialog.bottom, lessThanOrEqualTo(kCompactWindow.height - 34));
    }),
  );

  for (final (size, keyboard) in const [
    (kCompactWindow, 336.0),
    (Size(667, 375), 200.0),
  ]) {
    testWidgets(
      '${size.width.toInt()}×${size.height.toInt()}：鍵盤收起前後位置不變，也不溢出',
      (tester) => withAppRootHandlers(() async {
        setWindowSize(tester, size);
        // 鍵盤蓋住底部安全區時，系統回報的 padding 為 0、viewPadding 不變。
        tester.view
          ..viewPadding = const FakeViewPadding(bottom: 34)
          ..viewInsets = FakeViewPadding(bottom: keyboard);
        await pumpView(tester, _Data.notice);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final withKeyboard = dialogRect(tester);

        tester.view
          ..padding = const FakeViewPadding(bottom: 34)
          ..viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();

        expect(dialogRect(tester), withKeyboard);
      }),
    );
  }

  for (final (size, locale) in const [
    (Size(320, 480), Locale('zh', 'TW')),
    (Size(320, 480), Locale('en')),
    (Size(568, 320), Locale('zh', 'TW')),
    (Size(568, 320), Locale('en')),
  ]) {
    for (final isBlocking in const [false, true]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()}、$locale、字級 2 倍、長文字'
        '（${isBlocking ? '阻擋' : '公告'}）：文字可捲動，所有按鈕可點擊',
        (tester) => withAppRootHandlers(() async {
          await S.load(locale);
          addTearDown(() => S.load(const Locale('zh', 'TW')));
          setWindowSize(tester, size);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          var launches = 0;
          await pumpView(
            tester,
            AnnouncementVisible(
              AnnouncementEntity(text: _Data.longText, isBlocking: isBlocking),
            ),
            onLaunchUri: (_) async {
              launches++;
              return true;
            },
          );
          final view = tester.element(find.byType(AnnouncementView));
          expect(MediaQuery.textScalerOf(view).scale(10), 20);

          final position = tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position;
          expect(position.maxScrollExtent, greaterThan(0));
          await tester.drag(find.byType(Scrollable), const Offset(0, -100));
          expect(position.pixels, greaterThan(0));

          await tester.tap(find.text(S.current.announcement_open_store));
          await tester.tap(
            find.text(
              isBlocking
                  ? S.current.announcement_recheck
                  : S.current.announcement_close,
            ),
          );

          expect(launches, 1);
          verify(
            () => bloc.add(
              isBlocking
                  ? const AnnouncementCheckRequested()
                  : const AnnouncementDismissed(),
            ),
          ).called(1);
        }),
      );
    }
  }
}
