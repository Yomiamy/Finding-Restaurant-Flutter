import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/dto/ai_model_config.dart';
import '../../app/constants/constants_barrel.dart';
import '../../domain/entities/entities_barrel.dart';
import '../../domain/repositories/repositories_barrel.dart';
import '../../features/utils/utils_barrel.dart';

/// 依 Remote Config、平台能力與關閉紀錄，決定此刻要顯示的公告。
class AnnouncementRepo implements AnnouncementRepository {
  AnnouncementRepo({AiModelConfig? config})
    : _config = config ?? AiModelConfig();

  final AiModelConfig _config;
  Future<AnnouncementEntity?>? _pending;

  @override
  Future<AnnouncementEntity?> check() => _pending ??= _check();

  Future<AnnouncementEntity?> _check() async {
    try {
      return await _resolve();
    } finally {
      // 成功、失敗、拋 Error 都要清掉，下一次才能重新抓取。
      _pending = null;
    }
  }

  // 必須是 async：同步拋錯會讓 finally 早於 _pending 的賦值，失敗的 Future 永久殘留。
  Future<AnnouncementEntity?> _resolve() async {
    final fetched = await _config.fetchAndActivate();
    final text = _config.announcementText;
    if (text.isEmpty) return null;
    if (fetched &&
        platformCapabilities().storeUrl != null &&
        _config.announcementBlocking) {
      return AnnouncementEntity(text: text, isBlocking: true);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(Constants.prefKeyDismissedAnnouncement) == text) {
        return null;
      }
    } on Exception catch (e, st) {
      Logger().e(
        'Failed to read dismissed announcement',
        error: e,
        stackTrace: st,
      );
      return null;
    }
    return AnnouncementEntity(text: text, isBlocking: false);
  }

  @override
  Future<void> markDismissed(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(Constants.prefKeyDismissedAnnouncement, text);
  }
}
