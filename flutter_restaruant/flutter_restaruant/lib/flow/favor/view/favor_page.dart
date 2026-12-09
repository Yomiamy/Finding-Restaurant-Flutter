import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../domain/repositories/food_crawl_repository.dart'
    show FoodCrawlConstraints;
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';
import '../../food_crawl/utils/food_crawl_url_builder.dart';
import '../../food_crawl/view/food_crawl_sheet.dart';
import '../../restaurant/view/view_barrel.dart';
import '../bloc/bloc_barrel.dart';
import 'favor_crawl_bottom_bar.dart';

/// 開啟 AI 美食巡禮行程視窗之回呼型別（可於測試中注入替身）。
typedef OpenFoodCrawlCallback =
    void Function({
      required BuildContext context,
      required List<RestaurantEntity> restaurants,
      required DateTime date,
      required String startTime,
      required VoidCallback onFavorChanged,
    });

class FavorPage extends StatefulWidget {
  static const routeName = '/FavorPage';

  const FavorPage({super.key, this.onOpenFoodCrawl});

  final OpenFoodCrawlCallback? onOpenFoodCrawl;

  @override
  State<FavorPage> createState() => _FavorPageState();
}

class _FavorPageState extends State<FavorPage> {
  static const int _maxDateOffsetDays = 90;

  late FavorBloc _favorBloc;
  RestaurantEntity? _selected;
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _startTime = const TimeOfDay(hour: 11, minute: 0);

  @override
  void initState() {
    super.initState();

    _favorBloc = BlocProvider.of<FavorBloc>(context);
    _favorBloc.add(const FetchFavorInfoEvent());
  }

  void _enterSelectionMode(List<RestaurantEntity> favorInfos) {
    final validCount = FoodCrawlConstraints.normalizeValidRestaurants(
      favorInfos,
    ).length;
    if (validCount < FoodCrawlConstraints.minRestaurants) {
      context.showAppSnackBar(S.current.food_crawl_min_favors_hint);
      return;
    }

    final today = DateUtils.dateOnly(DateTime.now());
    setState(() {
      _isSelectionMode = true;
      _selectedIds.clear();
      if (_selectedDate.isBefore(today)) {
        _selectedDate = today;
      }
    });
  }

