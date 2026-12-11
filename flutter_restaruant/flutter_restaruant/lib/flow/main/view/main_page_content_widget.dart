import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/component/component_barrel.dart';
import '../../../domain/entities/entities_barrel.dart';
import '../../../generated/l10n.dart';
import '../../../models/model_barrel.dart';
import '../bloc/bloc_barrel.dart';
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
    this.onSelectRestaurant,
  });

  final FilterConfigs filterConfigs;
  final bool isListMode;
  final ValueChanged<RestaurantEntity>? onSelectRestaurant;

  @override
  State<MainPageContentWidget> createState() => _MainPageContentWidgetState();
}

class _MainPageContentWidgetState extends State<MainPageContentWidget> {
  List<RestaurantEntity> _summaryInfos = const [];
  bool _wasLoadingMore = false;

  @override
  Widget build(BuildContext context) {
    final mainBloc = BlocProvider.of<MainBloc>(context);

    return BlocConsumer<MainBloc, MainState>(
      listener: (context, state) {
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
        if (state is Success) {
          _summaryInfos = state.summaryInfos;
          _wasLoadingMore = false;
        } else if (state is LoadMoreSuccess) {
          _summaryInfos = state.summaryInfos;
          _wasLoadingMore = false;
        } else if (state is LoadMoreInProgress) {
          _summaryInfos = state.summaryInfos;
          _wasLoadingMore = true;
        } else if (state is InProgress) {
          _wasLoadingMore = false;
        } else if (state is Failure) {
          if (!_wasLoadingMore) {
            _summaryInfos = const [];
          }
          _wasLoadingMore = false;
        }

        if (state is InProgress ||
            state is MainInitial ||
            state is ResetSuccess) {
          return widget.isListMode
              ? ListView.builder(
                  itemCount: 10,
                  itemBuilder: (_, __) => const RestaurantItemSkeleton(),
                )
              : const Center(child: LoadingWidget());
        }

        if (state is Failure && _summaryInfos.isEmpty) {
          return EmptyDataWidget(
            icon: Icons.error_outline,
            title: S.of(context).error,
            subtitle: S.of(context).error_and_retry,
          );
        }

        if (_summaryInfos.isEmpty) {
          return EmptyDataWidget.withDefaults();
        }

        // display restaurant list
        return widget.isListMode
            ? RestaurantInfoListWidget(
                _summaryInfos,
                widget.filterConfigs,
                isLoadingMore: state is LoadMoreInProgress,
                onSelect: widget.onSelectRestaurant,
              )
            : MapWidget(_summaryInfos);
      },
    );
  }
}
