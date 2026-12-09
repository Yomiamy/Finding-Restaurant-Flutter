// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'yelp_restaurant_detail_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

YelpRestaurantDetailDto _$YelpRestaurantDetailDtoFromJson(
  Map<String, dynamic> json,
) => $checkedCreate(
  'YelpRestaurantDetailDto',
  json,
  ($checkedConvert) {
    final val = YelpRestaurantDetailDto(
      name: $checkedConvert('name', (v) => v as String?),
      imageUrl: $checkedConvert('image_url', (v) => v as String?),
      isClosed: $checkedConvert('is_closed', (v) => v as bool?),
      reviewCount: $checkedConvert('review_count', (v) => (v as num?)?.toInt()),
      rating: $checkedConvert('rating', (v) => (v as num?)?.toDouble()),
      phone: $checkedConvert('phone', (v) => v as String?),
      categories: $checkedConvert(
        'categories',
        (v) => (v as List<dynamic>?)
            ?.map(
              (e) =>
                  YelpRestaurantCategoryDto.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      ),
      location: $checkedConvert(
        'location',
        (v) => v == null
            ? null
            : YelpRestaurantLocationDto.fromJson(v as Map<String, dynamic>),
      ),
      coordinates: $checkedConvert(
        'coordinates',
        (v) => v == null
            ? null
            : YelpRestaurantCoordinatesDto.fromJson(v as Map<String, dynamic>),
      ),
      photos: $checkedConvert(
        'photos',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
      hours: $checkedConvert(
        'hours',
        (v) => (v as List<dynamic>?)
            ?.map(
              (e) => YelpRestaurantHoursDto.fromJson(e as Map<String, dynamic>),
            )
            .toList(),
      ),
      id: $checkedConvert('id', (v) => v as String?),
      alias: $checkedConvert('alias', (v) => v as String?),
      price: $checkedConvert('price', (v) => v as String?),
      url: $checkedConvert('url', (v) => v as String?),
      displayPhone: $checkedConvert('display_phone', (v) => v as String?),
      isClaimed: $checkedConvert('is_claimed', (v) => v as bool?),
      transactions: $checkedConvert(
        'transactions',
        (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
      ),
    );
    return val;
  },
  fieldKeyMap: const {
    'imageUrl': 'image_url',
    'isClosed': 'is_closed',
    'reviewCount': 'review_count',
    'displayPhone': 'display_phone',
    'isClaimed': 'is_claimed',
  },
);

Map<String, dynamic> _$YelpRestaurantDetailDtoToJson(
  YelpRestaurantDetailDto instance,
) => <String, dynamic>{
  'name': instance.name,
  'image_url': instance.imageUrl,
  'is_closed': instance.isClosed,
  'review_count': instance.reviewCount,
  'rating': instance.rating,
  'phone': instance.phone,
  'categories': instance.categories,
  'location': instance.location,
  'coordinates': instance.coordinates,
  'photos': instance.photos,
  'hours': instance.hours,
  'id': instance.id,
  'alias': instance.alias,
  'price': instance.price,
  'url': instance.url,
  'display_phone': instance.displayPhone,
  'is_claimed': instance.isClaimed,
  'transactions': instance.transactions,
};
