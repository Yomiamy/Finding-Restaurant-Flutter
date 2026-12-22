import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:logger/logger.dart';
import 'package:meta/meta.dart';

import '../../domain/entities/entities_barrel.dart';
import '../../domain/repositories/ai_foodie_repository.dart';
import '../../api/dto/ai_model_config.dart';
import '../../generated/l10n.dart';
import '../models/ai_foodie_schema.dart';

/// AI 推論執行函式簽章（便於測試與無網路/離線打樁）
typedef AiPromptFunction =
    Future<String> Function(
      String prompt,
      List<AiFoodieMessage>? history, {
      List<RestaurantEntity>? candidateRestaurants,
    });

/// AI 覓食助理 Repository 實作
class AiFoodieRepo implements AiFoodieRepository {
  AiFoodieRepo({
    FirebaseAI? firebaseAI,
    AiPromptFunction? promptExecutor,
    AiModelConfig? modelConfig,
  }) : _firebaseAI = firebaseAI,
       _promptExecutor = promptExecutor,
       _modelConfig = modelConfig ?? AiModelConfig();

  final FirebaseAI? _firebaseAI;
  final AiPromptFunction? _promptExecutor;
  final AiModelConfig _modelConfig;

  @override
  Future<List<AiFoodieMessage>> getInitialSuggestions() async {
    // 文案不綁地區：綁死特定地名會誘發 LLM 在候選清單外捏造店家
    final s = S.current;
    final welcomeMessage = AiFoodieMessage.assistant(
      text: s.ai_foodie_welcome_message,
      components: [
        ActionChipGroupComponent(
          chips: [
            ActionChipItem(
              label: s.ai_foodie_chip_group_label,
              action: 'query',
              payload: {'prompt': s.ai_foodie_chip_group_prompt},
            ),
            ActionChipItem(
              label: s.ai_foodie_chip_date_label,
              action: 'query',
              payload: {'prompt': s.ai_foodie_chip_date_prompt},
            ),
            ActionChipItem(
              label: s.ai_foodie_chip_late_night_label,
              action: 'query',
              payload: {'prompt': s.ai_foodie_chip_late_night_prompt},
            ),
            ActionChipItem(
              label: s.ai_foodie_chip_budget_label,
              action: 'query',
              payload: {'prompt': s.ai_foodie_chip_budget_prompt},
            ),
          ],
        ),
      ],
    );

    return [welcomeMessage];
  }

  @override
  Future<AiFoodieMessage> askAssistant(
    String prompt, {
    List<AiFoodieMessage>? history,
    List<RestaurantEntity>? candidateRestaurants,
  }) async {
    try {
      if (_promptExecutor != null) {
        final rawResponse = await _promptExecutor(
          prompt,
          history,
          candidateRestaurants: candidateRestaurants,
        );
        return _parseResponse(rawResponse);
      }

      final ai = _firebaseAI ?? FirebaseAI.googleAI();
      final model = ai.generativeModel(
        model: _modelConfig.aiFoodieModel,
        systemInstruction: Content.system(
          _modelConfig.aiFoodieSystemInstruction,
        ),
        generationConfig: GenerationConfig(
          temperature: _modelConfig.aiFoodieTemperature,
          responseMimeType: 'application/json',
          responseSchema: aiFoodieResponseSchema,
        ),
      );

      final candidateContext = formatCandidateRestaurants(
        candidateRestaurants ?? const [],
      );
      final finalPrompt = candidateContext.isNotEmpty
          ? '$candidateContext\n【使用者情境需求】: $prompt\n【指示】: 請依上述真實候選店家進行推薦與比對，嚴格使用其真實 ID。text 僅需 1 句簡短引言，嚴禁在 text 中條列店名與重複細節，全部交由 components 呈現。'
          : prompt;

      final contents = buildConversationContents(history, finalPrompt);

      final response = await model.generateContent(contents);

      final text = response.text;
      if (text != null && text.isNotEmpty) {
        return _parseResponse(text);
      }
    } on Exception catch (e, st) {
      // 網路中斷或 API 異常時優雅降級為本地智慧推薦引擎；Error（程式 bug）不攔截。
      Logger().e(
        'AI assistant request failed, falling back to local recommendations',
        error: e,
        stackTrace: st,
      );
    }

    return _generateSmartFallback(
      prompt,
      candidateRestaurants: candidateRestaurants,
    );
  }

