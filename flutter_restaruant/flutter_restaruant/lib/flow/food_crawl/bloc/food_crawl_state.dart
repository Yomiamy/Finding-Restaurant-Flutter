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
  FoodCrawlSuccess({
    required FoodCrawlItineraryEntity itinerary,
    required this.selectedDate,
    required Map<String, RestaurantEntity> restaurantsById,
    this.selectedStartTime,
    Set<String> syncingFavorIds = const <String>{},
  }) : itinerary = FoodCrawlItineraryEntity(
         title: itinerary.title,
         summary: itinerary.summary,
         stops: List<FoodCrawlStopEntity>.unmodifiable(itinerary.stops),
         tips: List<String>.unmodifiable(itinerary.tips),
       ),
       restaurantsById = Map<String, RestaurantEntity>.unmodifiable(
         restaurantsById,
       ),
       syncingFavorIds = Set<String>.unmodifiable(syncingFavorIds);

  final FoodCrawlItineraryEntity itinerary;
  final DateTime selectedDate;
  final String? selectedStartTime;
  final Map<String, RestaurantEntity> restaurantsById;
  final Set<String> syncingFavorIds;

  @override
  List<Object?> get props => [
    itinerary,
    selectedDate,
    selectedStartTime,
    restaurantsById,
    syncingFavorIds,
    // RestaurantEntity.operator == 僅比對 id，額外納入 favor 狀態確保收藏對帳可觸發狀態發佈。
    {for (final entry in restaurantsById.entries) entry.key: entry.value.favor},
  ];
}

final class FoodCrawlFailure extends FoodCrawlState {
  const FoodCrawlFailure({required this.errorMessage, this.canRetry = true});

  final String errorMessage;
  final bool canRetry;

  @override
  List<Object?> get props => [errorMessage, canRetry];
}
