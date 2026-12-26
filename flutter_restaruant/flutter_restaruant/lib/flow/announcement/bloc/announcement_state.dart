import 'package:equatable/equatable.dart';

import '../../../domain/entities/entities_barrel.dart';

sealed class AnnouncementState extends Equatable {
  const AnnouncementState();

  @override
  List<Object?> get props => [];
}

final class AnnouncementHidden extends AnnouncementState {
  const AnnouncementHidden();
}

final class AnnouncementVisible extends AnnouncementState {
  const AnnouncementVisible(this.announcement, {this.isChecking = false});

  final AnnouncementEntity announcement;

  /// 重新檢查進行中。
  final bool isChecking;

  @override
  List<Object?> get props => [announcement, isChecking];
}
