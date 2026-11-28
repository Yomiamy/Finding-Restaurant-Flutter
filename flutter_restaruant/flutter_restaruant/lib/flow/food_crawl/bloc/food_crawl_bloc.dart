import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/food_crawl_repository.dart';

part 'food_crawl_event.dart';
part 'food_crawl_state.dart';

/// 管理一日美食巡禮行程生成與重試狀態機的 BLoC。
class FoodCrawlBloc extends Bloc<FoodCrawlEvent, FoodCrawlState> {
  FoodCrawlBloc({required FoodCrawlRepository repository})
    : _repository = repository,
      super(const FoodCrawlInitial()) {
    on<GenerateFoodCrawlEvent>(_onGenerate);
    on<RetryFoodCrawlEvent>(_onRetry);
  }

  /// 從 GetIt 解析依賴建立實例，讓 View 層無須直接 import `GetIt` 或 `*Repository`。
  factory FoodCrawlBloc.fromGetIt() =>
      FoodCrawlBloc(repository: GetIt.I<FoodCrawlRepository>());

  final FoodCrawlRepository _repository;

  int _requestId = 0;
  List<RestaurantEntity>? _lastRestaurants;
  DateTime? _lastDate;
  String? _lastStartTime;

  Future<void> _onGenerate(
    GenerateFoodCrawlEvent event,
    Emitter<FoodCrawlState> emit,
  ) => _executeGenerate(
    emit: emit,
    restaurants: event.restaurants,
    date: event.date,
    startTime: event.startTime,
  );

  Future<void> _onRetry(
    RetryFoodCrawlEvent event,
    Emitter<FoodCrawlState> emit,
  ) async {
    if (state is FoodCrawlLoading) return;
    final restaurants = _lastRestaurants;
    final date = _lastDate;
    final startTime = _lastStartTime;
    if (restaurants == null || date == null || startTime == null) {
      return;
    }

    await _executeGenerate(
      emit: emit,
      restaurants: restaurants,
      date: date,
      startTime: startTime,
    );
  }

  Future<void> _executeGenerate({
    required Emitter<FoodCrawlState> emit,
    required List<RestaurantEntity> restaurants,
    required DateTime date,
    required String startTime,
  }) async {
    final requestId = ++_requestId;

    final validRestaurants = FoodCrawlConstraints.normalizeValidRestaurants(
      restaurants,
    );
    if (validRestaurants.length < FoodCrawlConstraints.minRestaurants ||
        validRestaurants.length > FoodCrawlConstraints.maxRestaurants) {
      emit(
        const FoodCrawlFailure(
          errorMessage: 'Selected restaurants count must be between 2 and 4',
          canRetry: false,
        ),
      );
      return;
    }

    _lastRestaurants = validRestaurants;
    _lastDate = date;
    _lastStartTime = startTime;

    emit(const FoodCrawlLoading());

    try {
      final itinerary = await _repository.generateItinerary(
        restaurants: validRestaurants,
        date: date,
        startTime: startTime,
      );
      if (requestId != _requestId || isClosed) return;

      final restaurantsById = <String, RestaurantEntity>{
        for (final r in validRestaurants)
          r.id!.trim(): r.id == r.id!.trim() ? r : r.copyWith(id: r.id!.trim()),
      };
      emit(
        FoodCrawlSuccess(
          itinerary: itinerary,
          selectedDate: date,
          restaurantsById: restaurantsById,
        ),
      );
    } on Exception catch (e, st) {
      if (requestId != _requestId || isClosed) return;
      Logger().e('FoodCrawlBloc generation failed', error: e, stackTrace: st);
      emit(FoodCrawlFailure(errorMessage: e.toString(), canRetry: true));
    }
  }
}
