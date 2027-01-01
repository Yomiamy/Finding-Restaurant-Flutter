import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/announcement_bloc.dart';
import '../bloc/announcement_event.dart';
import '../bloc/announcement_state.dart';
import 'announcement_view.dart';

/// 以 `showDialog` 顯示的公告，內容與關閉都跟著 [AnnouncementBloc]。
///
/// 返回鍵等同「關閉」；阻擋時由 bloc 忽略。
class AnnouncementDialog extends StatelessWidget {
  const AnnouncementDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.read<AnnouncementBloc>().add(const AnnouncementDismissed());
      },
      child: BlocConsumer<AnnouncementBloc, AnnouncementState>(
        listenWhen: (_, current) => current.announcement == null,
        listener: (context, _) {
          // 點推播換頁的動畫期間新舊對話框並存，舊的不可 pop，否則會多關掉一頁。
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.of(context).pop();
          }
        },
        builder: (_, state) {
          final announcement = state.announcement;
          // 關閉後、退場動畫播完前。
          if (announcement == null) return const SizedBox.shrink();
          return AnnouncementView(
            announcement: announcement,
            isChecking: state.isChecking,
          );
        },
      ),
    );
  }
}
