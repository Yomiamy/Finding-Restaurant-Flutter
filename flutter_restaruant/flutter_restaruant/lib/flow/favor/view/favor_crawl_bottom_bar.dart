import 'package:flutter/material.dart';

import '../../../domain/repositories/food_crawl_repository.dart'
    show FoodCrawlConstraints;
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../generated/l10n.dart';
import '../../food_crawl/utils/food_crawl_url_builder.dart';

/// 最愛清單多選美食巡禮模式的底部操作列（出發日期、起始時間與生成按鈕）。
class FavorCrawlBottomBar extends StatelessWidget {
  const FavorCrawlBottomBar({
    super.key,
    required this.selectedCount,
    required this.selectedDate,
    required this.startTime,
    required this.onPickDate,
    required this.onPickTime,
    required this.onGenerate,
  });

  final int selectedCount;
  final DateTime selectedDate;
  final TimeOfDay startTime;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final canGenerate = selectedCount >= FoodCrawlConstraints.minRestaurants;
    final dateText =
        '${selectedDate.year.toString().padLeft(4, '0')}/'
        '${selectedDate.month.toString().padLeft(2, '0')}/'
        '${selectedDate.day.toString().padLeft(2, '0')}';
    final timeText = FoodCrawlUrlBuilder.formatTimeOfDay(
      startTime.hour,
      startTime.minute,
    );

    return Material(
      elevation: 6,
      color: colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ThemeSize.space16,
            ThemeSize.space10,
            ThemeSize.space16,
            ThemeSize.space12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: ThemeSize.space8,
                runSpacing: ThemeSize.space5,
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.calendar_today_outlined,
                      size: ThemeSize.size16,
                    ),
                    label: Text(
                      '${S.current.food_crawl_date_label}: $dateText',
                    ),
                    onPressed: onPickDate,
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.schedule_outlined,
                      size: ThemeSize.size16,
                    ),
                    label: Text(
                      '${S.current.food_crawl_start_time_label}: $timeText',
                    ),
                    onPressed: onPickTime,
                  ),
                ],
              ),
              const SizedBox(height: ThemeSize.space10),
              FilledButton.icon(
                onPressed: canGenerate ? onGenerate : null,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  canGenerate
                      ? S.current.food_crawl_generate_btn
                      : S.current.food_crawl_select_at_least_two,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
