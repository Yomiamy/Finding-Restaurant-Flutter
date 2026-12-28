import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/repositories_barrel.dart';
import 'announcement_event.dart';
import 'announcement_state.dart';

/// 管理目前顯示的公告：啟動檢查、重新檢查與關閉。
///
/// 要不要顯示、是否阻擋都由 [AnnouncementRepository] 決定，這裡不重判。
class AnnouncementBloc extends Bloc<AnnouncementEvent, AnnouncementState> {
  AnnouncementBloc({required AnnouncementRepository repository})
    : _repository = repository,
      super(const AnnouncementHidden()) {
    on<AnnouncementCheckRequested>(_onCheckRequested);
    on<AnnouncementDismissed>(_onDismissed);
  }

  final AnnouncementRepository _repository;

  Future<void> _onCheckRequested(
    AnnouncementCheckRequested event,
    Emitter<AnnouncementState> emit,
  ) async {
    final current = state;
    if (current is AnnouncementVisible) {
      emit(AnnouncementVisible(current.announcement, isChecking: true));
    }
    AnnouncementEntity? announcement;
    try {
      announcement = await _repository.check();
    } finally {
      // 任何意外都要離開「檢查中」，否則阻擋畫面的按鈕會永久停用。
      emit(
        announcement == null
            ? const AnnouncementHidden()
            : AnnouncementVisible(announcement),
      );
    }
  }

  Future<void> _onDismissed(
    AnnouncementDismissed event,
    Emitter<AnnouncementState> emit,
  ) async {
    final current = state;
    if (current is! AnnouncementVisible || current.announcement.isBlocking) {
      return;
    }
    // 先收起畫面再寫入，儲存失敗不會擋住使用者。
    emit(const AnnouncementHidden());
    try {
      await _repository.markDismissed(current.announcement.text);
    } on Exception catch (e, st) {
      Logger().e(
        'Failed to persist dismissed announcement',
        error: e,
        stackTrace: st,
      );
    }
  }
}
