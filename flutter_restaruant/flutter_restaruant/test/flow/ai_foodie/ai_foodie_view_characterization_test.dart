import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/data_layer/data_layer_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/features/utils/utils_barrel.dart';
import 'package:flutter_restaruant/flow/ai_foodie/ai_foodie_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

/// 特性測試：AI 覓食畫布在「全缺值／全有值」下的顯示與互動。
/// 修改斷言的期望值＝行為改變，必須在 PR 中說明；替換測試替身或排版不受限制。
class _MockRepo extends Mock implements AiFoodieRepository {}

class _Harness {
  _Harness(this.repo);
  final _MockRepo repo;
  final routeArgs = <Object?>[];
}

Future<_Harness> _pump(
  WidgetTester tester,
  Map<String, Object?> messageJson, {
  List<RestaurantEntity>? candidateRestaurants,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final repo = _MockRepo();
  when(
    () => repo.getInitialSuggestions(),
  ).thenAnswer((_) async => [AiFoodieMessage.fromJson(messageJson)]);
  when(
    () => repo.askAssistant(
      any(),
      history: any(named: 'history'),
      candidateRestaurants: any(named: 'candidateRestaurants'),
    ),
  ).thenAnswer(
    (inv) async =>
        AiFoodieMessage.assistant(text: '回覆：${inv.positionalArguments.first}'),
  );
  final h = _Harness(repo);
  await _pumpSheet(
    tester,
    AiFoodieBloc(
      repository: h.repo,
      candidateRestaurants: candidateRestaurants,
    ),
    routeArgs: h.routeArgs,
  );
  return h;
}

Future<void> _pumpSheet(
  WidgetTester tester,
  AiFoodieBloc bloc, {
  required List<Object?> routeArgs,
  Locale locale = const Locale('zh', 'TW'),
}) async {
  addTearDown(bloc.close);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      locale: locale,
      onGenerateRoute: (settings) {
        routeArgs.add(settings.arguments);
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
      home: Scaffold(body: AiFoodieSheet(bloc: bloc)),
    ),
  );
  await tester.pump();
  await tester.pump();
}

RestaurantEntity _navigated(_Harness h) =>
    (h.routeArgs.last as Tuple2<RestaurantEntity, dynamic>).item1;

class _Data {
  /// 欄位刻意與卡片 JSON 不同，用來確認導航帶的是真實店家而非卡片內容。
  static const RestaurantEntity realR1 = RestaurantEntity(
    id: 'r1',
    name: '野武士本店',
    rating: 4.3,
    phone: '02-1234-5678',
    favor: true,
  );

  static const Map<String, Object?> full = {
    'id': 'm1',
    'is_user': false,
    'text': '推薦如下',
    'created_at': '2026-09-24T12:00:00.000',
    'components': [
      {
        'component_type': 'comparison_matrix',
        'data': {
          'title': '精選對比',
          'items': [
            {
              'id': 'r1',
              'name': '野武士',
              'rating': 4,
              'price': '\$550',
              'highlights': ['串燒', '包廂', '深夜'],
              'address': '台北市中山區',
              'category': '日式',
              'image_url': 'https://img/1.jpg',
            },
          ],
        },
      },
      {
        'component_type': 'action_chip_group',
        'data': {
          'chips': [
            {
              'label': '找宵夜',
              'action': 'query',
              'payload': {'prompt': '深夜拉麵'},
            },
          ],
        },
      },
      {
        'component_type': 'decision_roulette',
        'data': {
          'title': '今晚吃啥',
          'options': ['A', 'B'],
        },
      },
      {'component_type': 'mystery', 'text': '降級文字'},
    ],
  };

  static const Map<String, Object?> missing = {
    'components': [
      {
        'component_type': 'comparison_matrix',
        'data': {
          'items': [<String, Object?>{}],
        },
      },
      {
        'component_type': 'action_chip_group',
        'data': {
          'chips': [
            {'label': '只有標籤', 'action': 'custom'},
          ],
        },
      },
      {
        'component_type': 'decision_roulette',
        'data': {
          'options': ['A', 'B'],
        },
      },
      {'component_type': 'mystery'},
    ],
  };
}

