import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import '../../../features/component/component_barrel.dart';
import '../../../app/di/di_barrel.dart';
import '../../../domain/domain_barrel.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/manager/manager_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';
import '../../../models/model_barrel.dart';
import '../../announcement/announcement_barrel.dart';
import '../../autocomplete/autocomplete_barrel.dart';
import '../../favor/view/view_barrel.dart';
import '../../filter/view/view_barrel.dart';
import '../../food_maps/food_maps_barrel.dart';
import '../../notes/view/view_barrel.dart';
import '../../restaurant/view/view_barrel.dart';
import '../../settings/view/view_barrel.dart';
import '../../signinup/view/view_barrel.dart';
import '../bloc/bloc_barrel.dart';
import '../../ai_foodie/ai_foodie_barrel.dart';
import 'drawer_widget.dart';
import 'main_banner_slot.dart';
import 'main_content_tracker.dart';
import 'main_nav_rail.dart';
import 'main_page_content_widget.dart';

class MainPage extends StatefulWidget {
  static const routeName = '/MainPage';

  const MainPage({Key key = const Key('MainPage')}) : super(key: key);

  @override
  MainPageState createState() => MainPageState();
}

class MainPageState extends State<MainPage> implements AppOpenADEvent {
  FilterConfigs _configs = FilterConfigs();
  bool _isListMode = true;
  bool _isSearchOpen = false;
  RestaurantEntity? _selectedRestaurant;
  RestaurantEntity? _selectedListSource;
  final Logger _logger = Logger();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late MainBloc _mainBloc;
  final MainContentTracker _contentTracker = MainContentTracker();

  MainPageState();

  @override
  void initState() {
    super.initState();

    _mainBloc = BlocProvider.of<MainBloc>(context);

    if (platformCapabilities().pushNotifications) {
      _mainBloc.add(const NotificationSetup());
    }
    _mainBloc.add(
      FetchSearchInfo(
        price: _configs.price,
        openAt: _configs.openAtInSec,
        sortBy: _configs.sortBy,
        categories: _configs.categories,
        radius: _configs.radius,
        openNow: _configs.openNow,
      ),
    );

    handleNotificationData();
    // 主頁重建（點推播、重新登入）時公告可能已在顯示中。排在推播換頁之後，
    // 公告才會在詳情頁之上。
    context.runAfterFrame(_showAnnouncement);
  }

