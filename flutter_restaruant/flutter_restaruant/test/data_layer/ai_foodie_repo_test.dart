import 'dart:convert';
import 'dart:ui';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_restaruant/data_layer/data_layer_barrel.dart';
import 'package:flutter_restaruant/domain/domain_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAI extends Mock implements FirebaseAI {}

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

void main() {
  group('AiFoodieSchema Tests', () {
    test('aiFoodieResponseSchema 包含完整的文字與元件約束', () {
      expect(aiFoodieResponseSchema.properties?['text'], isNotNull);
      expect(aiFoodieResponseSchema.properties?['components'], isNotNull);

      final componentsSchema = aiFoodieResponseSchema.properties?['components'];
      final itemSchema = componentsSchema?.items;
      expect(itemSchema, isNotNull);

      final componentTypeSchema = itemSchema?.properties?['component_type'];
      expect(componentTypeSchema, isNotNull);
      expect(
        componentTypeSchema?.enumValues,
        containsAll([
          'comparison_matrix',
          'action_chip_group',
          'decision_roulette',
        ]),
      );
      expect(componentTypeSchema?.enumValues?.length, 3);
    });
  });

  group('AiFoodieRepo Unit Tests', () {
    test('askAssistant 正確解析包含對比與行動標籤之合法 JSON 回應', () async {
      final sampleJson = jsonEncode({
        'text': '已為您找到 2 間優質聚餐推薦：',
        'components': [
          {
            'component_type': 'comparison_matrix',
            'data': {
              'title': '精選對比',
              'items': [
                {
                  'id': 'rest_1',
                  'name': '頂級居酒屋',
                  'rating': 4.8,
                  'price': '\$600/人',
                  'highlights': ['氣氛極佳', '特色串燒'],
                  'address': '台北市中山區',
                  'category': '日式',
                },
              ],
            },
          },
          {
            'component_type': 'action_chip_group',
            'data': {
              'chips': [
                {
                  'label': '🎲 轉盤抽籤',
                  'action': 'open_roulette',
                  'payload': {
                    'title': '抽籤轉盤',
                    'options': ['頂級居酒屋', '狸御殿'],
                  },
                },
              ],
            },
          },
        ],
      });

      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            sampleJson,
      );

      final message = await repo.askAssistant(
        '4人居酒屋',
        candidateRestaurants: const [
          RestaurantEntity(id: 'rest_1', name: '頂級居酒屋'),
          RestaurantEntity(id: 'rest_2', name: '狸御殿'),
        ],
      );
      expect(message.isUser, isFalse);
      expect(message.text, '已為您找到 2 間優質聚餐推薦：');
      expect(message.components, hasLength(2));

      final comp1 = message.components?[0];
      expect(comp1, isA<ComparisonMatrixComponent>());
      final matrix = comp1 as ComparisonMatrixComponent;
      expect(matrix.title, '精選對比');
      expect(matrix.items, hasLength(1));
      expect(matrix.items?.first.name, '頂級居酒屋');

      final comp2 = message.components?[1];
      expect(comp2, isA<ActionChipGroupComponent>());
      final chipGroup = comp2 as ActionChipGroupComponent;
      expect(chipGroup.chips, hasLength(1));
      expect(chipGroup.chips?.first.action, 'open_roulette');
    });

    test('askAssistant 自動過濾缺少對應 UI 資料的殘缺元件，避免畫面出現無效 Fallback 標籤', () async {
      final incompleteJson = jsonEncode({
        'text': '為您推薦餐廳：',
        'components': [
          {
            // comparison_matrix 缺少 items
            'component_type': 'comparison_matrix',
            'data': {'title': '空比對清單', 'items': <Object>[]},
          },
          {
            // action_chip_group 缺少有效 prompt / options
            'component_type': 'action_chip_group',
            'data': {
              'chips': [
                {
                  'label': '無效',
                  'action': 'query',
                  'payload': <String, Object?>{},
                },
              ],
            },
          },
          {
            // decision_roulette options 少於 2
            'component_type': 'decision_roulette',
            'data': {
              'title': '單選項轉盤',
              'options': ['只有一家'],
            },
          },
          {
            // 合法有效的 action chip
            'component_type': 'action_chip_group',
            'data': {
              'chips': [
                {
                  'label': '有效標籤',
                  'action': 'query',
                  'payload': {'prompt': '有效 prompt'},
                },
              ],
            },
          },
        ],
      });

      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            incompleteJson,
      );

      final message = await repo.askAssistant('推薦美食');
      expect(message.isUser, isFalse);
      expect(message.text, '為您推薦餐廳：');
      // 前 3 個缺資料的無效元件應全被過濾，只留下第 4 個有效元件
      expect(message.components, hasLength(1));
      expect(message.components?.first, isA<ActionChipGroupComponent>());
      final chipGroup = message.components?.first as ActionChipGroupComponent;
      expect(chipGroup.chips?.first.label, '有效標籤');
    });

    test('askAssistant 當推論異常且有傳入真實候選餐廳時，平滑降級為使用真實餐廳資訊產生對比與轉盤', () async {
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            throw Exception('網路連線逾時'),
      );

      final candidates = [
        const RestaurantEntity(
          id: 'real_yelp_101',
          name: '老鄧擔擔麵',
          rating: 4.8,
          price: '\$200',
        ),
        const RestaurantEntity(
          id: 'real_yelp_102',
          name: '鼎泰豐信義店',
          rating: 4.9,
          price: '\$500',
        ),
      ];

      final message = await repo.askAssistant(
        '我想吃麵',
        candidateRestaurants: candidates,
      );
      expect(message.isUser, isFalse);
      expect(message.text, S.current.ai_foodie_fallback_intro);
      expect(message.components, isNotEmpty);

      final matrix = message.components?.first as ComparisonMatrixComponent;
      expect(matrix.items, hasLength(2));
      expect(matrix.items?.first.id, 'real_yelp_101');
      expect(matrix.items?.first.name, '老鄧擔擔麵');
      expect(matrix.items?[1].id, 'real_yelp_102');
      expect(matrix.items?[1].name, '鼎泰豐信義店');
    });

    test('askAssistant 推論異常且有效候選不足 2 家時只回純文字引導，不產出假店家', () async {
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            throw Exception('網路連線逾時'),
      );
      const real = RestaurantEntity(id: 'r1', name: '真實店家');

      for (final candidates in const <List<RestaurantEntity>?>[
        null,
        [],
        [real],
        [real, RestaurantEntity(id: ' r1 ', name: '重複 ID')],
        [real, RestaurantEntity(id: '  ', name: '空白 ID')],
        [real, RestaurantEntity(id: 'r2', name: '  ')],
      ]) {
        for (final prompt in ['想找居酒屋', '約會餐廳', '隨便吃']) {
          final message = await repo.askAssistant(
            prompt,
            candidateRestaurants: candidates,
          );
          expect(message.isUser, isFalse);
          expect(message.text, S.current.ai_foodie_fallback_no_candidates);
          expect(message.components ?? const [], isEmpty);
        }
      }
    });

    test('askAssistant 推論異常且候選為同名連鎖店時，保留對比卡片但不產出轉盤', () async {
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            throw Exception('網路連線逾時'),
      );

      final message = await repo.askAssistant(
        '隨便吃',
        candidateRestaurants: const [
          RestaurantEntity(id: 'r1', name: '連鎖店'),
          RestaurantEntity(id: 'r2', name: '連鎖店 '),
        ],
      );

      final matrix = message.components?.single as ComparisonMatrixComponent;
      expect(matrix.items?.map((e) => e.id), ['r1', 'r2']);
    });

    test('askAssistant 回應格式不符時改用真實候選降級，不把原始 JSON 顯示給使用者', () async {
      const candidates = [
        RestaurantEntity(id: 'r1', name: 'Real 1'),
        RestaurantEntity(id: 'r2', name: 'Real 2'),
      ];
      for (final raw in [
        '[1, 2]',
        '{"text": 1}',
        '{"text": "hi", "components": "x"}',
        '{"text": "hi", "components": [{"component_type": "comparison_matrix",',
        jsonEncode({
          'text': 'hi',
          'components': [
            {
              'component_type': 'comparison_matrix',
              'data': {
                'items': [
                  {'id': 123, 'name': 'FAKE SHOP'},
                ],
              },
            },
          ],
        }),
      ]) {
        final repo = AiFoodieRepo(
          promptExecutor: (prompt, history, {candidateRestaurants}) async =>
              raw,
        );

        final guidance = await repo.askAssistant('任意');
        expect(guidance.text, S.current.ai_foodie_fallback_no_candidates);
        expect(guidance.components ?? const [], isEmpty);

        final grounded = await repo.askAssistant(
          '任意',
          candidateRestaurants: candidates,
        );
        expect(grounded.text, S.current.ai_foodie_fallback_intro);
        final matrix = grounded.components?.first as ComparisonMatrixComponent;
        expect(matrix.items?.map((e) => e.name), ['Real 1', 'Real 2']);
      }
    });

    test('降級推薦的文案跟隨語系，且不替沒有評分的店家編造分數', () async {
      addTearDown(() => S.load(const Locale('zh', 'TW')));
      await S.load(const Locale('en'));
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            throw Exception('offline'),
      );

      final message = await repo.askAssistant(
        'any',
        candidateRestaurants: const [
          RestaurantEntity(id: 'r1', name: 'Unrated'),
          RestaurantEntity(id: 'r2', name: 'Rated', rating: 3.5),
        ],
      );

      final matrix = message.components?.first as ComparisonMatrixComponent;
      expect(matrix.items?.map((e) => e.rating), [null, 3.5]);
      expect(
        jsonEncode([
          message.text,
          for (final c in message.components ?? const <A2UIComponent>[])
            c.toEnvelopeJson(),
        ]),
        isNot(matches(RegExp(r'[\u4e00-\u9fff]'))),
      );
    });

    test('askAssistant 推論拋出 Error 時不再吞掉', () async {
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            throw StateError('bug'),
      );

      await expectLater(repo.askAssistant('任意'), throwsA(isA<StateError>()));
    });

    test('formatCandidateRestaurants 正確將真實餐廳序列化為包含真實 ID 與店名的條列上下文', () {
      final candidates = [
        const RestaurantEntity(
          id: 'yelp_1',
          name: '野武士',
          rating: 4.5,
          price: '\$600',
          location: RestaurantLocationEntity(address1: '中山北路一段'),
        ),
      ];

      final formatted = AiFoodieRepo.formatCandidateRestaurants(candidates);
      expect(formatted, contains('[ID: yelp_1] 名稱: 野武士'));
      expect(formatted, contains('評分: 4.5★'));
      expect(formatted, contains('價位: \$600'));
      expect(formatted, contains('地址: 中山北路一段'));
    });

    test('getInitialSuggestions 依當前語系傳回歡迎語與 4 個不綁地區的 query 標籤', () async {
      addTearDown(() => S.load(const Locale('zh', 'TW')));

      for (final locale in const [Locale('zh', 'TW'), Locale('en')]) {
        await S.load(locale);
        final suggestions = await AiFoodieRepo().getInitialSuggestions();

        final message = suggestions.single;
        expect(message.isUser, isFalse);
        expect(message.text, S.current.ai_foodie_welcome_message);

        final group = message.components?.single as ActionChipGroupComponent;
        final chips = group.chips ?? const <ActionChipItem>[];
        expect(chips.map((c) => (c.label, c.payload?['prompt'])), [
          (
            S.current.ai_foodie_chip_group_label,
            S.current.ai_foodie_chip_group_prompt,
          ),
          (
            S.current.ai_foodie_chip_date_label,
            S.current.ai_foodie_chip_date_prompt,
          ),
          (
            S.current.ai_foodie_chip_late_night_label,
            S.current.ai_foodie_chip_late_night_prompt,
          ),
          (
            S.current.ai_foodie_chip_budget_label,
            S.current.ai_foodie_chip_budget_prompt,
          ),
        ]);
        expect(chips.map((c) => c.action), everyElement('query'));

        final allText = [
          message.text,
          for (final c in chips) ...[c.label, c.payload?['prompt']],
        ].join();
        expect(allText, isNot(contains('中山站')));
        if (locale.languageCode == 'en') {
          expect(allText, isNot(matches(RegExp(r'[\u4e00-\u9fff]'))));
        }
      }
    });

    test(
      '多輪對話歷程中 formatAssistantHistory 正確序列化為符合 Schema 之 JSON 格式並保留元件實體',
      () async {
        final repo = AiFoodieRepo();

        // 1. 驗證空 components 序列化為合規 JSON 且保留純文字
        final plainMsg = AiFoodieMessage.assistant(text: '你好，想吃什麼？');
        final plainJson =
            jsonDecode(repo.formatAssistantHistory(plainMsg))
                as Map<String, Object?>;
        expect(plainJson['text'], '你好，想吃什麼？');
        expect(plainJson['components'], isEmpty);

        // 2. 驗證 ComparisonMatrixComponent 包含餐廳名稱、ID 與詳細資料
        final matrixMsg = AiFoodieMessage.assistant(
          text: '推薦以下餐廳：',
          components: const [
            ComparisonMatrixComponent(
              title: '精選比對',
              items: [
                RestaurantComparisonItem(
                  id: 'rest_101',
                  name: '鼎泰豐',
                  rating: 4.8,
                  highlights: ['小籠包'],
                ),
                RestaurantComparisonItem(
                  id: 'rest_102',
                  name: '阜杭豆漿',
                  rating: 4.6,
                  highlights: ['厚餅夾蛋'],
                ),
              ],
            ),
          ],
        );

        final formattedMatrix = repo.formatAssistantHistory(matrixMsg);
        final matrixJson = jsonDecode(formattedMatrix) as Map<String, Object?>;
        expect(matrixJson['text'], '推薦以下餐廳：');
        final components = matrixJson['components'] as List<Object?>;
        expect(components.length, 1);
        final firstComp = components.first as Map<String, Object?>;
        expect(firstComp['component_type'], 'comparison_matrix');
        final compData = firstComp['data'] as Map<String, Object?>;
        final items = compData['items'] as List<Object?>;
        expect(items.length, 2);
        expect((items[0] as Map<String, Object?>)['id'], 'rest_101');
        expect((items[0] as Map<String, Object?>)['name'], '鼎泰豐');
        expect((items[1] as Map<String, Object?>)['id'], 'rest_102');
        expect((items[1] as Map<String, Object?>)['name'], '阜杭豆漿');

        // 3. 驗證 DecisionRouletteComponent 包含轉盤候選選項
        final rouletteMsg = AiFoodieMessage.assistant(
          text: '幫您挑選出以下候選：',
          components: const [
            DecisionRouletteComponent(
              title: '今晚吃什麼',
              options: ['野武士居酒屋', '狸御殿和食酒場'],
            ),
          ],
        );

        final formattedRoulette = repo.formatAssistantHistory(rouletteMsg);
        final rouletteJson =
            jsonDecode(formattedRoulette) as Map<String, Object?>;
        expect(rouletteJson['text'], '幫您挑選出以下候選：');
        final rouletteComps = rouletteJson['components'] as List<Object?>;
        expect(rouletteComps.length, 1);
        final rouletteData =
            (rouletteComps.first as Map<String, Object?>)['data']
                as Map<String, Object?>;
        expect(rouletteData['options'], containsAll(['野武士居酒屋', '狸御殿和食酒場']));
      },
    );

    test('buildConversationContents 自動剔除開頭無前置提問的助理歡迎語，確保對話首輪必為 user 且嚴格交替', () {
      final welcome = AiFoodieMessage.assistant(text: '歡迎光臨');
      final user1 = AiFoodieMessage.user('想吃火鍋');
      final assistant1 = AiFoodieMessage.assistant(text: '推薦海底撈');

      // 僅有歡迎語時，過濾後首輪即為當前 finalPrompt
      final singleTurn = AiFoodieRepo.buildConversationContents([
        welcome,
      ], '我想吃拉麵');
      expect(singleTurn.length, 1);
      expect(singleTurn.first.parts.first, isA<TextPart>());
      expect((singleTurn.first.parts.first as TextPart).text, '我想吃拉麵');

      // 多輪歷程：剔除 leading welcome，形成 user -> model -> user 嚴格交替
      final multiTurn = AiFoodieRepo.buildConversationContents([
        welcome,
        user1,
        assistant1,
      ], '還有別的嗎？');
      expect(multiTurn.length, 3);
      expect((multiTurn[0].parts.first as TextPart).text, '想吃火鍋');
      expect((multiTurn[1].parts.first as TextPart).text, contains('推薦海底撈'));
      expect((multiTurn[2].parts.first as TextPart).text, '還有別的嗎？');
    });

    test('history 元素欄位為 null 時不拋例外，isUser == null 視為助理訊息', () {
      final contents = AiFoodieRepo.buildConversationContents([
        AiFoodieMessage.fromJson({'text': 'u', 'is_user': true}),
        AiFoodieMessage.fromJson(const {}),
      ], 'p');
      expect(contents.length, 3);
      expect((contents[0].parts.first as TextPart).text, 'u');
      expect(contents[1].role, 'model');
      expect((contents[2].parts.first as TextPart).text, 'p');
    });
  });

  group('AiFoodieRepo 真實候選白名單', () {
    const candidates = [
      RestaurantEntity(
        id: 'r1',
        name: 'Real Diner',
        rating: 4.2,
        price: r'$$',
        imageUrl: 'https://real/1.jpg',
        categories: [
          RestaurantCategoryEntity(title: 'Ramen'),
          RestaurantCategoryEntity(title: 'Bar'),
        ],
        location: RestaurantLocationEntity(address1: '1 Real St'),
      ),
      RestaurantEntity(id: 'r2', name: 'Bare Bistro'),
    ];

    Future<List<A2UIComponent>> ask(
      List<Map<String, Object?>> components, {
      List<RestaurantEntity>? candidateRestaurants = candidates,
    }) async {
      final repo = AiFoodieRepo(
        promptExecutor: (prompt, history, {candidateRestaurants}) async =>
            jsonEncode({'text': 'hi', 'components': components}),
      );
      final message = await repo.askAssistant(
        'any',
        candidateRestaurants: candidateRestaurants,
      );
      expect(message.text, 'hi');
      return message.components ?? const [];
    }

    Map<String, Object?> matrix(List<Map<String, Object?>> items) => {
      'component_type': 'comparison_matrix',
      'data': {'title': 't', 'items': items},
    };
    Map<String, Object?> fakeItem(String id) => {
      'id': id,
      'name': 'Fake Name',
      'rating': 5.0,
      'price': 'fake price',
      'address': 'fake address',
      'category': 'fake category',
      'image_url': 'https://fake/x.jpg',
      'highlights': ['cozy'],
    };
    Map<String, Object?> chips(List<Map<String, Object?>> items) => {
      'component_type': 'action_chip_group',
      'data': {'chips': items},
    };
    const queryChip = {
      'label': 'more',
      'action': 'query',
      'payload': {'prompt': 'more'},
    };
    Map<String, Object?> rouletteChip(List<String> options) => {
      'label': 'spin',
      'action': 'open_roulette',
      'payload': {'title': 'Tonight', 'options': options},
    };

    test('全為假 ID 或沒有候選時移除對比卡片，保留文字與 query 標籤', () async {
      final response = [
        matrix([fakeItem('izakaya_1'), fakeItem('')]),
        chips([queryChip]),
      ];
      for (final list in const [candidates, <RestaurantEntity>[], null]) {
        final components = await ask(response, candidateRestaurants: list);
        final group = components.single as ActionChipGroupComponent;
        expect(group.chips?.single.label, 'more');
      }
    });

    test('真假與重複 ID 混雜時只留唯一真實項目，欄位以真實店家為準且 null 不回退 AI 值', () async {
      final components = await ask([
        matrix([
          fakeItem(' r1 '),
          fakeItem('fake'),
          fakeItem('r1'),
          fakeItem('r2'),
        ]),
      ]);

      expect((components.single as ComparisonMatrixComponent).items, const [
        RestaurantComparisonItem(
          id: 'r1',
          name: 'Real Diner',
          rating: 4.2,
          price: r'$$',
          highlights: ['cozy'],
          address: '1 Real St',
          category: 'Ramen/Bar',
          imageUrl: 'https://real/1.jpg',
        ),
        // Yelp 沒有分類時才沿用 AI 的分類，其餘真實欄位維持 null
        RestaurantComparisonItem(
          id: 'r2',
          name: 'Bare Bistro',
          highlights: ['cozy'],
          category: 'fake category',
        ),
      ]);
    });

    test('轉盤選項正規化比對後回寫真實店名、去重並保留其他 payload 欄位', () async {
      const options = [' real diner', 'REAL DINER', 'Fake', 'bare bistro '];
      final components = await ask([
        {
          'component_type': 'decision_roulette',
          'data': {'title': 'Spin', 'options': options},
        },
        chips([rouletteChip(options)]),
      ]);

      expect(components, const [
        DecisionRouletteComponent(
          title: 'Spin',
          options: ['Real Diner', 'Bare Bistro'],
        ),
        ActionChipGroupComponent(
          chips: [
            ActionChipItem(
              label: 'spin',
              action: 'open_roulette',
              payload: {
                'title': 'Tonight',
                'options': ['Real Diner', 'Bare Bistro'],
              },
            ),
          ],
        ),
      ]);
    });

    test('有效轉盤選項不足 2 個時移除轉盤，不影響同群組的 query 標籤', () async {
      const options = ['Real Diner', 'Fake'];
      final components = await ask([
        {
          'component_type': 'decision_roulette',
          'data': {'title': 'Spin', 'options': options},
        },
        chips([rouletteChip(options)]),
        chips([rouletteChip(options), queryChip]),
      ]);

      final group = components.single as ActionChipGroupComponent;
      expect(group.chips?.single.label, 'more');
    });
  });

  group('A2UIComponent Schema Validation & Fallback Tests (反例測試)', () {
    test(
      'comparison_matrix 缺少 items 或 items 為空時降級為 FallbackMarkdownComponent',
      () {
        final emptyMatrixJson = {
          'component_type': 'comparison_matrix',
          'data': {'title': '空比對清單', 'items': <Object>[]},
        };

        final comp = A2UIComponent.fromJson(emptyMatrixJson);
        expect(comp, isA<FallbackMarkdownComponent>());
        expect((comp as FallbackMarkdownComponent).text, '空比對清單');
      },
    );

    test('decision_roulette options 小於 2 時降級為 FallbackMarkdownComponent', () {
      final invalidRouletteJson = {
        'component_type': 'decision_roulette',
        'data': {
          'title': '單一選項轉盤',
          'options': ['只有一家無法轉'],
        },
      };

      final comp = A2UIComponent.fromJson(invalidRouletteJson);
      expect(comp, isA<FallbackMarkdownComponent>());
      expect((comp as FallbackMarkdownComponent).text, '單一選項轉盤');
    });

    test('action_chip_group 缺少必要 prompt 或 options 時自動過濾，無效時降級', () {
      final invalidChipsJson = {
        'component_type': 'action_chip_group',
        'data': {
          'chips': [
            {
              'label': '無效 query',
              'action': 'query',
              'payload': <String, Object?>{}, // 缺少 prompt
            },
            {
              'label': '無效 roulette',
              'action': 'open_roulette',
              'payload': {
                'title': '選項不足',
                'options': ['單店'], // 選項 < 2
              },
            },
          ],
        },
      };

      final comp = A2UIComponent.fromJson(invalidChipsJson);
      expect(comp, isA<FallbackMarkdownComponent>());
    });

    test('action_chip_group 包含部分有效項目時保留有效項目', () {
      final partiallyValidChipsJson = {
        'component_type': 'action_chip_group',
        'data': {
          'chips': [
            {
              'label': '無效 query',
              'action': 'query',
              'payload': <String, Object?>{},
            },
            {
              'label': '有效 query',
              'action': 'query',
              'payload': {'prompt': '我想吃拉麵'},
            },
          ],
        },
      };

      final comp = A2UIComponent.fromJson(partiallyValidChipsJson);
      expect(comp, isA<ActionChipGroupComponent>());
      final chipGroup = comp as ActionChipGroupComponent;
      expect(chipGroup.chips, hasLength(1));
      expect(chipGroup.chips?.first.label, '有效 query');
    });
  });

  group('AiFoodieRepo 讀取 AiModelConfig', () {
    late _MockFirebaseAI ai;
    late _MockRemoteConfig rc;
    late AiFoodieRepo repo;

    setUpAll(() {
      registerFallbackValue(Content.system(''));
      registerFallbackValue(GenerationConfig());
    });

    setUp(() {
      ai = _MockFirebaseAI();
      rc = _MockRemoteConfig();
      when(() => rc.getString(any())).thenReturn('');
      // GenerativeModel 是 final class 無法 mock：在建立 model 時中止，只檢查傳入參數。
      when(
        () => ai.generativeModel(
          model: any(named: 'model'),
          systemInstruction: any(named: 'systemInstruction'),
          generationConfig: any(named: 'generationConfig'),
        ),
      ).thenThrow(Exception('stop before network'));
      repo = AiFoodieRepo(
        firebaseAI: ai,
        modelConfig: AiModelConfig(remoteConfig: rc),
      );
    });

    List<dynamic> captureModelArgs() => verify(
      () => ai.generativeModel(
        model: captureAny(named: 'model'),
        systemInstruction: captureAny(named: 'systemInstruction'),
        generationConfig: captureAny(named: 'generationConfig'),
      ),
    ).captured;

    test('沒有遠端值時送出與現況一致的 model／instruction／temperature', () async {
      await repo.askAssistant('任意');

      final args = captureModelArgs();
      expect(args[0], 'gemini-3.5-flash-lite');
      expect(
        ((args[1] as Content).parts.single as TextPart).text,
        startsWith(AiModelConfig.defaultAiFoodieSystemInstruction),
      );
      expect((args[2] as GenerationConfig).temperature, 0.2);
    });

    test('不論 instruction 來自預設或遠端，結尾都依 App 語系指定輸出語言', () async {
      addTearDown(() => S.load(const Locale('zh', 'TW')));
      when(
        () => rc.getString('ai_foodie_system_instruction'),
      ).thenReturn('遠端指示：繁體中文');

      await repo.askAssistant('任意');
      await S.load(const Locale('en'));
      await repo.askAssistant('any');

      final args = captureModelArgs();
      String lastLine(Object? content) =>
          ((content as Content).parts.single as TextPart).text
              .trim()
              .split('\n')
              .last;
      expect(lastLine(args[1]), contains('一律使用 繁體中文'));
      expect(lastLine(args[4]), contains('一律使用 English'));
    });

    test('預設 instruction 不綁地區也不限定輸出語言', () {
      const instruction = AiModelConfig.defaultAiFoodieSystemInstruction;
      expect(instruction, isNot(contains('中山站')));
      expect(instruction, isNot(contains('繁體中文')));
    });

    test('同一個 repo 實例，遠端值改變後下一次請求就使用新值', () async {
      when(() => rc.getString('ai_foodie_model')).thenReturn('model-a');
      await repo.askAssistant('第一次');
      when(() => rc.getString('ai_foodie_model')).thenReturn('model-b');
      when(() => rc.getString('ai_foodie_temperature')).thenReturn('0.9');
      when(
        () => rc.getString('ai_foodie_system_instruction'),
      ).thenReturn('instruction-b');
      await repo.askAssistant('第二次');

      final args = captureModelArgs();
      expect([args[0], args[3]], ['model-a', 'model-b']);
      expect(
        ((args[4] as Content).parts.single as TextPart).text,
        startsWith('instruction-b'),
      );
      expect((args[5] as GenerationConfig).temperature, 0.9);
    });
  });
}
