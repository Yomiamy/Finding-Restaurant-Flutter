import 'package:equatable/equatable.dart';

import '../../../domain/entities/entities_barrel.dart';

final class AnnouncementState extends Equatable {
  const AnnouncementState({this.announcement, this.isChecking = false});

  /// 目前要顯示的公告；`null` 表示不顯示。
  final AnnouncementEntity? announcement;

  final bool isChecking;

  @override
  List<Object?> get props => [announcement, isChecking];
}
