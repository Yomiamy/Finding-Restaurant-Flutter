import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../generated/l10n.dart';
import '../models/menu_vision_model.dart';
import 'allergen_badge.dart';

/// 菜色卡片元件
class DishCard extends StatelessWidget {
  final DishModel dish;
  final String currency;

  const DishCard({super.key, required this.dish, this.currency = 'TWD'});

  /// 依幣別代碼格式化價格標記
  static String formatPrice(double price, String currency) {
    final symbol = switch (currency.toUpperCase()) {
      'JPY' => '¥',
      'TWD' || 'NTD' || 'NT\$' => 'NT\$',
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      'KRW' => '₩',
      _ => '$currency ',
    };
    final formattedNumber = price.truncateToDouble() == price
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
    return '$symbol$formattedNumber';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final significantAllergens = dish.allergens
        .where((a) => a.riskLevel != AllergenRiskLevel.none)
        .toList(growable: false);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dish.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (dish.originalName.isNotEmpty &&
                          dish.originalName != dish.name) ...[
                        const SizedBox(height: 2),
                        Text(
                          dish.originalName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (dish.price > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      formatPrice(dish.price, currency),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
              ],
            ),
            if (dish.spiceLevel > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    S.current.dish_card_spice_level_prefix,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '🌶️' * dish.spiceLevel,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ],
            if (dish.ingredients.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${S.current.dish_card_ingredients_prefix}${dish.ingredients.join(Intl.getCurrentLocale().startsWith('zh') ? '、' : ', ')}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (significantAllergens.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: significantAllergens
                    .map((a) => AllergenBadge(allergen: a))
                    .toList(growable: false),
              ),
            ],
            if (dish.dietaryTags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: dish.dietaryTags
                    .map((tag) {
                      return Chip(
                        label: Text(tag, style: const TextStyle(fontSize: 11)),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      );
                    })
                    .toList(growable: false),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
