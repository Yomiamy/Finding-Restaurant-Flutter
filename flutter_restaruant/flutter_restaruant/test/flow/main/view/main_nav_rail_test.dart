import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/window_size.dart';

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
  ];

  group('mainNavItems & MainNavRail（AC-5）', () {
    test('mainNavItems 順序、圖示與平台能力分流符合 AC-5（Android 7 項、macOS 6 項）', () async {
      await S.load(const Locale('zh', 'TW'));

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        final androidItems = mainNavItems(
          isListMode: true,
          onFilterRules: () {},
          onToggleViewMode: () {},
          onMapMyLoc: () {},
          onFavorites: () {},
          onFoodMaps: () {},
          onNotesFeed: () {},
          onSettings: () {},
        );
        expect(androidItems.length, 7);
        expect(androidItems.map((e) => e.label).toList(), [
          S.current.filter_rules,
          S.current.map_mode,
          S.current.map_my_loc_title,
          S.current.favorite_stores,
          S.current.food_maps_title,
          S.current.notes_feed_title,
          S.current.settings_title,
        ]);

        final mapModeItems = mainNavItems(
          isListMode: false,
          onFilterRules: () {},
          onToggleViewMode: () {},
          onMapMyLoc: () {},
          onFavorites: () {},
          onFoodMaps: () {},
          onNotesFeed: () {},
          onSettings: () {},
        );
        expect(mapModeItems[1].label, S.current.list_mode);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }

      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        final macItems = mainNavItems(
          isListMode: true,
          onFilterRules: () {},
          onToggleViewMode: () {},
          onMapMyLoc: () {},
          onFavorites: () {},
          onFoodMaps: () {},
          onNotesFeed: () {},
          onSettings: () {},
        );
        expect(macItems.length, 6);
        expect(macItems.any((e) => e.icon == Icons.map), isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('MainNavRail 無選取態且逐一點擊 7 個項目皆觸發對應 callback', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        setWindowSize(tester, kExpandedWindow);
        await S.load(const Locale('zh', 'TW'));

        final calls = <String>[];
        final items = mainNavItems(
          isListMode: true,
          onFilterRules: () => calls.add('filter'),
          onToggleViewMode: () => calls.add('toggle'),
          onMapMyLoc: () => calls.add('loc'),
          onFavorites: () => calls.add('fav'),
          onFoodMaps: () => calls.add('maps'),
          onNotesFeed: () => calls.add('notes'),
          onSettings: () => calls.add('settings'),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            theme: AppThemeData.materialLight,
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            home: Scaffold(
              body: Row(children: [MainNavRail(items: items)]),
            ),
          ),
        );

        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.selectedIndex, isNull);

        for (final item in items) {
          await tester.tap(find.text(item.label));
          await tester.pump();
        }

        expect(calls, [
          'filter',
          'toggle',
          'loc',
          'fav',
          'maps',
          'notes',
          'settings',
        ]);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('矮視窗（915×412）下可捲動至最後一項且無 overflow', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        setWindowSize(tester, kShortExpandedWindow);
        await S.load(const Locale('zh', 'TW'));

        bool settingsTapped = false;
        final items = mainNavItems(
          isListMode: true,
          onFilterRules: () {},
          onToggleViewMode: () {},
          onMapMyLoc: () {},
          onFavorites: () {},
          onFoodMaps: () {},
          onNotesFeed: () {},
          onSettings: () => settingsTapped = true,
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            theme: AppThemeData.materialLight,
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            home: Scaffold(
              appBar: AppBar(title: const Text('Title')),
              body: Row(
                children: [
                  MainNavRail(items: items),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);

        await tester.dragUntilVisible(
          find.text(S.current.settings_title),
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byType(Scrollable),
          ),
          const Offset(0, -100),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(S.current.settings_title));
        await tester.pump();
        expect(settingsTapped, isTrue);
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('zh_TW 與 en 語系下 NavigationRail 寬度皆固定為 80', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        setWindowSize(tester, kExpandedWindow);

        for (final locale in const [Locale('zh', 'TW'), Locale('en')]) {
          await S.load(locale);
          final items = mainNavItems(
            isListMode: true,
            onFilterRules: () {},
            onToggleViewMode: () {},
            onMapMyLoc: () {},
            onFavorites: () {},
            onFoodMaps: () {},
            onNotesFeed: () {},
            onSettings: () {},
          );

          await tester.pumpWidget(
            MaterialApp(
              locale: locale,
              theme: AppThemeData.materialLight,
              localizationsDelegates: delegates,
              supportedLocales: S.delegate.supportedLocales,
              home: Scaffold(
                body: Row(children: [MainNavRail(items: items)]),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.getSize(find.byType(NavigationRail)).width, 80.0);
          expect(tester.takeException(), isNull);
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
