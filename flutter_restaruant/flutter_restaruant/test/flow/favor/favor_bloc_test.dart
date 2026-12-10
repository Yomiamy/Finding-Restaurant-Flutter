import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/flow/favor/bloc/bloc_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFavorRepository extends Mock implements FavorRepository {}

class _Data {
  static const shopA = RestaurantEntity(id: 'a', name: 'A', favor: true);
  static const shopB = RestaurantEntity(id: 'b', name: 'B', favor: true);
}

void main() {
  late _MockFavorRepository repo;

  setUp(() => repo = _MockFavorRepository());

  blocTest<FavorBloc, FavorState>(
    '舊的 fetch 晚於新的 fetch 回來時被丟棄，只 emit 最新結果',
    build: () => FavorBloc(repository: repo),
    act: (bloc) async {
      final older = Completer<List<RestaurantEntity>>();
      final newer = Completer<List<RestaurantEntity>>();
      final pending = [older, newer];
      when(
        () => repo.fetchFavorInfos(),
      ).thenAnswer((_) => pending.removeAt(0).future);

      bloc
        ..add(const FetchFavorInfoEvent())
        ..add(const FetchFavorInfoEvent());
      await Future<void>.delayed(Duration.zero);

      newer.complete(const [_Data.shopA, _Data.shopB]);
      await Future<void>.delayed(Duration.zero);
      older.complete(const [_Data.shopA]);
    },
    wait: const Duration(milliseconds: 10),
    expect: () => [
      const InProgress(),
      const Success(favorInfos: [_Data.shopA, _Data.shopB]),
    ],
  );

  blocTest<FavorBloc, FavorState>(
    '舊的 fetch 失敗晚於新的成功時不會蓋成 Failure',
    build: () => FavorBloc(repository: repo),
    act: (bloc) async {
      final older = Completer<List<RestaurantEntity>>();
      final newer = Completer<List<RestaurantEntity>>();
      final pending = [older, newer];
      when(
        () => repo.fetchFavorInfos(),
      ).thenAnswer((_) => pending.removeAt(0).future);

      bloc
        ..add(const FetchFavorInfoEvent())
        ..add(const FetchFavorInfoEvent());
      await Future<void>.delayed(Duration.zero);

      newer.complete(const [_Data.shopA]);
      await Future<void>.delayed(Duration.zero);
      older.completeError(Exception('stale failure'));
    },
    wait: const Duration(milliseconds: 10),
    expect: () => [
      const InProgress(),
      const Success(favorInfos: [_Data.shopA]),
    ],
  );

  blocTest<FavorBloc, FavorState>(
    '單次 fetch 失敗仍 emit Failure',
    build: () {
      when(() => repo.fetchFavorInfos()).thenThrow(Exception('boom'));
      return FavorBloc(repository: repo);
    },
    act: (bloc) => bloc.add(const FetchFavorInfoEvent()),
    expect: () => [const InProgress(), const Failure()],
  );
}
