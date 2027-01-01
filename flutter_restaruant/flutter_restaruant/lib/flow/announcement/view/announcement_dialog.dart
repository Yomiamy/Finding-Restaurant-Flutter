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
        listenWhen: (_, current) => current is AnnouncementHidden,
        listener: (context, _) {
          // 只移除自己：上面可能蓋著其他頁，pop 會關錯。
          // 已被其他流程關掉、還在播放退場動畫時 isActive 為 false。
          final route = ModalRoute.of(context);
          if (route != null && route.isActive) {
            Navigator.of(context).removeRoute(route);
          }
        },
        // 退場動畫期間保留原內容。
        buildWhen: (_, current) => current is AnnouncementVisible,
        builder: (_, state) => switch (state) {
          AnnouncementVisible() => AnnouncementView(state: state),
          AnnouncementHidden() => const SizedBox.shrink(),
        },
      ),
    );
  }
}
