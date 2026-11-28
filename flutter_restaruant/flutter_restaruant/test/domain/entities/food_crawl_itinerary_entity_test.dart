import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

class _Data {
  static const Map<String, Object?> fullJson = {
    'title': '東區午後美食巡禮',
    'summary': '從早午餐出發，漫步甜點與炭火燒肉收尾。',
    'stops': [
      {
        'restaurant_id': 'biz-1',
        'start_time': '11:30',
        'end_time': '13:00',
        'reason': '早午餐時段出餐快且順路起點',
        'recommended_order': '松露歐姆蛋',
        'transit_to_next': {
          'mode': 'walk',
          'duration_minutes': 8,
          'distance_label': '約 550m',
          'note': '步行約 8 分鐘',
        },
      },
      {
        'restaurant_id': 'biz-2',
        'start_time': '13:15',
        'end_time': '14:45',
        'reason': '午後甜點與手沖咖啡最合適',
        'recommended_order': '巴斯克乳酪蛋糕',
        'hours_warning': '建議出發前確認營業',
      },
    ],
    'tips': ['週末建議提前訂位'],
  };
}

void main() {
  group('FoodCrawlItineraryEntity JSON 序列化', () {
    test('完整巢狀 JSON 序列化與反序列化往返無失真（explicitToJson 生效）', () {
      final entity = FoodCrawlItineraryEntity.fromJson(_Data.fullJson);

      expect(entity.title, '東區午後美食巡禮');
      expect(entity.summary, '從早午餐出發，漫步甜點與炭火燒肉收尾。');
      expect(entity.stops, hasLength(2));
      expect(entity.stops[0].restaurantId, 'biz-1');
      expect(entity.stops[0].transitToNext?.mode, FoodCrawlTransitMode.walk);
      expect(entity.stops[0].transitToNext?.durationMinutes, 8);
      expect(entity.stops[1].hoursWarning, '建議出發前確認營業');
      expect(entity.stops[1].transitToNext, isNull);
      expect(entity.tips, ['週末建議提前訂位']);

      final encoded = entity.toJson();
      expect(encoded['stops'], isA<List<Map<String, Object?>>>());
      final stopsJson = encoded['stops']! as List<Map<String, Object?>>;
      expect(stopsJson[0]['transit_to_next'], isA<Map<String, Object?>>());

      final roundTripped = FoodCrawlItineraryEntity.fromJson(encoded);
      expect(roundTripped, equals(entity));
    });

    test('未知 transit mode 自動回退為 FoodCrawlTransitMode.walk', () {
      final transit = FoodCrawlTransitEntity.fromJson(const {
        'mode': 'submarine',
        'duration_minutes': 12,
        'distance_label': '1.2km',
        'note': '搭捷運兩站',
      });

      expect(transit.mode, FoodCrawlTransitMode.walk);
      expect(transit.durationMinutes, 12);
    });

    test('缺漏欄位套用安全預設值不拋錯', () {
      final entity = FoodCrawlItineraryEntity.fromJson(const {});

      expect(entity.title, isEmpty);
      expect(entity.summary, isEmpty);
      expect(entity.stops, isEmpty);
      expect(entity.tips, isEmpty);

      final stop = FoodCrawlStopEntity.fromJson(const {});
      expect(stop.restaurantId, isEmpty);
      expect(stop.startTime, isEmpty);
      expect(stop.endTime, isEmpty);
      expect(stop.reason, isEmpty);
      expect(stop.recommendedOrder, isEmpty);
      expect(stop.hoursWarning, isNull);
      expect(stop.transitToNext, isNull);
    });

    test('normalized 修剪 restaurantId、清空空白 hoursWarning 並依條件清除 transit', () {
      const stop = FoodCrawlStopEntity(
        restaurantId: '  biz-1  ',
        startTime: ' 14:00 ',
        endTime: ' 15:30 ',
        reason: ' 甜點時段 ',
        recommendedOrder: ' 拿鐵 ',
        hoursWarning: '   ',
        transitToNext: FoodCrawlTransitEntity(
          mode: FoodCrawlTransitMode.transit,
          durationMinutes: 10,
        ),
      );

      final kept = stop.normalized(stripTransit: false);
      expect(kept.restaurantId, 'biz-1');
      expect(kept.startTime, '14:00');
      expect(kept.endTime, '15:30');
      expect(kept.hoursWarning, isNull);
      expect(kept.transitToNext, isNotNull);

      final stripped = stop.normalized(stripTransit: true);
      expect(stripped.transitToNext, isNull);
    });
  });

  group('FoodCrawlConstraints.normalizeValidRestaurants', () {
    test('過濾 null/空白 id 並依 trimmed id 去重保留首次順序', () {
      const r1 = RestaurantEntity(id: ' biz-1 ', name: 'A');
      const r2 = RestaurantEntity(id: null, name: 'NoId');
      const r3 = RestaurantEntity(id: '   ', name: 'BlankId');
      const r4 = RestaurantEntity(id: 'biz-1', name: 'A-Dup');
      const r5 = RestaurantEntity(id: 'biz-2', name: 'B');

      final normalized = FoodCrawlConstraints.normalizeValidRestaurants(const [
        r1,
        r2,
        r3,
        r4,
        r5,
      ]);

      expect(normalized, hasLength(2));
      expect(normalized[0].name, 'A');
      expect(normalized[1].name, 'B');
    });
  });
}
