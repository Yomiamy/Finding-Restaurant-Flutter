import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/food_crawl_repository.dart';
import 'package:flutter_restaruant/flow/food_crawl/bloc/bloc_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFoodCrawlRepository extends Mock implements FoodCrawlRepository {}

class _Data {
  static final DateTime date = DateTime(2026, 11, 28);
  static const String startTime = '11:00';

  static const RestaurantEntity r1 = RestaurantEntity(
    id: ' biz-1 ',
    name: '店一',
  );
  static const RestaurantEntity r1Dup = RestaurantEntity(
    id: 'biz-1',
    name: '店一重複',
  );
  static const RestaurantEntity r2 = RestaurantEntity(id: 'biz-2', name: '店二');
  static const RestaurantEntity r3 = RestaurantEntity(id: 'biz-3', name: '店三');
  static const RestaurantEntity r4 = RestaurantEntity(id: 'biz-4', name: '店四');
  static const RestaurantEntity r5 = RestaurantEntity(id: 'biz-5', name: '店五');

  static const FoodCrawlItineraryEntity itineraryA = FoodCrawlItineraryEntity(
    title: '巡禮 A',
    summary: '摘要 A',
    stops: [
      FoodCrawlStopEntity(
        restaurantId: 'biz-1',
        startTime: '11:00',
        endTime: '12:30',
      ),
      FoodCrawlStopEntity(
        restaurantId: 'biz-2',
        startTime: '12:45',
        endTime: '14:00',
      ),
    ],
  );

  static const FoodCrawlItineraryEntity itineraryB = FoodCrawlItineraryEntity(
    title: '巡禮 B',
    summary: '摘要 B',
    stops: [
      FoodCrawlStopEntity(
        restaurantId: 'biz-3',
        startTime: '14:00',
        endTime: '15:00',
      ),
      FoodCrawlStopEntity(
        restaurantId: 'biz-4',
        startTime: '15:15',
        endTime: '16:30',
      ),
    ],
  );
}

