import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../features/component/component_barrel.dart';
import '../../../features/foundation/extension/extension_barrel.dart';
import '../../../domain/entities/entities_barrel.dart';
import '../../food_maps/food_maps_barrel.dart';
import '../../menu_vision/menu_vision_barrel.dart';
import '../../signinup/view/view_barrel.dart';
import '../../../features/foundation/style/style_barrel.dart';
import '../../../features/utils/utils_barrel.dart';
import '../../../generated/l10n.dart';
import '../../../features/manager/manager_barrel.dart';
import '../bloc/bloc_barrel.dart';

class RestaurantDetailPage extends StatefulWidget {
  static const routeName = '/RestaurantDetailPage';

  /// 建立插頁廣告；正式環境用預設值，測試時替換成假的廣告。
  final IntersitialAD Function() interstitialAdFactory;

  const RestaurantDetailPage({
    super.key,
    this.interstitialAdFactory = createInterstitialAd,
  });

  /// [interstitialAdFactory] 的預設值。
  static IntersitialAD createInterstitialAd() =>
      IntersitialAD(adState: InterstitialADState());

  @override
  State<StatefulWidget> createState() => RestaurantDetailPageState();
}

class RestaurantDetailPageState extends State<RestaurantDetailPage> {
  late RestaurantEntity _summaryInfo;
  late RestaurantDetailBloc _bloc;
  bool _isInit = false;
  bool _initialFavorState = false;

