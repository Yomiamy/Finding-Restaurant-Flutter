import 'package:flutter/material.dart';

import '../../../features/component/skeleton.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../generated/l10n.dart';

/// 美食巡禮行程生成中的時間軸骨架屏。
class FoodCrawlSkeleton extends StatelessWidget {
  const FoodCrawlSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return ListView(
      padding: const EdgeInsets.all(ThemeSize.space16),
      children: [
        Row(
          children: [
            SizedBox(
              width: ThemeSize.size18,
              height: ThemeSize.size18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(width: ThemeSize.space10),
            Expanded(
              child: Text(
                S.current.food_crawl_loading_hint,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: ThemeSize.space20),
        const Skeleton(width: 180, height: 22),
        const SizedBox(height: ThemeSize.space8),
        const Skeleton(width: double.infinity, height: 14),
        const SizedBox(height: ThemeSize.space20),
        const _SkeletonStopRow(),
        const SizedBox(height: ThemeSize.space16),
        const _SkeletonStopRow(),
        const SizedBox(height: ThemeSize.space16),
        const _SkeletonStopRow(),
      ],
    );
  }
}

class _SkeletonStopRow extends StatelessWidget {
  const _SkeletonStopRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(
          width: ThemeSize.size24,
          height: ThemeSize.size24,
          borderRadius: BorderRadius.all(Radius.circular(ThemeSize.radius12)),
        ),
        SizedBox(width: ThemeSize.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: 96, height: 14),
              SizedBox(height: ThemeSize.space8),
              Skeleton(width: double.infinity, height: 84),
            ],
          ),
        ),
      ],
    );
  }
}
