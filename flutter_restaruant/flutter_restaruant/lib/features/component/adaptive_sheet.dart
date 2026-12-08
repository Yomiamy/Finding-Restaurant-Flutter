import 'package:flutter/material.dart';

import '../foundation/extension/extension_barrel.dart';

/// expanded 置中 Dialog 的寬度上限（與 M3 BottomSheet 預設上限一致）。
const double kAdaptiveDialogMaxWidth = 640;

/// 依「開啟當下」的視窗寬度呈現面板：expanded 為置中 [Dialog]，其餘維持 BottomSheet。
///
/// compact／medium 分支與原本的 `showModalBottomSheet(isScrollControlled: true, ...)`
/// 逐參數相同（AC-1）。開啟後不隨視窗縮放切換形式（AC-11）；sheet 內部以 [isInDialog]
/// 判斷自己所在的 route。
Future<T?> showAdaptiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool useSafeArea = false,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  if (!context.isExpandedWidth) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: useSafeArea,
      backgroundColor: backgroundColor,
      shape: shape,
      builder: builder,
    );
  }
  return showDialog<T>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: backgroundColor,
      // 不傳 shape：sheet 的上緣圓角只屬於 BottomSheet，Dialog 用 M3 預設的四角 28 圓角（AC-11）。
      // antiAlias 把 sheet 內容自帶的上緣圓角容器一起裁成四角圓角。
      clipBehavior: Clip.antiAlias,
      // Dialog 給子樹鬆約束，只設 maxWidth 會縮到內容寬，所以固定寬度。
      // expanded 最窄 840，扣掉 inset 80 仍有 760，不會被截。
      constraints: const BoxConstraints.tightFor(
        width: kAdaptiveDialogMaxWidth,
      ),
      child: builder(dialogContext),
    ),
  );
}

/// 判斷面板當下是否以 [Dialog] 呈現。
extension AdaptiveSheetContext on BuildContext {
  // shortcut: 依賴 showDialog 產生 DialogRoute；啟用 windowing 時需改用 InheritedWidget 標記
  /// 所在 modal 是否以 Dialog 呈現（由 [showAdaptiveSheet] 開啟時決定，之後不變）。
  bool get isInDialog => ModalRoute.of(this) is DialogRoute;
}
