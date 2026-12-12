import '../bloc/bloc_barrel.dart';

/// 依 [MainState] 判斷主頁目前是否顯示餐廳內容（列表或地圖）。
///
/// 用來決定底部橫幅要不要出現：AdMob 不允許在沒有發布商內容的畫面
/// （載入中、錯誤頁、空列表）放送廣告。判斷規則與
/// [MainPageContentWidget] 的畫面分支一致：
/// - 載入中（[MainInitial]、[InProgress]、[ResetSuccess]）：沒有內容。
/// - [Success]／[LoadMoreSuccess]／[LoadMoreInProgress]：列表非空才有內容。
/// - [Failure]：載入更多時失敗會保留原列表；其他失敗顯示錯誤頁，沒有內容。
/// - 其他狀態（例如 [ToggleFavorSuccess]）：畫面沿用原列表，判斷不變。
class MainContentPresence {
  bool _hasContent = false;
  bool _wasLoadingMore = false;
  MainState? _lastState;

  /// 目前是否有內容。
  bool get hasContent => _hasContent;

  /// 依新狀態更新並回傳是否有內容；同一個狀態重複傳入時結果不變。
  bool update(MainState state) {
    if (identical(state, _lastState)) return _hasContent;
    _lastState = state;

    if (state is Success) {
      _wasLoadingMore = false;
      _hasContent = state.summaryInfos.isNotEmpty;
    } else if (state is LoadMoreSuccess) {
      _wasLoadingMore = false;
      _hasContent = state.summaryInfos.isNotEmpty;
    } else if (state is LoadMoreInProgress) {
      _wasLoadingMore = true;
      _hasContent = state.summaryInfos.isNotEmpty;
    } else if (state is InProgress ||
        state is MainInitial ||
        state is ResetSuccess) {
      _wasLoadingMore = false;
      _hasContent = false;
    } else if (state is Failure) {
      if (!_wasLoadingMore) _hasContent = false;
      _wasLoadingMore = false;
    }
    return _hasContent;
  }
}
