import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

/// 主頁「有沒有餐廳內容」的判斷，決定底部橫幅要不要出現。
void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  late MainContentTracker tracker;

  setUp(() => tracker = MainContentTracker());

  group('MainContentTracker.hasContent', () {
    test('載入中（MainInitial、InProgress、ResetSuccess）沒有內容', () {
      expect(tracker.hasContent(const MainInitial()), isFalse);
      expect(
        tracker.hasContent(const Success(summaryInfos: restaurants)),
        isTrue,
      );
      expect(tracker.hasContent(const InProgress()), isFalse);
      expect(tracker.hasContent(const ResetSuccess()), isFalse);
    });

    test('空列表沒有內容', () {
      expect(tracker.hasContent(const Success(summaryInfos: [])), isFalse);
    });

    test('首次載入失敗（錯誤頁）沒有內容', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));
      tracker.hasContent(const InProgress());

      expect(tracker.hasContent(const Failure()), isFalse);
    });

    test('有列表時有內容，載入更多中也有', () {
      expect(
        tracker.hasContent(const Success(summaryInfos: restaurants)),
        isTrue,
      );
      expect(
        tracker.hasContent(const LoadMoreInProgress(summaryInfos: restaurants)),
        isTrue,
      );
      expect(
        tracker.hasContent(LoadMoreSuccess(summaryInfos: restaurants)),
        isTrue,
      );
    });

    test('載入更多失敗時保留原列表，仍有內容；同一個失敗狀態重複判斷結果不變', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));
      tracker.hasContent(const LoadMoreInProgress(summaryInfos: restaurants));

      const failure = Failure();
      expect(tracker.hasContent(failure), isTrue);
      expect(tracker.hasContent(failure), isTrue);
      expect(tracker.summaryInfos, restaurants);
    });

    test('其他狀態（例如 ToggleFavorSuccess）沿用原列表', () {
      tracker.hasContent(const Success(summaryInfos: restaurants));

      expect(tracker.hasContent(const ToggleFavorSuccess()), isTrue);
    });
  });
}
