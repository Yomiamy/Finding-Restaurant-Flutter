import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/food_crawl/utils/food_crawl_url_builder.dart';
import 'package:flutter_test/flutter_test.dart';

class _Data {
  static final DateTime date = DateTime(2026, 11, 28);

  static const RestaurantEntity withCoords = RestaurantEntity(
    id: 'biz-1',
    name: '早午餐店',
    coordinates: RestaurantCoordinatesEntity(
      latitude: 25.0418,
      longitude: 121.5435,
    ),
    location: RestaurantLocationEntity(displayAddress: ['台北市大安區', '忠孝東路四段1號']),
  );

  static const RestaurantEntity withNonFiniteCoordsAndAddress =
      RestaurantEntity(
        id: 'biz-2',
        name: '手沖咖啡館',
        coordinates: RestaurantCoordinatesEntity(
          latitude: double.nan,
          longitude: double.infinity,
        ),
        location: RestaurantLocationEntity(address1: '台北市大安區敦化南路20號'),
      );

  static const RestaurantEntity withNameOnly = RestaurantEntity(
    id: 'biz-3',
    name: '炭火燒肉屋',
  );

  static const RestaurantEntity withDisplayAddress = RestaurantEntity(
    id: 'biz-4',
    name: '深夜拉麵',
    location: RestaurantLocationEntity(displayAddress: ['台北市信義區', '松仁路99號']),
  );
}

