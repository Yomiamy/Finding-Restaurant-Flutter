import 'package:flutter/material.dart';

import '../../../features/foundation/style/style_barrel.dart';
import 'drawer_widget.dart';

/// expanded 主頁的常駐導覽列。
///
/// 項目與 [DrawerWidget] 共用，全為動作、無選取態（AC-5）。
class MainNavRail extends StatelessWidget {
  const MainNavRail({super.key, required this.items});

  final List<MainNavItem> items;

  @override
  Widget build(BuildContext context) => NavigationRail(
    selectedIndex: null,
    scrollable: true,
    labelType: NavigationRailLabelType.all,
    onDestinationSelected: (index) => items[index].onTap(),
    destinations: items
        .map(
          (item) => NavigationRailDestination(
            icon: Icon(item.icon, color: ThemeColor.colord84a20),
            // Rail 的 minWidth 80 扣掉左右 padding 8 × 2；label 超過時折行，Rail 寬固定 80，不隨語系與字型變動。
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ThemeSize.size64),
              child: Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        )
        .toList(),
  );
}
