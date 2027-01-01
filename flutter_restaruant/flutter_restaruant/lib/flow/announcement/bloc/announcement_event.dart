import 'package:equatable/equatable.dart';

sealed class AnnouncementEvent extends Equatable {
  const AnnouncementEvent();

  @override
  List<Object?> get props => [];
}

/// 進主頁時與「重新檢查」共用。
final class AnnouncementCheckRequested extends AnnouncementEvent {
  const AnnouncementCheckRequested();
}

/// 「關閉」按鈕與返回鍵共用。
final class AnnouncementDismissed extends AnnouncementEvent {
  const AnnouncementDismissed();
}
