import 'package:flutter/material.dart';

import '../../../domain/entities/entities_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../generated/l10n.dart';

/// 單一美食巡禮時間軸站點卡片與站間交通連接列。
class ItineraryStopCard extends StatelessWidget {
  const ItineraryStopCard({
    super.key,
    required this.stepNumber,
    required this.stop,
    required this.isLast,
    this.restaurant,
    this.onTap,
  });

  final int stepNumber;
  final FoodCrawlStopEntity stop;
  final bool isLast;
  final RestaurantEntity? restaurant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final trimmedName = restaurant?.name?.trim();
    final displayName = (trimmedName != null && trimmedName.isNotEmpty)
        ? trimmedName
        : stop.restaurantId;
    final categories =
        restaurant?.categories
            ?.map((c) => c.title?.trim())
            .whereType<String>()
            .where((t) => t.isNotEmpty)
            .join(' · ') ??
        '';
    final rating = restaurant?.rating;
    final timeRange = [
      stop.startTime,
      stop.endTime,
    ].where((t) => t.isNotEmpty).join(' - ');
    final hoursWarning = stop.hoursWarning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TimelineMarkerColumn(stepNumber: stepNumber, isLast: isLast),
              const SizedBox(width: ThemeSize.space10),
              Expanded(
                child: Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(ThemeSize.radius12),
                    side: BorderSide(color: colorScheme.outlineVariant),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(ThemeSize.radius12),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(ThemeSize.space12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (timeRange.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: ThemeSize.space8,
                                vertical: ThemeSize.space3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                  ThemeSize.radius8,
                                ),
                              ),
                              child: Text(
                                timeRange,
                                style: textTheme.labelMedium?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: ThemeSize.space8),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  displayName,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (onTap != null)
                                Icon(
                                  Icons.chevron_right,
                                  size: ThemeSize.size20,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                            ],
                          ),
                          if (categories.isNotEmpty || rating != null) ...[
                            const SizedBox(height: ThemeSize.space4),
                            _StopMetaRow(
                              rating: rating,
                              categories: categories,
                            ),
                          ],
                          if (stop.reason.isNotEmpty) ...[
                            const SizedBox(height: ThemeSize.space8),
                            Text(stop.reason, style: textTheme.bodyMedium),
                          ],
                          if (stop.recommendedOrder.isNotEmpty) ...[
                            const SizedBox(height: ThemeSize.space5),
                            Text(
                              '${S.current.food_crawl_recommended_prefix}'
                              '${stop.recommendedOrder}',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (hoursWarning != null &&
                              hoursWarning.isNotEmpty) ...[
                            const SizedBox(height: ThemeSize.space8),
                            _HoursWarningBanner(warning: hoursWarning),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          _TransitConnector(transit: stop.transitToNext)
        else
          const SizedBox(height: ThemeSize.space4),
      ],
    );
  }
}

class _TimelineMarkerColumn extends StatelessWidget {
  const _TimelineMarkerColumn({required this.stepNumber, required this.isLast});

  final int stepNumber;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: ThemeSize.space30,
      child: Column(
        children: [
          Container(
            width: ThemeSize.size24,
            height: ThemeSize.size24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$stepNumber',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (!isLast)
            Expanded(
              child: Container(
                width: 2,
                margin: const EdgeInsets.symmetric(vertical: ThemeSize.space4),
                color: colorScheme.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _StopMetaRow extends StatelessWidget {
  const _StopMetaRow({required this.rating, required this.categories});

  final double? rating;
  final String categories;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final currentRating = rating;

    return Row(
      children: [
        if (currentRating != null) ...[
          Icon(
            Icons.star_rounded,
            size: ThemeSize.size16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: ThemeSize.space3),
          Text(
            currentRating.toStringAsFixed(1),
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (categories.isNotEmpty) const SizedBox(width: ThemeSize.space8),
        ],
        if (categories.isNotEmpty)
          Expanded(
            child: Text(
              categories,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _HoursWarningBanner extends StatelessWidget {
  const _HoursWarningBanner({required this.warning});

  final String warning;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ThemeSize.space8,
        vertical: ThemeSize.space4,
      ),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(ThemeSize.radius8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: ThemeSize.size16,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: ThemeSize.space5),
          Expanded(
            child: Text(
              warning,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransitConnector extends StatelessWidget {
  const _TransitConnector({required this.transit});

  final FoodCrawlTransitEntity? transit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final currentTransit = transit;

    if (currentTransit == null) {
      return const SizedBox(height: ThemeSize.space12);
    }

    final (icon, modeLabel) = switch (currentTransit.mode) {
      FoodCrawlTransitMode.walk => (
        Icons.directions_walk,
        S.current.food_crawl_mode_walk,
      ),
      FoodCrawlTransitMode.transit => (
        Icons.directions_transit,
        S.current.food_crawl_mode_transit,
      ),
      FoodCrawlTransitMode.drive => (
        Icons.directions_car,
        S.current.food_crawl_mode_drive,
      ),
    };

    final note = currentTransit.note.trim();
    final distanceLabel = currentTransit.distanceLabel.trim();
    final labelParts = <String>[
      modeLabel,
      if (note.isNotEmpty) note,
      if (distanceLabel.isNotEmpty) distanceLabel,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ThemeSize.space8),
      child: Row(
        children: [
          SizedBox(
            width: ThemeSize.space30,
            child: Center(
              child: Container(
                width: 2,
                height: ThemeSize.size24,
                color: colorScheme.outlineVariant,
              ),
            ),
          ),
          const SizedBox(width: ThemeSize.space10),
          Icon(
            icon,
            size: ThemeSize.size16,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: ThemeSize.space5),
          Expanded(
            child: Text(
              labelParts.join(' · '),
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