void main() {
  setUpAll(() async => S.load(const Locale('zh', 'TW')));

  testWidgets('英文語系下歡迎語與預設標籤皆為英文', (tester) async {
    addTearDown(() => S.load(const Locale('zh', 'TW')));
    await tester.binding.setSurfaceSize(const Size(800, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await S.load(const Locale('en'));

    await _pumpSheet(
      tester,
      AiFoodieBloc(repository: AiFoodieRepo()),
      routeArgs: [],
      locale: const Locale('en'),
    );

    expect(find.textContaining("I'm your AI foodie assistant"), findsOneWidget);
    for (final label in [
      '🍻 Group dinner, easy to chat',
      '🍷 Romantic date night',
      '🌙 Late-night eats',
      '💰 Great value for money',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('標題附上 App 版本號，讓截圖能對應到版本', (tester) async {
    await _pump(tester, _Data.full);

    expect(
      find.text('${S.current.ai_foodie_sheet_title} (v.1.2.3)'),
      findsOneWidget,
    );
  });

  group('全欄位有值', () {
    testWidgets('顯示', (tester) async {
      await _pump(tester, _Data.full);
      expect(find.text('推薦如下'), findsOneWidget);
      expect(find.text('精選對比'), findsOneWidget);
      expect(find.text('野武士'), findsOneWidget);
      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('日式'), findsOneWidget);
      expect(find.text('\$550'), findsOneWidget);
      expect(find.text('串燒'), findsOneWidget);
      expect(find.text('包廂'), findsOneWidget);
      expect(find.text('深夜'), findsNothing);
      expect(find.text('台北市中山區'), findsOneWidget);
      expect(find.text('找宵夜'), findsOneWidget);
      expect(find.text('今晚吃啥'), findsOneWidget);
      expect(find.text('降級文字'), findsOneWidget);
    });

    testWidgets('點比較卡片 → 導航參數', (tester) async {
      final h = await _pump(
        tester,
        _Data.full,
        candidateRestaurants: const [_Data.realR1],
      );
      await tester.tap(find.text('野武士'));
      await tester.pump();
      expect(_navigated(h), same(_Data.realR1));
    });

    testWidgets('點不在候選清單的比較卡片 → 不導航', (tester) async {
      for (final candidates in const <List<RestaurantEntity>?>[
        null,
        [],
        [RestaurantEntity(id: 'other', name: '別家')],
      ]) {
        final h = await _pump(
          tester,
          _Data.full,
          candidateRestaurants: candidates,
        );
        final card = find.ancestor(
          of: find.text('野武士'),
          matching: find.byType(InkWell),
        );
        expect(tester.widget<InkWell>(card.first).onTap, isNull);
        await tester.tap(find.text('野武士'));
        await tester.pump();
        expect(h.routeArgs, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('點 query chip → 送出 prompt，history 為 entity', (tester) async {
      final h = await _pump(tester, _Data.full);
      await tester.tap(find.text('找宵夜'));
      await tester.pump();
      await tester.pump();
      expect(find.text('深夜拉麵'), findsOneWidget);
      // history 是送出前的 state.messages（entity），與重新解析的同一份 JSON 相等
      final captured = verify(
        () => h.repo.askAssistant(
          any(),
          history: captureAny(named: 'history'),
          candidateRestaurants: any(named: 'candidateRestaurants'),
        ),
      ).captured;
      expect(captured.single, [AiFoodieMessage.fromJson(_Data.full)]);
    });

    testWidgets('點轉盤按鈕 → 開啟轉盤並帶標題', (tester) async {
      await _pump(tester, _Data.full);
      await tester.tap(find.text('今晚吃啥'));
      await tester.pump();
      await tester.pump();
      expect(find.text('今晚吃啥'), findsNWidgets(2));
    });
  });

  group('全欄位缺值', () {
    testWidgets('顯示', (tester) async {
      await _pump(tester, _Data.missing);
      expect(find.text(S.current.a2ui_comparison_matrix_title), findsOneWidget);
      expect(find.text(S.current.a2ui_comparison_item_name), findsOneWidget);
      expect(find.text('0.0'), findsNothing);
      expect(find.text('只有標籤'), findsOneWidget);
      expect(
        find.text(S.current.ai_foodie_roulette_default_title),
        findsOneWidget,
      );
      expect(find.text(S.current.a2ui_error_unknown_component), findsOneWidget);
      // 缺 is_user → 助理訊息：header 與訊息頭像各一個 auto_awesome
      expect(find.byIcon(Icons.auto_awesome), findsNWidgets(2));
    });

    testWidgets('點比較卡片 → 不導航', (tester) async {
      final h = await _pump(
        tester,
        _Data.missing,
        candidateRestaurants: const [_Data.realR1],
      );
      await tester.tap(find.text(S.current.a2ui_comparison_item_name));
      await tester.pump();
      expect(h.routeArgs, isEmpty);
    });

    testWidgets('點轉盤按鈕 → 轉盤標題為預設', (tester) async {
      await _pump(tester, _Data.missing);
      await tester.tap(find.text(S.current.ai_foodie_roulette_default_title));
      await tester.pump();
      await tester.pump();
      expect(
        find.text(S.current.ai_foodie_roulette_default_title),
        findsNWidgets(2),
      );
    });

    testWidgets('點未知 action chip → 無動作', (tester) async {
      final h = await _pump(tester, _Data.missing);
      await tester.tap(find.text('只有標籤'));
      await tester.pump();
      verifyNever(
        () => h.repo.askAssistant(
          any(),
          history: any(named: 'history'),
          candidateRestaurants: any(named: 'candidateRestaurants'),
        ),
      );
    });
  });
}
