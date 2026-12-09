import '../../../domain/entities/entities_barrel.dart';
import '../../../generated/l10n.dart';

/// 將 [AppErrorCode] 對應為目前語系的使用者訊息，供各流程的失敗畫面共用。
///
/// `unexpected` 沿用既有的 `error_and_retry` 文案。
extension AppErrorCodeL10n on AppErrorCode {
  String get localizedMessage => switch (this) {
    AppErrorCode.timeout => S.current.app_error_timeout,
    AppErrorCode.network => S.current.app_error_network,
    AppErrorCode.unauthorized => S.current.app_error_unauthorized,
    AppErrorCode.notFound => S.current.app_error_not_found,
    AppErrorCode.server => S.current.app_error_server,
    AppErrorCode.unexpected => S.current.error_and_retry,
  };
}