  @override
  void didUpdateWidget(covariant MainPage oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<AnnouncementBloc, AnnouncementState>(
        listenWhen: (previous, current) =>
            previous is AnnouncementHidden && current is AnnouncementVisible,
        listener: (_, __) => _showAnnouncement(),
        child: _buildPage(context),
      );

  /// 顯示公告，直到 bloc 不再需要它。
  ///
  /// 對話框可能被其他流程的 pop 或換頁關掉，此時重開；本頁已被移除則交給新的主頁。
  Future<void> _showAnnouncement() async {
    final bloc = context.read<AnnouncementBloc>();
    while (mounted &&
        (ModalRoute.of(context)?.isActive ?? false) &&
        bloc.state is AnnouncementVisible) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        // 安全區由 AnnouncementView 處理。
        useSafeArea: false,
        builder: (_) => const AnnouncementDialog(),
      );
    }
  }

  Widget _buildPage(BuildContext context) {
    final isExpanded = context.isExpandedWidth;
    final isMasterDetail = isExpanded && _isListMode;
    final selected = _selectedRestaurant;
    final scaffold = Scaffold(
      key: _scaffoldKey,
      drawer: isExpanded
          ? null
          : DrawerWidget(
              isListMode: _isListMode,
              onFilterRules: _openFilterPage,
              onToggleViewMode: _toggleViewMode,
              onMapMyLoc: () => _mainBloc.add(const Reset()),
              onFavorites: _navigateToFavorites,
              onFoodMaps: _navigateToFoodMaps,
              onNotesFeed: _navigateToNotesFeed,
              onSettings: _navigateToSettings,
            ),
      appBar: _buildAppBar(context),
      body: MainPageContentWidget(
        filterConfigs: _configs,
        isListMode: _isListMode,
        contentTracker: _contentTracker,
        onSelectRestaurant: isMasterDetail ? _selectRestaurant : null,
      ),
      bottomNavigationBar: platformCapabilities().ads
          ? MainBannerSlot(contentTracker: _contentTracker)
          : null,
    );
    if (!isExpanded) return scaffold;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MainNavRail(
          items: mainNavItems(
            isListMode: _isListMode,
            onFilterRules: _openFilterPage,
            onToggleViewMode: _toggleViewMode,
            onMapMyLoc: () => _mainBloc.add(const Reset()),
            onFavorites: _navigateToFavorites,
            onFoodMaps: _navigateToFoodMaps,
            onNotesFeed: _navigateToNotesFeed,
            onSettings: _navigateToSettings,
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: isMasterDetail
              ? MasterDetailLayout(
                  master: scaffold,
                  detail: selected == null
                      ? null
                      : RestaurantDetailPage.embedded(
                          summaryInfo: selected,
                          onFavorChanged: _onEmbeddedFavorChanged,
                        ),
                )
              : scaffold,
        ),
      ],
    );
  }

  void _selectRestaurant(RestaurantEntity restaurant) {
    if (_selectedRestaurant?.id != null &&
        _selectedRestaurant?.id == restaurant.id &&
        identical(_selectedListSource, restaurant)) {
      return;
    }
    setState(() {
      _selectedListSource = restaurant;
      _selectedRestaurant = restaurant;
    });
  }

  void _onEmbeddedFavorChanged(RestaurantEntity updated) {
    setState(() => _selectedRestaurant = updated);
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      title: Text(
        S.current.main_page_title,
        style: const TextStyle(
          color: ThemeColor.colorffffff,
          fontSize: ThemeFontSize.fontSize24,
        ),
      ),
      backgroundColor: ThemeColor.colord84a20,
      leading: context.isExpandedWidth
          ? null
          : IconButton(
              padding: EdgeInsets.zero,
              onPressed: _openDrawer,
              icon: const Icon(Icons.menu, color: ThemeColor.colorffffff),
            ),
      actions: [
        IconButton(
          key: const Key('main_page_search_button'),
          icon: const Icon(Icons.search, color: ThemeColor.colorffffff),
          tooltip: S.current.autocomplete_search_hint,
          onPressed: _openSearch,
        ),
        IconButton(
          key: const Key('ai_foodie_button'),
          icon: const Icon(Icons.auto_awesome, color: ThemeColor.colorffffff),
          tooltip: S.current.ai_foodie_assistant_tooltip,
          onPressed: () => AiFoodieSheet.show(
            context,
            candidateRestaurants: _contentTracker.summaryInfos,
          ),
        ),
      ],
    );
  }

  void _toggleViewMode() {
    if (!mounted) return;
    setState(() {
      _isListMode = !_isListMode;
    });
    _mainBloc.add(const Reset());
  }

  void _navigateToFavorites() {
    if (!mounted) return;
    Navigator.of(context).pushNamed(FavorPage.routeName);
  }

  void _navigateToFoodMaps() {
    if (!mounted) return;
    final signInManager = SignInManager();
    final isUnauthenticated =
        signInManager.isGuest ||
        (signInManager.accountDto?.uid?.trim().isEmpty ?? true);
    if (isUnauthenticated) {
      Navigator.of(context).pushNamed(SignInPage.routeName);
      return;
    }
    Navigator.of(context).pushNamed(FoodMapsPage.routeName);
  }

  void _navigateToNotesFeed() {
    if (!mounted) return;
    Navigator.of(context).pushNamed(NotesFeedPage.routeName);
  }

  void _navigateToSettings() {
    if (!mounted) return;
    Navigator.of(context).pushNamed(SettingsPage.routeName);
  }

  Future<void> _openSearch() async {
    if (_isSearchOpen) return;
    _isSearchOpen = true;

    AutocompleteBloc? autocompleteBloc;
    try {
      double? latitude;
      double? longitude;
      try {
        final position = await Utils.getCurrentPosition().timeout(
          const Duration(seconds: 2),
        );
        latitude = position.latitude;
        longitude = position.longitude;
      } catch (e, st) {
        _logger.w(
          'Location unavailable for autocomplete; proceeding without coordinates',
          error: e,
          stackTrace: st,
        );
      }

      if (!mounted) return;
      // 等定位時可能已跳出公告，不可讓搜尋頁蓋住它。
      if (context.read<AnnouncementBloc>().state is AnnouncementVisible) return;

      autocompleteBloc = AutocompleteBloc(
        repository: getIt<YelpAutocompleteRepository>(),
      );

      final selectedKeyword = await showSearch<String?>(
        context: context,
        delegate: RestaurantSearchDelegate(
          bloc: autocompleteBloc,
          latitude: latitude,
          longitude: longitude,
        ),
      );

      if (selectedKeyword != null &&
          selectedKeyword.trim().isNotEmpty &&
          mounted) {
        _mainBloc.add(
          FilterListByKeyword(
            keyword: selectedKeyword.trim(),
            sortByStr: _configs.sortBy,
            price: _configs.price,
            openAt: _configs.openAtInSec,
          ),
        );
      }
    } finally {
      _isSearchOpen = false;
      await autocompleteBloc?.close();
    }
  }

  Future<void> _openFilterPage() async {
    Tuple2<FilterConfigs, dynamic> arguments = Tuple2<FilterConfigs, dynamic>(
      _configs,
      null,
    );
    Tuple2<FilterConfigs, dynamic>? result =
        (await Navigator.of(
              context,
            ).pushNamed(FilterPage.routeName, arguments: arguments))
            as Tuple2<FilterConfigs, dynamic>?;

    if (result == null || !mounted) {
      return;
    }

    setState(() {
      _configs = result.item1;
    });
    _mainBloc.add(const Reset());
  }

  void _openDrawer() {
    final scaffoldState = _scaffoldKey.currentState;

    if (scaffoldState != null) {
      scaffoldState.openDrawer();
    }
  }

  /// --- FCM notification
  void handleNotificationData() {
    context.runAfterFrame(() {
      // Waiting building is finish and run.
      final args =
          ModalRoute.of(context)?.settings.arguments
              as Tuple2<RestaurantEntity, dynamic>?;
      RestaurantEntity? summaryInfoFromNotification = args?.item1;

      if (summaryInfoFromNotification == null) {
        return;
      }

      Tuple2 arguments = Tuple2<RestaurantEntity, dynamic>(
        summaryInfoFromNotification,
        null,
      );
      // Avoid duplicate push, use pushNamedAndRemoveUntil instead of push
      Navigator.of(context).pushNamedAndRemoveUntil(
        RestaurantDetailPage.routeName,
        ModalRoute.withName(MainPage.routeName),
        arguments: arguments,
      );
    });
  }

  void updateState(VoidCallback fn) {
    setState(fn);
  }

  /// [AppOpenADEvent]
  @override
  void onAdDismissed() {}

  @override
  void onAdFailedToShow() {}
}
