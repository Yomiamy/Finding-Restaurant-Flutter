import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

/// 主頁底部橫幅的顯示判斷：AdMob 不允許在無內容畫面（載入中、錯誤、空列表）放廣告。
void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  group('MainContentPresence', () {
    test('初始與載入中狀態沒有內容', () {
      final presence = MainContentPresence();

      expect(presence.hasContent, isFalse);
      expect(presence.update(const MainInitial()), isFalse);
      expect(presence.update(const InProgress()), isFalse);
      expect(presence.update(const ResetSuccess()), isFalse);
    });

    test('Success 列表非空才有內容，空列表沒有內容', () {
      final presence = MainContentPresence();

      expect(presence.update(const Success(summaryInfos: restaurants)), isTrue);
      expect(
        presence.update(const Success(summaryInfos: <RestaurantEntity>[])),
        isFalse,
      );
    });

    test('LoadMoreInProgress／LoadMoreSuccess 保留列表時有內容', () {
      final presence = MainContentPresence();

      expect(
        presence.update(const LoadMoreInProgress(summaryInfos: restaurants)),
        isTrue,
      );
      expect(
        presence.update(LoadMoreSuccess(summaryInfos: restaurants)),
        isTrue,
      );
    });

    test('一般載入失敗顯示錯誤頁，沒有內容', () {
      final presence = MainContentPresence();

      presence.update(const Success(summaryInfos: restaurants));
      presence.update(const InProgress());
      expect(presence.update(const Failure()), isFalse);
    });

    test('有列表時（例如切換收藏）失敗也顯示錯誤頁，沒有內容', () {
      final presence = MainContentPresence();

      presence.update(const Success(summaryInfos: restaurants));
      expect(presence.update(const Failure()), isFalse);
    });

    test('載入更多失敗時保留原列表，仍有內容', () {
      final presence = MainContentPresence();

      presence.update(const LoadMoreInProgress(summaryInfos: restaurants));
      expect(presence.update(const Failure()), isTrue);
    });

    test('其他狀態（ToggleFavorSuccess）沿用原判斷', () {
      final presence = MainContentPresence();

      presence.update(const Success(summaryInfos: restaurants));
      expect(presence.update(const ToggleFavorSuccess()), isTrue);

      presence.update(const InProgress());
      expect(presence.update(const ToggleFavorSuccess()), isFalse);
    });

    test('同一個狀態重複傳入（例如頁面重建）結果不變', () {
      final presence = MainContentPresence();
      const failure = Failure();

      presence.update(const LoadMoreInProgress(summaryInfos: restaurants));
      expect(presence.update(failure), isTrue);
      expect(presence.update(failure), isTrue);
    });
  });
}
