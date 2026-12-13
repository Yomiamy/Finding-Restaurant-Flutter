import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/di_barrel.dart';
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../bloc/bloc_barrel.dart';
import 'main_content_tracker.dart';

/// 主頁底部的廣告位。
///
/// 畫面有餐廳列表或地圖時顯示 [BannerAD]；載入中、錯誤頁、空列表時
/// 不建立廣告，只保留同樣 50dp 高的空白，內容出現時版面不會跳動。
class MainBannerSlot extends StatelessWidget {
  static const Key placeholderKey = Key('main_banner_placeholder');

  final MainContentTracker contentTracker;

  const MainBannerSlot({super.key, required this.contentTracker});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: BlocBuilder<MainBloc, MainState>(
        builder: (context, state) => contentTracker.hasContent(state)
            ? BannerAD(adState: getIt<BannerADState>())
            : const SizedBox(key: placeholderKey, height: ThemeSize.space50),
      ),
    );
  }
}
