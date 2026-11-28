// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_crawl_itinerary_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FoodCrawlTransitEntity _$FoodCrawlTransitEntityFromJson(
  Map<String, dynamic> json,
) => $checkedCreate(
  'FoodCrawlTransitEntity',
  json,
  ($checkedConvert) {
    final val = FoodCrawlTransitEntity(
      mode: $checkedConvert(
        'mode',
        (v) =>
            $enumDecodeNullable(
              _$FoodCrawlTransitModeEnumMap,
              v,
              unknownValue: FoodCrawlTransitMode.walk,
            ) ??
            FoodCrawlTransitMode.walk,
      ),
      durationMinutes: $checkedConvert(
        'duration_minutes',
        (v) => (v as num?)?.toInt() ?? 0,
      ),
      distanceLabel: $checkedConvert(
        'distance_label',
        (v) => v as String? ?? '',
      ),
      note: $checkedConvert('note', (v) => v as String? ?? ''),
    );
    return val;
  },
  fieldKeyMap: const {
    'durationMinutes': 'duration_minutes',
    'distanceLabel': 'distance_label',
  },
);

Map<String, dynamic> _$FoodCrawlTransitEntityToJson(
  FoodCrawlTransitEntity instance,
) => <String, dynamic>{
  'mode': _$FoodCrawlTransitModeEnumMap[instance.mode]!,
  'duration_minutes': instance.durationMinutes,
  'distance_label': instance.distanceLabel,
  'note': instance.note,
};

const _$FoodCrawlTransitModeEnumMap = {
  FoodCrawlTransitMode.walk: 'walk',
  FoodCrawlTransitMode.transit: 'transit',
  FoodCrawlTransitMode.drive: 'drive',
};

FoodCrawlStopEntity _$FoodCrawlStopEntityFromJson(Map<String, dynamic> json) =>
    $checkedCreate(
      'FoodCrawlStopEntity',
      json,
      ($checkedConvert) {
        final val = FoodCrawlStopEntity(
          restaurantId: $checkedConvert(
            'restaurant_id',
            (v) => v as String? ?? '',
          ),
          startTime: $checkedConvert('start_time', (v) => v as String? ?? ''),
          endTime: $checkedConvert('end_time', (v) => v as String? ?? ''),
          reason: $checkedConvert('reason', (v) => v as String? ?? ''),
          recommendedOrder: $checkedConvert(
            'recommended_order',
            (v) => v as String? ?? '',
          ),
          hoursWarning: $checkedConvert('hours_warning', (v) => v as String?),
          transitToNext: $checkedConvert(
            'transit_to_next',
            (v) => v == null
                ? null
                : FoodCrawlTransitEntity.fromJson(v as Map<String, dynamic>),
          ),
        );
        return val;
      },
      fieldKeyMap: const {
        'restaurantId': 'restaurant_id',
        'startTime': 'start_time',
        'endTime': 'end_time',
        'recommendedOrder': 'recommended_order',
        'hoursWarning': 'hours_warning',
        'transitToNext': 'transit_to_next',
      },
    );

Map<String, dynamic> _$FoodCrawlStopEntityToJson(
  FoodCrawlStopEntity instance,
) => <String, dynamic>{
  'restaurant_id': instance.restaurantId,
  'start_time': instance.startTime,
  'end_time': instance.endTime,
  'reason': instance.reason,
  'recommended_order': instance.recommendedOrder,
  'hours_warning': ?instance.hoursWarning,
  'transit_to_next': ?instance.transitToNext?.toJson(),
};

FoodCrawlItineraryEntity _$FoodCrawlItineraryEntityFromJson(
  Map<String, dynamic> json,
) => $checkedCreate('FoodCrawlItineraryEntity', json, ($checkedConvert) {
  final val = FoodCrawlItineraryEntity(
    title: $checkedConvert('title', (v) => v as String? ?? ''),
    summary: $checkedConvert('summary', (v) => v as String? ?? ''),
    stops: $checkedConvert(
      'stops',
      (v) => v == null ? const [] : _stopListFromJson(v as List?),
    ),
    tips: $checkedConvert(
      'tips',
      (v) => v == null ? const [] : _stringListFromJson(v as List?),
    ),
  );
  return val;
});

Map<String, dynamic> _$FoodCrawlItineraryEntityToJson(
  FoodCrawlItineraryEntity instance,
) => <String, dynamic>{
  'title': instance.title,
  'summary': instance.summary,
  'stops': instance.stops.map((e) => e.toJson()).toList(),
  'tips': instance.tips,
};
