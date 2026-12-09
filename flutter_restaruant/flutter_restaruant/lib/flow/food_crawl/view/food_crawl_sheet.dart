import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';
import '../../restaurant/view/restaurant_detail_page.dart';
import '../bloc/bloc_barrel.dart';
import '../utils/food_crawl_url_builder.dart';
import 'food_crawl_skeleton.dart';
import 'itinerary_stop_card.dart';

/// 一日美食巡禮時間軸行程底部抽屜。
class FoodCrawlSheet extends StatefulWidget {
  const FoodCrawlSheet({
    super.key,
    required this.restaurants,
    required this.selectedDate,
    required this.startTime,
    this.bloc,
    this.onLaunchUri,
    this.onFavorChanged,
  });

  final List<RestaurantEntity> restaurants;
  final DateTime selectedDate;
  final String startTime;
  final FoodCrawlBloc? bloc;
  final Future<bool> Function(Uri uri)? onLaunchUri;
  final VoidCallback? onFavorChanged;

  static Future<void> show(
    BuildContext context, {
    required List<RestaurantEntity> restaurants,
    required DateTime selectedDate,
    required String startTime,
    FoodCrawlBloc? bloc,
    Future<bool> Function(Uri uri)? onLaunchUri,
    VoidCallback? onFavorChanged,
  }) {
    return showAdaptiveSheet<void>(
      context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FoodCrawlSheet(
        restaurants: restaurants,
        selectedDate: selectedDate,
        startTime: startTime,
        bloc: bloc,
        onLaunchUri: onLaunchUri,
        onFavorChanged: onFavorChanged,
      ),
    );
  }

  @override
  State<FoodCrawlSheet> createState() => _FoodCrawlSheetState();
}

class _FoodCrawlSheetState extends State<FoodCrawlSheet> {
  late FoodCrawlBloc _bloc;
  late bool _isLocalBloc;

  @override
  void initState() {
    super.initState();
    _initBloc();
  }

