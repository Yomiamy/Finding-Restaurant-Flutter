import '../../../domain/entities/entities_barrel.dart';

/// 外部地圖與行事曆匯出 URL 建構工具（純函式，零 `S.current` 依賴）。
abstract final class FoodCrawlUrlBuilder {
  /// Google Maps URLs 官方單一請求長度上限（字元）。
  static const int maxGoogleMapsUrlLength = 2048;

  static final RegExp _hhmmPattern = RegExp(r'^(\d{1,2}):(\d{2})$');

  /// 將小時與分鐘格式化為 24 小時制 `HH:mm`。
  static String formatTimeOfDay(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// 建構 Google Maps 多停靠點路線 URL（`maps/dir/?api=1`）。
  ///
  /// 依站點順序優先取有限經緯度，降級為地址再降級為店名；
  /// 站點不足 2 站、任一站點無法解析位置，或編碼後超過 2,048 字元時回傳 `null`。
  static Uri? buildGoogleMapsRouteUri(
    FoodCrawlItineraryEntity itinerary,
    Map<String, RestaurantEntity> restaurantsById,
  ) {
    if (itinerary.stops.length < 2) {
      return null;
    }

    final points = <String>[];
    for (final stop in itinerary.stops) {
      final restaurant = restaurantsById[stop.restaurantId.trim()];
      if (restaurant == null) return null;
      final point = _resolveLocationToken(restaurant);
      if (point == null) return null;
      points.add(point);
    }

    final params = <String, String>{
      'api': '1',
      'origin': points.first,
      'destination': points.last,
    };
    if (points.length > 2) {
      params['waypoints'] = points.sublist(1, points.length - 1).join('|');
    }

    final uri = Uri.https('www.google.com', '/maps/dir/', params);
    if (uri.toString().length > maxGoogleMapsUrlLength) {
      return null;
    }
    return uri;
  }

  /// 建構 Google Calendar 建立活動 Web Template URL。
  ///
  /// 採本地浮動時間 `yyyyMMddTHHmmss`（以 `DateTime.utc` 做純日曆時間計算避免 DST 偏移，
  /// 序列化不加 `Z` 以自動對齊使用者日曆時區），支援 `"24:00"` 與跨午夜，
  /// 並保證 `end.isAfter(start)` 恆成立。
  static Uri buildGoogleCalendarUri({
    required FoodCrawlItineraryEntity itinerary,
    required Map<String, RestaurantEntity> restaurantsById,
    required DateTime selectedDate,
    String? fallbackStartTime,
    String? fallbackTitle,
  }) {
    final firstStop = itinerary.stops.isEmpty ? null : itinerary.stops.first;
    final lastStop = itinerary.stops.isEmpty ? null : itinerary.stops.last;

    final fallbackStart = _resolveDateTime(
      selectedDate,
      fallbackStartTime,
      fallback: DateTime.utc(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        11,
        0,
      ),
    );
    final start = _resolveDateTime(
      selectedDate,
      firstStop?.startTime,
      fallback: fallbackStart,
    );
    final end = _resolveEndDateTime(selectedDate, start, lastStop?.endTime);

    final trimmedTitle = itinerary.title.trim();
    final trimmedFallbackTitle = fallbackTitle?.trim() ?? '';
    final title = trimmedTitle.isNotEmpty
        ? trimmedTitle
        : (trimmedFallbackTitle.isNotEmpty
              ? trimmedFallbackTitle
              : 'AI Food Crawl');
    final firstRestaurant = firstStop == null
        ? null
        : restaurantsById[firstStop.restaurantId.trim()];
    final location = firstRestaurant == null
        ? ''
        : _resolveHumanAddress(firstRestaurant);
    final details = _buildCalendarDetails(itinerary, restaurantsById);

    final params = <String, String>{
      'action': 'TEMPLATE',
      'text': title,
      'dates':
          '${_formatCalendarTimestamp(start)}/${_formatCalendarTimestamp(end)}',
      if (details.isNotEmpty) 'details': details,
      if (location.isNotEmpty) 'location': location,
    };

    return Uri.https('calendar.google.com', '/calendar/render', params);
  }

  static String? _resolveLocationToken(RestaurantEntity restaurant) {
    final lat = restaurant.coordinates?.latitude;
    final lng = restaurant.coordinates?.longitude;
    if (lat != null &&
        lng != null &&
        lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180) {
      return '$lat,$lng';
    }
    // Google Maps 以 '|' 作為 waypoints 分隔符，非座標文字須置換避免切斷單一站點。
    final sanitized = _resolveHumanAddress(
      restaurant,
    ).replaceAll('|', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return sanitized.isEmpty ? null : sanitized;
  }

  static String _resolveHumanAddress(RestaurantEntity restaurant) {
    final displayAddress = restaurant.location?.displayAddress
        ?.map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (displayAddress != null && displayAddress.isNotEmpty) {
      return displayAddress;
    }
    final address1 = restaurant.location?.address1?.trim() ?? '';
    if (address1.isNotEmpty) {
      return address1;
    }
    return restaurant.name?.trim() ?? '';
  }

  static ({int hour, int minute, bool isMidnight24})? _parseHhMm(String? raw) {
    if (raw == null) return null;
    final match = _hhmmPattern.firstMatch(raw.trim());
    if (match == null) return null;

    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null) return null;

    if (hour == 24 && minute == 0) {
      return (hour: 0, minute: 0, isMidnight24: true);
    }
    if (hour >= 0 && hour <= 23 && minute >= 0 && minute <= 59) {
      return (hour: hour, minute: minute, isMidnight24: false);
    }
    return null;
  }

  static DateTime _resolveDateTime(
    DateTime date,
    String? rawTime, {
    required DateTime fallback,
  }) {
    final parsed = _parseHhMm(rawTime);
    if (parsed == null) return fallback;
    if (parsed.isMidnight24) {
      return DateTime.utc(date.year, date.month, date.day + 1, 0, 0);
    }
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
      parsed.hour,
      parsed.minute,
    );
  }