  /// 將已載入的候選餐廳格式化為精簡接地上下文
  @visibleForTesting
  static String formatCandidateRestaurants(
    List<RestaurantEntity> restaurants, {
    int limit = 15,
  }) {
    if (restaurants.isEmpty) return '';

    final buffer = StringBuffer(
      '【目前已加載的周邊真實候選餐廳名單（嚴格要求：推薦與比對只能從以下名單挑選，必須使用真實對應的 ID，嚴禁捏造！）】:\n',
    );
    final selected = restaurants
        .where(
          (r) => (r.id?.isNotEmpty ?? false) && (r.name?.isNotEmpty ?? false),
        )
        .take(limit);

    for (final res in selected) {
      final rating = res.rating != null ? '${res.rating}★' : '無評分';
      final price = res.price ?? '';
      final category =
          res.categories
              ?.map((c) => c.title)
              .whereType<String>()
              .where((s) => s.isNotEmpty)
              .join('/') ??
          '';
      final address = res.location?.address1 ?? '';

      buffer.write('- [ID: ${res.id}] 名稱: ${res.name} | 評分: $rating');
      if (price.isNotEmpty) buffer.write(' | 價位: $price');
      if (category.isNotEmpty) buffer.write(' | 類型: $category');
      if (address.isNotEmpty) buffer.write(' | 地址: $address');
      buffer.writeln();
    }
    return buffer.toString();
  }

  /// 建構符合 Gemini 多輪對話規格之 Contents 列表
  ///
  /// 自動剔除開頭無前置使用者提問的助理問候訊息，確保對話首輪必為 user，且維持嚴格交替。
  @visibleForTesting
  static List<Content> buildConversationContents(
    List<AiFoodieMessage>? history,
    String finalPrompt,
  ) {
    final contents = <Content>[];
    if (history != null && history.isNotEmpty) {
      final sanitizedHistory = history
          .skipWhile((m) => m.isUser != true)
          .toList(growable: false);

      for (final msg in sanitizedHistory) {
        if (msg.isUser == true) {
          contents.add(Content.text(msg.text ?? ''));
        } else {
          contents.add(
            Content.model([TextPart(serializeAssistantHistory(msg))]),
          );
        }
      }
    }
    contents.add(Content.text(finalPrompt));
    return contents;
  }

  /// 將助理訊息及其攜帶的元件實體序列化為符合 Schema 之 JSON 格式，維護對話歷史語意與結構一致性
  @visibleForTesting
  String formatAssistantHistory(AiFoodieMessage msg) =>
      serializeAssistantHistory(msg);

  /// 序列化助理訊息為符合 Schema 之 JSON 字串
  @visibleForTesting
  static String serializeAssistantHistory(AiFoodieMessage msg) {
    final validComponents = (msg.components ?? const [])
        .where((c) => c is! FallbackMarkdownComponent)
        .map((c) => c.toEnvelopeJson())
        .toList(growable: false);

    final payload = <String, Object?>{
      'text': msg.text ?? '',
      'components': validComponents,
    };
    return jsonEncode(payload);
  }

  AiFoodieMessage _parseResponse(String rawJson) {
    try {
      final decoded = switch (jsonDecode(rawJson)) {
        final Map<String, Object?> m => m,
        final v => throw FormatException('response must be an object', v),
      };
      final text = switch (decoded['text']) {
        null => '為您整理出以下推薦：',
        final String s => s,
        final v => throw FormatException('text must be a string', v),
      };
      final rawComponents = switch (decoded['components']) {
        null => const <Object?>[],
        final List<Object?> l => l,
        final v => throw FormatException('components must be an array', v),
      };
      final components = rawComponents
          .whereType<Map<String, Object?>>()
          .map(A2UIComponent.fromJson)
          .where((comp) => comp is! FallbackMarkdownComponent)
          .toList(growable: false);

      return AiFoodieMessage.assistant(text: text, components: components);
    } on Exception catch (e, st) {
      Logger().e(
        'Failed to parse AI response, falling back to raw text',
        error: e,
        stackTrace: st,
      );
      return AiFoodieMessage.assistant(
        text: rawJson,
        components: [FallbackMarkdownComponent(text: rawJson)],
      );
    }
  }

