import '../entities/announcement_entity.dart';

/// 啟動公告的契約。
abstract interface class AnnouncementRepository {
  /// 抓取一次設定，回傳此刻該顯示的公告；沒有則為 null。
  /// 抓取進行中再次呼叫，會得到同一次抓取的結果。
  Future<AnnouncementEntity?> check();

  /// 記住最後一次關閉的公告文字。
  Future<void> markDismissed(String text);
}
