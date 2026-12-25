import 'dart:async';
import 'dart:ui';

import 'package:flutter_restaruant/app/constants/constants_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 所有測試共用：比照 `main()` 在 runApp 前載入 `S` 與版本資訊，
/// 讓 `S.current`、`Constants.version` 永遠可用。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await S.load(const Locale('zh', 'TW'));
  PackageInfo.setMockInitialValues(
    appName: 'test',
    packageName: 'test',
    version: '1.2.3',
    buildNumber: '4',
    buildSignature: '',
  );
  await Constants.init();
  await testMain();
}
