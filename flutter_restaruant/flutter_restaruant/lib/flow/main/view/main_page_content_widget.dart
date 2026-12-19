import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../features/component/component_barrel.dart';
import '../../../generated/l10n.dart';
import '../../../models/model_barrel.dart';
import '../bloc/bloc_barrel.dart';
import 'main_content_tracker.dart';
import 'map_widget.dart';
import 'restaurant_info_list_widget.dart';

/// 主頁面的內容呈現元件。
///
/// 負責呈現載入骨架屏、查無資料空畫面、餐廳列表或地圖模式，
/// 並在 [ResetSuccess] 時自動調用 [FetchSearchInfo] 更新資料。
class MainPageContentWidget extends StatefulWidget {
  const MainPageContentWidget({
    super.key,
    required this.filterConfigs,
    required this.isListMode,
    this.contentTracker,
    this.onSelectRestaurant,
  });

  final FilterConfigs filterConfigs;
  final bool isListMode;
  final ValueChanged<RestaurantEntity>? onSelectRestaurant;

  /// 與底部廣告位共用的內容追蹤；未提供時元件自己建立一個。
  ///
  /// 只在 [State.initState] 時讀取，之後換成別的實例不會生效，
  /// 父層要整個生命週期都傳同一個（例如放在 State 欄位）。
  final MainContentTracker? contentTracker;

  @override
  State<MainPageContentWidget> createState() => _MainPageContentWidgetState();
}

class _MainPageContentWidgetState extends State<MainPageContentWidget> {
  late final MainContentTracker _tracker =
      widget.contentTracker ?? MainContentTracker();

  @override
  void initState() {
    super.initState();
    _tracker.update(BlocProvider.of<MainBloc>(context).state);
  }

  @override
  Widget build(BuildContext context) {
    final mainBloc = BlocProvider.of<MainBloc>(context);

    return BlocConsumer<MainBloc, MainState>(
      listener: (context, state) {
        _tracker.update(state);

        if (state is ResetSuccess) {
          mainBloc.add(
            FetchSearchInfo(
              price: widget.filterConfigs.price,
              openAt: widget.filterConfigs.openAtInSec,
              sortBy: widget.filterConfigs.sortBy,
              categories: widget.filterConfigs.categories,
              radius: widget.filterConfigs.radius,
              openNow: widget.filterConfigs.openNow,
            ),
          );
        }
      },
      builder: (context, state) {
        final summaryInfos = _tracker.summaryInfos;

        if (MainContentTracker.isLoading(state)) {
          return widget.isListMode
              ? ListView.builder(
                  itemCount: 10,
                  itemBuilder: (_, __) => const RestaurantItemSkeleton(),
                )
              : const Center(child: LoadingWidget());
        }

        if (state is Failure && summaryInfos.isEmpty) {
          return EmptyDataWidget(
            icon: Icons.error_outline,
            title: S.of(context).error,
            subtitle: S.of(context).error_and_retry,
          );
        }

        if (summaryInfos.isEmpty) {
          return EmptyDataWidget.withDefaults();
        }

        // display restaurant list
        return widget.isListMode
            ? RestaurantInfoListWidget(
                summaryInfos,
                widget.filterConfigs,
                isLoadingMore: state is LoadMoreInProgress,
                onSelect: widget.onSelectRestaurant,
              )
            : MapWidget(summaryInfos);
      },
    );
  }
}
