import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:get_it/get_it.dart';
import 'package:meta/meta.dart';

import '../../../api/api_barrel.dart';
import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/repositories_barrel.dart';

part 'restaurant_detail_event.dart';
part 'restaurant_detail_state.dart';

class RestaurantDetailBloc
    extends Bloc<RestaurantDetailEvent, RestaurantDetailState> {
  final RestaurantDetailRepository _detailRepository;

  RestaurantDetailBloc({required RestaurantDetailRepository repository})
    : _detailRepository = repository,
      super(const RestaurantDetailInitial()) {
    on<FetchDetailInfo>((event, emit) async {
      try {
        emit(const InProgress());

        final RestaurantDetailEntity detailInfo = await _detailRepository
            .fetchYelpRestaurantDetailInfo(event.id);
        final ReviewEntity reviewInfo = await _detailRepository
            .fetchYelpRestaurantReviewInfo(event.id);

        double lat = detailInfo.coordinates?.latitude ?? 0;
        double lng = detailInfo.coordinates?.longitude ?? 0;
        final String staticMapUrl = GoogleApiUtil.createStaticMapUrl(
          lat: lat,
          lng: lng,
        );

        emit(
          Success(
            detailInfo: detailInfo,
            reviewInfo: reviewInfo,
            staticMapUrl: staticMapUrl,
          ),
        );
      } on Exception catch (e, st) {
        logger.e('Failed to fetch restaurant detail', error: e, stackTrace: st);
        emit(Failure(code: AppErrorCode.from(e)));
      }
    });

    on<ToggleFavor>((event, emit) async {
      // Restored on failure so a failed write never wipes the loaded page.
      final previous = state;
      try {
        emit(const InProgress());

        final RestaurantEntity updated = await _detailRepository.toggleFavor(
          event.summaryInfo,
        );

        emit(ToggleFavorSuccess(summaryInfo: updated));
      } on Exception catch (e, st) {
        logger.e('Failed to toggle favorite', error: e, stackTrace: st);
        emit(const ToggleFavorFailure());
        emit(previous);
      }
    });
  }

  /// `routesTable` 與雙欄內嵌共用的唯一建立點。
  factory RestaurantDetailBloc.fromGetIt() =>
      RestaurantDetailBloc(repository: GetIt.I<RestaurantDetailRepository>());
}
