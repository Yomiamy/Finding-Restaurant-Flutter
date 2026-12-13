import 'package:flutter_restaruant/domain/entities/entities_barrel.dart';
import 'package:flutter_restaruant/flow/main/bloc/bloc_barrel.dart';
import 'package:flutter_restaruant/flow/main/view/view_barrel.dart';
import 'package:flutter_test/flutter_test.dart';

/// 主頁「有沒有餐廳內容」的判斷，決定底部橫幅要不要出現。
///
/// tracker 由 bloc 的每一次狀態轉換呼叫 [MainContentTracker.update]，
/// [MainContentTracker.hasContent] 只讀取、不改變 tracker。
void main() {
  const restaurants = <RestaurantEntity>[
    RestaurantEntity(id: '1', name: 'Restaurant'),
  ];

  late MainContentTracker tracker;

  setUp(() => tracker = MainContentTracker());

  /// 依序套用每個狀態，回傳最後一個狀態下的判斷。
  bool applyAll(List<MainState> states) {
    states.forEach(tracker.update);
    return tracker.hasContent(states.last);
  }

  group('MainContentTracker', () {
    test('載入中（MainInitial、InProgress、ResetSuccess）沒有內容', () {
      expect(applyAll([const MainInitial()]), isFalse);
      expect(applyAll([const Success(summaryInfos: restaurants)]), isTrue);
      expect(applyAll([const InProgress()]), isFalse);
      expect(applyAll([const ResetSuccess()]), isFalse);
    });

    test('空列表沒有內容', () {
      expect(applyAll([const Success(summaryInfos: [])]), isFalse);
    });

    test('首次載入失敗（錯誤頁）沒有內容', () {
      expect(
        applyAll([
          const Success(summaryInfos: restaurants),
          const InProgress(),
          const Failure(),
        ]),
        isFalse,
      );
    });

    test('有列表時有內容，載入更多中也有', () {
      expect(applyAll([const Success(summaryInfos: restaurants)]), isTrue);
      expect(
        applyAll([const LoadMoreInProgress(summaryInfos: restaurants)]),
        isTrue,
      );
      expect(applyAll([LoadMoreSuccess(summaryInfos: restaurants)]), isTrue);
    });

    test('載入更多失敗時保留原列表，仍有內容；同一個失敗狀態重複套用結果不變', () {
      const failure = Failure();
      expect(
        applyAll([
          const Success(summaryInfos: restaurants),
          const LoadMoreInProgress(summaryInfos: restaurants),
          failure,
        ]),
        isTrue,
      );

      tracker.update(failure);

      expect(tracker.hasContent(failure), isTrue);
      expect(tracker.summaryInfos, restaurants);
    });

    test('其他狀態（例如 ToggleFavorSuccess）沿用原列表', () {
      expect(
        applyAll([
          const Success(summaryInfos: restaurants),
          const ToggleFavorSuccess(),
        ]),
        isTrue,
      );
    });

    test('載入更多失敗後，重新搜尋的 InProgress 與同一個 Failure 都套用時顯示錯誤頁', () {
      // MainBloc 的失敗一律發 const Failure()，兩次失敗是同一個物件。
      expect(
        applyAll([
          const Success(summaryInfos: restaurants),
          const LoadMoreInProgress(summaryInfos: restaurants),
          const Failure(),
          const InProgress(),
          const Failure(),
        ]),
        isFalse,
      );
      expect(tracker.summaryInfos, isEmpty);
    });

    test('hasContent 只讀取，不會改變 tracker', () {
      expect(
        tracker.hasContent(const Success(summaryInfos: restaurants)),
        isFalse,
      );
      expect(tracker.summaryInfos, isEmpty);
    });
  });
}
