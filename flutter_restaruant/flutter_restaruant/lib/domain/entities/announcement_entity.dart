import 'package:equatable/equatable.dart';

/// 一則要顯示的公告。
class AnnouncementEntity extends Equatable {
  const AnnouncementEntity({required this.text, required this.isBlocking});

  final String text;

  /// `true` 時不可關閉。
  final bool isBlocking;

  @override
  List<Object?> get props => [text, isBlocking];
}
