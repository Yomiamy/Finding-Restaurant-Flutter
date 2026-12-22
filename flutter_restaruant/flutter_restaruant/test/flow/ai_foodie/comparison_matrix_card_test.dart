import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/ai_foodie/models/ai_foodie_model.dart';
import 'package:flutter_restaruant/flow/ai_foodie/view/comparison_matrix_card.dart';
import 'package:flutter_test/flutter_test.dart';

class _Data {
  static const String longTitle = '這是一段由模型產生而且非常非常非常長的多店對比標題文字內容';
  static const String longCategory = '日式料理居酒屋燒肉串燒丼飯拉麵';
  static const String overflowCategory = '日式料理居酒屋燒肉串燒丼飯拉麵日式料理居酒屋燒肉串燒丼飯拉麵';
  static const String longPrice = r'$550 - $1,200 per person';
  static const String shortPrice = r'$550';

  static ComparisonMatrixModel matrix({
    required String category,
    required String price,
  }) {
    return ComparisonMatrixModel(
      title: longTitle,
      items: [
        ComparisonItemModel(
          id: '1',
          name: 'Restaurant',
          rating: 4.5,
          category: category,
          price: price,
          highlights: const ['Quiet', 'Parking'],
          address: 'Taipei',
        ),
      ],
    );
  }
}

Future<void> _pumpCard(WidgetTester tester, ComparisonMatrixModel model) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: ComparisonMatrixCard(component: model),
        ),
      ),
    ),
  );
}

void main() {
  group('ComparisonMatrixCard', () {
    testWidgets('長標題、長類別與長價格不會 overflow', (tester) async {
      await _pumpCard(
        tester,
        _Data.matrix(category: _Data.longCategory, price: _Data.longPrice),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('價格短時類別可使用超過半列寬度', (tester) async {
      await _pumpCard(
        tester,
        _Data.matrix(category: _Data.longCategory, price: _Data.shortPrice),
      );

      expect(tester.takeException(), isNull);
      // 卡片內容寬 198，舊版 Flexible 平分後每欄上限約 95
      expect(
        tester.getSize(find.text(_Data.longCategory)).width,
        greaterThan(100),
      );
    });

    testWidgets('超長類別不會 overflow 且價格完整顯示', (tester) async {
      await _pumpCard(
        tester,
        _Data.matrix(category: _Data.overflowCategory, price: _Data.shortPrice),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(_Data.shortPrice))
            .didExceedMaxLines,
        isFalse,
      );
    });

    testWidgets('沒有評分的店家不顯示星等，有評分則照實顯示', (tester) async {
      Future<void> pumpWithRating(double? rating) => _pumpCard(
        tester,
        ComparisonMatrixModel(
          title: 't',
          items: [
            ComparisonItemModel.fromEntity(
              RestaurantComparisonItem(
                id: '1',
                name: 'Restaurant',
                rating: rating,
              ),
            ),
          ],
        ),
      );

      await pumpWithRating(null);
      expect(find.text('Restaurant'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      expect(find.text('0.0'), findsNothing);

      await pumpWithRating(4.5);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
    });

    testWidgets('只有可導航且 id 非空白的卡片能點擊', (tester) async {
      final tapped = <String>[];
      Future<VoidCallback?> pumpWithId(
        String id, {
        bool Function(ComparisonItemModel item)? isNavigable,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ComparisonMatrixCard(
                component: ComparisonMatrixModel(
                  title: 't',
                  items: [
                    ComparisonItemModel(
                      id: id,
                      name: 'Restaurant',
                      rating: 4.5,
                      highlights: const [],
                    ),
                  ],
                ),
                isNavigable: isNavigable,
                onRestaurantTap: (item) => tapped.add(item.id),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Restaurant'));
        return tester.widget<InkWell>(find.byType(InkWell)).onTap;
      }

      expect(await pumpWithId(''), isNull);
      expect(await pumpWithId('   '), isNull);
      expect(await pumpWithId('1', isNavigable: (_) => false), isNull);
      expect(tapped, isEmpty);

      expect(await pumpWithId('1', isNavigable: (_) => true), isNotNull);
      expect(await pumpWithId('2'), isNotNull);
      expect(tapped, ['1', '2']);
    });
  });
}
