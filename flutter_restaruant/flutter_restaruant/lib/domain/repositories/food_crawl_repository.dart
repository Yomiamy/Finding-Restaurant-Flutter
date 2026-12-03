import '../entities/entities_barrel.dart';

/// 美食巡禮行程輸入限制與共用正規化規則（BLoC 與 Repository 單一真相來源）。
abstract final class FoodCrawlConstraints {
  static const int minRestaurants = 2;
  static const int maxRestaurants = 4;

  /// 過濾缺少有效 `id` 的餐廳，並依 `id.trim()` 去重、保留首次出現順序。
  static List<RestaurantEntity> normalizeValidRestaurants(
    List<RestaurantEntity> restaurants,
  ) {
    final seenIds = <String>{};
    final result = <RestaurantEntity>[];
    for (final restaurant in restaurants) {
      final trimmedId = restaurant.id?.trim() ?? '';
      if (trimmedId.isEmpty || !seenIds.add(trimmedId)) {
        continue;
      }
      result.add(restaurant);
    }
    return result;
  }
}

/// 一日美食巡禮與行程生成倉儲契約。
abstract interface class FoodCrawlRepository {
  /// 依據使用者勾選的 2~4 間餐廳、出發日期與起始時間（`HH:mm`）生成結構化時間軸行程。
  Future<FoodCrawlItineraryEntity> generateItinerary({
    required List<RestaurantEntity> restaurants,
    required DateTime date,
    required String startTime,
  });
}