  void _exitSelectionMode() {
    if (!_isSelectionMode && _selectedIds.isEmpty) return;
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _syncSelectionWithState(FavorState state) {
    if (state is! Success) {
      if (_isSelectionMode || _selectedIds.isNotEmpty) {
        _exitSelectionMode();
      }
      return;
    }

    _reconcileSelectedWithFavorites(state.favorInfos);

    final validRestaurants = FoodCrawlConstraints.normalizeValidRestaurants(
      state.favorInfos,
    );
    final validIds = {for (final r in validRestaurants) r.id!.trim()};
    final pruned = _selectedIds.intersection(validIds);
    final shouldExit =
        _isSelectionMode &&
        validRestaurants.length < FoodCrawlConstraints.minRestaurants;

    if (shouldExit) {
      _exitSelectionMode();
      return;
    }

    if (pruned.length != _selectedIds.length) {
      setState(() {
        _selectedIds
          ..clear()
          ..addAll(pruned);
      });
    }
  }

  void _toggleSelection(RestaurantEntity favorInfo) {
    final trimmedId = favorInfo.id?.trim() ?? '';
    if (trimmedId.isEmpty) return;

    if (_selectedIds.contains(trimmedId)) {
      setState(() => _selectedIds.remove(trimmedId));
      return;
    }

    if (_selectedIds.length >= FoodCrawlConstraints.maxRestaurants) {
      context.showAppSnackBar(S.current.food_crawl_max_selection_hint);
      return;
    }

    setState(() => _selectedIds.add(trimmedId));
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final lastDate = DateTime(
      today.year,
      today.month,
      today.day + _maxDateOffsetDays,
    );
    var initialDate = _selectedDate;
    if (initialDate.isBefore(today)) {
      initialDate = today;
    } else if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );
    if (!mounted || picked == null) return;
    setState(() => _selectedDate = DateUtils.dateOnly(picked));
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _startTime = picked);
  }

  Future<void> _openDetail(RestaurantEntity favorInfo) async {
    if (context.isExpandedWidth) {
      setState(() => _selected = favorInfo);
      return;
    }
    final arguments = Tuple2<RestaurantEntity, dynamic>(favorInfo, null);
    final needRefresh =
        await Navigator.of(
              context,
            ).pushNamed(RestaurantDetailPage.routeName, arguments: arguments)
            as bool?;
    if (!mounted) return;

    // 若手勢滑動返回，needRefresh 為 null。為防畫面不一致，遇到 null 也視同需要更新。
    if (needRefresh ?? true) {
      _favorBloc.add(const FetchFavorInfoEvent());
    }
  }

  void _refreshFavorites() {
    if (!mounted || _favorBloc.isClosed) return;
    _favorBloc.add(const FetchFavorInfoEvent());
  }

  void _reconcileSelectedWithFavorites(List<RestaurantEntity> favorInfos) {
    final selected = _selected;
    if (selected == null) return;
    final selectedId = selected.id?.trim() ?? '';
    RestaurantEntity? match;
    for (final info in favorInfos) {
      if ((info.id?.trim() ?? '') == selectedId) {
        match = info;
        break;
      }
    }
    final next = match ?? selected.copyWith(favor: false);
    if (next.favor != selected.favor) {
      setState(() => _selected = next);
    }
  }

  void _onEmbeddedFavorChanged(RestaurantEntity updated) {
    setState(() => _selected = updated);
    _refreshFavorites();
  }

  void _generateItinerary(List<RestaurantEntity> favorInfos) {
    final selectedRestaurants =
        FoodCrawlConstraints.normalizeValidRestaurants(favorInfos)
            .where((r) => _selectedIds.contains(r.id?.trim() ?? ''))
            .toList(growable: false);
    if (selectedRestaurants.length < FoodCrawlConstraints.minRestaurants) {
      return;
    }

    final startTimeText = FoodCrawlUrlBuilder.formatTimeOfDay(
      _startTime.hour,
      _startTime.minute,
    );

    final customOpen = widget.onOpenFoodCrawl;
    if (customOpen != null) {
      customOpen(
        context: context,
        restaurants: selectedRestaurants,
        date: _selectedDate,
        startTime: startTimeText,
        onFavorChanged: _refreshFavorites,
      );
      return;
    }

    unawaited(
      FoodCrawlSheet.show(
        context,
        restaurants: selectedRestaurants,
        selectedDate: _selectedDate,
        startTime: startTimeText,
        onFavorChanged: _refreshFavorites,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FavorBloc, FavorState>(
      bloc: _favorBloc,
      listener: (_, state) => _syncSelectionWithState(state),
      builder: (context, state) {
        final favorInfos = state is Success
            ? state.favorInfos
            : const <RestaurantEntity>[];
        final selected = _selected;

        return PopScope(
          canPop: !_isSelectionMode,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _isSelectionMode) {
              _exitSelectionMode();
            }
          },
          child: MasterDetailLayout(
            master: Scaffold(
              appBar: AppBar(
                leading: _isSelectionMode
                    ? IconButton(
                        padding: EdgeInsets.zero,
                        onPressed: _exitSelectionMode,
                        tooltip: S.current.cancel,
                        icon: const Icon(
                          Icons.close,
                          color: ThemeColor.colorffffff,
                        ),
                      )
                    : IconButton(
                        padding: EdgeInsets.zero,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: ThemeColor.colorffffff,
                        ),
                      ),
                title: Text(
                  _isSelectionMode
                      ? S.current.food_crawl_selection_title(
                          _selectedIds.length,
                        )
                      : S.current.favorite_stores,
                  style: const TextStyle(
                    color: ThemeColor.colorffffff,
                    fontSize: ThemeFontSize.fontSize22,
                  ),
                ),
                actions: [
                  if (!_isSelectionMode && favorInfos.isNotEmpty)
                    IconButton(
                      onPressed: () => _enterSelectionMode(favorInfos),
                      tooltip: S.current.food_crawl_tooltip,
                      icon: const Icon(
                        Icons.auto_awesome,
                        color: ThemeColor.colorffffff,
                      ),
                    ),
                ],
                backgroundColor: ThemeColor.colord84a20,
              ),
              body: _FavorBody(
                state: state,
                isSelectionMode: _isSelectionMode,
                selectedIds: _selectedIds,
                onTapNormal: _openDetail,
                onToggleSelection: _toggleSelection,
              ),
              bottomNavigationBar: _isSelectionMode && state is Success
                  ? FavorCrawlBottomBar(
                      selectedCount: _selectedIds.length,
                      selectedDate: _selectedDate,
                      startTime: _startTime,
                      onPickDate: _pickDate,
                      onPickTime: _pickStartTime,
                      onGenerate: () => _generateItinerary(favorInfos),
                    )
                  : null,
            ),
            detail: selected == null
                ? null
                : RestaurantDetailPage.embedded(
                    summaryInfo: selected,
                    onFavorChanged: _onEmbeddedFavorChanged,
                  ),
          ),
        );
      },
    );
  }
}

