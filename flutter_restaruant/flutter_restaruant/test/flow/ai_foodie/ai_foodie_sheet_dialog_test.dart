import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/ai_foodie/ai_foodie_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/window_size.dart';

class _MockAiFoodieRepository extends Mock implements AiFoodieRepository {}

class _MockAiFoodieBloc extends MockBloc<AiFoodieEvent, AiFoodieState>
    implements AiFoodieBloc {}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  setUpAll(() {
    registerFallbackValue(const <AiFoodieMessage>[]);
    registerFallbackValue(const LoadInitialSuggestions());
  });

  Widget buildHost(AiFoodieBloc bloc) {
    return MaterialApp(
      locale: const Locale('zh', 'TW'),
      localizationsDelegates: delegates,
      supportedLocales: S.delegate.supportedLocales,
      theme: AppThemeData.materialLight,
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            key: const Key('open_ai_foodie_btn'),
            onPressed: () => AiFoodieSheet.show(context, bloc: bloc),
            child: const Text('Open AI'),
          ),
        ),
      ),
    );
  }

  group('AiFoodieSheet 自適應 Dialog 呈現（B4 / #1）', () {
    testWidgets(
      'expanded（1280×800）：Dialog 高度 ≤ 704、無 DraggableScrollableSheet 與拖曳把手、Enter 送出後捲到底',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        final repo = _MockAiFoodieRepository();
        when(() => repo.getInitialSuggestions()).thenAnswer(
          (_) async => List.generate(
            12,
            (i) => AiFoodieMessage.assistant(text: '建議 $i'),
          ),
        );
        when(
          () => repo.askAssistant(
            any(),
            history: any(named: 'history'),
            candidateRestaurants: any(named: 'candidateRestaurants'),
          ),
        ).thenAnswer((_) async => AiFoodieMessage.assistant(text: '收到'));

        final bloc = AiFoodieBloc(repository: repo);
        addTearDown(bloc.close);

        await tester.pumpWidget(buildHost(bloc));
        await tester.tap(find.byKey(const Key('open_ai_foodie_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(DraggableScrollableSheet), findsNothing);

        // 無 40×4 拖曳把手
        final handleFinder = find.descendant(
          of: find.byType(AiFoodieSheet),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.constraints?.maxWidth == 40 &&
                w.constraints?.maxHeight == 4,
          ),
        );
        expect(handleFinder, findsNothing);

        final dialogMaterial = find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(Material),
        );
        expect(
          tester.getSize(dialogMaterial.first).height,
          lessThanOrEqualTo(800 * 0.88),
        );

        // 外層 SingleChildScrollView 在 1280×800 下不需捲動（maxScrollExtent == 0）
        final outerScroll = find.descendant(
          of: find.byType(AiFoodieSheet),
          matching: find.byType(SingleChildScrollView),
        );
        expect(outerScroll, findsOneWidget);
        final outerScrollable = tester.state<ScrollableState>(
          find
              .descendant(of: outerScroll, matching: find.byType(Scrollable))
              .first,
        );
        expect(outerScrollable.position.maxScrollExtent, 0.0);

        // Enter 送出後訊息列表捲到底
        await tester.enterText(find.byType(TextField), '幫我找宵夜');
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        final listScrollable = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        );
        expect(listScrollable.position.maxScrollExtent, greaterThan(0));
        expect(
          listScrollable.position.pixels,
          closeTo(listScrollable.position.maxScrollExtent, 1.0),
        );
      },
    );

    testWidgets('矮視窗（915×412）加狀態列 24、鍵盤 200 與 4 行輸入：不溢出且輸入框完全可見（M2）', (
      tester,
    ) async {
      setWindowSize(tester, kShortExpandedWindow);
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);

      final repo = _MockAiFoodieRepository();
      when(
        () => repo.getInitialSuggestions(),
      ).thenAnswer((_) async => [AiFoodieMessage.assistant(text: '哈囉')]);

      final bloc = AiFoodieBloc(repository: repo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildHost(bloc));
      await tester.tap(find.byKey(const Key('open_ai_foodie_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '1\n2\n3\n4');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final outerScroll = find.descendant(
        of: find.byType(AiFoodieSheet),
        matching: find.byType(SingleChildScrollView),
      );
      final outerScrollable = tester.state<ScrollableState>(
        find
            .descendant(of: outerScroll, matching: find.byType(Scrollable))
            .first,
      );
      expect(outerScrollable.position.maxScrollExtent, greaterThan(0));

      final textFieldRect = tester.getRect(find.byType(TextField));
      expect(textFieldRect.top, greaterThanOrEqualTo(48.0));
      expect(textFieldRect.bottom, lessThanOrEqualTo(188.0));
    });

    testWidgets('鍵盤彈出跨過 280 高度門檻時不重建 TextField、不失焦（N1）', (tester) async {
      setWindowSize(tester, kShortExpandedWindow);
      tester.view.padding = const FakeViewPadding(top: 24);

      final repo = _MockAiFoodieRepository();
      when(
        () => repo.getInitialSuggestions(),
      ).thenAnswer((_) async => [AiFoodieMessage.assistant(text: '哈囉')]);

      final bloc = AiFoodieBloc(repository: repo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildHost(bloc));
      await tester.tap(find.byKey(const Key('open_ai_foodie_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      final editableBefore = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      final focusBefore = FocusManager.instance.primaryFocus;
      expect(focusBefore, isNotNull);

      // 鍵盤彈出 200：可用高度由 340 降為 140（跨過 _kDialogMinHeight 280）
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      await tester.pumpAndSettle();

      final editableAfter = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(identical(editableAfter, editableBefore), isTrue);
      expect(FocusManager.instance.primaryFocus, focusBefore);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '巢狀 Dialog：isRouletteVisible 狀態可在 Dialog 上開啟 DecisionRouletteDialog',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);
        final mockBloc = _MockAiFoodieBloc();
        final controller = StreamController<AiFoodieState>.broadcast();
        addTearDown(controller.close);

        whenListen(
          mockBloc,
          controller.stream,
          initialState: const AiFoodieState(),
        );

        await tester.pumpWidget(buildHost(mockBloc));
        await tester.tap(find.byKey(const Key('open_ai_foodie_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);

        controller.add(
          const AiFoodieState(
            isRouletteVisible: true,
            rouletteTitle: '今晚吃什麼？',
            rouletteOptions: ['拉麵', '壽司'],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DecisionRouletteDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('compact（390）維持 BottomSheet 與 DraggableScrollableSheet', (
      tester,
    ) async {
      setWindowSize(tester, kCompactWindow);
      final repo = _MockAiFoodieRepository();
      when(
        () => repo.getInitialSuggestions(),
      ).thenAnswer((_) async => [AiFoodieMessage.assistant(text: '哈囉')]);

      final bloc = AiFoodieBloc(repository: repo);
      addTearDown(bloc.close);

      await tester.pumpWidget(buildHost(bloc));
      await tester.tap(find.byKey(const Key('open_ai_foodie_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    });
  });
}