  /// 本地確定性智慧兜底推論引擎
  AiFoodieMessage _generateSmartFallback(
    String prompt, {
    List<RestaurantEntity>? candidateRestaurants,
  }) {
    if (candidateRestaurants != null && candidateRestaurants.isNotEmpty) {
      final valid = candidateRestaurants
          .where(
            (r) => (r.id?.isNotEmpty ?? false) && (r.name?.isNotEmpty ?? false),
          )
          .take(3)
          .toList(growable: false);

      if (valid.length >= 2) {
        final items = valid
            .map((r) {
              final cat =
                  r.categories
                      ?.map((c) => c.title)
                      .whereType<String>()
                      .join('/') ??
                  '';
              return RestaurantComparisonItem(
                id: r.id,
                name: r.name,
                rating: r.rating ?? 4.5,
                price: r.price,
                highlights: cat.isNotEmpty ? [cat, '精選推薦'] : const ['精選推薦'],
                category: cat.isNotEmpty ? cat : null,
                address: r.location?.address1,
                imageUrl: r.imageUrl,
              );
            })
            .toList(growable: false);

        return AiFoodieMessage.assistant(
          text: '已為您從目前加載的周邊店家精選推薦：',
          components: [
            ComparisonMatrixComponent(title: '周邊推薦餐廳對比', items: items),
            ActionChipGroupComponent(
              chips: [
                ActionChipItem(
                  label: '🎲 轉盤抽籤：今晚吃哪家？',
                  action: 'open_roulette',
                  payload: {
                    'title': '今晚吃什麼？命運大轉盤',
                    'options': items
                        .map((e) => e.name)
                        .nonNulls
                        .toList(growable: false),
                  },
                ),
              ],
            ),
          ],
        );
      }
    }

    final lower = prompt.toLowerCase();

    if (lower.contains('居酒屋') || lower.contains('酒') || lower.contains('串燒')) {
      return AiFoodieMessage.assistant(
        text: '為您挑選了 3 間最適合聚會暢聊的優質居酒屋：',
        components: [
          const ComparisonMatrixComponent(
            title: '人氣居酒屋精選對比',
            items: [
              RestaurantComparisonItem(
                id: 'izakaya_1',
                name: '野武士炭火居酒屋',
                rating: 4.7,
                price: '\$550/人',
                highlights: ['串燒炭香十足', '梅酒與清酒種類極多', '半開放包廂適聚餐'],
                category: '日式居酒屋',
                address: '台北市中山區南京西路 12 巷 5 號',
              ),
              RestaurantComparisonItem(
                id: 'izakaya_2',
                name: '狸御殿和食酒場',
                rating: 4.5,
                price: '\$650/人',
                highlights: ['明太子烤山藥必點', '氣氛熱絡好聊天', '近捷運站步行 3 分鐘'],
                category: '日式料理',
                address: '台北市中山區中山北路一段 105 巷',
              ),
              RestaurantComparisonItem(
                id: 'izakaya_3',
                name: '鳥幸本格炭火串燒',
                rating: 4.6,
                price: '\$700/人',
                highlights: ['手作雞肉丸附生蛋黃', '環境靜謐精緻', '無煙燒烤技術'],
                category: '串燒酒吧',
                address: '台北市中山區林森北路 119 巷',
              ),
            ],
          ),
          const ActionChipGroupComponent(
            chips: [
              ActionChipItem(
                label: '🍢 查看必點招牌下酒菜',
                action: 'query',
                payload: {'prompt': '推薦這幾家居酒屋最受歡迎的必點招牌下酒菜'},
              ),
              ActionChipItem(
                label: '🎲 選擇困難？轉盤隨機挑一家',
                action: 'open_roulette',
                payload: {
                  'title': '今晚居酒屋命運轉盤',
                  'options': ['野武士炭火居酒屋', '狸御殿和食酒場', '鳥幸本格炭火串燒'],
                },
              ),
            ],
          ),
        ],
      );
    }

    if (lower.contains('約會') ||
        lower.contains('浪漫') ||
        lower.contains('義') ||
        lower.contains('法')) {
      return AiFoodieMessage.assistant(
        text: '推薦 2 間燈光美、氣氛佳且口碑極高的浪漫約會餐廳：',
        components: [
          const ComparisonMatrixComponent(
            title: '浪漫約會餐廳對比',
            items: [
              RestaurantComparisonItem(
                id: 'date_1',
                name: 'Bistro 9 燭光小館',
                rating: 4.8,
                price: '\$1,200/人',
                highlights: ['手工黑松露義大利麵', '浪漫燭光花園座', '精選侍酒師餐酒搭配'],
                category: '義式餐酒館',
                address: '台北市大安區敦化南路一段 160 巷',
              ),
              RestaurantComparisonItem(
                id: 'date_2',
                name: 'L\'Atelier 精緻法式小館',
                rating: 4.6,
                price: '\$1,500/人',
                highlights: ['法式油封鴨腿外酥內嫩', '法式舒芙蕾驚艷', '低調隱密適合談心'],
                category: '法式料理',
                address: '台北市大安區仁愛路四段 27 巷',
              ),
            ],
          ),
          const ActionChipGroupComponent(
            chips: [
              ActionChipItem(
                label: '🍷 詢問穿著與訂位注意事項',
                action: 'query',
                payload: {'prompt': '這兩家約會餐廳有服儀限制 (Dress Code) 或低消嗎？'},
              ),
              ActionChipItem(
                label: '🎲 轉盤交給命運決定',
                action: 'open_roulette',
                payload: {
                  'title': '約會餐廳命運二選一',
                  'options': ['Bistro 9 燭光小館', 'L\'Atelier 精緻法式小館'],
                },
              ),
            ],
          ),
        ],
      );
    }

    // 通用覓食推薦
    return AiFoodieMessage.assistant(
      text: '已為您精選評分最高且最具特色的熱門代表店家：',
      components: [
        const ComparisonMatrixComponent(
          title: '熱門精選餐廳對比',
          items: [
            RestaurantComparisonItem(
              id: 'top_1',
              name: '鼎泰豐 (信義旗艦店)',
              rating: 4.8,
              price: '\$450/人',
              highlights: ['黃金 18 摺小籠包', '排骨蛋炒飯粒粒分明', '極致貼心服務'],
              category: '台灣小吃點心',
              address: '台北市信義區市府路 45 號 B1',
            ),
            RestaurantComparisonItem(
              id: 'top_2',
              name: '阿城鵝肉 (吉林店)',
              rating: 4.6,
              price: '\$280/人',
              highlights: ['米其林必比登推薦', '煙燻鵝肉鮮甜多汁', '鵝油拌飯香氣濃郁'],
              category: '台菜小吃',
              address: '台北市中山區吉林路 105 號',
            ),
            RestaurantComparisonItem(
              id: 'top_3',
              name: '一蘭拉麵 (台灣台北本店)',
              rating: 4.5,
              price: '\$350/人',
              highlights: ['24 小時營業不打烊', '獨立味集中座位', '濃郁天然豚骨湯頭'],
              category: '日式拉麵',
              address: '台北市信義區松仁路 97 號',
            ),
          ],
        ),
        const ActionChipGroupComponent(
          chips: [
            ActionChipItem(
              label: '🥢 推薦排隊小吃與熱門時段',
              action: 'query',
              payload: {'prompt': '這些人氣餐廳哪些時段比較不用排隊？'},
            ),
            ActionChipItem(
              label: '🎲 轉盤抽籤：今晚吃哪家？',
              action: 'open_roulette',
              payload: {
                'title': '今晚吃什麼？命運大轉盤',
                'options': ['鼎泰豐 (信義旗艦店)', '阿城鵝肉 (吉林店)', '一蘭拉麵 (台灣台北本店)'],
              },
            ),
          ],
        ),
      ],
    );
  }
}
