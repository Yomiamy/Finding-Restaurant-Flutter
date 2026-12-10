import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/flow/food_maps/bloc/bloc_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mocktail/mocktail.dart';

class _MockFoodMapRepository extends Mock implements FoodMapRepository {}

class _Data {
  static const FoodMapEntity map = FoodMapEntity(
    id: 'm1',
    title: '拉麵地圖',
    description: '',
    ownerUid: 'u1',
    ownerName: 'Alice',
    inviteCode: 'ABCD2345',
    memberUids: ['u1', 'u2'],
    memberNames: {'u1': 'Alice', 'u2': 'Bob'},
    itemCount: 2,
    createdAtMs: 100,
    updatedAtMs: 200,
  );

  static const FoodMapItemEntity itemA = FoodMapItemEntity(
    restaurantId: 'r-a',
    restaurant: RestaurantEntity(id: 'r-a', name: '店 A'),
    addedByUid: 'u1',
    addedByName: 'Alice',
    note: '原短評',
    addedAtMs: 200,
    votes: {},
  );

  static const FoodMapItemEntity itemB = FoodMapItemEntity(
    restaurantId: 'r-b',
    restaurant: RestaurantEntity(id: 'r-b', name: '店 B'),
    addedByUid: 'u2',
    addedByName: 'Bob',
    note: '',
    addedAtMs: 100,
    votes: {},
  );
}