void main() {
  late _MockFoodCrawlRepository mockRepo;

  setUp(() {
    mockRepo = _MockFoodCrawlRepository();
  });

  group('FoodCrawlBloc', () {
    blocTest<FoodCrawlBloc, FoodCrawlState>(
      '成功生成：對輸入去重後呼叫 Repo 並發出 Loading -> Success（帶 trimmed restaurantsById）',
      setUp: () {
        when(
          () => mockRepo.generateItinerary(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        ).thenAnswer((_) async => _Data.itineraryA);
      },
      build: () => FoodCrawlBloc(repository: mockRepo),
      act: (bloc) => bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: const [_Data.r1, _Data.r1Dup, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      ),
      expect: () => [
        const FoodCrawlLoading(),
        FoodCrawlSuccess(
          itinerary: _Data.itineraryA,
          selectedDate: _Data.date,
          restaurantsById: {
            'biz-1': _Data.r1.copyWith(id: 'biz-1'),
            'biz-2': _Data.r2,
          },
        ),
      ],
      verify: (bloc) {
        final state = bloc.state as FoodCrawlSuccess;
        expect(state.restaurantsById['biz-1']?.id, 'biz-1');
        verify(
          () => mockRepo.generateItinerary(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        ).called(1);
      },
    );

    blocTest<FoodCrawlBloc, FoodCrawlState>(
      '失敗後重試成功：發出 Loading -> Failure -> Loading -> Success',
      setUp: () {
        var calls = 0;
        when(
          () => mockRepo.generateItinerary(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            throw Exception('429 quota exceeded');
          }
          return _Data.itineraryA;
        });
      },
      build: () => FoodCrawlBloc(repository: mockRepo),
      act: (bloc) async {
        bloc.add(
          GenerateFoodCrawlEvent(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        bloc.add(const RetryFoodCrawlEvent());
      },
      expect: () => [
        const FoodCrawlLoading(),
        const FoodCrawlFailure(
          errorMessage: 'Exception: 429 quota exceeded',
          canRetry: true,
        ),
        const FoodCrawlLoading(),
        FoodCrawlSuccess(
          itinerary: _Data.itineraryA,
          selectedDate: _Data.date,
          restaurantsById: {
            'biz-1': _Data.r1.copyWith(id: 'biz-1'),
            'biz-2': _Data.r2,
          },
        ),
      ],
    );

    blocTest<FoodCrawlBloc, FoodCrawlState>(
      '無前次請求時 Retry 不發出任何狀態也不呼叫 Repo',
      build: () => FoodCrawlBloc(repository: mockRepo),
      act: (bloc) => bloc.add(const RetryFoodCrawlEvent()),
      expect: () => const <FoodCrawlState>[],
      verify: (_) {
        verifyNever(
          () => mockRepo.generateItinerary(
            restaurants: any(named: 'restaurants'),
            date: any(named: 'date'),
            startTime: any(named: 'startTime'),
          ),
        );
      },
    );

    blocTest<FoodCrawlBloc, FoodCrawlState>(
      '店家數 < 2 或 > 4 直接進 Failure(canRetry: false)、不呼叫 Repo 且不覆寫先前快取',
      setUp: () {
        var calls = 0;
        when(
          () => mockRepo.generateItinerary(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            throw Exception('transient');
          }
          return _Data.itineraryA;
        });
      },
      build: () => FoodCrawlBloc(repository: mockRepo),
      act: (bloc) async {
        // 先建立一筆有效快取（失敗）
        bloc.add(
          GenerateFoodCrawlEvent(
            restaurants: const [_Data.r1, _Data.r2],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        // 接著送出無效數量（< 2 與 > 4），不應覆寫前次快取
        bloc.add(
          GenerateFoodCrawlEvent(
            restaurants: const [_Data.r1],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        );
        bloc.add(
          GenerateFoodCrawlEvent(
            restaurants: const [
              _Data.r1,
              _Data.r2,
              _Data.r3,
              _Data.r4,
              _Data.r5,
            ],
            date: _Data.date,
            startTime: _Data.startTime,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        // 觸發 Retry 仍使用原本有效的 [r1, r2]
        bloc.add(const RetryFoodCrawlEvent());
      },
      expect: () => [
        const FoodCrawlLoading(),
        const FoodCrawlFailure(
          errorMessage: 'Exception: transient',
          canRetry: true,
        ),
        const FoodCrawlFailure(
          errorMessage: 'Selected restaurants count must be between 2 and 4',
          canRetry: false,
        ),
        const FoodCrawlLoading(),
        FoodCrawlSuccess(
          itinerary: _Data.itineraryA,
          selectedDate: _Data.date,
          restaurantsById: {
            'biz-1': _Data.r1.copyWith(id: 'biz-1'),
            'biz-2': _Data.r2,
          },
        ),
      ],
    );

    test('併發請求：較晚完成的舊請求（無論成功或失敗）不會覆蓋新請求狀態，Loading 期間忽略 Retry', () async {
      final slowFirst = Completer<FoodCrawlItineraryEntity>();
      final fastSecond = Completer<FoodCrawlItineraryEntity>();

      when(
        () => mockRepo.generateItinerary(
          restaurants: const [_Data.r1, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      ).thenAnswer((_) => slowFirst.future);
      when(
        () => mockRepo.generateItinerary(
          restaurants: const [_Data.r3, _Data.r4],
          date: _Data.date,
          startTime: '14:00',
        ),
      ).thenAnswer((_) => fastSecond.future);

      final bloc = FoodCrawlBloc(repository: mockRepo);
      final emitted = <FoodCrawlState>[];
      final sub = bloc.stream.listen(emitted.add);

      bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: const [_Data.r1, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      // Loading 期間發 Retry 應被忽略
      bloc.add(const RetryFoodCrawlEvent());
      await Future<void>.delayed(Duration.zero);

      // 發出新請求 #2 並先完成
      bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: const [_Data.r3, _Data.r4],
          date: _Data.date,
          startTime: '14:00',
        ),
      );
      fastSecond.complete(_Data.itineraryB);
      await Future<void>.delayed(Duration.zero);

      // 舊請求 #1 晚回（即使丟錯或成功）皆應被 _requestId 丟棄
      slowFirst.completeError(Exception('stale failure'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state, isA<FoodCrawlSuccess>());
      expect((bloc.state as FoodCrawlSuccess).itinerary, _Data.itineraryB);
      expect(emitted.whereType<FoodCrawlFailure>(), isEmpty);
      verify(
        () => mockRepo.generateItinerary(
          restaurants: const [_Data.r1, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      ).called(1);

      await sub.cancel();
      await bloc.close();
    });

    test('飛行中請求若緊接著收到無效數量請求，舊請求晚回不會覆蓋 Failure', () async {
      final slowFirst = Completer<FoodCrawlItineraryEntity>();
      when(
        () => mockRepo.generateItinerary(
          restaurants: const [_Data.r1, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      ).thenAnswer((_) => slowFirst.future);

      final bloc = FoodCrawlBloc(repository: mockRepo);
      bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: const [_Data.r1, _Data.r2],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: const [_Data.r1],
          date: _Data.date,
          startTime: _Data.startTime,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      slowFirst.complete(_Data.itineraryA);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state, isA<FoodCrawlFailure>());
      expect((bloc.state as FoodCrawlFailure).canRetry, isFalse);

      await bloc.close();
    });
  });
}
