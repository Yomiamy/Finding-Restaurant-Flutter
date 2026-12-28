import 'dart:async';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/flow/announcement/announcement_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _Data {
  static const notice = AnnouncementEntity(text: '系統維護中', isBlocking: false);
  static const blocking = AnnouncementEntity(text: '請更新', isBlocking: true);
  static const both = [('公告', notice), ('阻擋', blocking)];
}

/// 底下的頁面：按鈕可換頁、輸入框可輸入。
class _Page extends StatelessWidget {
  const _Page(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text(title),
        FilledButton(
          onPressed: () => Navigator.of(context).pushNamed('/main'),
          child: const Text('下一頁'),
        ),
        const TextField(),
      ],
    ),
  );
}

Future<void> _pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// 一次完整的 predictive back 手勢，訊息順序與 Android engine 相同。
///
/// 回傳路由有沒有接下手勢；沒有接下時，框架在放開後改走返回鍵的流程。
Future<bool> _swipeBack(WidgetTester tester) async {
  const channel = SystemChannels.backGesture;
  Future<Object?> send(String method, [Object? arguments]) async {
    final reply = await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, arguments)),
          null,
        );
    await tester.pump();
    return channel.codec.decodeEnvelope(reply!);
  }

  Map<String, Object> event(double progress) => {
    'touchOffset': [5.0, 300.0],
    'progress': progress,
    'swipeEdge': 0,
  };

  final claimed = await send('startBackGesture', event(0));
  await send('updateBackGestureProgress', event(0.35));
  await send('commitBackGesture');
  await tester.pumpAndSettle();
  return claimed == true;
}

/// 記錄框架送給 Android 的返回開關。
List<bool> _recordHandlesBack(WidgetTester tester) {
  final values = <bool>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
      values.add(call.arguments as bool);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  // lifecycle 為 null 時框架不會送出。
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  return values;
}

bool _isFocused(WidgetTester tester, String label) =>
    Focus.of(tester.element(find.text(label))).hasPrimaryFocus;