void main() {
  late _MockFoodMapRepository mockRepository;

  setUp(() {
    mockRepository = _MockFoodMapRepository();
    when(() => mockRepository.currentUid).thenReturn('u1');
  });

  FoodMapDetailBloc buildBloc() => FoodMapDetailBloc(
    repository: mockRepository,
    logger: Logger(level: Level.off),
  );

  group('FoodMapDetailBloc', () {
    blocTest<FoodMapDetailBloc, FoodMapDetailState>(
      'loads map detail and items',
      build: () {
        when(() => mockRepository.fetchFoodMapDetail('m1')).thenAnswer(
          (_) async =>
              (map: _Data.map, items: const [_Data.itemA, _Data.itemB]),
        );
        return buildBloc();
      },
      act: (bloc) =>
          bloc.add(const LoadFoodMapDetail(mapId: 'm1', initialMap: _Data.map)),
      expect: () => [
        const FoodMapDetailLoading(initialMap: _Data.map),
        const FoodMapDetailLoaded(
          map: _Data.map,
          items: [_Data.itemA, _Data.itemB],
          currentUid: 'u1',
        ),
      ],
    );

    blocTest<FoodMapDetailBloc, FoodMapDetailState>(
      'toggles vote on then clears on second tap',
      build: () {
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.up,
          ),
        ).thenAnswer((_) async {});
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.none,
          ),
        ).thenAnswer((_) async {});
        return buildBloc();
      },
      seed: () => const FoodMapDetailLoaded(
        map: _Data.map,
        items: [_Data.itemA],
        currentUid: 'u1',
      ),
      act: (bloc) async {
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
      },
      expect: () => [
        FoodMapDetailLoaded(
          map: _Data.map,
          items: [_Data.itemA.withVote('u1', FoodMapVote.up)],
          currentUid: 'u1',
        ),
        const FoodMapDetailLoaded(
          map: _Data.map,
          items: [_Data.itemA],
          currentUid: 'u1',
        ),
      ],
    );

    test(
      'parallel votes on different items preserve both updates without clobbering',
      () async {
        final completerA = Completer<void>();
        final completerB = Completer<void>();

        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.up,
          ),
        ).thenAnswer((_) => completerA.future);
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-b',
            vote: FoodMapVote.down,
          ),
        ).thenAnswer((_) => completerB.future);

        final bloc = buildBloc()
          ..emit(
            const FoodMapDetailLoaded(
              map: _Data.map,
              items: [_Data.itemA, _Data.itemB],
              currentUid: 'u1',
            ),
          );

        // Fire votes on both items concurrently AND a duplicate rapid tap on itemA
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.down,
          ),
        );
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-b',
            tappedVote: FoodMapVote.down,
          ),
        );

        await Future<void>.delayed(Duration.zero);
        completerB.complete();
        await Future<void>.delayed(Duration.zero);
        completerA.complete();
        await Future<void>.delayed(Duration.zero);

        final finalState = bloc.state as FoodMapDetailLoaded;
        expect(finalState.items[0].voteOf('u1'), FoodMapVote.up);
        expect(finalState.items[1].voteOf('u1'), FoodMapVote.down);
        verifyNever(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.down,
          ),
        );

        await bloc.close();
      },
    );

    blocTest<FoodMapDetailBloc, FoodMapDetailState>(
      'updates item note and removes item',
      build: () {
        when(
          () => mockRepository.updateItemNote(
            mapId: 'm1',
            restaurantId: 'r-a',
            note: '新短評',
          ),
        ).thenAnswer((_) async => _Data.itemA.copyWith(note: '新短評'));
        when(
          () =>
              mockRepository.removeRestaurant(mapId: 'm1', restaurantId: 'r-a'),
        ).thenAnswer((_) async {});
        return buildBloc();
      },
      seed: () => const FoodMapDetailLoaded(
        map: _Data.map,
        items: [_Data.itemA, _Data.itemB],
        currentUid: 'u1',
      ),
      act: (bloc) async {
        bloc.add(
          const UpdateFoodMapItemNoteRequested(
            mapId: 'm1',
            restaurantId: 'r-a',
            note: '新短評',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const RemoveFoodMapItemRequested(mapId: 'm1', restaurantId: 'r-a'),
        );
      },
      expect: () => [
        FoodMapDetailLoaded(
          map: _Data.map,
          items: [
            _Data.itemA.copyWith(note: '新短評'),
            _Data.itemB,
          ],
          currentUid: 'u1',
          feedback: const FoodMapNoteUpdatedFeedback(1),
        ),
        FoodMapDetailLoaded(
          map: _Data.map.copyWith(itemCount: 1),
          items: const [_Data.itemB],
          currentUid: 'u1',
          feedback: const FoodMapItemRemovedFeedback(2),
        ),
      ],
    );

    test(
      'completes RefreshFoodMapDetail completer on success, failure, and close',
      () async {
        // Success case
        when(
          () => mockRepository.fetchFoodMapDetail('m1'),
        ).thenAnswer((_) async => (map: _Data.map, items: const [_Data.itemA]));
        final okBloc = buildBloc();
        final okCompleter = Completer<void>();
        okBloc.add(RefreshFoodMapDetail(mapId: 'm1', completer: okCompleter));
        await okCompleter.future;
        expect(okCompleter.isCompleted, isTrue);
        expect(okBloc.state, isA<FoodMapDetailLoaded>());
        await okBloc.close();

        // Failure case
        when(
          () => mockRepository.fetchFoodMapDetail('m1'),
        ).thenThrow(const FoodMapException(FoodMapErrorCode.permissionDenied));
        final failBloc = buildBloc();
        final failCompleter = Completer<void>();
        failBloc.add(
          RefreshFoodMapDetail(mapId: 'm1', completer: failCompleter),
        );
        await failCompleter.future;
        expect(failCompleter.isCompleted, isTrue);
        await failBloc.close();

        // Close while pending case
        final pending =
            Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
        when(
          () => mockRepository.fetchFoodMapDetail('m1'),
        ).thenAnswer((_) => pending.future);

        final closeBloc = buildBloc();
        final completer = Completer<void>();
        closeBloc.add(RefreshFoodMapDetail(mapId: 'm1', completer: completer));
        await Future<void>.delayed(Duration.zero);
        await closeBloc.close();

        expect(completer.isCompleted, isTrue);
      },
    );
  });

  group('FoodMapDetailBloc refresh invalidated by mutation', () {
    const itemC = FoodMapItemEntity(
      restaurantId: 'r-c',
      restaurant: RestaurantEntity(id: 'r-c', name: '店 C'),
      addedByUid: 'u2',
      addedByName: 'Bob',
      note: '',
      addedAtMs: 300,
      votes: {},
    );
    const seed = FoodMapDetailLoaded(
      map: _Data.map,
      items: [_Data.itemA],
      currentUid: 'u1',
    );

    test(
      'refresh superseded by a vote is retried after the vote completes',
      () async {
        final voteGate = Completer<void>();
        final staleFetch =
            Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
        var fetchCalls = 0;
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.up,
          ),
        ).thenAnswer((_) => voteGate.future);
        when(() => mockRepository.fetchFoodMapDetail('m1')).thenAnswer((_) {
          // 第一次是投票完成前發出的過期 snapshot；第二次是重試，含投票結果與新餐廳。
          if (++fetchCalls == 1) return staleFetch.future;
          return Future.value((
            map: _Data.map,
            items: [_Data.itemA.withVote('u1', FoodMapVote.up), itemC],
          ));
        });

        final bloc = buildBloc()..emit(seed);
        final refreshDone = Completer<void>();
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(RefreshFoodMapDetail(mapId: 'm1', completer: refreshDone));
        await Future<void>.delayed(Duration.zero);

        voteGate.complete();
        await Future<void>.delayed(Duration.zero);
        staleFetch.complete((map: _Data.map, items: const [_Data.itemA]));
        await refreshDone.future;
        await Future<void>.delayed(Duration.zero);

        final state = bloc.state as FoodMapDetailLoaded;
        expect(state.items.map((e) => e.restaurantId), ['r-a', 'r-c']);
        expect(state.items.first.voteOf('u1'), FoodMapVote.up);
        expect(fetchCalls, 2);

        await bloc.close();
      },
    );

    test('vote without an in-flight refresh triggers no extra fetch', () async {
      when(
        () => mockRepository.setVote(
          mapId: 'm1',
          restaurantId: 'r-a',
          vote: FoodMapVote.up,
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockRepository.fetchFoodMapDetail('m1'),
      ).thenAnswer((_) async => (map: _Data.map, items: const [_Data.itemA]));

      final bloc = buildBloc();
      final refreshDone = Completer<void>();
      bloc.add(RefreshFoodMapDetail(mapId: 'm1', completer: refreshDone));
      await refreshDone.future;
      bloc.add(
        const ToggleFoodMapItemVote(
          mapId: 'm1',
          restaurantId: 'r-a',
          tappedVote: FoodMapVote.up,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      verify(() => mockRepository.fetchFoodMapDetail('m1')).called(1);
      expect(
        (bloc.state as FoodMapDetailLoaded).items.single.voteOf('u1'),
        FoodMapVote.up,
      );

      await bloc.close();
    });

    for (final kind in ['note update', 'item removal']) {
      test(
        'refresh superseded by $kind is retried after it completes',
        () async {
          final gate = Completer<void>();
          final staleFetch =
              Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
          var fetchCalls = 0;
          when(() => mockRepository.fetchFoodMapDetail('m1')).thenAnswer((_) {
            if (++fetchCalls == 1) return staleFetch.future;
            return Future.value((map: _Data.map, items: [_Data.itemA, itemC]));
          });
          final FoodMapDetailEvent mutation;
          if (kind == 'note update') {
            when(
              () => mockRepository.updateItemNote(
                mapId: 'm1',
                restaurantId: 'r-a',
                note: '新短評',
              ),
            ).thenAnswer((_) async {
              await gate.future;
              return _Data.itemA.copyWith(note: '新短評');
            });
            mutation = const UpdateFoodMapItemNoteRequested(
              mapId: 'm1',
              restaurantId: 'r-a',
              note: '新短評',
            );
          } else {
            when(
              () => mockRepository.removeRestaurant(
                mapId: 'm1',
                restaurantId: 'r-a',
              ),
            ).thenAnswer((_) => gate.future);
            mutation = const RemoveFoodMapItemRequested(
              mapId: 'm1',
              restaurantId: 'r-a',
            );
          }

          final bloc = buildBloc()..emit(seed);
          final refreshDone = Completer<void>();
          bloc.add(mutation);
          await Future<void>.delayed(Duration.zero);
          bloc.add(RefreshFoodMapDetail(mapId: 'm1', completer: refreshDone));
          await Future<void>.delayed(Duration.zero);

          gate.complete();
          await Future<void>.delayed(Duration.zero);
          staleFetch.complete((map: _Data.map, items: const [_Data.itemA]));
          await refreshDone.future;
          await Future<void>.delayed(Duration.zero);

          expect(fetchCalls, 2);
          final state = bloc.state as FoodMapDetailLoaded;
          expect(state.items.map((e) => e.restaurantId), ['r-a', 'r-c']);

          await bloc.close();
        },
      );
    }

    test(
      'older overlapping refresh finishing first does not cancel the retry',
      () async {
        final voteGate = Completer<void>();
        final fetches =
            <Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>>[];
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.up,
          ),
        ).thenAnswer((_) => voteGate.future);
        when(() => mockRepository.fetchFoodMapDetail('m1')).thenAnswer((_) {
          final c =
              Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
          fetches.add(c);
          return c.future;
        });

        final bloc = buildBloc()..emit(seed);
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const RefreshFoodMapDetail(mapId: 'm1'))
          ..add(const RefreshFoodMapDetail(mapId: 'm1'));
        await Future<void>.delayed(Duration.zero);
        expect(fetches, hasLength(2));

        // 舊 refresh 先結束；較新的仍在途，投票完成時它必須被重試。
        fetches[0].complete((map: _Data.map, items: const [_Data.itemA]));
        await Future<void>.delayed(Duration.zero);
        voteGate.complete();
        await Future<void>.delayed(Duration.zero);

        expect(fetches, hasLength(3));
        fetches[2].complete((
          map: _Data.map,
          items: [_Data.itemA.withVote('u1', FoodMapVote.up), itemC],
        ));
        await Future<void>.delayed(Duration.zero);
        fetches[1].complete((map: _Data.map, items: const [_Data.itemA]));
        await Future<void>.delayed(Duration.zero);

        final state = bloc.state as FoodMapDetailLoaded;
        expect(state.items.map((e) => e.restaurantId), ['r-a', 'r-c']);
        expect(state.items.first.voteOf('u1'), FoodMapVote.up);

        await bloc.close();
      },
    );

    test(
      'refresh superseded by a Load is not retried when a vote completes',
      () async {
        final voteGate = Completer<void>();
        final staleFetch =
            Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
        var fetchCalls = 0;
        when(
          () => mockRepository.setVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            vote: FoodMapVote.up,
          ),
        ).thenAnswer((_) => voteGate.future);
        when(() => mockRepository.fetchFoodMapDetail('m1')).thenAnswer((_) {
          if (++fetchCalls == 1) return staleFetch.future;
          return Future.value((map: _Data.map, items: const [_Data.itemA]));
        });

        final bloc = buildBloc()..emit(seed);
        bloc.add(
          const ToggleFoodMapItemVote(
            mapId: 'm1',
            restaurantId: 'r-a',
            tappedVote: FoodMapVote.up,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RefreshFoodMapDetail(mapId: 'm1'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const LoadFoodMapDetail(mapId: 'm1'));
        await Future<void>.delayed(Duration.zero);

        voteGate.complete();
        await Future<void>.delayed(Duration.zero);
        staleFetch.complete((map: _Data.map, items: const [_Data.itemA]));
        await Future<void>.delayed(Duration.zero);

        expect(fetchCalls, 2);

        await bloc.close();
      },
    );

    test('vote completing after the bloc is closed does not throw', () async {
      final voteGate = Completer<void>();
      final staleFetch =
          Completer<({FoodMapEntity map, List<FoodMapItemEntity> items})>();
      when(
        () => mockRepository.setVote(
          mapId: 'm1',
          restaurantId: 'r-a',
          vote: FoodMapVote.up,
        ),
      ).thenAnswer((_) => voteGate.future);
      when(
        () => mockRepository.fetchFoodMapDetail('m1'),
      ).thenAnswer((_) => staleFetch.future);

      final bloc = buildBloc()..emit(seed);
      bloc.add(
        const ToggleFoodMapItemVote(
          mapId: 'm1',
          restaurantId: 'r-a',
          tappedVote: FoodMapVote.up,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      bloc.add(const RefreshFoodMapDetail(mapId: 'm1'));
      await Future<void>.delayed(Duration.zero);

      final closing = bloc.close();
      voteGate.complete();
      staleFetch.complete((map: _Data.map, items: const [_Data.itemA]));
      await closing;
      await Future<void>.delayed(Duration.zero);

      verify(() => mockRepository.fetchFoodMapDetail('m1')).called(1);
    });
  });
}
