import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/repositories_barrel.dart';

part 'favor_event.dart';
part 'favor_state.dart';

class FavorBloc extends Bloc<FavorEvent, FavorState> {
  final FavorRepository _repository;
  int _fetchVersion = 0;

  FavorBloc({required FavorRepository repository})
    : _repository = repository,
      super(FavorInitial()) {
    on<FetchFavorInfoEvent>((event, emit) async {
      // 只讓最新一次 fetch 生效，避免舊請求晚回來覆蓋較新的收藏狀態。
      final version = ++_fetchVersion;
      try {
        emit(const InProgress());

        final List<RestaurantEntity> favorInfos = await _repository
            .fetchFavorInfos();
        if (version != _fetchVersion) return;

        emit(Success(favorInfos: favorInfos));
      } on Exception catch (_) {
        if (version != _fetchVersion) return;
        emit(const Failure());
      }
    });
  }
}
