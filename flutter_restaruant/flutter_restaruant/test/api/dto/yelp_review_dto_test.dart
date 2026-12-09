import 'package:flutter_restaruant/api/dto/dto_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';

class _Data {
  static const Map<String, dynamic> reviews = {
    'total': 3,
    'possible_languages': ['en', 'zh'],
    'reviews': [
      {
        'id': 'r1',
        'rating': 5,
        'user': {'name': 'Alice', 'image_url': 'https://example.com/a.jpg'},
        'text': 'Great food.',
        'time_created': '2026-11-30 12:00:00',
        'url': 'https://www.yelp.com/biz/x?hrid=r1',
      },
    ],
  };
}

void main() {
  group('YelpReviewDto characterization', () {
    test('完整測資逐欄解析，含巢狀 reviews 與 user', () {
      final dto = YelpReviewDto.fromJson(_Data.reviews);
      expect(dto.total, 3);
      expect(dto.possibleLanguages, ['en', 'zh']);
      final review = dto.reviews?.single;
      expect(review?.id, 'r1');
      expect(review?.rating, 5.0);
      expect(review?.user?.name, 'Alice');
      expect(review?.user?.imageUrl, 'https://example.com/a.jpg');
      expect(review?.text, 'Great food.');
      expect(review?.timeCreated, '2026-11-30 12:00:00');
      expect(review?.url, 'https://www.yelp.com/biz/x?hrid=r1');
    });
  });

  group('YelpReviewDto 型別不符', () {
    test('頂層欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpReviewDto.fromJson(const {'total': '3'}),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });

    test('巢狀欄位型別不符時拋出 CheckedFromJsonException', () {
      expect(
        () => YelpReviewDto.fromJson(const {
          'reviews': [
            {'rating': 'x'},
          ],
        }),
        throwsA(isA<CheckedFromJsonException>()),
      );
    });
  });
}
