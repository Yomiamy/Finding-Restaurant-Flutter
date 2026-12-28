import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_restaruant/api/dto/ai_model_config.dart';
import 'package:flutter_restaruant/data_layer/repositories/repositories_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemoteConfig extends Mock implements FirebaseRemoteConfig {}

/// 獨立成檔：`setMockInitialValues` 會換掉整個 isolate 的儲存實作，
/// 這裡刻意不呼叫，讓 `SharedPreferences.getInstance()` 真的失敗。
void main() {
  test('讀不到關閉紀錄時回傳 null、不外拋', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(
      RemoteConfigSettings(
        fetchTimeout: Duration.zero,
        minimumFetchInterval: Duration.zero,
      ),
    );
    final rc = _MockRemoteConfig();
    when(() => rc.getString(any())).thenReturn('');
    when(() => rc.getString('announcement_text')).thenReturn('系統維護中');
    when(() => rc.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => rc.fetchAndActivate()).thenAnswer((_) async => true);
    await expectLater(SharedPreferences.getInstance(), throwsException);

    final repo = AnnouncementRepo(config: AiModelConfig(remoteConfig: rc));

    expect(await repo.check(), isNull);
  });
}
