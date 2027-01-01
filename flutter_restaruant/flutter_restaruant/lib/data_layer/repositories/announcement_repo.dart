import '../../api/dto/ai_model_config.dart';
import '../../domain/entities/entities_barrel.dart';
import '../../domain/repositories/repositories_barrel.dart';
import '../../features/utils/utils_barrel.dart';

/// 依 Remote Config 與平台能力，決定此刻要顯示的公告。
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
    return AnnouncementEntity(
      text: text,
      isBlocking:
          fetched &&
          platformCapabilities().storeUrl != null &&
          _config.announcementBlocking,
    );
  }
}
