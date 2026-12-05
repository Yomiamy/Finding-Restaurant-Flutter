import 'dart:ui';

import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/foundation/extension/extension_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppErrorCodeL10n', () {
    test('zh_TW：6 個 code 各有訊息且彼此不同', () async {
      await S.load(const Locale('zh', 'TW'));

      expect(AppErrorCode.timeout.localizedMessage, '伺服器回應逾時，請稍後再試');
      expect(AppErrorCode.network.localizedMessage, '網路連線中斷，請檢查網路後再試');
      expect(AppErrorCode.unauthorized.localizedMessage, '無法存取服務（授權失敗）');
      expect(AppErrorCode.notFound.localizedMessage, '找不到這家店');
      expect(AppErrorCode.server.localizedMessage, '伺服器暫時無法使用，請稍後再試');
      expect(AppErrorCode.unexpected.localizedMessage, '發生錯誤請再試一次');
      expect(
        AppErrorCode.values.map((c) => c.localizedMessage).toSet(),
        hasLength(AppErrorCode.values.length),
      );
    });

    test('en：6 個 code 各有訊息且彼此不同', () async {
      await S.load(const Locale('en'));

      expect(
        AppErrorCode.timeout.localizedMessage,
        'The server took too long to respond. Please try again later.',
      );
      expect(
        AppErrorCode.network.localizedMessage,
        'No network connection. Please check your connection and try again.',
      );
      expect(
        AppErrorCode.unauthorized.localizedMessage,
        'Unable to access the service (authorization failed).',
      );
      expect(
        AppErrorCode.notFound.localizedMessage,
        'This restaurant could not be found.',
      );
      expect(
        AppErrorCode.server.localizedMessage,
        'The server is temporarily unavailable. Please try again later.',
      );
      expect(AppErrorCode.unexpected.localizedMessage, 'Please retry again.');
      expect(
        AppErrorCode.values.map((c) => c.localizedMessage).toSet(),
        hasLength(AppErrorCode.values.length),
      );
    });
  });
}
