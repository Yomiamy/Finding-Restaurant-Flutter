import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_restaruant/api/dto/dto_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

class _Data {
  static const String id = 'biz-1';

  static const RestaurantEntity summary = RestaurantEntity(
    id: id,
    name: 'Gary Danko',
    favor: false,
  );

  static const RestaurantDetailEntity detail = RestaurantDetailEntity(
    id: id,
    name: 'Gary Danko',
  );

  static const ReviewEntity reviews = ReviewEntity(
    total: 0,
    reviews: <ReviewDetailEntity>[],
  );

  static const Success loaded = Success(
    detailInfo: detail,
    reviewInfo: reviews,
    staticMapUrl: 'https://maps.example.com/static',
  );

  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException status(int code) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: code),
  );

  static DioException get offline => DioException(
    requestOptions: options,
    type: DioExceptionType.connectionError,
  );
}

void main() {
  late _MockRestaurantDetailRepository repository;

  setUpAll(() => registerFallbackValue(_Data.summary));

  setUp(() => repository = _MockRestaurantDetailRepository());

  group('RestaurantDetailBloc FetchDetailInfo 失敗', () {
    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 拋 401 時發出 Failure(unauthorized)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenThrow(_Data.status(401));
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unauthorized),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 拋 FormatException 時發出 Failure(notFound)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenThrow(const FormatException('Invalid Yelp business id', 'x'));
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.notFound),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 成功但 review 斷線時發出 Failure(network)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer((_) async => _Data.detail);
        when(
          () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
        ).thenThrow(_Data.offline);
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.network),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 回應型別不符時發出 Failure(unexpected)，不停在 InProgress',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer(
          (_) async => RestaurantDetailEntity.fromDto(
            YelpRestaurantDetailDto.fromJson(const {'rating': '4.5'}),
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unexpected),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      'detail 成功但 review 回應型別不符時發出 Failure(unexpected)',
      build: () {
        when(
          () => repository.fetchYelpRestaurantDetailInfo(_Data.id),
        ).thenAnswer((_) async => _Data.detail);
        when(
          () => repository.fetchYelpRestaurantReviewInfo(_Data.id),
        ).thenAnswer(
          (_) async => ReviewEntity.fromDto(
            YelpReviewDto.fromJson(const {'total': '3'}),
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      act: (bloc) => bloc.add(const FetchDetailInfo(id: _Data.id)),
      expect: () => [
        const InProgress(),
        const Failure(code: AppErrorCode.unexpected),
      ],
    );
  });

  group('RestaurantDetailBloc ToggleFavor', () {
    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      '成功時發出 InProgress 與 ToggleFavorSuccess（行為不變）',
      build: () {
        when(
          () => repository.toggleFavor(any()),
        ).thenAnswer((_) async => _Data.summary.copyWith(favor: true));
        return RestaurantDetailBloc(repository: repository);
      },
      seed: () => _Data.loaded,
      act: (bloc) => bloc.add(const ToggleFavor(summaryInfo: _Data.summary)),
      expect: () => [
        const InProgress(),
        ToggleFavorSuccess(summaryInfo: _Data.summary.copyWith(favor: true)),
      ],
    );

    blocTest<RestaurantDetailBloc, RestaurantDetailState>(
      '失敗時發出 ToggleFavorFailure 後還原為切換前的 Success，不發 Failure',
      build: () {
        when(() => repository.toggleFavor(any())).thenThrow(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );
        return RestaurantDetailBloc(repository: repository);
      },
      seed: () => _Data.loaded,
      act: (bloc) => bloc.add(const ToggleFavor(summaryInfo: _Data.summary)),
      expect: () => [
        const InProgress(),
        const ToggleFavorFailure(),
        _Data.loaded,
      ],
      verify: (bloc) => expect(bloc.state, same(_Data.loaded)),
    );
  });
}
