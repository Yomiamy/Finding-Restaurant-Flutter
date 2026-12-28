import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../bloc/announcement_bloc.dart';
import '../bloc/announcement_event.dart';
import '../bloc/announcement_state.dart';
import 'announcement_view.dart';

/// 有公告時以遮罩與對話框蓋在 Navigator 上，並接管返回鍵與鍵盤焦點。
///
/// 掛在 Navigator 之上，換頁與清空堆疊都不會移除公告；
/// 沒有公告時不攔截任何事件，底下頁面的行為不變。
class AnnouncementGate extends StatefulWidget {
  const AnnouncementGate({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  /// [child] 內 Navigator 的 key，用來取得最上層路由與復原焦點。
  final GlobalKey<NavigatorState> navigatorKey;

  final Widget child;

  @override
  State<AnnouncementGate> createState() => _AnnouncementGateState();
}

class _AnnouncementGateState extends State<AnnouncementGate> {
  late final AnnouncementBloc _bloc;
  late final _BackEntry _backEntry;

  /// 目前註冊了 [_backEntry] 的路由；沒有公告時為 null。
  ModalRoute<Object?>? _guardedRoute;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<AnnouncementBloc>();
    _backEntry = _BackEntry(_bloc);
  }

  @override
  void dispose() {
    _guardedRoute?.unregisterPopEntry(_backEntry);
    _backEntry.canPopNotifier.dispose();
    super.dispose();
  }

  /// 有公告時把 [_backEntry] 註冊在最上層路由，沒有公告時取消註冊。
  void _syncBackEntry() {
    final top = _bloc.state is AnnouncementHidden ? null : _topRoute();
    if (identical(top, _guardedRoute)) return;
    final previous = _guardedRoute;
    // 註冊與取消會同步觸發 NavigationNotification，必須先更新。
    _guardedRoute = top;
    previous?.unregisterPopEntry(_backEntry);
    top?.registerPopEntry(_backEntry);
  }

  ModalRoute<Object?>? _topRoute() {
    ModalRoute<Object?>? top;
    // 第一次就回傳 true：只取得最上層路由，不會 pop 任何頁面。
    widget.navigatorKey.currentState?.popUntil((route) {
      if (route is ModalRoute) top = route;
      return true;
    });
    return top;
  }

  bool _onNavigationNotification(NavigationNotification notification) {
    _syncBackEntry();
    // 換頁時 Navigator 送出的 false 會晚於新路由註冊時送出的 true，放行會蓋掉它，
    // 轉場期間按返回就會直接退到背景。true 一律放行。
    return _guardedRoute != null && !notification.canHandlePop;
  }

  /// 公告移除後焦點停在 Navigator 之外，按 Tab 進不了頁面；送回頁面原本的焦點。
  void _restoreFocus() {
    final navigator = widget.navigatorKey.currentState;
    navigator?.focusNode.enclosingScope?.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      onNotification: _onNavigationNotification,
      child: BlocConsumer<AnnouncementBloc, AnnouncementState>(
        // 只處理顯示與隱藏的切換。啟動檢查沒有公告時 bloc 也會送出一次 Hidden，
        // 那次不能復原焦點，否則會搶走使用者當下的焦點。
        listenWhen: (previous, current) =>
            (previous is AnnouncementHidden) != (current is AnnouncementHidden),
        listener: (context, state) {
          _syncBackEntry();
          if (state is AnnouncementHidden) context.runAfterFrame(_restoreFocus);
        },
        builder: (context, state) => Stack(
          fit: StackFit.expand,
          children: [
            // ModalBarrier 只擋點擊與螢幕閱讀器，鍵盤焦點要另外排除。
            ExcludeFocus(
              excluding: state is AnnouncementVisible,
              child: widget.child,
            ),
            if (state is AnnouncementVisible) ...[
              // 與 showDialog 的預設遮罩同色。
              const ModalBarrier(
                dismissible: false,
                color: ThemeColor.color8a000000,
              ),
              AnnouncementView(state: state),
            ],
          ],
        ),
      ),
    );
  }
}

/// 擋下路由的返回，改為請 bloc 關閉公告；阻擋狀態由 bloc 忽略。
class _BackEntry extends PopEntry<Object?> {
  _BackEntry(this._bloc);

  final AnnouncementBloc _bloc;

  @override
  final ValueNotifier<bool> canPopNotifier = ValueNotifier(false);

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop) _bloc.add(const AnnouncementDismissed());
  }
}
