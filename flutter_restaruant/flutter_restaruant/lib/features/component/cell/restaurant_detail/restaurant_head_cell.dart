import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../domain/entities/entities_barrel.dart';
import '../../../../gen/assets.gen.dart';
import '../../../foundation/style/style_barrel.dart';
import '../../../../flow/restaurant/bloc/bloc_barrel.dart';
import '../../../../flow/signinup/view/view_barrel.dart';
import '../../../manager/manager_barrel.dart';

class RestaurantHeadCell extends StatelessWidget {
  static const int headImageH = 220;

  final String _imageUrl;
  final RestaurantEntity _summaryInfo;
  const RestaurantHeadCell({
    super.key = const Key('RestaurantHeadCell'),
    required String imageUrl,
    required RestaurantEntity summaryInfo,
  }) : _imageUrl = imageUrl,
       _summaryInfo = summaryInfo;

  @override
  Widget build(BuildContext context) {
    final bloc = BlocProvider.of<RestaurantDetailBloc>(context);

    return Stack(
      children: <Widget>[
        LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            return FadeInImage.assetNetwork(
              placeholder: Assets.images.empty.path,
              // FadeInImage 的 width/height 不會傳給 errorBuilder 回傳的 widget，
              // 未約束時會以原圖尺寸撐開外層 Stack，把收藏按鈕推出畫面。
              imageErrorBuilder: (context, error, trace) =>
                  Assets.images.empty.image(
                    width: width,
                    height: RestaurantHeadCell.headImageH.toDouble(),
                    fit: BoxFit.cover,
                  ),
              image: _imageUrl,
              imageCacheHeight: RestaurantHeadCell.headImageH,
              imageCacheWidth: width.toInt(),
              placeholderCacheHeight: RestaurantHeadCell.headImageH,
              placeholderCacheWidth: width.toInt(),
              fit: BoxFit.cover,
              width: width,
              height: RestaurantHeadCell.headImageH.toDouble(),
            );
          },
        ),
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(
              top: ThemeSize.space12,
              right: ThemeSize.space12,
            ),
            child: Material(
              color: ThemeColor.color00000000,
              child: InkWell(
                borderRadius: BorderRadius.circular(ThemeSize.space20),
                onTap: () {
                  if (SignInManager().isGuest) {
                    // ignore: unawaited_futures
                    Navigator.of(context).pushNamed(SignInPage.routeName);
                    return;
                  }
                  bloc.add(ToggleFavor(summaryInfo: _summaryInfo));
                },
                child: CircleAvatar(
                  backgroundColor: ThemeColor.colorffffff.withValues(
                    alpha: 0.9,
                  ),
                  radius: ThemeSize.space20,
                  child: Icon(
                    _summaryInfo.favor ? Icons.favorite : Icons.favorite_border,
                    color: _summaryInfo.favor
                        ? ThemeColor.colorf44336
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    size: ThemeSize.size24,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
