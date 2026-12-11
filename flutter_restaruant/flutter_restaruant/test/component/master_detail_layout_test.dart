import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/features/foundation/extension/extension_barrel.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_restaruant/main.dart' show appRootBuilder;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_root.dart';
import '../helpers/window_size.dart';

class _StatefulCounter extends StatefulWidget {
  const _StatefulCounter();

  @override
  State<_StatefulCounter> createState() => _StatefulCounterState();
}

class _StatefulCounterState extends State<_StatefulCounter> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text('count:$count'),
          ElevatedButton(
            key: const Key('inc_btn'),
            onPressed: () => setState(() => count++),
            child: const Text('+1'),
          ),
        ],
      ),
    );
  }
}

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({
    super.key,
    required this.onInit,
    required this.onDispose,
  });

  final VoidCallback onInit;
  final VoidCallback onDispose;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('DetailProbe')));
}

void main() {
  const delegates = <LocalizationsDelegate<dynamic>>[
    S.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  group('MasterDetailLayout（D2-1 / AC-6、R-7、R-11、L1）', () {
    testWidgets('compact（390）：只渲染 master，不建置 detail 與 VerticalDivider', (
      tester,
    ) async {
      setWindowSize(tester, kCompactWindow);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: const MasterDetailLayout(
            master: Scaffold(body: Text('MasterBody')),
            detail: Scaffold(key: Key('detail_pane'), body: Text('DetailBody')),
          ),
        ),
      );

      expect(find.text('MasterBody'), findsOneWidget);
      expect(find.byKey(const Key('detail_pane')), findsNothing);
      expect(find.byType(VerticalDivider), findsNothing);
    });

    testWidgets(
      'expanded（1280）：左欄固定寬 360，無 detail 顯示不透明底色佔位畫面；有 detail 寬 1280 - 361',
      (tester) async {
        setWindowSize(tester, kExpandedWindow);

        // 1. detail == null → 佔位文案 + 不透明底色
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: const MasterDetailLayout(
              master: Scaffold(
                key: Key('master_scaffold'),
                body: Text('MasterBody'),
              ),
              detail: null,
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const Key('master_scaffold'))).width,
          MasterDetailLayout.masterWidth,
        );
        expect(MasterDetailLayout.masterWidth, 360.0);
        expect(find.text(S.current.master_detail_placeholder), findsOneWidget);

        final placeholderMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.byType(EmptyDataWidget),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(
          placeholderMaterial.color,
          AppThemeData.materialLight.scaffoldBackgroundColor,
        );

        // 2. detail != null → 寬度為 1280 - 361
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: const MasterDetailLayout(
              master: Scaffold(
                key: Key('master_scaffold'),
                body: Text('MasterBody'),
              ),
              detail: Scaffold(
                key: Key('detail_scaffold'),
                body: Text('DetailBody'),
              ),
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const Key('detail_scaffold'))).width,
          1280.0 - 361.0,
        );
      },
    );

    testWidgets('跨斷點 1280 → 390 → 1280：master 狀態保留，detail 釋放後重建', (
      tester,
    ) async {
      setWindowSize(tester, kExpandedWindow);
      int initCount = 0;
      int disposeCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'TW'),
          localizationsDelegates: delegates,
          supportedLocales: S.delegate.supportedLocales,
          theme: AppThemeData.materialLight,
          home: MasterDetailLayout(
            master: const _StatefulCounter(),
            detail: _LifecycleProbe(
              key: const ValueKey('probe_detail'),
              onInit: () => initCount++,
              onDispose: () => disposeCount++,
            ),
          ),
        ),
      );

      expect(initCount, 1);
      expect(disposeCount, 0);

      await tester.tap(find.byKey(const Key('inc_btn')));
      await tester.pump();
      expect(find.text('count:1'), findsOneWidget);

      // 縮到 390：master 保留 count:1，detail dispose
      setWindowSize(tester, kCompactWindow);
      await tester.pumpAndSettle();
      expect(find.text('count:1'), findsOneWidget);
      expect(disposeCount, 1);

      // 拉回 1280：master 仍為 count:1，detail 重建
      setWindowSize(tester, kExpandedWindow);
      await tester.pumpAndSettle();
      expect(find.text('count:1'), findsOneWidget);
      expect(initCount, 2);
    });

    testWidgets('SnackBar（R-11）：右欄觸發 showAppSnackBar 只出現 1 條且寬度為 1280', (
      tester,
    ) async {
      await withAppRootHandlers(() async {
        setWindowSize(tester, kExpandedWindow);
        await tester.pumpWidget(
          MaterialApp(
            builder: appRootBuilder,
            locale: const Locale('zh', 'TW'),
            localizationsDelegates: delegates,
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemeData.materialLight,
            home: MasterDetailLayout(
              master: const Scaffold(body: Text('Master')),
              detail: Scaffold(
                body: Builder(
                  builder: (detailContext) => ElevatedButton(
                    key: const Key('show_snack_btn'),
                    onPressed: () =>
                        detailContext.showAppSnackBar('Saved from detail'),
                    child: const Text('Snack'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('show_snack_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsOneWidget);
        expect(tester.getSize(find.byType(SnackBar)).width, 1280.0);
      });
    });

    testWidgets(
      'PrimaryScrollController（L1）：Android 雙欄下右欄與 route 主捲動隔離，左欄維持單一 position',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          setWindowSize(tester, kExpandedWindow);
          late BuildContext masterListContext;
          late BuildContext detailListContext;

          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('zh', 'TW'),
              localizationsDelegates: delegates,
              supportedLocales: S.delegate.supportedLocales,
              theme: AppThemeData.materialLight,
              home: MasterDetailLayout(
                master: Scaffold(
                  body: Builder(
                    builder: (ctx) {
                      masterListContext = ctx;
                      return ListView.builder(
                        itemCount: 20,
                        itemBuilder: (_, i) => ListTile(title: Text('M $i')),
                      );
                    },
                  ),
                ),
                detail: Scaffold(
                  body: Builder(
                    builder: (ctx) {
                      detailListContext = ctx;
                      return ListView.builder(
                        itemCount: 20,
                        itemBuilder: (_, i) => ListTile(title: Text('D $i')),
                      );
                    },
                  ),
                ),
              ),
            ),
          );

          expect(PrimaryScrollController.maybeOf(detailListContext), isNull);
          expect(
            PrimaryScrollController.of(masterListContext).positions.length,
            1,
          );
          expect(tester.takeException(), isNull);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  });
}
