import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/domain/repositories/repositories_barrel.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_detail_skeleton.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_head_cell.dart';
import 'package:flutter_restaruant/features/component/cell/restaurant_detail/restaurant_image_cell.dart';
import 'package:flutter_restaruant/features/component/skeleton.dart';
import 'package:flutter_restaruant/features/foundation/style/style_barrel.dart';
import 'package:flutter_restaruant/flow/restaurant/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/generated/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/window_size.dart';

class _MockRestaurantDetailRepository extends Mock
    implements RestaurantDetailRepository {}

void main() {
  const sampleRestaurant = RestaurantEntity(
    id: 'rest_1',
    name: 'Test Restaurant',
    favor: false,
  );
  const samplePhotos = [
    'https://example.com/1.jpg',
    'https://example.com/2.jpg',
  ];

  late _MockRestaurantDetailRepository mockRepo;
  late RestaurantDetailBloc bloc;

  setUp(() {
    mockRepo = _MockRestaurantDetailRepository();
    bloc = RestaurantDetailBloc(repository: mockRepo);
  });

  tearDown(() => bloc.close());

  Widget buildApp(Widget child) => MaterialApp(
    theme: AppThemeData.materialLight,
    localizationsDelegates: const [S.delegate],
    home: BlocProvider<RestaurantDetailBloc>.value(
      value: bloc,
      child: Scaffold(body: child),
    ),
  );

  group('compact 寬度等值驗證（AC-1、R-6）', () {
    for (final width in const [360.0, 390.0, 430.0]) {
      testWidgets('視窗寬度 ${width.toInt()} 下三個元件尺寸與視窗寬度公式等值', (tester) async {
        setWindowSize(tester, Size(width, 844));

        // 1. RestaurantHeadCell
        await tester.pumpWidget(
          buildApp(
            const RestaurantHeadCell(
              imageUrl: 'https://example.com/head.jpg',
              summaryInfo: sampleRestaurant,
            ),
          ),
        );
        final headImage = tester.widget<FadeInImage>(find.byType(FadeInImage));
        expect(headImage.width, width);
        expect((headImage.image as ResizeImage).width, width.toInt());
        expect(tester.takeException(), isNull);

        // 2. RestaurantImageCell
        await tester.pumpWidget(
          buildApp(const RestaurantImageCell(photos: samplePhotos)),
        );
        final photoImage = tester.widget<FadeInImage>(
          find.byType(FadeInImage).first,
        );
        expect(photoImage.width, closeTo(width / 3.2, 0.001));
        expect(photoImage.height, closeTo(width / 3.2, 0.001));
        expect((photoImage.image as ResizeImage).width, width.toInt());
        expect(tester.takeException(), isNull);

        // 3. RestaurantDetailSkeleton
        await tester.pumpWidget(buildApp(const RestaurantDetailSkeleton()));
        final skeletons = tester
            .widgetList<Skeleton>(find.byType(Skeleton))
            .toList();
        expect(skeletons.first.width, width);
        final photoSkeletons = skeletons
            .where(
              (s) =>
                  s.width == s.height &&
                  s.width != ThemeSize.size140 &&
                  s.width != ThemeSize.size64,
            )
            .toList();
        expect(photoSkeletons, isNotEmpty);
        expect(photoSkeletons.first.width, closeTo(width / 3.2, 0.001));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('容器寬度量測驗證（AC-4：1440 視窗內置於 480 容器）', () {
    const windowSize = Size(1440, 900);
    const containerWidth = 480.0;
    const expectedThumbSize = containerWidth / 3.2; // 150.0

    testWidgets('RestaurantHeadCell 依容器寬 480 設定寬度與 cacheWidth', (tester) async {
      setWindowSize(tester, windowSize);
      await tester.pumpWidget(
        buildApp(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: containerWidth,
              child: RestaurantHeadCell(
                imageUrl: 'https://example.com/head.jpg',
                summaryInfo: sampleRestaurant,
              ),
            ),
          ),
        ),
      );

      final headImage = tester.widget<FadeInImage>(find.byType(FadeInImage));
      expect(headImage.width, containerWidth);
      expect((headImage.image as ResizeImage).width, containerWidth.toInt());
      expect(
        (headImage.placeholder as ResizeImage).width,
        containerWidth.toInt(),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('RestaurantImageCell 依容器寬 480 計算縮圖邊長 150（非 450）', (
      tester,
    ) async {
      setWindowSize(tester, windowSize);
      await tester.pumpWidget(
        buildApp(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: containerWidth,
              child: RestaurantImageCell(photos: samplePhotos),
            ),
          ),
        ),
      );

      final firstThumb = tester.widget<FadeInImage>(
        find.byType(FadeInImage).first,
      );
      expect(firstThumb.width, closeTo(expectedThumbSize, 0.001));
      expect(firstThumb.height, closeTo(expectedThumbSize, 0.001));
      expect(firstThumb.width, isNot(closeTo(1440 / 3.2, 0.001)));
      expect((firstThumb.image as ResizeImage).width, containerWidth.toInt());
      expect(tester.takeException(), isNull);
    });

    testWidgets('RestaurantDetailSkeleton 依容器寬 480 計算頁首與縮圖骨架', (tester) async {
      setWindowSize(tester, windowSize);
      await tester.pumpWidget(
        buildApp(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: containerWidth,
              height: 900,
              child: RestaurantDetailSkeleton(),
            ),
          ),
        ),
      );

      final skeletons = tester
          .widgetList<Skeleton>(find.byType(Skeleton))
          .toList();
      expect(skeletons.first.width, containerWidth);
      final photoSkeletons = skeletons
          .where(
            (s) =>
                s.width == s.height &&
                s.width != ThemeSize.size140 &&
                s.width != ThemeSize.size64,
          )
          .toList();
      expect(photoSkeletons, isNotEmpty);
      expect(photoSkeletons.first.width, closeTo(expectedThumbSize, 0.001));
      expect(tester.takeException(), isNull);
    });
  });
}