void main() {
  group('FoodCrawlUrlBuilder.formatTimeOfDay', () {
    test('補零格式化為 24 小時制 HH:mm', () {
      expect(FoodCrawlUrlBuilder.formatTimeOfDay(9, 5), '09:05');
      expect(FoodCrawlUrlBuilder.formatTimeOfDay(14, 30), '14:30');
    });
  });

  group('FoodCrawlUrlBuilder.buildGoogleMapsRouteUri', () {
    test('2 站時省略 waypoints 並優先採用有限經緯度與地址降級', () {
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'biz-2'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(itinerary, const {
        'biz-1': _Data.withCoords,
        'biz-2': _Data.withNonFiniteCoordsAndAddress,
      });

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/dir/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['origin'], '25.0418,121.5435');
      expect(uri.queryParameters['destination'], '台北市大安區敦化南路20號');
      expect(uri.queryParameters.containsKey('waypoints'), isFalse);
    });

    test('超範圍經緯度降級為店名，且非座標站點內的 | 字元被消毒不切斷 waypoints', () {
      const outOfRangeWithPipe = RestaurantEntity(
        id: 'biz-pipe',
        name: 'Bistro X | 台北大安店',
        coordinates: RestaurantCoordinatesEntity(
          latitude: 95.0,
          longitude: 185.0,
        ),
      );
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'biz-pipe'),
          FoodCrawlStopEntity(restaurantId: 'biz-4'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(itinerary, const {
        'biz-1': _Data.withCoords,
        'biz-pipe': outOfRangeWithPipe,
        'biz-4': _Data.withDisplayAddress,
      });

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.queryParameters['waypoints'], 'Bistro X 台北大安店');
      expect(uri.queryParameters['waypoints']?.contains('|'), isFalse);
    });

    test('4 站時以 | 串接中間 2 個 waypoints（座標→地址→店名降級）', () {
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'biz-2'),
          FoodCrawlStopEntity(restaurantId: 'biz-3'),
          FoodCrawlStopEntity(restaurantId: 'biz-4'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(itinerary, const {
        'biz-1': _Data.withCoords,
        'biz-2': _Data.withNonFiniteCoordsAndAddress,
        'biz-3': _Data.withNameOnly,
        'biz-4': _Data.withDisplayAddress,
      });

      expect(uri, isNotNull);
      expect(uri!.queryParameters['origin'], '25.0418,121.5435');
      expect(uri.queryParameters['waypoints'], '台北市大安區敦化南路20號|炭火燒肉屋');
      expect(uri.queryParameters['destination'], '台北市信義區 松仁路99號');
    });

    test('有效點位不足 2 站時回傳 null', () {
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'missing'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(itinerary, const {
        'biz-1': _Data.withCoords,
      });

      expect(uri, isNull);
    });

    test('任一中間站點缺乏座標、地址與店名時回傳 null，不靜默略過站點', () {
      const unresolvableMiddle = RestaurantEntity(id: 'biz-empty', name: '   ');
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'biz-empty'),
          FoodCrawlStopEntity(restaurantId: 'biz-4'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(itinerary, const {
        'biz-1': _Data.withCoords,
        'biz-empty': unresolvableMiddle,
        'biz-4': _Data.withDisplayAddress,
      });

      expect(uri, isNull);
    });

    test('編碼後 URL 超過 Google Maps 2,048 字元上限時回傳 null', () {
      final longCjkAddress = '台北市大安區忠孝東路四段一百二十三巷四十五弄六十七號八樓之九' * 3;
      final restaurants = <String, RestaurantEntity>{
        for (var i = 1; i <= 4; i++)
          'biz-$i': RestaurantEntity(
            id: 'biz-$i',
            name: '店$i',
            location: RestaurantLocationEntity(address1: '$longCjkAddress$i'),
          ),
      };
      const itinerary = FoodCrawlItineraryEntity(
        stops: [
          FoodCrawlStopEntity(restaurantId: 'biz-1'),
          FoodCrawlStopEntity(restaurantId: 'biz-2'),
          FoodCrawlStopEntity(restaurantId: 'biz-3'),
          FoodCrawlStopEntity(restaurantId: 'biz-4'),
        ],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(
        itinerary,
        restaurants,
      );

      expect(uri, isNull);
    });
  });

  group('FoodCrawlUrlBuilder.buildGoogleCalendarUri', () {
    test('正常同日行程產出合法 Google Calendar Template URL', () {
      const itinerary = FoodCrawlItineraryEntity(
        title: '東區美食巡禮',
        summary: '輕鬆午後路線',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '11:30',
            endTime: '13:00',
            recommendedOrder: '招牌早午餐',
            transitToNext: FoodCrawlTransitEntity(
              mode: FoodCrawlTransitMode.walk,
              durationMinutes: 8,
              distanceLabel: '約 550m',
              note: '步行約 8 分鐘',
            ),
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: '13:15',
            endTime: '15:00',
            hoursWarning: '出發前確認營業',
          ),
        ],
        tips: ['週末建議訂位'],
      );

      final uri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: itinerary,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNonFiniteCoordsAndAddress,
        },
        selectedDate: _Data.date,
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'calendar.google.com');
      expect(uri.path, '/calendar/render');
      expect(uri.queryParameters['action'], 'TEMPLATE');
      expect(uri.queryParameters['text'], '東區美食巡禮');
      expect(uri.queryParameters['dates'], '20261128T113000/20261128T150000');
      expect(uri.queryParameters['location'], '台北市大安區 忠孝東路四段1號');
      final details = uri.queryParameters['details'] ?? '';
      expect(details, contains('1. 11:30-13:00 早午餐店'));
      expect(details, contains('2. 13:15-15:00 手沖咖啡館'));
      expect(details, contains('步行約 8 分鐘'));
      expect(details, contains('出發前確認營業'));
      expect(details, contains('週末建議訂位'));
    });

    test('跨午夜與 24:00 正確進位至次日當地時間', () {
      const overnight = FoodCrawlItineraryEntity(
        title: '宵夜巡禮',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '21:00',
            endTime: '22:30',
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: '23:00',
            endTime: '00:30',
          ),
        ],
      );
      final overnightUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: overnight,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNameOnly,
        },
        selectedDate: _Data.date,
      );
      expect(
        overnightUri.queryParameters['dates'],
        '20261128T210000/20261129T003000',
      );

      const midnight24 = FoodCrawlItineraryEntity(
        title: '午夜場',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '22:00',
            endTime: '23:00',
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: '23:10',
            endTime: '24:00',
          ),
        ],
      );
      final midnightUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: midnight24,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNameOnly,
        },
        selectedDate: _Data.date,
      );
      expect(
        midnightUri.queryParameters['dates'],
        '20261128T220000/20261129T000000',
      );
    });

    test('空 stops、異常時間字串與雙 24:00 皆保底確保 end 晚於 start 不拋錯', () {
      final emptyUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: const FoodCrawlItineraryEntity(),
        restaurantsById: const {},
        selectedDate: _Data.date,
      );
      expect(emptyUri.queryParameters['text'], 'AI Food Crawl');
      expect(
        emptyUri.queryParameters['dates'],
        '20261128T110000/20261128T140000',
      );

      const badTimes = FoodCrawlItineraryEntity(
        title: '格式異常',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: 'bad',
            endTime: '99:99',
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: 'xx',
            endTime: '25:00',
          ),
        ],
      );
      final badUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: badTimes,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNameOnly,
        },
        selectedDate: _Data.date,
      );
      expect(
        badUri.queryParameters['dates'],
        '20261128T110000/20261128T140000',
      );

      const double24 = FoodCrawlItineraryEntity(
        title: '雙 24:00',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '24:00',
            endTime: '24:00',
          ),
        ],
      );
      final double24Uri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: double24,
        restaurantsById: const {'biz-1': _Data.withCoords},
        selectedDate: _Data.date,
      );
      expect(
        double24Uri.queryParameters['dates'],
        '20261129T000000/20261129T030000',
      );
    });

    test('支援在地化 fallbackTitle 與 fallbackStartTime，並保留模型有效標題與時間', () {
      const missingMeta = FoodCrawlItineraryEntity(
        title: '   ',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '',
            endTime: '',
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: '20:00',
            endTime: '21:30',
          ),
        ],
      );

      final fallbackUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: missingMeta,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNameOnly,
        },
        selectedDate: _Data.date,
        fallbackStartTime: '18:30',
        fallbackTitle: 'AI 美食巡禮行程',
      );
      expect(fallbackUri.queryParameters['text'], 'AI 美食巡禮行程');
      expect(
        fallbackUri.queryParameters['dates'],
        '20261128T183000/20261128T213000',
      );

      const withValidMeta = FoodCrawlItineraryEntity(
        title: '模型自訂標題',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '19:00',
            endTime: '20:00',
          ),
          FoodCrawlStopEntity(
            restaurantId: 'biz-2',
            startTime: '20:15',
            endTime: '21:30',
          ),
        ],
      );
      final modelUri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: withValidMeta,
        restaurantsById: const {
          'biz-1': _Data.withCoords,
          'biz-2': _Data.withNameOnly,
        },
        selectedDate: _Data.date,
        fallbackStartTime: '18:30',
        fallbackTitle: 'AI 美食巡禮行程',
      );
      expect(modelUri.queryParameters['text'], '模型自訂標題');
      expect(
        modelUri.queryParameters['dates'],
        '20261128T190000/20261128T213000',
      );
    });

    test('DST 轉換日（2026-11-01）採純日曆浮動時間推算，不受裝置時區夏令時間偏移影響', () {
      const missingEnd = FoodCrawlItineraryEntity(
        title: '深夜場',
        stops: [
          FoodCrawlStopEntity(
            restaurantId: 'biz-1',
            startTime: '00:30',
            endTime: '',
          ),
        ],
      );
      final uri = FoodCrawlUrlBuilder.buildGoogleCalendarUri(
        itinerary: missingEnd,
        restaurantsById: const {'biz-1': _Data.withCoords},
        selectedDate: DateTime(2026, 11, 1),
      );
      final dates = uri.queryParameters['dates'] ?? '';
      expect(dates, '20261101T003000/20261101T033000');
      expect(dates.contains('Z'), isFalse);
    });
  });
}
