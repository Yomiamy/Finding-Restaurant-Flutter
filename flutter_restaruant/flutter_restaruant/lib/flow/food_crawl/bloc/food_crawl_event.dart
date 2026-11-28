part of 'food_crawl_bloc.dart';

@immutable
sealed class FoodCrawlEvent extends Equatable {
  const FoodCrawlEvent();

  @override
  List<Object?> get props => [];
}

final class GenerateFoodCrawlEvent extends FoodCrawlEvent {
  const GenerateFoodCrawlEvent({
    required this.restaurants,
    required this.date,
    required this.startTime,
  });

  final List<RestaurantEntity> restaurants;
  final DateTime date;
  final String startTime;

  @override
  List<Object?> get props => [restaurants, date, startTime];
}

final class RetryFoodCrawlEvent extends FoodCrawlEvent {
  const RetryFoodCrawlEvent();
}
