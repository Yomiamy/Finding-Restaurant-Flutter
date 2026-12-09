// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'yelp_review_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

YelpReviewDto _$YelpReviewDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('YelpReviewDto', json, ($checkedConvert) {
      final val = YelpReviewDto(
        total: $checkedConvert('total', (v) => (v as num?)?.toInt()),
        possibleLanguages: $checkedConvert(
          'possible_languages',
          (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
        ),
        reviews: $checkedConvert(
          'reviews',
          (v) => (v as List<dynamic>?)
              ?.map(
                (e) => YelpReviewDetailDto.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
        ),
      );
      return val;
    }, fieldKeyMap: const {'possibleLanguages': 'possible_languages'});

Map<String, dynamic> _$YelpReviewDtoToJson(YelpReviewDto instance) =>
    <String, dynamic>{
      'total': instance.total,
      'possible_languages': instance.possibleLanguages,
      'reviews': instance.reviews,
    };
