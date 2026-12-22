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
        return _parseResponse(
          rawResponse,
          candidateRestaurants: candidateRestaurants,
        );
      }

      final ai = _firebaseAI ?? FirebaseAI.googleAI();
      final model = ai.generativeModel(
        model: _modelConfig.aiFoodieModel,
        systemInstruction: Content.system(
          '${_modelConfig.aiFoodieSystemInstruction}\n$_languageInstruction',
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
        return _parseResponse(text, candidateRestaurants: candidateRestaurants);
      }
    } on Exception catch (e, st) {
      // 網路中斷或 API 異常時優雅降級為本地智慧推薦引擎；Error（程式 bug）不攔截。
      Logger().e(
        'AI assistant request failed, falling back to local recommendations',
        error: e,
        stackTrace: st,
      );
    }

    return _generateSmartFallback(candidateRestaurants);
  }

  /// 輸出語言跟隨 App 語系。
  ///
  /// 獨立於 [AiModelConfig]：instruction 可被 Remote Config 覆寫，寫在預設值裡不保證生效。
  static String get _languageInstruction =>
      '【輸出語言 — 優先於以上所有語言規定】text、title、highlights、category、label、prompt '
      '一律使用 ${S.current.ai_foodie_response_language}；店名與地址維持原文。';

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
      final category = _formatCategories(res);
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

  AiFoodieMessage _parseResponse(
    String rawJson, {
    required List<RestaurantEntity>? candidateRestaurants,
  }) {
    try {
      final decoded = switch (jsonDecode(rawJson)) {
        final Map<String, Object?> m => m,
        final v => throw FormatException('response must be an object', v),
      };
      final text = switch (decoded['text']) {
        null => S.current.ai_foodie_default_intro,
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

      return AiFoodieMessage.assistant(
        text: text,
        components: _groundComponents(components, candidateRestaurants),
      );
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

  /// 只留下能對應到真實候選店家的內容。
  ///
  /// Prompt 約束擋不住 LLM 捏造店家，而捏造的 id 點進詳情頁必定 404。
  static List<A2UIComponent> _groundComponents(
    List<A2UIComponent> components,
    List<RestaurantEntity>? candidateRestaurants,
  ) {
    final candidateById = (candidateRestaurants ?? const []).indexById();
    final nameByLower = <String, String>{
      for (final name in _distinctNames(candidateById.values))
        name.toLowerCase(): name,
    };

    return components
        .map(
          (component) => switch (component) {
            ComparisonMatrixComponent() => _groundMatrix(
              component,
              candidateById,
            ),
            DecisionRouletteComponent() => _groundRoulette(
              component,
              nameByLower,
            ),
            ActionChipGroupComponent() => _groundChipGroup(
              component,
              nameByLower,
            ),
            DishCatalogComponent() || FallbackMarkdownComponent() => component,
          },
        )
        .nonNulls
        .toList(growable: false);
  }

  static ComparisonMatrixComponent? _groundMatrix(
    ComparisonMatrixComponent matrix,
    Map<String, RestaurantEntity> candidateById,
  ) {
    final grounded = <String, RestaurantComparisonItem>{};
    for (final item in matrix.items ?? const <RestaurantComparisonItem>[]) {
      final id = item.id?.trim() ?? '';
      final restaurant = candidateById[id];
      if (restaurant == null) continue;

      final category = _formatCategories(restaurant);
      // 真實欄位為 null 時維持 null，不回退 AI 給的值
      grounded.putIfAbsent(
        id,
        () => RestaurantComparisonItem(
          id: id,
          name: _nonBlankName(restaurant),
          rating: restaurant.rating,
          price: restaurant.price,
          highlights: item.highlights,
          address: restaurant.location?.address1,
          category: category.isNotEmpty ? category : item.category,
          imageUrl: restaurant.imageUrl,
        ),
      );
    }
    if (grounded.isEmpty) return null;
    return ComparisonMatrixComponent(
      title: matrix.title,
      items: grounded.values.toList(growable: false),
    );
  }

  static DecisionRouletteComponent? _groundRoulette(
    DecisionRouletteComponent roulette,
    Map<String, String> nameByLower,
  ) {
    final options = _groundOptions(roulette.options, nameByLower);
    if (options == null) return null;
    return DecisionRouletteComponent(title: roulette.title, options: options);
  }

  static ActionChipGroupComponent? _groundChipGroup(
    ActionChipGroupComponent group,
    Map<String, String> nameByLower,
  ) {
    final chips = <ActionChipItem>[];
    for (final chip in group.chips ?? const <ActionChipItem>[]) {
      if (chip.action != 'open_roulette') {
        chips.add(chip);
        continue;
      }
      final options = _groundOptions(chip.payload?['options'], nameByLower);
      if (options == null) continue;
      chips.add(
        ActionChipItem(
          label: chip.label,
          action: chip.action,
          payload: {...?chip.payload, 'options': options},
        ),
      );
    }
    return chips.isEmpty ? null : ActionChipGroupComponent(chips: chips);
  }

  /// 將轉盤選項換成真實店名並去重；不足 2 個無法成為轉盤，回傳 null。
  static List<String>? _groundOptions(
    Object? rawOptions,
    Map<String, String> nameByLower,
  ) {
    if (rawOptions is! List<Object?>) return null;
    final options = rawOptions
        .whereType<String>()
        .map((option) => nameByLower[option.trim().toLowerCase()])
        .nonNulls
        .toSet();
    return options.length < 2 ? null : options.toList(growable: false);
  }

  static String? _nonBlankName(RestaurantEntity restaurant) {
    final name = restaurant.name?.trim() ?? '';
    return name.isEmpty ? null : name;
  }

  static Set<String> _distinctNames(Iterable<RestaurantEntity> restaurants) =>
      restaurants.map(_nonBlankName).nonNulls.toSet();

  static String _formatCategories(RestaurantEntity restaurant) =>
      (restaurant.categories ?? const [])
          .map((c) => c.title)
          .nonNulls
          .where((title) => title.isNotEmpty)
          .join('/');

  /// 推論失敗時改用已載入的真實店家推薦；有效店家不足 2 家時只回文字引導。
  AiFoodieMessage _generateSmartFallback(
    List<RestaurantEntity>? candidateRestaurants,
  ) {
    final valid = (candidateRestaurants ?? const [])
        .indexById()
        .entries
        .where((e) => _nonBlankName(e.value) != null)
        .take(3)
        .toList(growable: false);
    final s = S.current;
    if (valid.length < 2) {
      return AiFoodieMessage.assistant(
        text: s.ai_foodie_fallback_no_candidates,
      );
    }

    final items = valid
        .map((entry) {
          final restaurant = entry.value;
          final category = _formatCategories(restaurant);
          return RestaurantComparisonItem(
            id: entry.key,
            name: _nonBlankName(restaurant),
            rating: restaurant.rating,
            price: restaurant.price,
            highlights: [
              if (category.isNotEmpty) category,
              s.ai_foodie_fallback_highlight,
            ],
            category: category.isNotEmpty ? category : null,
            address: restaurant.location?.address1,
            imageUrl: restaurant.imageUrl,
          );
        })
        .toList(growable: false);
    final names = _distinctNames(valid.map((e) => e.value));

    return AiFoodieMessage.assistant(
      text: s.ai_foodie_fallback_intro,
      components: [
        ComparisonMatrixComponent(
          title: s.ai_foodie_fallback_matrix_title,
          items: items,
        ),
        if (names.length >= 2)
          ActionChipGroupComponent(
            chips: [
              ActionChipItem(
                label: s.ai_foodie_fallback_roulette_label,
                action: 'open_roulette',
                payload: {
                  'title': s.ai_foodie_roulette_default_title,
                  'options': names.toList(growable: false),
                },
              ),
            ],
          ),
      ],
    );
  }
}
