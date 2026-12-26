import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

void main() {
  late _MockRemoteConfig rc;
  late AiModelConfig config;

  setUpAll(() {
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: Duration.zero,
        minimumFetchInterval: Duration.zero,
      ),
    );
  });

  setUp(() {
    rc = _MockRemoteConfig();
    when(() => rc.getString(any())).thenReturn('');
    config = AiModelConfig(remoteConfig: rc);
  });

  void stub(String key, String value) =>
      when(() => rc.getString(key)).thenReturn(value);

  group('AiModelConfig 預設值', () {
    void expectAllDefaults(AiModelConfig c) {
      expect(c.aiFoodieModel, 'gemini-3.5-flash-lite');
      expect(c.menuVisionModel, 'gemini-3.5-flash-lite');
      expect(c.reviewSummaryModel, 'gemini-3.5-flash-lite');
      expect(c.foodCrawlModel, 'gemini-3.5-flash-lite');
      expect(c.aiFoodieTemperature, 0.2);
      expect(c.reviewSummaryTemperature, 0.2);
      expect(c.foodCrawlTemperature, 0.2);
      expect(
        c.aiFoodieSystemInstruction,
        AiModelConfig.defaultAiFoodieSystemInstruction,
      );
      expect(
        c.menuVisionSystemInstruction,
        AiModelConfig.defaultMenuVisionSystemInstruction,
      );
      expect(
        c.reviewSummarySystemInstruction,
        AiModelConfig.defaultReviewSummarySystemInstruction,
      );
      expect(
        c.foodCrawlSystemInstruction,
        AiModelConfig.defaultFoodCrawlSystemInstruction,
      );
      expect(c.announcementText, isEmpty);
      expect(c.announcementBlocking, isFalse);
    }

    test('沒有遠端值（getString 回傳空字串）時全部回傳預設值', () {
      expectAllDefaults(config);
    });

    test('讀取時丟 Exception 時全部回傳預設值、不外拋', () {
      when(
        () => rc.getString(any()),
      ).thenThrow(FirebaseException(plugin: 'remote_config'));
      expectAllDefaults(config);
    });

    test('未注入且 Firebase 未初始化時全部回傳預設值、不外拋', () {
      expectAllDefaults(AiModelConfig());
    });
  });

  group('AiModelConfig 遠端值', () {
    test('合法遠端值逐字回傳', () {
      stub('ai_foodie_model', 'gemini-x');
      stub('menu_vision_model', 'gemini-y');
      stub('review_summary_model', 'gemini-z');
      stub('food_crawl_model', 'gemini-w');
      stub('ai_foodie_system_instruction', ' A \n');
      stub('menu_vision_system_instruction', 'B');
      stub('review_summary_system_instruction', 'C');
      stub('food_crawl_system_instruction', 'D');
      stub('ai_foodie_temperature', '0.7');
      stub('review_summary_temperature', '0.4');
      stub('food_crawl_temperature', '0.5');

      expect(config.aiFoodieModel, 'gemini-x');
      expect(config.menuVisionModel, 'gemini-y');
      expect(config.reviewSummaryModel, 'gemini-z');
      expect(config.foodCrawlModel, 'gemini-w');
      expect(config.aiFoodieSystemInstruction, ' A \n');
      expect(config.menuVisionSystemInstruction, 'B');
      expect(config.reviewSummarySystemInstruction, 'C');
      expect(config.foodCrawlSystemInstruction, 'D');
      expect(config.aiFoodieTemperature, 0.7);
      expect(config.reviewSummaryTemperature, 0.4);
      expect(config.foodCrawlTemperature, 0.5);
    });

    test('temperature 邊界 0 與 2 是合法值', () {
      stub('ai_foodie_temperature', '0');
      expect(config.aiFoodieTemperature, 0.0);
      stub('ai_foodie_temperature', '2');
      expect(config.aiFoodieTemperature, 2.0);
      stub('review_summary_temperature', '0');
      expect(config.reviewSummaryTemperature, 0.0);
      stub('review_summary_temperature', '2');
      expect(config.reviewSummaryTemperature, 2.0);
      stub('food_crawl_temperature', '0');
      expect(config.foodCrawlTemperature, 0.0);
      stub('food_crawl_temperature', '2');
      expect(config.foodCrawlTemperature, 2.0);
    });

    test('API 金鑰：有遠端值用遠端值，沒有時為空字串（必須由 Console 提供）', () {
      expect(config.staticMapApiKey, isEmpty);
      expect(config.yelpAuthToken, isEmpty);

      stub('static_map_api_key', 'map-key');
      stub('yelp_api_auth_token', 'Bearer yelp');
      expect(config.staticMapApiKey, 'map-key');
      expect(config.yelpAuthToken, 'Bearer yelp');
    });

    test('公告文字：有值逐字回傳；未設定與全空白回傳空字串', () {
      expect(config.announcementText, isEmpty);

      stub('announcement_text', ' 系統維護中\nUnder maintenance \n');
      expect(config.announcementText, ' 系統維護中\nUnder maintenance \n');

      stub('announcement_text', ' \n\t ');
      expect(config.announcementText, isEmpty);
    });

    test('阻擋旗標：\'true\'、\' TRUE \' 為 true', () {
      for (final raw in ['true', ' TRUE ']) {
        stub('announcement_blocking', raw);
        expect(config.announcementBlocking, isTrue, reason: '"$raw"');
      }
    });

    test('阻擋旗標：\'\'、\'false\'、\'1\'、\'yes\' 為 false', () {
      for (final raw in ['', 'false', '1', 'yes']) {
        stub('announcement_blocking', raw);
        expect(config.announcementBlocking, isFalse, reason: '"$raw"');
      }
    });

    test('字串參數全空白時回退預設值', () {
      stub('ai_foodie_model', '   ');
      stub('menu_vision_system_instruction', '\n\t');
      expect(config.aiFoodieModel, AiModelConfig.defaultModel);
      expect(
        config.menuVisionSystemInstruction,
        AiModelConfig.defaultMenuVisionSystemInstruction,
      );
    });

    test('temperature 全空白記 warning，空字串不記', () {
      final logs = <String>[];
      double read(String raw) {
        stub('ai_foodie_temperature', raw);
        return runZoned(
          () => config.aiFoodieTemperature,
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => logs.add(line),
          ),
        );
      }

      expect(read(''), 0.2);
      expect(logs.where((l) => l.contains('ai_foodie_temperature')), isEmpty);
      expect(read('  '), 0.2);
      expect(
        logs.where((l) => l.contains('ai_foodie_temperature')),
        isNotEmpty,
      );
    });

    for (final raw in ['abc', '-0.1', '2.1', 'NaN', 'Infinity']) {
      test('temperature 非法值 "$raw" 回退 0.2', () {
        stub('ai_foodie_temperature', raw);
        expect(config.aiFoodieTemperature, 0.2);
      });
    }
  });

  group('AiModelConfig.fetchAndActivate', () {
    setUp(() {
      when(() => rc.setConfigSettings(any())).thenAnswer((_) async {});
    });

    RemoteConfigSettings appliedSettings() =>
        verify(() => rc.setConfigSettings(captureAny())).captured.single
            as RemoteConfigSettings;

    test('debug 模式使用 0 間隔與 10 秒逾時，並呼叫 fetchAndActivate', () async {
      when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);

      await config.fetchAndActivate();

      final settings = appliedSettings();
      expect(settings.minimumFetchInterval, Duration.zero);
      expect(settings.fetchTimeout, const Duration(seconds: 10));
      verify(() => rc.fetchAndActivate()).called(1);
    });

    test('SDK 回傳 true 或 false 都視為成功', () async {
      // SDK 的回傳值代表設定有沒有變，不是抓取成敗。
      for (final changed in [true, false]) {
        when(() => rc.fetchAndActivate()).thenAnswer((_) async => changed);
        expect(await config.fetchAndActivate(), isTrue, reason: '$changed');
      }
    });

    test('SDK 拋 Exception 時回傳 false、不外拋', () async {
      when(
        () => rc.fetchAndActivate(),
      ).thenThrow(FirebaseException(plugin: 'remote_config'));

      expect(await config.fetchAndActivate(), isFalse);
    });

    testWidgets('30 秒沒有結果時回傳 false', (tester) async {
      when(
        () => rc.fetchAndActivate(),
      ).thenAnswer((_) => Completer<bool>().future);

      var done = false;
      final result = config.fetchAndActivate().whenComplete(() => done = true);

      await tester.pump(const Duration(seconds: 29));
      expect(done, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(done, isTrue);
      expect(await result, isFalse);
    });

    testWidgets('套用設定卡住時，30 秒後同樣回傳 false', (tester) async {
      when(
        () => rc.setConfigSettings(any()),
      ).thenAnswer((_) => Completer<void>().future);

      var done = false;
      final result = config.fetchAndActivate().whenComplete(() => done = true);

      await tester.pump(const Duration(seconds: 30));
      expect(done, isTrue);
      expect(await result, isFalse);
    });

    test('release：上次的旗標是阻擋時抓取間隔為 0', () async {
      stub('announcement_blocking', 'true');
      when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);

      await config.fetchAndActivate(isDebug: false);

      expect(appliedSettings().minimumFetchInterval, Duration.zero);
    });

    test('release：上次的旗標不是阻擋時抓取間隔為 12 小時', () async {
      when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);

      await config.fetchAndActivate(isDebug: false);

      expect(appliedSettings().minimumFetchInterval, const Duration(hours: 12));
    });
  });
}
