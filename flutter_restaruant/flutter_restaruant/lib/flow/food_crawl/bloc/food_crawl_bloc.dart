import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/favor_repository.dart';
import '../../../domain/repositories/food_crawl_repository.dart';

part 'food_crawl_event.dart';
part 'food_crawl_state.dart';

/// 管理一日美食巡禮行程生成與重試狀態機的 BLoC。
class FoodCrawlBloc extends Bloc<FoodCrawlEvent, FoodCrawlState> {
  FoodCrawlBloc({
    required FoodCrawlRepository repository,
    FavorRepository? favorRepository,
    Duration favorLookupTimeout = defaultFavorLookupTimeout,
  }) : _repository = repository,
       _favorRepository = favorRepository,
       _favorLookupTimeout = favorLookupTimeout,
       super(const FoodCrawlInitial()) {
    on<GenerateFoodCrawlEvent>(_onGenerate);
    on<RetryFoodCrawlEvent>(_onRetry);
    on<SyncFoodCrawlStopFavorEvent>(_onSyncStopFavor);
  }

  static const Duration defaultFavorLookupTimeout = Duration(seconds: 2);

  /// 從 GetIt 解析依賴建立實例，讓 View 層無須直接 import `GetIt` 或 `*Repository`。
  factory FoodCrawlBloc.fromGetIt() {
    final getIt = GetIt.I;
    return FoodCrawlBloc(
      repository: getIt<FoodCrawlRepository>(),
      favorRepository: getIt.isRegistered<FavorRepository>()
          ? getIt<FavorRepository>()
          : null,
    );
  }

  final FoodCrawlRepository _repository;
  final FavorRepository? _favorRepository;
  final Duration _favorLookupTimeout;

  int _requestId = 0;
  final Map<String, int> _favorSyncSeqById = <String, int>{};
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
    _favorSyncSeqById.clear();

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
          selectedStartTime: startTime,
          restaurantsById: restaurantsById,
        ),
      );
    } on Exception catch (e, st) {
      if (requestId != _requestId || isClosed) return;
      Logger().e('FoodCrawlBloc generation failed', error: e, stackTrace: st);
      emit(FoodCrawlFailure(errorMessage: e.toString(), canRetry: true));
    }
  }

  Future<void> _onSyncStopFavor(
    SyncFoodCrawlStopFavorEvent event,
    Emitter<FoodCrawlState> emit,
  ) async {
    final current = state;
    if (current is! FoodCrawlSuccess) return;

    final id = event.restaurantId.trim();
    if (id.isEmpty || !current.restaurantsById.containsKey(id)) return;

    final requestId = _requestId;
    final syncSeq = (_favorSyncSeqById[id] ?? 0) + 1;
    _favorSyncSeqById[id] = syncSeq;

    final knownFavor = event.knownFavor;
    if (knownFavor != null) {
      _emitSyncedFavor(emit, id: id, resolvedFavor: knownFavor);
      return;
    }

    final favorRepo = _favorRepository;
    if (favorRepo == null) return;

    if (!current.syncingFavorIds.contains(id)) {
      emit(
        FoodCrawlSuccess(
          itinerary: current.itinerary,
          selectedDate: current.selectedDate,
          selectedStartTime: current.selectedStartTime,
          restaurantsById: current.restaurantsById,
          syncingFavorIds: {...current.syncingFavorIds, id},
        ),
      );
    }

    bool? resolvedFavor;
    try {
      resolvedFavor = await favorRepo.isFavor(id).timeout(_favorLookupTimeout);
    } on Exception catch (e, st) {
      Logger().w(
        'Failed to reconcile food crawl stop favor status for $id',
        error: e,
        stackTrace: st,
      );
    }

    if (isClosed ||
        requestId != _requestId ||
        _favorSyncSeqById[id] != syncSeq) {
      return;
    }
    _emitSyncedFavor(emit, id: id, resolvedFavor: resolvedFavor);
  }

  void _emitSyncedFavor(
    Emitter<FoodCrawlState> emit, {
    required String id,
    required bool? resolvedFavor,
  }) {
    final latest = state;
    if (latest is! FoodCrawlSuccess) return;
    final target = latest.restaurantsById[id];
    if (target == null) return;

    final wasSyncing = latest.syncingFavorIds.contains(id);
    final favorChanged = resolvedFavor != null && target.favor != resolvedFavor;
    if (!wasSyncing && !favorChanged) return;

    final updatedMap = favorChanged
        ? (Map<String, RestaurantEntity>.of(latest.restaurantsById)
            ..[id] = target.copyWith(favor: resolvedFavor))
        : latest.restaurantsById;
    final updatedSyncing = wasSyncing
        ? (Set<String>.of(latest.syncingFavorIds)..remove(id))
        : latest.syncingFavorIds;

    emit(
      FoodCrawlSuccess(
        itinerary: latest.itinerary,
        selectedDate: latest.selectedDate,
        selectedStartTime: latest.selectedStartTime,
        restaurantsById: updatedMap,
        syncingFavorIds: updatedSyncing,
      ),
    );
  }
}