void main() {
  final navigatorKey = GlobalKey<NavigatorState>();
  late _MockAnnouncementRepository repo;
  late Completer<AnnouncementEntity?> check;

  setUp(() {
    repo = _MockAnnouncementRepository();
    // 呼叫當下才建立：setUp 不在 FakeAsync 內，在這裡建立的 Completer 不受 pump 驅動。
    when(() => repo.check()).thenAnswer((_) => (check = Completer()).future);
    when(() => repo.markDismissed(any())).thenAnswer((_) async {});
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Widget home = const _Page('登入頁'),
  }) => tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      home: home,
      routes: {'/main': (_) => const _Page('主頁')},
      builder: (_, child) => BlocProvider(
        create: (_) =>
            AnnouncementBloc(repository: repo)
              ..add(const AnnouncementCheckRequested()),
        child: AnnouncementGate(
          navigatorKey: navigatorKey,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );

  /// 讓檢查得到 [result]，並確認畫面跟著更新。
  Future<void> completeCheck(
    WidgetTester tester,
    AnnouncementEntity? result,
  ) async {
    check.complete(result);
    await tester.pumpAndSettle();
    expect(
      find.byType(AnnouncementView),
      result == null ? findsNothing : findsOneWidget,
    );
  }

  Future<void> closeNotice(WidgetTester tester) async {
    await tester.tap(find.text(S.current.announcement_close));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementView), findsNothing);
  }

  Future<void> goToMainPage(WidgetTester tester) async {
    await tester.tap(find.text('下一頁'));
    await tester.pumpAndSettle();
    expect(find.text('主頁'), findsOneWidget);
  }

  /// 登入成功與點推播的換頁方式。
  void clearStackToMainPage() => unawaited(
    navigatorKey.currentState?.pushNamedAndRemoveUntil('/main', (_) => false),
  );

  group('時序', () {
    testWidgets('抓取沒有結果時，底下頁面可操作、可換頁', (tester) async {
      await pumpApp(tester);

      await tester.enterText(find.byType(TextField), 'user@example.com');
      expect(find.text('user@example.com'), findsOneWidget);
      await goToMainPage(tester);

      expect(find.byType(AnnouncementView), findsNothing);
    });

    testWidgets('第一幀即有結果時會顯示', (tester) async {
      when(() => repo.check()).thenAnswer((_) async => _Data.notice);
      await pumpApp(tester);
      await tester.pumpAndSettle();

      expect(find.text(_Data.notice.text), findsOneWidget);
    });

    testWidgets('停在登入頁時完成會顯示', (tester) async {
      await pumpApp(tester);
      await completeCheck(tester, _Data.notice);
    });

    testWidgets('停在主頁時完成會顯示', (tester) async {
      await pumpApp(tester);
      await goToMainPage(tester);
      await completeCheck(tester, _Data.notice);
    });

    testWidgets('檢查完成前與結果為 null 時，從未出現 AnnouncementView', (tester) async {
      Future<void> expectNeverShown() async {
        for (var i = 0; i < 5; i++) {
          expect(find.byType(AnnouncementView), findsNothing);
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await pumpApp(tester);
      await expectNeverShown();
      check.complete(null);
      await expectNeverShown();
    });
  });

  group('換頁與狀態保留', () {
    for (final (name, announcement) in _Data.both) {
      testWidgets('顯示期間 pushNamedAndRemoveUntil 清空堆疊，$name仍在，焦點也留在公告', (
        tester,
      ) async {
        await pumpApp(tester);
        await completeCheck(tester, announcement);
        final scope = FocusScope.of(
          tester.element(find.text(announcement.text)),
        );
        expect(scope.hasFocus, isTrue);

        clearStackToMainPage();
        await tester.pumpAndSettle();

        expect(scope.hasFocus, isTrue);
        expect(find.text(announcement.text), findsOneWidget);
        expect(find.text('主頁'), findsOneWidget);
        expect(find.text('登入頁', skipOffstage: false), findsNothing);
      });
    }

    testWidgets('顯示期間底下頁面自行 pop，公告仍在', (tester) async {
      await pumpApp(tester);
      await goToMainPage(tester);
      await completeCheck(tester, _Data.notice);

      navigatorKey.currentState?.pop();
      await tester.pumpAndSettle();

      expect(find.byType(AnnouncementView), findsOneWidget);
      expect(find.text('主頁', skipOffstage: false), findsNothing);
    });

    testWidgets('鍵盤開著時顯示公告，鍵盤收起；關閉後輸入內容仍在，且 TextField 的 Element 是同一個', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.enterText(find.byType(TextField), 'user@example.com');
      final field = tester.element(find.byType(TextField));
      expect(tester.testTextInput.isVisible, isTrue);

      await completeCheck(tester, _Data.notice);
      expect(tester.testTextInput.isVisible, isFalse);

      await closeNotice(tester);
      expect(find.text('user@example.com'), findsOneWidget);
      expect(tester.element(find.byType(TextField)), same(field));
      expect(tester.testTextInput.isVisible, isTrue);
    });
  });

  group('返回鍵（Android）', () {
    testWidgets('對照組：沒有公告時手勢會 pop', (tester) async {
      await pumpApp(tester);
      await goToMainPage(tester);

      // 沒接下也會經由返回鍵流程 pop，只看換頁證明不了模擬有效。
      expect(await _swipeBack(tester), isTrue);

      expect(find.text('登入頁'), findsOneWidget);
    });

    for (final (name, back) in const [
      ('返回鍵', _pressBack),
      ('手勢', _swipeBack),
    ]) {
      testWidgets('公告：$name只關閉公告，底下頁面不變，之後返回恢復正常', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, _Data.notice);

        await back(tester);
        expect(find.byType(AnnouncementView), findsNothing);
        expect(find.text('主頁'), findsOneWidget);
        verify(() => repo.markDismissed(_Data.notice.text)).called(1);

        await back(tester);
        expect(find.text('登入頁'), findsOneWidget);
      });

      testWidgets('阻擋：$name不解除，也不 pop 底下頁面', (tester) async {
        await pumpApp(tester);
        await goToMainPage(tester);
        await completeCheck(tester, _Data.blocking);

        await back(tester);

        expect(find.byType(AnnouncementView), findsOneWidget);
        expect(navigatorKey.currentState?.canPop(), isTrue);
      });
    }

    testWidgets('最上層是 dialog 時，返回只關閉公告，dialog 仍在；再按一次才關閉 dialog', (
      tester,
    ) async {
      await pumpApp(tester);
      unawaited(
        showDialog<void>(
          context: tester.element(find.text('登入頁')),
          builder: (_) => const Dialog(child: Text('對話框')),
        ),
      );
      await tester.pumpAndSettle();
      await completeCheck(tester, _Data.notice);

      await _pressBack(tester);
      expect(find.byType(AnnouncementView), findsNothing);
      expect(find.text('對話框'), findsOneWidget);

      await _pressBack(tester);
      expect(find.text('對話框'), findsNothing);
      expect(find.text('登入頁'), findsOneWidget);
    });
  });

  group('系統返回開關（setFrameworkHandlesBack）', () {
    for (final (name, announcement) in _Data.both) {
      testWidgets('$name：清堆疊的轉場途中每一幀都是 true，返回也由 App 處理', (tester) async {
        final handlesBack = _recordHandlesBack(tester);
        await pumpApp(tester);
        await completeCheck(tester, announcement);

        clearStackToMainPage();
        await tester.pump();
        // 轉場結束時會再送一次正確的值，只能在途中逐幀檢查。
        for (var i = 0; i < 6; i++) {
          expect(tester.hasRunningAnimations, isTrue);
          expect(handlesBack.lastOrNull, isTrue, reason: '第 ${i + 1} 次取樣');
          await tester.pump(const Duration(milliseconds: 50));
        }
        // 開關只決定系統會不會問 App；新路由也要攔得住，才不會退到背景。
        expect(await tester.binding.handlePopRoute(), isTrue);
      });
    }

    for (final (name, home, hasSecondPage, expected) in const [
      ('單頁', _Page('登入頁'), false, false),
      ('兩頁', _Page('登入頁'), true, true),
      (
        '底下頁面有自己的 PopScope 時',
        PopScope<void>(canPop: false, child: _Page('登入頁')),
        false,
        true,
      ),
    ]) {
      testWidgets('關閉後送出正確的值：$name為 $expected', (tester) async {
        final handlesBack = _recordHandlesBack(tester);
        await pumpApp(tester, home: home);
        if (hasSecondPage) await goToMainPage(tester);
        await completeCheck(tester, _Data.notice);
        expect(handlesBack.lastOrNull, isTrue);
        handlesBack.clear();

        await closeNotice(tester);

        expect(handlesBack.lastOrNull, expected);
      });
    }

    testWidgets('轉場途中關閉公告，最後為 false', (tester) async {
      final handlesBack = _recordHandlesBack(tester);
      await pumpApp(tester);
      await completeCheck(tester, _Data.notice);

      clearStackToMainPage();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await closeNotice(tester);

      expect(handlesBack.lastOrNull, isFalse);
    });
  });

  group('隔離與焦點', () {
    for (final (name, announcement) in _Data.both) {
      testWidgets('$name：置中對話框加半透明遮罩，底下看得到；點遮罩不關閉，也點不到底下', (tester) async {
        await pumpApp(tester);
        final button = tester.getCenter(find.text('下一頁'));
        await completeCheck(tester, announcement);

        final dialog = tester.getRect(
          find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(dialog.center, tester.getCenter(find.byType(AnnouncementView)));
        expect(
          find.byWidgetPredicate(
            (w) => w is ModalBarrier && w.color == Colors.black54,
          ),
          findsOneWidget,
        );
        expect(find.text('登入頁'), findsOneWidget);

        // 按鈕在對話框之外，點到的是遮罩。
        expect(dialog.contains(button), isFalse);
        await tester.tapAt(button);
        await tester.pumpAndSettle();

        expect(find.byType(AnnouncementView), findsOneWidget);
        expect(find.text('登入頁'), findsOneWidget);
      });
    }

    testWidgets('顯示期間底下按鈕點不到，語意樹找不到底下內容，Tab 只在公告內移動', (tester) async {
      await pumpApp(tester);
      final button = find.text('下一頁', skipOffstage: false);
      final buttonSemantics = find.semantics.byLabel('下一頁');
      expect(button.hitTestable(), findsOneWidget);
      expect(buttonSemantics, findsOne);

      await completeCheck(tester, _Data.blocking);
      expect(button.hitTestable(), findsNothing);
      expect(buttonSemantics, findsNothing);
      expect(find.semantics.byLabel(_Data.blocking.text), findsOne);

      // 走過兩個按鈕後回到第一個，離不開公告。
      for (final label in [
        S.current.announcement_open_store,
        S.current.announcement_recheck,
        S.current.announcement_open_store,
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_isFocused(tester, label), isTrue, reason: label);
      }
    });

    testWidgets('關閉後按 Tab 可回到頁面內的按鈕', (tester) async {
      await pumpApp(tester);
      await completeCheck(tester, _Data.notice);
      await closeNotice(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(_isFocused(tester, '下一頁'), isTrue);
    });

    testWidgets('檢查結果為 null 時不動既有焦點', (tester) async {
      await pumpApp(tester);
      await tester.showKeyboard(find.byType(TextField));
      // 檢查期間切到別的視窗（macOS）：View 把焦點停在 rootScope，
      // 此時對頁面 requestFocus() 會把焦點搶回輸入框。
      tester.binding.handleViewFocusChanged(
        ViewFocusEvent(
          viewId: tester.view.viewId,
          state: ViewFocusState.unfocused,
          direction: ViewFocusDirection.undefined,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);

      await completeCheck(tester, null);

      final focusManager = FocusManager.instance;
      expect(focusManager.primaryFocus, focusManager.rootScope);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  });
}
