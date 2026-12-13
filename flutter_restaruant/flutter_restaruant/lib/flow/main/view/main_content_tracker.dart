import '../../../domain/entities/entities_barrel.dart';
import '../bloc/bloc_barrel.dart';

/// 依 [MainState] 追蹤主頁目前的餐廳清單，並回答畫面上有沒有餐廳內容。
///
/// [MainPageContentWidget] 與 [MainBannerSlot] 共用同一個實例，
/// 兩者對「現在有沒有內容」的判斷因此一定相同：底部橫幅不會出現在
/// 載入中、錯誤頁或空列表上（AdMob「無內容畫面」政策）。
///
/// 同一個狀態只套用一次：重繪時再傳入同一個狀態，清單不會改變。
class MainContentTracker {
  List<RestaurantEntity> _summaryInfos = const [];
  bool _wasLoadingMore = false;
  MainState? _lastState;

  /// 目前要顯示的餐廳清單。
  List<RestaurantEntity> get summaryInfos => _summaryInfos;

  /// [state] 是否為顯示載入骨架的狀態。
  static bool isLoading(MainState state) =>
      state is InProgress || state is MainInitial || state is ResetSuccess;

  /// 依新狀態更新清單；與上一次傳入的是同一個狀態時不做任何事。
  void update(MainState state) {
    if (identical(state, _lastState)) return;
    _lastState = state;

    if (state is Success) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = false;
    } else if (state is LoadMoreSuccess) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = false;
    } else if (state is LoadMoreInProgress) {
      _summaryInfos = state.summaryInfos;
      _wasLoadingMore = true;
    } else if (state is InProgress) {
      _wasLoadingMore = false;
    } else if (state is Failure) {
      if (!_wasLoadingMore) {
        _summaryInfos = const [];
      }
      _wasLoadingMore = false;
    }
  }

  /// 套用 [state] 後，畫面是否顯示餐廳列表或地圖。
  bool hasContent(MainState state) {
    update(state);
    return !isLoading(state) && _summaryInfos.isNotEmpty;
  }
}
