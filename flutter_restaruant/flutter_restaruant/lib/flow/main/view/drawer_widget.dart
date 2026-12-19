import 'package:flutter/material.dart';

import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';

/// 主頁導覽單一項目的資料結構。
typedef MainNavItem = ({IconData icon, String label, VoidCallback onTap});

/// [DrawerWidget] 與 [MainNavRail] 共用的導覽項目：圖示、文案、順序的唯一來源。
List<MainNavItem> mainNavItems({
  required bool isListMode,
  required VoidCallback onFilterRules,
  required VoidCallback onToggleViewMode,
  required VoidCallback onMapMyLoc,
  required VoidCallback onFavorites,
  required VoidCallback onFoodMaps,
  required VoidCallback onNotesFeed,
  required VoidCallback onSettings,
}) {
  final s = S.current;
  return [
    (icon: Icons.filter_list, label: s.filter_rules, onTap: onFilterRules),
    if (platformCapabilities().mapMode)
      (
        icon: Icons.map,
        label: isListMode ? s.map_mode : s.list_mode,
        onTap: onToggleViewMode,
      ),
    (icon: Icons.navigation, label: s.map_my_loc_title, onTap: onMapMyLoc),
    (icon: Icons.favorite, label: s.favorite_stores, onTap: onFavorites),
    (
      icon: Icons.edit_location_alt,
      label: s.food_maps_title,
      onTap: onFoodMaps,
    ),
    (icon: Icons.explore, label: s.notes_feed_title, onTap: onNotesFeed),
    (icon: Icons.settings, label: s.settings_title, onTap: onSettings),
  ];
}

/// 主頁面側邊選單元件 (Drawer)。
///
/// 包含篩選條件、檢視模式切換、定位重置、收藏與設定頁等導覽選項。
/// 檢視模式（列表／地圖）切換僅在具地圖模式能力的平台顯示（見 [platformCapabilities]）。
class DrawerWidget extends StatelessWidget {
  const DrawerWidget({
    super.key,
    required this.isListMode,
    required this.onFilterRules,
    required this.onToggleViewMode,
    required this.onMapMyLoc,
    required this.onFavorites,
    required this.onFoodMaps,
    required this.onNotesFeed,
    required this.onSettings,
  });

  final bool isListMode;
  final VoidCallback onFilterRules;
  final VoidCallback onToggleViewMode;
  final VoidCallback onMapMyLoc;
  final VoidCallback onFavorites;
  final VoidCallback onFoodMaps;
  final VoidCallback onNotesFeed;
  final VoidCallback onSettings;

  void _handleTap(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop();
    context.runAfterFrame(action);
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = S.current;
    final items = mainNavItems(
      isListMode: isListMode,
      onFilterRules: onFilterRules,
      onToggleViewMode: onToggleViewMode,
      onMapMyLoc: onMapMyLoc,
      onFavorites: onFavorites,
      onFoodMaps: onFoodMaps,
      onNotesFeed: onNotesFeed,
      onSettings: onSettings,
    );

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: ThemeColor.colord84a20),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  appLocalizations.main_page_title,
                  style: const TextStyle(
                    color: ThemeColor.colorffffff,
                    fontSize: ThemeFontSize.fontSize22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            ...items.map(
              (item) => ListTile(
                leading: Icon(item.icon, color: ThemeColor.colord84a20),
                title: Text(item.label),
                onTap: () => _handleTap(context, item.onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
