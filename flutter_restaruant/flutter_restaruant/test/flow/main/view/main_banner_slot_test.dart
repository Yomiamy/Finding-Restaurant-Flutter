import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/app/di/di_barrel.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/features/component/component_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 只用來推送狀態的 MainBloc：事件一律忽略。
class _StateMainBloc extends Bloc<MainEvent, MainState> implements MainBloc {
  _StateMainBloc(super.initialState) {
    on<MainEvent>((_, __) {});
  }

  /// 推送新狀態並等畫面更新完成。
  Future<void> pushAndSettle(WidgetTester tester, MainState state) async {
    emit(state);
    await tester.pumpAndSettle();
  }
}

void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  setUp(() {
    // 永不完成的初始化：BannerAD 停在佔位狀態，不碰 AdMob platform channel。
    getIt.registerSingleton<BannerADState>(
      BannerADState(Completer<InitializationStatus>().future),
    );
  });

  tearDown(getIt.reset);

  Future<_StateMainBloc> pumpSlot(
    WidgetTester tester,
    MainState initialState,
  ) async {
    final bloc = _StateMainBloc(initialState);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<MainBloc>.value(
          value: bloc,
          child: Scaffold(
            bottomNavigationBar: MainBannerSlot(
              contentTracker: MainContentTracker(),
            ),
          ),
        ),
      ),
    );
    return bloc;
  }

  testWidgets('載入中不建立橫幅，只保留 50dp 空白', (tester) async {
    await pumpSlot(tester, const InProgress());

    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
    expect(
      tester.getSize(find.byKey(MainBannerSlot.placeholderKey)).height,
      50,
    );
  });

  testWidgets('錯誤頁與空列表不建立橫幅', (tester) async {
    final bloc = await pumpSlot(tester, const Failure());
    expect(find.byType(BannerAD), findsNothing);

    await bloc.pushAndSettle(tester, const Success(summaryInfos: []));
    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
  });

  testWidgets('有餐廳列表時顯示橫幅，重新載入時收回', (tester) async {
    final bloc = await pumpSlot(tester, const InProgress());

    await bloc.pushAndSettle(tester, const Success(summaryInfos: restaurants));
    expect(find.byType(BannerAD), findsOneWidget);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsNothing);

    await bloc.pushAndSettle(tester, const InProgress());
    expect(find.byType(BannerAD), findsNothing);
  });

  testWidgets('載入更多失敗、列表仍在時橫幅保留', (tester) async {
    final bloc = await pumpSlot(
      tester,
      const Success(summaryInfos: restaurants),
    );

    await bloc.pushAndSettle(
      tester,
      const LoadMoreInProgress(summaryInfos: restaurants),
    );
    await bloc.pushAndSettle(tester, const Failure());

    expect(find.byType(BannerAD), findsOneWidget);
  });

  testWidgets('載入更多失敗後，重新搜尋的載入中與失敗在同一幀發生，收回橫幅', (tester) async {
    final bloc = await pumpSlot(
      tester,
      const Success(summaryInfos: restaurants),
    );
    await bloc.pushAndSettle(
      tester,
      const LoadMoreInProgress(summaryInfos: restaurants),
    );
    await bloc.pushAndSettle(tester, const Failure());

    bloc.emit(const InProgress());
    bloc.emit(const Failure());
    await tester.pumpAndSettle();

    expect(find.byType(BannerAD), findsNothing);
    expect(find.byKey(MainBannerSlot.placeholderKey), findsOneWidget);
  });
}
