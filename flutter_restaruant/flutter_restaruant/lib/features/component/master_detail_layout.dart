import 'package:flutter/material.dart';

import '../../generated/l10n.dart';
import '../foundation/extension/extension_barrel.dart';
import 'empty_data_widget.dart';

/// expanded（≥ 840）時並排「清單 | 詳情」，其餘寬度只顯示 [master]，與現狀相同。
///
/// - [master] 是宿主頁原本的整個 Scaffold，FAB、bottomNavigationBar、Banner 因此自動限縮在左欄。
/// - [master] 以 GlobalKey 掛載：跨越斷點時沿用同一個 element，清單捲動與本地狀態不重建。
/// - 不包 Scaffold：appRootBuilder 的透明 root Scaffold 已讓兩欄的 Scaffold 都成為巢狀，
///   SnackBar 只在視窗底部出現一次（R-11）。
/// - [detail] 為 null 時顯示佔位畫面。選取狀態由宿主 State 擁有。
class MasterDetailLayout extends StatefulWidget {
  const MasterDetailLayout({super.key, required this.master, this.detail});

  /// 左欄固定寬度：等於 macOS 最小視窗寬，四個清單元件都已在此寬度驗證過。
  static const double masterWidth = 360;

  final Widget master;
  final Widget? detail;

  @override
  State<MasterDetailLayout> createState() => _MasterDetailLayoutState();
}

class _MasterDetailLayoutState extends State<MasterDetailLayout> {
  final GlobalKey _masterKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final master = KeyedSubtree(key: _masterKey, child: widget.master);
    if (!context.isExpandedWidth) return master;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: MasterDetailLayout.masterWidth, child: master),
        const VerticalDivider(width: 1),
        Expanded(
          // 行動平台上，route 的 PrimaryScrollController 會被左右兩欄的主捲動同時接上；
          // 右欄斷開，點狀態列回頂只作用在左欄清單。
          child: PrimaryScrollController.none(
            child:
                widget.detail ??
                Material(
                  // root Scaffold 是透明的，佔位畫面需要自己的底色與文字樣式。
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: EmptyDataWidget(
                    icon: Icons.touch_app_outlined,
                    title: S.current.master_detail_placeholder,
                  ),
                ),
          ),
        ),
      ],
    );
  }
}
