import '../../../domain/entities/entities_barrel.dart';
import '../bloc/bloc_barrel.dart';

/// 依 [MainState] 追蹤主頁目前的餐廳清單，並回答畫面上有沒有餐廳內容。
///
/// [MainPageContentWidget] 與 [MainBannerSlot] 共用同一個實例，
/// 兩者對「現在有沒有內容」的判斷因此一定相同：底部橫幅不會出現在
/// 載入中、錯誤頁或空列表上（AdMob「無內容畫面」政策）。
///
/// 由 bloc 的每一次狀態轉換呼叫 [update]（`BlocConsumer`／`BlocListener`
/// 的 listener，不受重繪合併影響），畫面 build 時只用 [summaryInfos] 與
/// [hasContent] 讀取。同一個狀態連續傳入只套用一次，所以兩個共用者的
/// listener 都呼叫 [update] 也不會重複套用。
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
  ///
  /// 每一次狀態轉換都要呼叫，包含 [InProgress] 等中間狀態。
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

  /// 目前狀態為 [state] 時，畫面是否顯示餐廳列表或地圖；只讀取，不更新。
  bool hasContent(MainState state) =>
      !isLoading(state) && _summaryInfos.isNotEmpty;
}