  static DateTime _resolveEndDateTime(
    DateTime date,
    DateTime start,
    String? rawEndTime,
  ) {
    final parsed = _parseHhMm(rawEndTime);
    if (parsed == null) {
      return start.add(const Duration(hours: 3));
    }

    var candidate = parsed.isMidnight24
        ? DateTime.utc(date.year, date.month, date.day + 1, 0, 0)
        : DateTime.utc(
            date.year,
            date.month,
            date.day,
            parsed.hour,
            parsed.minute,
          );

    if (!candidate.isAfter(start) && !parsed.isMidnight24) {
      candidate = DateTime.utc(
        date.year,
        date.month,
        date.day + 1,
        parsed.hour,
        parsed.minute,
      );
    }

    if (!candidate.isAfter(start)) {
      return start.add(const Duration(hours: 3));
    }
    return candidate;
  }

  static String _formatCalendarTimestamp(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}'
      '${dt.month.toString().padLeft(2, '0')}'
      '${dt.day.toString().padLeft(2, '0')}'
      'T'
      '${dt.hour.toString().padLeft(2, '0')}'
      '${dt.minute.toString().padLeft(2, '0')}'
      '${dt.second.toString().padLeft(2, '0')}';

  static String _buildCalendarDetails(
    FoodCrawlItineraryEntity itinerary,
    Map<String, RestaurantEntity> restaurantsById,
  ) {
    final buffer = StringBuffer();
    if (itinerary.summary.trim().isNotEmpty) {
      buffer.writeln(itinerary.summary.trim());
      buffer.writeln();
    }

    for (var i = 0; i < itinerary.stops.length; i++) {
      final stop = itinerary.stops[i];
      final restaurant = restaurantsById[stop.restaurantId.trim()];
      final name = restaurant?.name?.trim().isNotEmpty == true
          ? restaurant!.name!.trim()
          : stop.restaurantId.trim();
      final timeRange = [
        stop.startTime.trim(),
        stop.endTime.trim(),
      ].where((s) => s.isNotEmpty).join('-');
      final header = timeRange.isNotEmpty
          ? '${i + 1}. $timeRange $name'
          : '${i + 1}. $name';
      buffer.writeln(header);

      if (restaurant != null) {
        final addr = _resolveHumanAddress(restaurant);
        if (addr.isNotEmpty && addr != name) {
          buffer.writeln('   $addr');
        }
      }
      if (stop.recommendedOrder.trim().isNotEmpty) {
        buffer.writeln('   * ${stop.recommendedOrder.trim()}');
      }
      if (stop.hoursWarning != null && stop.hoursWarning!.trim().isNotEmpty) {
        buffer.writeln('   ! ${stop.hoursWarning!.trim()}');
      }
      final transit = stop.transitToNext;
      if (transit != null) {
        final parts = [
          transit.note.trim(),
          transit.distanceLabel.trim(),
        ].where((s) => s.isNotEmpty).join(' · ');
        if (parts.isNotEmpty) {
          buffer.writeln('   -> $parts');
        }
      }
    }

    if (itinerary.tips.isNotEmpty) {
      buffer.writeln();
      for (final tip in itinerary.tips) {
        final trimmed = tip.trim();
        if (trimmed.isNotEmpty) {
          buffer.writeln('- $trimmed');
        }
      }
    }

    return buffer.toString().trim();
  }
}
