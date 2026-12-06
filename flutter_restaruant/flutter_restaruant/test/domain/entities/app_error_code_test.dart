import 'package:dio/dio.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';

class _Data {
  /// Produces the exception exactly as generated `fromJson` code does.
  static CheckedFromJsonException checkedWrapping(Exception inner) {
    try {
      $checkedCreate(
        'YelpRestaurantDetailDto',
        const {'rating': '4.5'},
        ($checkedConvert) =>
            $checkedConvert<double>('rating', (_) => throw inner),
      );
    } on CheckedFromJsonException catch (e) {
      return e;
    }
    throw StateError('\$checkedCreate did not throw');
  }

  static final RequestOptions options = RequestOptions(path: '/v3/businesses');

  static DioException dioOfType(DioExceptionType type) =>
      DioException(requestOptions: options, type: type);

  static DioException dioOfStatus(int statusCode) => DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
    ),
  );
}

void main() {
  group('AppErrorCode.from', () {
    test('三種逾時對應 timeout', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          AppErrorCode.from(_Data.dioOfType(type)),
          AppErrorCode.timeout,
          reason: '$type',
        );
      }
    });

    test('connectionError 對應 network', () {
      expect(
        AppErrorCode.from(_Data.dioOfType(DioExceptionType.connectionError)),
        AppErrorCode.network,
      );
    });

    test('401、403 對應 unauthorized', () {
      expect(
        AppErrorCode.from(_Data.dioOfStatus(401)),
        AppErrorCode.unauthorized,
      );
      expect(
        AppErrorCode.from(_Data.dioOfStatus(403)),
        AppErrorCode.unauthorized,
      );
    });

    test('404 對應 notFound', () {
      expect(AppErrorCode.from(_Data.dioOfStatus(404)), AppErrorCode.notFound);
    });

    test('500、503、599 對應 server', () {
      for (final code in [500, 503, 599]) {
        expect(
          AppErrorCode.from(_Data.dioOfStatus(code)),
          AppErrorCode.server,
          reason: '$code',
        );
      }
    });

    test('400、429、600 落入 unexpected', () {
      for (final code in [400, 429, 600]) {
        expect(
          AppErrorCode.from(_Data.dioOfStatus(code)),
          AppErrorCode.unexpected,
          reason: '$code',
        );
      }
    });

    test('badResponse 沒有 response、cancel、unknown 落入 unexpected', () {
      for (final type in [
        DioExceptionType.badResponse,
        DioExceptionType.cancel,
        DioExceptionType.unknown,
      ]) {
        expect(
          AppErrorCode.from(_Data.dioOfType(type)),
          AppErrorCode.unexpected,
          reason: '$type',
        );
      }
    });

    test('FormatException 對應 notFound', () {
      expect(
        AppErrorCode.from(
          const FormatException('Invalid Yelp business id', 'a/b'),
        ),
        AppErrorCode.notFound,
      );
    });

    test('CheckedFromJsonException 落入 unexpected，不拆 innerError', () {
      final e = _Data.checkedWrapping(const FormatException('bad rating'));

      // innerError alone would map to notFound; the wrapper must not be unwrapped.
      expect(e.innerError, isA<FormatException>());
      expect(AppErrorCode.from(e), AppErrorCode.unexpected);
    });

    test('一般 Exception 與非 Exception 的 StateError 落入 unexpected', () {
      expect(AppErrorCode.from(Exception('boom')), AppErrorCode.unexpected);
      expect(AppErrorCode.from(StateError('bug')), AppErrorCode.unexpected);
    });
  });
}
