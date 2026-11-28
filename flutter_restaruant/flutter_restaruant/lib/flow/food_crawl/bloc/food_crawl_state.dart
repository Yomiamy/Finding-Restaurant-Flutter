part of 'food_crawl_bloc.dart';

@immutable
sealed class FoodCrawlState extends Equatable {
  const FoodCrawlState();

  @override
  List<Object?> get props => [];
}

final class FoodCrawlInitial extends FoodCrawlState {
  const FoodCrawlInitial();
}

final class FoodCrawlLoading extends FoodCrawlState {
  const FoodCrawlLoading();
}

final class FoodCrawlSuccess extends FoodCrawlState {
  const FoodCrawlSuccess({
    required this.itinerary,
    required this.selectedDate,
    required this.restaurantsById,
  });

  final FoodCrawlItineraryEntity itinerary;
  final DateTime selectedDate;
  final Map<String, RestaurantEntity> restaurantsById;

  @override
  List<Object?> get props => [itinerary, selectedDate, restaurantsById];
}

final class FoodCrawlFailure extends FoodCrawlState {
  const FoodCrawlFailure({required this.errorMessage, this.canRetry = true});

  final String errorMessage;
  final bool canRetry;

  @override
  List<Object?> get props => [errorMessage, canRetry];
}
