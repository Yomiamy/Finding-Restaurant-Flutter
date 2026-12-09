import 'package:flutter_restaruant/api/dto/dto_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';

class _Data {
  static const Map<String, dynamic> business = {
    'id': 'WavvLdfdP6g8aZTtbBQHTw',
    'alias': 'gary-danko-san-francisco',
    'name': 'Gary Danko',
    'price': '\$\$\$\$',
    'url': 'https://www.yelp.com/biz/gary-danko-san-francisco',
    'phone': '+14157492060',
    'display_phone': '(415) 749-2060',
    'is_claimed': true,
    'transactions': ['pickup', 'delivery'],
  };

  static const Map<String, dynamic> fullBusiness = {
    ...business,
    'image_url': 'https://s3-media.yelpcdn.com/bphoto/o.jpg',
    'is_closed': false,
    'review_count': 5296,
    'rating': 4.5,
    'categories': [
      {'alias': 'newamerican', 'title': 'American (New)'},
    ],
    'location': {
      'address1': '800 N Point St',
      'city': 'San Francisco',
      'display_address': ['800 N Point St', 'San Francisco, CA 94109'],
    },
    'coordinates': {'latitude': 37.80587, 'longitude': -122.42058},
    'photos': ['https://s3-media.yelpcdn.com/bphoto/p1.jpg'],
    'hours': [
      {
        'is_open_now': false,
        'hours_type': 'REGULAR',
        'open': [
          {'is_overnight': false, 'start': '1730', 'end': '2200', 'day': 0},
        ],
      },
    ],
  };
}

void main() {
  group('YelpRestaurantDetailDto 新增欄位', () {
    test('完整測資逐欄解析，既有欄位不受影響', () {
      final dto = YelpRestaurantDetailDto.fromJson(_Data.business);
      expect(dto.id, 'WavvLdfdP6g8aZTtbBQHTw');
      expect(dto.alias, 'gary-danko-san-francisco');
      expect(dto.price, '\$\$\$\$');
      expect(dto.url, 'https://www.yelp.com/biz/gary-danko-san-francisco');
      expect(dto.displayPhone, '(415) 749-2060');
      expect(dto.isClaimed, isTrue);
      expect(dto.transactions, ['pickup', 'delivery']);
      expect(dto.name, 'Gary Danko');
      expect(dto.phone, '+14157492060');
    });

    test('缺欄位時 7 個新欄位皆為 null', () {
      final dto = YelpRestaurantDetailDto.fromJson(const {'name': 'x'});
      expect(dto.id, isNull);
      expect(dto.alias, isNull);
      expect(dto.price, isNull);
      expect(dto.url, isNull);
      expect(dto.displayPhone, isNull);
      expect(dto.isClaimed, isNull);
      expect(dto.transactions, isNull);
    });
  });

  group('YelpRestaurantDetailDto characterization', () {
    test('完整測資 18 個欄位逐欄解析，含巢狀欄位', () {
      final dto = YelpRestaurantDetailDto.fromJson(_Data.fullBusiness);
      expect(dto.id, 'WavvLdfdP6g8aZTtbBQHTw');
      expect(dto.alias, 'gary-danko-san-francisco');
      expect(dto.name, 'Gary Danko');
      expect(dto.imageUrl, 'https://s3-media.yelpcdn.com/bphoto/o.jpg');
      expect(dto.isClosed, isFalse);
      expect(dto.url, 'https://www.yelp.com/biz/gary-danko-san-francisco');
      expect(dto.phone, '+14157492060');
      expect(dto.displayPhone, '(415) 749-2060');
      expect(dto.reviewCount, 5296);
      expect(dto.rating, 4.5);
      expect(dto.price, '\$\$\$\$');
      expect(dto.isClaimed, isTrue);
      expect(dto.transactions, ['pickup', 'delivery']);
      expect(dto.photos, ['https://s3-media.yelpcdn.com/bphoto/p1.jpg']);
      expect(dto.categories?.single.alias, 'newamerican');
      expect(dto.categories?.single.title, 'American (New)');
      expect(dto.location?.address1, '800 N Point St');
      expect(dto.location?.city, 'San Francisco');
      expect(dto.location?.displayAddress, [
        '800 N Point St',
        'San Francisco, CA 94109',
      ]);
      expect(dto.coordinates?.latitude, 37.80587);
      expect(dto.coordinates?.longitude, -122.42058);
      expect(dto.hours?.single.isOpenNow, isFalse);
      expect(dto.hours?.single.hoursType, 'REGULAR');
      expect(dto.hours?.single.open?.single.start, '1730');
      expect(dto.hours?.single.open?.single.day, 0);
    });
  });

  group('YelpRestaurantDetailDto 型別不符', () {
    test('頂層欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpRestaurantDetailDto.fromJson(const {'rating': '4.5'}),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });

    test('巢狀欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpRestaurantDetailDto.fromJson(const {
          'coordinates': {'latitude': 'x'},
        }),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });
}
