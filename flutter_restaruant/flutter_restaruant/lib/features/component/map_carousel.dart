import 'package:flutter/widgets.dart';

import 'master_detail_layout.dart';

/// 地圖底部卡片列在 compact／medium 的比例（原本的設計值）。
const double kMapCarouselCompactFraction = 0.85;

/// 地圖底部卡片列的 `viewportFraction`。
///
/// 非 expanded 維持 [kMapCarouselCompactFraction]。expanded 時卡片目標寬度取
/// [MasterDetailLayout.masterWidth]（手機卡片已驗證過的寬度），
/// 並夾在可見 2～3 張之間（≥ 1/3），避免超寬視窗擠進太多張。
double mapCarouselFraction({required bool expanded, required double width}) {
  if (!expanded || width <= 0) return kMapCarouselCompactFraction;
  return (MasterDetailLayout.masterWidth / width).clamp(
    1 / 3,
    kMapCarouselCompactFraction,
  );
}

/// `viewportFraction` 建立後不可變：比例改變時換新 controller，舊的等 PageView
/// 換手後的下一幀才釋放。比例不變時原樣回傳。
///
/// 不傳 `initialPage`：已掛載的 PageView 會把 position 移交給新 controller，
/// `PageController.attach` 依新比例保住目前頁；`initialPage` 只會在之後重新掛載時
/// 生效，反而停到過期的頁。
PageController adaptMapCarouselController(
  PageController current, {
  required double fraction,
}) {
  if (current.viewportFraction == fraction) return current;
  WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
  return PageController(viewportFraction: fraction);
}
