part of 'food_crawl_bloc.dart';

@immutable
sealed class FoodCrawlEvent extends Equatable {
  const FoodCrawlEvent();

  @override
  List<Object?> get props => [];
}

final class GenerateFoodCrawlEvent extends FoodCrawlEvent {
  GenerateFoodCrawlEvent({
    required List<RestaurantEntity> restaurants,
    required this.date,
    required this.startTime,
  }) : restaurants = List<RestaurantEntity>.unmodifiable(restaurants);

  final List<RestaurantEntity> restaurants;
  final DateTime date;
  final String startTime;

  @override
  List<Object?> get props => [restaurants, date, startTime];
}

final class RetryFoodCrawlEvent extends FoodCrawlEvent {
  const RetryFoodCrawlEvent();
}

final class SyncFoodCrawlStopFavorEvent extends FoodCrawlEvent {
  const SyncFoodCrawlStopFavorEvent({
    required this.restaurantId,
    this.knownFavor,
  });

  final String restaurantId;
  final bool? knownFavor;

  @override
  List<Object?> get props => [restaurantId, knownFavor];
}
