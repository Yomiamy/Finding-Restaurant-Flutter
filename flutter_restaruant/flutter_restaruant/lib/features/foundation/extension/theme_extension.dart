import 'package:flutter/material.dart';

/// 以 [BuildContext] 存取 Material 主題的語法糖。
///
/// 與 `Theme.of(context)` 完全等價，只省去重複前綴。查找的 [Theme] 祖先
/// 由呼叫端的 `context` 決定；builder 內請用該 builder 自己的 context。
extension ThemeContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colorScheme => theme.colorScheme;

  TextTheme get textTheme => theme.textTheme;
}
