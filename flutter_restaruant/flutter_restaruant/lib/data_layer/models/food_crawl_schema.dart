import 'package:firebase_ai/firebase_ai.dart';

/// Gemini 一日美食巡禮行程結構化輸出 JSON 綱要 (Structured Output Schema)。
final foodCrawlSchema = Schema.object(
  description: '一日或半日美食巡禮時間軸行程規劃結果',
  properties: {
    'title': Schema.string(description: '簡短精煉的巡禮行程標題（≤ 24 字）'),
    'summary': Schema.string(description: '整體路線順路度與用餐步調總結（≤ 80 字）'),
    'stops': Schema.array(
      description: '依時間先後排列的 2~4 個真實候選餐廳站點',
      items: Schema.object(
        description: '單一巡禮站點與前往下一站的移動建議',
        properties: {
          'restaurant_id': Schema.string(
            description: '必須與 <selected_restaurants> 中提供的真實 id 完全一致',
          ),
          'start_time': Schema.string(description: '預計到達時間（24 小時制 HH:mm）'),
          'end_time': Schema.string(description: '預計離開時間（24 小時制 HH:mm）'),
          'reason': Schema.string(description: '為何安排在此時段與順序（≤ 40 字）'),
          'recommended_order': Schema.string(description: '建議品項或體驗亮點（≤ 30 字）'),
          'hours_warning': Schema.string(
            description: '當該店缺少營業時間、當日可能公休或可能歇業時的簡短提醒；無異常為 null',
            nullable: true,
          ),
          'transit_to_next': Schema.object(
            description: '前往下一站的移動建議；最後一站必須為 null',
            nullable: true,
            properties: {
              'mode': Schema.enumString(
                enumValues: ['walk', 'transit', 'drive'],
                description: '建議交通方式',
              ),
              'duration_minutes': Schema.integer(description: '預估移動分鐘數'),
              'distance_label': Schema.string(
                description: '預估距離描述（如 約 550m、約 2.1km）',
              ),
              'note': Schema.string(description: '簡短交通指引（如 步行約 8 分鐘、搭捷運 2 站）'),
            },
          ),
        },
        optionalProperties: ['hours_warning', 'transit_to_next'],
      ),
    ),
    'tips': Schema.array(
      description: '0~2 條整體實用提醒（如提前訂位或避開尖峰）',
      items: Schema.string(),
    ),
  },
  optionalProperties: ['tips'],
);
