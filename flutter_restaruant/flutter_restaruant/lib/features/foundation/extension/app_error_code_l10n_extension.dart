import '../../../domain/entities/entities_barrel.dart';
import '../../../generated/l10n.dart';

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
