import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/di/di_barrel.dart';
import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../announcement/announcement_barrel.dart';
import '../bloc/bloc_barrel.dart';
import 'main_content_tracker.dart';

/// 主頁底部的廣告位。
///
/// 畫面有餐廳列表或地圖時顯示 [BannerAD]；載入中、錯誤頁、空列表時
/// 不建立廣告，只保留同樣 50dp 高的空白，內容出現時版面不會跳動。
/// 公告或阻擋顯示期間同樣移除廣告，不在遮罩後面放送。
class MainBannerSlot extends StatefulWidget {
  static const Key placeholderKey = Key('main_banner_placeholder');

  /// 與內容區共用的內容追蹤。
  ///
  /// 只在 [State.initState] 時讀取，之後換成別的實例不會生效，
  /// 父層要整個生命週期都傳同一個（例如放在 State 欄位）。
  final MainContentTracker contentTracker;

  const MainBannerSlot({super.key, required this.contentTracker});

  @override
  State<MainBannerSlot> createState() => _MainBannerSlotState();
}

class _MainBannerSlotState extends State<MainBannerSlot> {
  @override
  void initState() {
    super.initState();
    widget.contentTracker.update(BlocProvider.of<MainBloc>(context).state);
  }

  @override
  Widget build(BuildContext context) {
    // 可為 null：測試單獨掛載廣告位時祖先沒有這個 bloc，視為沒有公告。
    final isAnnouncing = context.select<AnnouncementBloc?, bool>(
      (bloc) => bloc?.state is AnnouncementVisible,
    );
    return SafeArea(
      top: false,
      child: BlocConsumer<MainBloc, MainState>(
        listener: (context, state) => widget.contentTracker.update(state),
        builder: (context, state) =>
            !isAnnouncing && widget.contentTracker.hasContent(state)
            ? BannerAD(adState: getIt<BannerADState>())
            : const SizedBox(
                key: MainBannerSlot.placeholderKey,
                height: ThemeSize.space50,
              ),
      ),
    );
  }
}