  @override
  void didUpdateWidget(covariant FoodCrawlSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bloc != oldWidget.bloc) {
      if (_isLocalBloc) {
        unawaited(_bloc.close());
      }
      _initBloc();
    }
  }

  void _initBloc() {
    _isLocalBloc = widget.bloc == null;
    _bloc = widget.bloc ?? FoodCrawlBloc.fromGetIt();
    if (_bloc.state is FoodCrawlInitial) {
      _bloc.add(
        GenerateFoodCrawlEvent(
          restaurants: widget.restaurants,
          date: widget.selectedDate,
          startTime: widget.startTime,
        ),
      );
    }
  }

  @override
  void dispose() {
    if (_isLocalBloc) {
      unawaited(_bloc.close());
    }
    super.dispose();
  }

  Future<void> _openRestaurantDetail(
    BuildContext sheetContext,
    RestaurantEntity restaurant,
  ) async {
    final trimmedId = restaurant.id?.trim() ?? '';
    final arguments = Tuple2<RestaurantEntity, dynamic>(restaurant, null);
    final needRefresh =
        await Navigator.of(
              sheetContext,
            ).pushNamed(RestaurantDetailPage.routeName, arguments: arguments)
            as bool?;
    if (!mounted) return;

    if (trimmedId.isNotEmpty && !_bloc.isClosed) {
      if (needRefresh == true) {
        _bloc.add(
          SyncFoodCrawlStopFavorEvent(
            restaurantId: trimmedId,
            knownFavor: !restaurant.favor,
          ),
        );
      } else if (needRefresh == null) {
        _bloc.add(SyncFoodCrawlStopFavorEvent(restaurantId: trimmedId));
      }
    }
    if (needRefresh ?? true) {
      widget.onFavorChanged?.call();
    }
  }

  Future<void> _launchExternalUri(BuildContext sheetContext, Uri? uri) async {
    if (uri == null) {
      sheetContext.showAppSnackBar(S.current.food_crawl_launch_failed);
      return;
    }

    final launcher =
        widget.onLaunchUri ??
        (target) => launchUrl(target, mode: LaunchMode.externalApplication);

    try {
      final launched = await launcher(uri);
      if (!sheetContext.mounted) return;
      if (!launched) {
        sheetContext.showAppSnackBar(S.current.food_crawl_launch_failed);
      }
    } on Exception catch (e, st) {
      Logger().e(
        'Failed to launch food crawl URI: $uri',
        error: e,
        stackTrace: st,
      );
      if (!sheetContext.mounted) return;
      sheetContext.showAppSnackBar(S.current.food_crawl_launch_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FractionallySizedBox(
      heightFactor: 0.88,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ThemeSize.space16),
        ),
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: colorScheme.surface,
            body: Builder(
              builder: (sheetContext) => BlocProvider.value(
                value: _bloc,
                child: Column(
                  children: [
                    _FoodCrawlSheetHeader(
                      onClose: () => Navigator.of(sheetContext).pop(),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: BlocBuilder<FoodCrawlBloc, FoodCrawlState>(
                        builder: (context, state) => switch (state) {
                          FoodCrawlInitial() ||
                          FoodCrawlLoading() => const FoodCrawlSkeleton(),
                          FoodCrawlSuccess() => _FoodCrawlSuccessContent(
                            state: state,
                            onTapStop: (restaurant) =>
                                _openRestaurantDetail(sheetContext, restaurant),
                            onOpenMaps: () => _launchExternalUri(
                              sheetContext,
                              FoodCrawlUrlBuilder.buildGoogleMapsRouteUri(
                                state.itinerary,
                                state.restaurantsById,
                              ),
                            ),
                            onAddCalendar: () => _launchExternalUri(
                              sheetContext,
                              FoodCrawlUrlBuilder.buildGoogleCalendarUri(
                                itinerary: state.itinerary,
                                restaurantsById: state.restaurantsById,
                                selectedDate: state.selectedDate,
                                fallbackStartTime: state.selectedStartTime,
                                fallbackTitle: S.current.food_crawl_sheet_title,
                              ),
                            ),
                          ),
                          FoodCrawlFailure() => _FoodCrawlFailureView(
                            canRetry: state.canRetry,
                            onRetry: () =>
                                _bloc.add(const RetryFoodCrawlEvent()),
                          ),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FoodCrawlSheetHeader extends StatelessWidget {
  const _FoodCrawlSheetHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ThemeSize.space16,
        ThemeSize.space8,
        ThemeSize.space8,
        ThemeSize.space8,
      ),
      child: Column(
        children: [
          if (!context.isInDialog) ...[
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: ThemeSize.space8),
          ],
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: colorScheme.primary,
                size: ThemeSize.size20,
              ),
              const SizedBox(width: ThemeSize.space8),
              Expanded(
                child: Text(
                  S.current.food_crawl_sheet_title,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoodCrawlSuccessContent extends StatelessWidget {
  const _FoodCrawlSuccessContent({
    required this.state,
    required this.onTapStop,
    required this.onOpenMaps,
    required this.onAddCalendar,
  });

  final FoodCrawlSuccess state;
  final ValueChanged<RestaurantEntity> onTapStop;
  final VoidCallback onOpenMaps;
  final VoidCallback onAddCalendar;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final itinerary = state.itinerary;
    final date = state.selectedDate;
    final dateText =
        '${date.year.toString().padLeft(4, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(ThemeSize.space16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      itinerary.title,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: ThemeSize.space8),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(dateText),
                  ),
                ],
              ),
              if (itinerary.summary.isNotEmpty) ...[
                const SizedBox(height: ThemeSize.space8),
                Text(
                  itinerary.summary,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (itinerary.tips.isNotEmpty) ...[
                const SizedBox(height: ThemeSize.space12),
                Text(
                  S.current.food_crawl_tips_title,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: ThemeSize.space5),
                Wrap(
                  spacing: ThemeSize.space8,
                  runSpacing: ThemeSize.space5,
                  children: itinerary.tips
                      .map(
                        (tip) => Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(tip),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: ThemeSize.space16),
              ...itinerary.stops.indexed.map((entry) {
                final (i, stop) = entry;
                final stopId = stop.restaurantId.trim();
                final restaurant = state.restaurantsById[stopId];
                final isSyncingFavor = state.syncingFavorIds.contains(stopId);
                return ItineraryStopCard(
                  stepNumber: i + 1,
                  stop: stop,
                  isLast: i == itinerary.stops.length - 1,
                  restaurant: restaurant,
                  onTap: (restaurant != null && !isSyncingFavor)
                      ? () => onTapStop(restaurant)
                      : null,
                );
              }),
            ],
          ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(ThemeSize.space12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: onOpenMaps,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(S.current.food_crawl_open_maps_btn),
                ),
                const SizedBox(height: ThemeSize.space8),
                FilledButton.icon(
                  onPressed: onAddCalendar,
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(S.current.food_crawl_add_calendar_btn),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FoodCrawlFailureView extends StatelessWidget {
  const _FoodCrawlFailureView({required this.canRetry, required this.onRetry});

  final bool canRetry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ThemeSize.space25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: ThemeSize.size48,
              color: colorScheme.error,
            ),
            const SizedBox(height: ThemeSize.space12),
            Text(
              S.current.food_crawl_failed_hint,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge,
            ),
            if (canRetry) ...[
              const SizedBox(height: ThemeSize.space16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(S.current.food_crawl_retry_btn),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