  /// 預載中的插頁廣告；只在離開已顯示詳情的頁面時顯示，見 [_onPopInvoked]。
  IntersitialAD? _interstitialAd;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final args =
          ModalRoute.of(context)!.settings.arguments
              as Tuple2<RestaurantEntity, dynamic>;
      _summaryInfo = args.item1;
      _initialFavorState = _summaryInfo.favor;
      _bloc.add(FetchDetailInfo(id: _summaryInfo.id!));
      _isInit = true;
    }
  }

  @override
  void initState() {
    super.initState();

    _bloc = BlocProvider.of<RestaurantDetailBloc>(context);

    // 插頁廣告（Android／iOS 皆有）：每進詳情頁 3 次預載一次，離開時才顯示。
    // 無廣告能力的平台不載入、也不消耗計數（&& 短路）。
    if (platformCapabilities().ads &&
        AdCounterManager().decrementAndCheckShouldShowAd()) {
      _interstitialAd = widget.interstitialAdFactory()..preload();
    }
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    super.dispose();
  }

  void _onAddToFoodMap() {
    final signInManager = SignInManager();
    final isUnauthenticated =
        signInManager.isGuest ||
        (signInManager.accountDto?.uid?.trim().isEmpty ?? true);
    if (isUnauthenticated) {
      Navigator.of(context).pushNamed(SignInPage.routeName);
      return;
    }

    var restaurant = _summaryInfo;
    final state = _bloc.state;
    if (state is Success) {
      final detail = state.detailInfo;
      restaurant = restaurant.copyWith(
        name: (restaurant.name?.trim().isNotEmpty ?? false)
            ? restaurant.name
            : detail.name,
        imageUrl: (restaurant.imageUrl?.trim().isNotEmpty ?? false)
            ? restaurant.imageUrl
            : detail.imageUrl,
        rating: restaurant.rating ?? detail.rating,
        reviewCount: restaurant.reviewCount ?? detail.reviewCount,
        price: restaurant.price ?? detail.price,
        phone: restaurant.phone ?? detail.phone,
        categories: (restaurant.categories?.isNotEmpty ?? false)
            ? restaurant.categories
            : detail.categories,
        location: restaurant.location ?? detail.location,
        coordinates: restaurant.coordinates ?? detail.coordinates,
      );
    }

    AddToFoodMapSheet.show(context, restaurant: restaurant);
  }

  /// 頁面已經離開（任何返回方式）且離開時顯示的是詳情內容，才顯示插頁廣告。
  ///
  /// 不攔截返回（canPop 保持 true），iOS 滑動返回手勢因此照常可用；
  /// 廣告蓋在返回後的上一頁上。載入中、錯誤頁離開，或廣告還沒載入好，都不顯示。
  void _onPopInvoked(bool didPop, Object? result) {
    if (!didPop || _bloc.state is! Success) return;
    _interstitialAd?.showIfReady();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      onPopInvokedWithResult: _onPopInvoked,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            padding: const EdgeInsets.all(ThemeSize.zero),
            onPressed: () {
              final needRefresh = _summaryInfo.favor != _initialFavorState;
              Navigator.of(context).pop(needRefresh);
            },
            icon: const Icon(Icons.arrow_back, color: ThemeColor.colorffffff),
          ),
          title: BlocBuilder<RestaurantDetailBloc, RestaurantDetailState>(
            bloc: _bloc,
            builder: (context, state) {
              if (state is Success) {
                return Text(
                  state.detailInfo.name ?? '',
                  style: const TextStyle(
                    color: ThemeColor.colorffffff,
                    fontSize: ThemeFontSize.fontSize22,
                  ),
                );
              } else {
                return const Text('');
              }
            },
          ),
          backgroundColor: ThemeColor.colord84a20,
          actions: [
            IconButton(
              key: const Key('add_to_food_map_action_button'),
              tooltip: S.current.food_maps_add_to_map_tooltip,
              icon: const Icon(
                Icons.add_location_alt_outlined,
                color: ThemeColor.colorffffff,
              ),
              onPressed: _onAddToFoodMap,
            ),
            IconButton(
              key: const Key('menu_vision_action_button'),
              tooltip: S.current.restaurant_detail_menu_vision_tooltip,
              icon: const Icon(
                Icons.document_scanner_outlined,
                color: ThemeColor.colorffffff,
              ),
              onPressed: () {
                MenuVisionSheet.show(
                  context,
                  restaurantTitle: _summaryInfo.name ?? '',
                );
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.only(bottom: ThemeSize.space10),
          child: BlocConsumer<RestaurantDetailBloc, RestaurantDetailState>(
            bloc: _bloc,
            listener: (context, state) {
              if (state is ToggleFavorFailure) {
                context.showAppSnackBar(S.current.favorite_store_toggle_failed);
              }
              if (state is ToggleFavorSuccess) {
                // Adopt the persisted entity so the heart icon and the
                // toast both read the same source of truth.
                setState(() => _summaryInfo = state.summaryInfo);

                String favorToggleMsg = state.summaryInfo.favor
                    ? S.current.favorite_store_add
                    : S.current.favorite_store_remove;

                context.showAppSnackBar(favorToggleMsg);
                // Re-fetch detail and build detail page
                _bloc.add(FetchDetailInfo(id: _summaryInfo.id!));
              }
            },
            builder: (context, state) {
              if (state is InProgress ||
                  state is ToggleFavorSuccess ||
                  state is ToggleFavorFailure) {
                return const RestaurantDetailSkeleton();
              } else if (state is Success) {
                final hours = state.detailInfo.hours;
                final businessTimeInfos = (hours != null && hours.isNotEmpty)
                    ? (hours.first.open ??
                          const <RestaurantBusinessTimeEntity>[])
                    : const <RestaurantBusinessTimeEntity>[];

                return ListView(
                  children: [
                    RestaurantHeadCell(
                      imageUrl: state.detailInfo.imageUrl ?? '',
                      summaryInfo: _summaryInfo,
                    ),
                    RestaurantInfoCell(
                      detailInfo: state.detailInfo,
                      staticMapUrl: state.staticMapUrl,
                    ),
                    RestaurantImageCell(photos: state.detailInfo.photos ?? []),
                    RestaurantBusinessHourCell(
                      businessTimeInfos: businessTimeInfos,
                    ),
                    ReviewSummaryCard(
                      detail: state.detailInfo,
                      reviews: state.reviewInfo.reviews ?? [],
                    ),
                    RestaurantCommentCell(
                      reviewInfos: state.reviewInfo.reviews ?? [],
                    ),
                  ],
                );
              } else if (state is Failure) {
                return EmptyDataWidget(
                  title: state.code.localizedMessage,
                  onRetry: () =>
                      _bloc.add(FetchDetailInfo(id: _summaryInfo.id!)),
                );
              } else {
                return EmptyDataWidget.withDefaults();
              }
            },
          ),
        ),
      ),
    );
  }
}
