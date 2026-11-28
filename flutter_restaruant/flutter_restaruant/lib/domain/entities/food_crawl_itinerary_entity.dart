import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:meta/meta.dart';

import 'entity_json_converters.dart';

part 'food_crawl_itinerary_entity.g.dart';

enum FoodCrawlTransitMode { walk, transit, drive }

@immutable
@JsonSerializable(
  checked: true,
  fieldRename: FieldRename.snake,
  includeIfNull: false,
)
class FoodCrawlTransitEntity extends Equatable {
  const FoodCrawlTransitEntity({
    this.mode = FoodCrawlTransitMode.walk,
    this.durationMinutes = 0,
    this.distanceLabel = '',
    this.note = '',
  });

  factory FoodCrawlTransitEntity.fromJson(Map<String, Object?> json) =>
      _$FoodCrawlTransitEntityFromJson(json);

  @JsonKey(unknownEnumValue: FoodCrawlTransitMode.walk)
  final FoodCrawlTransitMode mode;

  final int durationMinutes;

  final String distanceLabel;

  final String note;

  Map<String, Object?> toJson() => _$FoodCrawlTransitEntityToJson(this);

  @override
  List<Object?> get props => [mode, durationMinutes, distanceLabel, note];
}

@immutable
@JsonSerializable(
  checked: true,
  explicitToJson: true,
  fieldRename: FieldRename.snake,
  includeIfNull: false,
)
class FoodCrawlStopEntity extends Equatable {
  const FoodCrawlStopEntity({
    this.restaurantId = '',
    this.startTime = '',
    this.endTime = '',
    this.reason = '',
    this.recommendedOrder = '',
    this.hoursWarning,
    this.transitToNext,
  });

  factory FoodCrawlStopEntity.fromJson(Map<String, Object?> json) =>
      _$FoodCrawlStopEntityFromJson(json);

  final String restaurantId;

  final String startTime;

  final String endTime;

  final String reason;

  final String recommendedOrder;

  final String? hoursWarning;

  final FoodCrawlTransitEntity? transitToNext;

  /// 回傳正規化後的不可變副本：修剪 `restaurantId`、將空白 `hoursWarning` 收斂為 `null`，
  /// 並在 `stripTransit` 為 `true` 時強制清除末站多餘的 `transitToNext`。
  FoodCrawlStopEntity normalized({required bool stripTransit}) {
    final trimmedWarning = hoursWarning?.trim();
    return FoodCrawlStopEntity(
      restaurantId: restaurantId.trim(),
      startTime: startTime.trim(),
      endTime: endTime.trim(),
      reason: reason.trim(),
      recommendedOrder: recommendedOrder.trim(),
      hoursWarning: (trimmedWarning == null || trimmedWarning.isEmpty)
          ? null
          : trimmedWarning,
      transitToNext: stripTransit ? null : transitToNext,
    );
  }

  Map<String, Object?> toJson() => _$FoodCrawlStopEntityToJson(this);

  @override
  List<Object?> get props => [
    restaurantId,
    startTime,
    endTime,
    reason,
    recommendedOrder,
    hoursWarning,
    transitToNext,
  ];
}

@immutable
@JsonSerializable(
  checked: true,
  explicitToJson: true,
  fieldRename: FieldRename.snake,
  includeIfNull: false,
)
class FoodCrawlItineraryEntity extends Equatable {
  const FoodCrawlItineraryEntity({
    this.title = '',
    this.summary = '',
    this.stops = const [],
    this.tips = const [],
  });

  factory FoodCrawlItineraryEntity.fromJson(Map<String, Object?> json) =>
      _$FoodCrawlItineraryEntityFromJson(json);

  final String title;

  final String summary;

  @JsonKey(fromJson: _stopListFromJson)
  final List<FoodCrawlStopEntity> stops;

  @JsonKey(fromJson: _stringListFromJson)
  final List<String> tips;

  Map<String, Object?> toJson() => _$FoodCrawlItineraryEntityToJson(this);

  @override
  List<Object?> get props => [title, summary, stops, tips];
}

List<FoodCrawlStopEntity> _stopListFromJson(List<Object?>? raw) =>
    mapListFromJson(raw, FoodCrawlStopEntity.fromJson) ?? const [];

List<String> _stringListFromJson(List<Object?>? raw) =>
    stringListFromJson(raw) ?? const [];