class _FavorBody extends StatelessWidget {
  const _FavorBody({
    required this.state,
    required this.isSelectionMode,
    required this.selectedIds,
    required this.onTapNormal,
    required this.onToggleSelection,
  });

  final FavorState state;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final ValueChanged<RestaurantEntity> onTapNormal;
  final ValueChanged<RestaurantEntity> onToggleSelection;

  @override
  Widget build(BuildContext context) {
    final currentState = state;
    if (currentState is InProgress) {
      return ListView.builder(
        itemCount: 10,
        itemBuilder: (_, _) => const RestaurantItemSkeleton(),
      );
    }

    if (currentState is Success) {
      final favorInfos = currentState.favorInfos;
      return ListView.builder(
        padding: const EdgeInsets.only(
          top: ThemeSize.zero,
          bottom: ThemeSize.zero,
        ),
        itemCount: favorInfos.length,
        itemBuilder: (context, index) {
          final favorInfo = favorInfos[index];
          if (!isSelectionMode) {
            return GestureDetector(
              onTap: () => onTapNormal(favorInfo),
              child: RestaurantItemCell(summaryInfo: favorInfo),
            );
          }

          final trimmedId = favorInfo.id?.trim() ?? '';
          final isSelectable = trimmedId.isNotEmpty;
          final isSelected = isSelectable && selectedIds.contains(trimmedId);
          return _FavorSelectableItem(
            favorInfo: favorInfo,
            isSelected: isSelected,
            isSelectable: isSelectable,
            onTap: isSelectable ? () => onToggleSelection(favorInfo) : null,
          );
        },
      );
    }

    return EmptyDataWidget.withDefaults();
  }
}

class _FavorSelectableItem extends StatelessWidget {
  const _FavorSelectableItem({
    required this.favorInfo,
    required this.isSelected,
    required this.isSelectable,
    required this.onTap,
  });

  final RestaurantEntity favorInfo;
  final bool isSelected;
  final bool isSelectable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      selected: isSelected,
      enabled: isSelectable,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primaryContainer.withValues(alpha: 0.28)
                : Colors.transparent,
            border: isSelected
                ? Border(
                    left: BorderSide(
                      color: colorScheme.primary,
                      width: ThemeSize.space4,
                    ),
                  )
                : null,
          ),
          child: Stack(
            children: [
              RestaurantItemCell(summaryInfo: favorInfo),
              Positioned(
                top: ThemeSize.space16,
                left: ThemeSize.space16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSelected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: ThemeSize.size24,
                    color: !isSelectable
                        ? colorScheme.outlineVariant
                        : (isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
