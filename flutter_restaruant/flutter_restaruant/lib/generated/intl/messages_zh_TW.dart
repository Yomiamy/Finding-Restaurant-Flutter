// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh_TW locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'zh_TW';

  static String m0(error) => "連線助理時發生錯誤：${error}";

  static String m1(error) => "載入建議時發生錯誤：${error}";

  static String m2(winner) =>
      "🎲 命運轉盤為您抽出了最棒的選擇：\n👉 **${winner}** 👈\n祝您今晚用餐愉快，吃得開心滿足！";

  static String m3(km) => "${km} 公里";

  static String m4(meters) => "${meters} 公尺";

  static String m5(count) => "已選 ${count} / 4 間";

  static String m6(title) => "已加入「${title}」";

  static String m7(title) => "此餐廳已在「${title}」中";

  static String m8(title) => "你已在「${title}」中";

  static String m9(code) => "已複製邀請碼：${code}";

  static String m10(title) => "已建立地圖「${title}」";

  static String m11(title) => "確定要刪除「${title}」嗎？地圖內的推薦與投票將一併移除且無法復原。";

  static String m12(count) => "匯入所選（${count}）";

  static String m13(added) => "已匯入 ${added} 間餐廳";

  static String m14(count) => "${count} 間餐廳";

  static String m15(title) => "已加入地圖「${title}」";

  static String m16(title) => "確定要退出「${title}」嗎？";

  static String m17(count) => "${count} 位成員";

  static String m18(name) => "推薦人：${name}";

  static String m19(name) => "確定要從地圖中移除「${name}」嗎？";

  static String m20(error) => "菜單辨識失敗：${error}";

  static String m21(error) => "重試分析失敗：${error}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "a2ui_action_chip_group_title": MessageLookupByLibrary.simpleMessage(
      "快捷操作選項",
    ),
    "a2ui_comparison_item_name": MessageLookupByLibrary.simpleMessage("精選餐廳"),
    "a2ui_comparison_matrix_title": MessageLookupByLibrary.simpleMessage(
      "推薦餐廳對比",
    ),
    "a2ui_dish_catalog_empty": MessageLookupByLibrary.simpleMessage("菜單資料為空"),
    "a2ui_error_unknown_component": MessageLookupByLibrary.simpleMessage(
      "無法識別的 GenUI 元件結構",
    ),
    "account_section_title": MessageLookupByLibrary.simpleMessage("帳戶"),
    "ai_foodie_assistant_tooltip": MessageLookupByLibrary.simpleMessage(
      "AI 覓食助理",
    ),
    "ai_foodie_chip_budget_label": MessageLookupByLibrary.simpleMessage(
      "💰 高 CP 值平價美食",
    ),
    "ai_foodie_chip_budget_prompt": MessageLookupByLibrary.simpleMessage(
      "推薦附近平價又高 CP 值的餐廳",
    ),
    "ai_foodie_chip_date_label": MessageLookupByLibrary.simpleMessage(
      "🍷 氣氛佳的約會餐廳",
    ),
    "ai_foodie_chip_date_prompt": MessageLookupByLibrary.simpleMessage(
      "推薦附近氣氛好、適合兩人約會的餐廳",
    ),
    "ai_foodie_chip_group_label": MessageLookupByLibrary.simpleMessage(
      "🍻 適合多人聚餐聊天",
    ),
    "ai_foodie_chip_group_prompt": MessageLookupByLibrary.simpleMessage(
      "推薦附近適合 4 人聚餐、可以好好聊天的餐廳",
    ),
    "ai_foodie_chip_late_night_label": MessageLookupByLibrary.simpleMessage(
      "🌙 深夜宵夜",
    ),
    "ai_foodie_chip_late_night_prompt": MessageLookupByLibrary.simpleMessage(
      "推薦附近適合深夜吃宵夜的店家",
    ),
    "ai_foodie_close_tooltip": MessageLookupByLibrary.simpleMessage("關閉"),
    "ai_foodie_default_intro": MessageLookupByLibrary.simpleMessage(
      "為您整理出以下推薦：",
    ),
    "ai_foodie_error_connect_assistant": m0,
    "ai_foodie_error_load_suggestions": m1,
    "ai_foodie_fallback_highlight": MessageLookupByLibrary.simpleMessage(
      "精選推薦",
    ),
    "ai_foodie_fallback_intro": MessageLookupByLibrary.simpleMessage(
      "已為您從目前加載的周邊店家精選推薦：",
    ),
    "ai_foodie_fallback_matrix_title": MessageLookupByLibrary.simpleMessage(
      "周邊推薦餐廳對比",
    ),
    "ai_foodie_fallback_no_candidates": MessageLookupByLibrary.simpleMessage(
      "目前附近的餐廳資料不足，還無法為您比較推薦。請先在主頁載入附近餐廳，再來問我一次！",
    ),
    "ai_foodie_fallback_roulette_label": MessageLookupByLibrary.simpleMessage(
      "🎲 轉盤抽籤：今晚吃哪家？",
    ),
    "ai_foodie_input_hint": MessageLookupByLibrary.simpleMessage(
      "輸入情境，例如：4人想吃居酒屋聊聊天...",
    ),
    "ai_foodie_loading_hint": MessageLookupByLibrary.simpleMessage(
      "AI 正在為您精挑細選並比對美食中...",
    ),
    "ai_foodie_reset_tooltip": MessageLookupByLibrary.simpleMessage("重新開始"),
    "ai_foodie_response_language": MessageLookupByLibrary.simpleMessage("繁體中文"),
    "ai_foodie_roulette_awesome": MessageLookupByLibrary.simpleMessage("太棒了！"),
    "ai_foodie_roulette_default_title": MessageLookupByLibrary.simpleMessage(
      "今晚吃什麼？命運大轉盤",
    ),
    "ai_foodie_roulette_hint": MessageLookupByLibrary.simpleMessage(
      "點擊下方按鈕，讓命運幫您決定！",
    ),
    "ai_foodie_roulette_result_msg": m2,
    "ai_foodie_roulette_spin_again": MessageLookupByLibrary.simpleMessage(
      "再轉一次",
    ),
    "ai_foodie_roulette_spin_btn": MessageLookupByLibrary.simpleMessage(
      "🎲 轉動命運！",
    ),
    "ai_foodie_roulette_spinning": MessageLookupByLibrary.simpleMessage(
      "命運輪盤飛速旋轉中...",
    ),
    "ai_foodie_roulette_spinning_btn": MessageLookupByLibrary.simpleMessage(
      "轉動中...",
    ),
    "ai_foodie_roulette_winner_title": MessageLookupByLibrary.simpleMessage(
      "🎉 命運欽點！今晚就吃：",
    ),
    "ai_foodie_sheet_subtitle": MessageLookupByLibrary.simpleMessage(
      "生活化情境推薦 · 菜單對比 · 命運抽籤",
    ),
    "ai_foodie_sheet_title": MessageLookupByLibrary.simpleMessage("AI 智能覓食助理"),
    "ai_foodie_welcome_message": MessageLookupByLibrary.simpleMessage(
      "嗨！我是你的專屬 AI 覓食助手 🍽️\n不管是多人聚餐、深夜嘴饞，或是約會不想踩雷，告訴我你的情境與預算，我來幫你從附近餐廳精挑細選！",
    ),
    "allergen_risk_contains": MessageLookupByLibrary.simpleMessage("含"),
    "allergen_risk_may_contain": MessageLookupByLibrary.simpleMessage("可能含有"),
    "allergen_risk_none": MessageLookupByLibrary.simpleMessage("無"),
    "announcement_close": MessageLookupByLibrary.simpleMessage("關閉"),
    "announcement_open_store": MessageLookupByLibrary.simpleMessage("前往商店"),
    "announcement_open_store_failed": MessageLookupByLibrary.simpleMessage(
      "無法開啟商店，請自行到商店搜尋本 App",
    ),
    "announcement_recheck": MessageLookupByLibrary.simpleMessage("重新檢查"),
    "announcement_title": MessageLookupByLibrary.simpleMessage("公告"),
    "app_error_network": MessageLookupByLibrary.simpleMessage(
      "網路連線中斷，請檢查網路後再試",
    ),
    "app_error_not_found": MessageLookupByLibrary.simpleMessage("找不到這家店"),
    "app_error_server": MessageLookupByLibrary.simpleMessage("伺服器暫時無法使用，請稍後再試"),
    "app_error_timeout": MessageLookupByLibrary.simpleMessage("伺服器回應逾時，請稍後再試"),
    "app_error_unauthorized": MessageLookupByLibrary.simpleMessage(
      "無法存取服務（授權失敗）",
    ),
    "apply": MessageLookupByLibrary.simpleMessage("套用"),
    "auth_error_account_exists_different_credential":
        MessageLookupByLibrary.simpleMessage("此帳號已使用其他登入方式，請使用原始登入方式"),
    "auth_error_biometric_failed": MessageLookupByLibrary.simpleMessage(
      "生物識別認證失敗，請重新登入一次",
    ),
    "auth_error_email_already_in_use": MessageLookupByLibrary.simpleMessage(
      "此 Email 已被註冊，請使用其他 Email 註冊",
    ),
    "auth_error_email_not_verified": MessageLookupByLibrary.simpleMessage(
      "Email 尚未驗證，請使用驗證信驗證後再登入",
    ),
    "auth_error_invalid_email": MessageLookupByLibrary.simpleMessage(
      "無效的 Email，請重新輸入",
    ),
    "auth_error_sign_in_failed": MessageLookupByLibrary.simpleMessage(
      "登入失敗，請再試一次",
    ),
    "auth_error_user_not_found": MessageLookupByLibrary.simpleMessage(
      "帳號輸入錯誤或尚未註冊，請再試一次",
    ),
    "auth_error_weak_password": MessageLookupByLibrary.simpleMessage(
      "密碼強度不足，請使用其他字元組合",
    ),
    "auth_error_wrong_password": MessageLookupByLibrary.simpleMessage(
      "密碼錯誤，請再試一次",
    ),
    "autocomplete_businesses_title": MessageLookupByLibrary.simpleMessage(
      "推薦店家",
    ),
    "autocomplete_categories_title": MessageLookupByLibrary.simpleMessage(
      "相關分類",
    ),
    "autocomplete_no_results": MessageLookupByLibrary.simpleMessage("找不到相符建議"),
    "autocomplete_search_hint": MessageLookupByLibrary.simpleMessage(
      "搜尋餐廳、料理或關鍵字...",
    ),
    "autocomplete_suggestions_title": MessageLookupByLibrary.simpleMessage(
      "熱門搜尋",
    ),
    "biometric_prompt_reason": MessageLookupByLibrary.simpleMessage(
      "請使用生物識別認證進行登入",
    ),
    "business_hour": MessageLookupByLibrary.simpleMessage("營業時間"),
    "business_status_closed": MessageLookupByLibrary.simpleMessage("已打烊"),
    "business_status_open": MessageLookupByLibrary.simpleMessage("營業中"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "comments": MessageLookupByLibrary.simpleMessage("評論"),
    "confirm": MessageLookupByLibrary.simpleMessage("確定"),
    "continue_as_guest": MessageLookupByLibrary.simpleMessage("訪客模式"),
    "delete_account_email_body": MessageLookupByLibrary.simpleMessage(
      "敬愛的團隊，我希望透過這封信來正式請求刪除我的帳號，以及與該帳號相關的所有個人資料和數據。帳號詳細資訊為:",
    ),
    "delete_account_email_subject": MessageLookupByLibrary.simpleMessage(
      "請求刪除我的帳號及相關數據",
    ),
    "delete_account_title": MessageLookupByLibrary.simpleMessage("刪除帳戶"),
    "dish_card_ingredients_prefix": MessageLookupByLibrary.simpleMessage(
      "主要食材：",
    ),
    "dish_card_spice_level_prefix": MessageLookupByLibrary.simpleMessage("辣度："),
    "dish_category_appetizer": MessageLookupByLibrary.simpleMessage("前菜"),
    "dish_category_beverage": MessageLookupByLibrary.simpleMessage("飲品"),
    "dish_category_dessert": MessageLookupByLibrary.simpleMessage("甜點"),
    "dish_category_main": MessageLookupByLibrary.simpleMessage("主食"),
    "dish_category_other": MessageLookupByLibrary.simpleMessage("其他"),
    "dish_category_soup": MessageLookupByLibrary.simpleMessage("湯品"),
    "email_invalid_hint_msg": MessageLookupByLibrary.simpleMessage(
      "請輸入正確Email",
    ),
    "email_invalid_hint_title": MessageLookupByLibrary.simpleMessage("Email帳號"),
    "email_signup_success_hint_msg": MessageLookupByLibrary.simpleMessage(
      "帳號建立成功, 請使用Email接收驗證連結並完成驗證",
    ),
    "email_signup_success_hint_title": MessageLookupByLibrary.simpleMessage(
      "Email帳號建立成功",
    ),
    "empty_data_retry": MessageLookupByLibrary.simpleMessage("重新嘗試"),
    "empty_data_subtitle": MessageLookupByLibrary.simpleMessage("試著調整關鍵字或過濾條件"),
    "empty_data_title": MessageLookupByLibrary.simpleMessage("目前無任何資料"),
    "error": MessageLookupByLibrary.simpleMessage("錯誤"),
    "error_and_retry": MessageLookupByLibrary.simpleMessage("發生錯誤請再試一次"),
    "favorite_store_add": MessageLookupByLibrary.simpleMessage("新增最愛店家"),
    "favorite_store_remove": MessageLookupByLibrary.simpleMessage("解除最愛店家"),
    "favorite_store_toggle_failed": MessageLookupByLibrary.simpleMessage(
      "收藏更新失敗，請稍後再試",
    ),
    "favorite_stores": MessageLookupByLibrary.simpleMessage("最愛店家"),
    "filter_business_hour": MessageLookupByLibrary.simpleMessage("營業時間"),
    "filter_cuisine_all": MessageLookupByLibrary.simpleMessage("全部"),
    "filter_cuisine_category": MessageLookupByLibrary.simpleMessage("餐飲料理分類"),
    "filter_open_now": MessageLookupByLibrary.simpleMessage("僅看營業中"),
    "filter_open_now_subtitle": MessageLookupByLibrary.simpleMessage(
      "只搜尋現在營業中的餐廳（將忽略指定時間）",
    ),
    "filter_price": MessageLookupByLibrary.simpleMessage("消費程度"),
    "filter_price_level1": MessageLookupByLibrary.simpleMessage("\$"),
    "filter_price_level2": MessageLookupByLibrary.simpleMessage("\$\$"),
    "filter_price_level3": MessageLookupByLibrary.simpleMessage("\$\$\$"),
    "filter_price_level4": MessageLookupByLibrary.simpleMessage("\$\$\$\$"),
    "filter_radius_kilometers": m3,
    "filter_radius_meters": m4,
    "filter_radius_unlimited": MessageLookupByLibrary.simpleMessage("不限"),
    "filter_rules": MessageLookupByLibrary.simpleMessage("過濾條件"),
    "filter_search_radius": MessageLookupByLibrary.simpleMessage("搜尋半徑"),
    "filter_sorting_rating": MessageLookupByLibrary.simpleMessage("評分"),
    "filter_sorting_review_count": MessageLookupByLibrary.simpleMessage("最多評論"),
    "filter_sorting_rule": MessageLookupByLibrary.simpleMessage("排序依據"),
    "filter_sorting_rule_best_match": MessageLookupByLibrary.simpleMessage(
      "最佳配對",
    ),
    "filter_sorting_rule_distance": MessageLookupByLibrary.simpleMessage("距離"),
    "food_crawl_add_calendar_btn": MessageLookupByLibrary.simpleMessage(
      "一鍵匯入行事曆",
    ),
    "food_crawl_date_label": MessageLookupByLibrary.simpleMessage("出發日期"),
    "food_crawl_failed_hint": MessageLookupByLibrary.simpleMessage(
      "無法生成巡禮行程，請稍後再試",
    ),
    "food_crawl_generate_btn": MessageLookupByLibrary.simpleMessage("生成巡禮行程"),
    "food_crawl_launch_failed": MessageLookupByLibrary.simpleMessage(
      "無法開啟外部連結",
    ),
    "food_crawl_loading_hint": MessageLookupByLibrary.simpleMessage(
      "正在整合營業時間並規劃順路行程...",
    ),
    "food_crawl_max_selection_hint": MessageLookupByLibrary.simpleMessage(
      "最多只能選擇 4 間餐廳",
    ),
    "food_crawl_min_favors_hint": MessageLookupByLibrary.simpleMessage(
      "至少需要收藏 2 間餐廳才能規劃美食巡禮",
    ),
    "food_crawl_mode_drive": MessageLookupByLibrary.simpleMessage("車行"),
    "food_crawl_mode_transit": MessageLookupByLibrary.simpleMessage("大眾運輸"),
    "food_crawl_mode_walk": MessageLookupByLibrary.simpleMessage("步行"),
    "food_crawl_open_maps_btn": MessageLookupByLibrary.simpleMessage(
      "在 Google Maps 開啟整條路線",
    ),
    "food_crawl_recommended_prefix": MessageLookupByLibrary.simpleMessage(
      "推薦：",
    ),
    "food_crawl_retry_btn": MessageLookupByLibrary.simpleMessage("重新生成"),
    "food_crawl_select_at_least_two": MessageLookupByLibrary.simpleMessage(
      "請至少選擇 2 間餐廳",
    ),
    "food_crawl_selection_title": m5,
    "food_crawl_sheet_title": MessageLookupByLibrary.simpleMessage("AI 美食巡禮行程"),
    "food_crawl_start_time_label": MessageLookupByLibrary.simpleMessage("開始時間"),
    "food_crawl_tips_title": MessageLookupByLibrary.simpleMessage("行程小提醒"),
    "food_crawl_tooltip": MessageLookupByLibrary.simpleMessage("AI 規劃美食巡禮"),
    "food_maps_add_sheet_create_new": MessageLookupByLibrary.simpleMessage(
      "建立新地圖並加入",
    ),
    "food_maps_add_sheet_submit": MessageLookupByLibrary.simpleMessage(
      "加入所選地圖",
    ),
    "food_maps_add_sheet_title": MessageLookupByLibrary.simpleMessage(
      "加入共編美食地圖",
    ),
    "food_maps_add_to_map_tooltip": MessageLookupByLibrary.simpleMessage(
      "加入美食地圖",
    ),
    "food_maps_added_success": m6,
    "food_maps_already_in_map": m7,
    "food_maps_already_member": m8,
    "food_maps_code_copied": m9,
    "food_maps_copy_code_tooltip": MessageLookupByLibrary.simpleMessage(
      "複製邀請碼",
    ),
    "food_maps_create_action": MessageLookupByLibrary.simpleMessage("建立地圖"),
    "food_maps_create_dialog_title": MessageLookupByLibrary.simpleMessage(
      "建立共編美食地圖",
    ),
    "food_maps_created_success": m10,
    "food_maps_delete_confirm": m11,
    "food_maps_delete_map": MessageLookupByLibrary.simpleMessage("刪除地圖"),
    "food_maps_deleted_success": MessageLookupByLibrary.simpleMessage(
      "已刪除美食地圖",
    ),
    "food_maps_description_hint": MessageLookupByLibrary.simpleMessage(
      "簡單描述這張美食地圖的主題",
    ),
    "food_maps_description_label": MessageLookupByLibrary.simpleMessage(
      "簡介（選填）",
    ),
    "food_maps_detail_empty": MessageLookupByLibrary.simpleMessage(
      "這張地圖還沒有餐廳，從餐廳詳情加入或從我的最愛匯入吧！",
    ),
    "food_maps_edit_note": MessageLookupByLibrary.simpleMessage("編輯推薦短評"),
    "food_maps_empty_subtitle": MessageLookupByLibrary.simpleMessage(
      "建立自己的主題美食地圖，或輸入好友邀請碼一起共編",
    ),
    "food_maps_empty_title": MessageLookupByLibrary.simpleMessage("還沒有共編美食地圖"),
    "food_maps_error_generic": MessageLookupByLibrary.simpleMessage(
      "操作失敗，請稍後再試",
    ),
    "food_maps_error_invalid_input": MessageLookupByLibrary.simpleMessage(
      "請確認欄位內容與字數限制",
    ),
    "food_maps_error_invalid_invite_code": MessageLookupByLibrary.simpleMessage(
      "請輸入正確的 8 碼邀請碼",
    ),
    "food_maps_error_item_not_found": MessageLookupByLibrary.simpleMessage(
      "該餐廳已不存在於地圖中",
    ),
    "food_maps_error_map_not_found": MessageLookupByLibrary.simpleMessage(
      "找不到對應的美食地圖或邀請碼",
    ),
    "food_maps_error_permission_denied": MessageLookupByLibrary.simpleMessage(
      "你沒有執行此操作的權限",
    ),
    "food_maps_import_already_added": MessageLookupByLibrary.simpleMessage(
      "已在清單中",
    ),
    "food_maps_import_favorites_action": MessageLookupByLibrary.simpleMessage(
      "從最愛匯入",
    ),
    "food_maps_import_favorites_empty": MessageLookupByLibrary.simpleMessage(
      "目前沒有可匯入的個人最愛餐廳",
    ),
    "food_maps_import_favorites_title": MessageLookupByLibrary.simpleMessage(
      "從我的最愛匯入",
    ),
    "food_maps_import_submit": m12,
    "food_maps_import_success": m13,
    "food_maps_invite_code_hint": MessageLookupByLibrary.simpleMessage(
      "請輸入好友分享的邀請碼",
    ),
    "food_maps_invite_code_label": MessageLookupByLibrary.simpleMessage(
      "8 碼邀請碼",
    ),
    "food_maps_item_count": m14,
    "food_maps_join_action": MessageLookupByLibrary.simpleMessage("輸入邀請碼"),
    "food_maps_join_dialog_title": MessageLookupByLibrary.simpleMessage(
      "加入共編地圖",
    ),
    "food_maps_joined_success": m15,
    "food_maps_leave_confirm": m16,
    "food_maps_leave_map": MessageLookupByLibrary.simpleMessage("退出地圖"),
    "food_maps_left_success": MessageLookupByLibrary.simpleMessage("已退出美食地圖"),
    "food_maps_member_count": m17,
    "food_maps_name_hint": MessageLookupByLibrary.simpleMessage("例如：台北深夜拉麵地圖"),
    "food_maps_name_label": MessageLookupByLibrary.simpleMessage("地圖名稱"),
    "food_maps_no_coordinates": MessageLookupByLibrary.simpleMessage(
      "地圖內尚無含座標的餐廳，請切換回列表檢視",
    ),
    "food_maps_note_hint": MessageLookupByLibrary.simpleMessage(
      "分享必點菜色或避雷提醒...",
    ),
    "food_maps_note_label": MessageLookupByLibrary.simpleMessage("私房推薦短評（選填）"),
    "food_maps_note_updated": MessageLookupByLibrary.simpleMessage("已更新推薦短評"),
    "food_maps_owner_badge": MessageLookupByLibrary.simpleMessage("建立者"),
    "food_maps_recommended_by": m18,
    "food_maps_remove_restaurant": MessageLookupByLibrary.simpleMessage("移除餐廳"),
    "food_maps_remove_restaurant_confirm": m19,
    "food_maps_restaurant_removed": MessageLookupByLibrary.simpleMessage(
      "已移除餐廳",
    ),
    "food_maps_title": MessageLookupByLibrary.simpleMessage("美食地圖"),
    "food_maps_toggle_list_view": MessageLookupByLibrary.simpleMessage("列表檢視"),
    "food_maps_toggle_map_view": MessageLookupByLibrary.simpleMessage("地圖檢視"),
    "information_section_title": MessageLookupByLibrary.simpleMessage("資訊"),
    "keyword_search": MessageLookupByLibrary.simpleMessage("關鍵字過濾"),
    "keyword_search_hint": MessageLookupByLibrary.simpleMessage("店名/分類/地區/路"),
    "list_mode": MessageLookupByLibrary.simpleMessage("列表模式"),
    "loading": MessageLookupByLibrary.simpleMessage("載入中..."),
    "logout_section_title": MessageLookupByLibrary.simpleMessage("登出"),
    "main_page_title": MessageLookupByLibrary.simpleMessage("尋找餐廳"),
    "map_mode": MessageLookupByLibrary.simpleMessage("地圖模式"),
    "map_my_loc_title": MessageLookupByLibrary.simpleMessage("我的位置"),
    "master_detail_placeholder": MessageLookupByLibrary.simpleMessage(
      "從左側清單選擇一個項目以查看詳情",
    ),
    "menu_vision_btn_camera": MessageLookupByLibrary.simpleMessage("拍照辨識菜單"),
    "menu_vision_btn_gallery": MessageLookupByLibrary.simpleMessage("從相簿選擇照片"),
    "menu_vision_btn_gallery_short": MessageLookupByLibrary.simpleMessage("相簿"),
    "menu_vision_btn_reselect_gallery": MessageLookupByLibrary.simpleMessage(
      "相簿重選",
    ),
    "menu_vision_btn_retake": MessageLookupByLibrary.simpleMessage("重新拍攝"),
    "menu_vision_btn_retry_photo": MessageLookupByLibrary.simpleMessage(
      "重試此照片",
    ),
    "menu_vision_btn_take_photo_short": MessageLookupByLibrary.simpleMessage(
      "拍照",
    ),
    "menu_vision_cancelled_subtitle": MessageLookupByLibrary.simpleMessage(
      "準備好時，可隨時點擊下方按鈕開始",
    ),
    "menu_vision_cancelled_title": MessageLookupByLibrary.simpleMessage(
      "已取消選取照片",
    ),
    "menu_vision_empty_dishes": MessageLookupByLibrary.simpleMessage(
      "未能成功辨識出菜色項目，請確認照片清晰後重試",
    ),
    "menu_vision_error_analyze_failed": m20,
    "menu_vision_error_retry_failed": m21,
    "menu_vision_error_unexpected_format": MessageLookupByLibrary.simpleMessage(
      "未預期的組件格式",
    ),
    "menu_vision_failure_title": MessageLookupByLibrary.simpleMessage("辨識未能完成"),
    "menu_vision_loading_subtitle": MessageLookupByLibrary.simpleMessage(
      "翻譯菜名、標註過敏原與食材拆解中，約需數秒",
    ),
    "menu_vision_loading_title": MessageLookupByLibrary.simpleMessage(
      "Gemini 正在分析菜單...",
    ),
    "menu_vision_prompt_subtitle": MessageLookupByLibrary.simpleMessage(
      "支援跨國菜單翻譯、食材拆解、過敏原警示與辣度分析",
    ),
    "menu_vision_prompt_title": MessageLookupByLibrary.simpleMessage(
      "拍下菜單，AI 立即辨識",
    ),
    "menu_vision_tab_all": MessageLookupByLibrary.simpleMessage("全部"),
    "menu_vision_title": MessageLookupByLibrary.simpleMessage("AI 菜單視覺翻譯"),
    "menu_vision_tooltip_camera": MessageLookupByLibrary.simpleMessage("拍照辨識"),
    "menu_vision_tooltip_close": MessageLookupByLibrary.simpleMessage("關閉"),
    "menu_vision_tooltip_gallery": MessageLookupByLibrary.simpleMessage(
      "從相簿選取",
    ),
    "navigation_choice": MessageLookupByLibrary.simpleMessage("請選擇導覽方式"),
    "note_detail_title": MessageLookupByLibrary.simpleMessage("筆記詳情"),
    "note_restaurant_sheet_error": MessageLookupByLibrary.simpleMessage(
      "無法載入餐廳摘要資訊",
    ),
    "note_restaurant_sheet_open_maps": MessageLookupByLibrary.simpleMessage(
      "Google Maps 導航",
    ),
    "note_restaurant_sheet_unlinked_hint": MessageLookupByLibrary.simpleMessage(
      "此筆記尚未綁定餐廳詳情，可直接開啟地圖搜尋導航",
    ),
    "note_restaurant_sheet_view_detail": MessageLookupByLibrary.simpleMessage(
      "查看餐廳詳情",
    ),
    "note_video_error": MessageLookupByLibrary.simpleMessage("影片載入失敗"),
    "notes_feed_empty": MessageLookupByLibrary.simpleMessage("尚無探店筆記"),
    "notes_feed_title": MessageLookupByLibrary.simpleMessage("探店筆記"),
    "open_in_yelp": MessageLookupByLibrary.simpleMessage("在 Yelp 開啟"),
    "passwd_invalid_hint_msg": MessageLookupByLibrary.simpleMessage("請輸入密碼"),
    "passwd_invalid_hint_title": MessageLookupByLibrary.simpleMessage("密碼"),
    "photo_viewer_title": MessageLookupByLibrary.simpleMessage("預覽"),
    "restaurant_detail_menu_vision_tooltip":
        MessageLookupByLibrary.simpleMessage("AI 拍照辨識菜單"),
    "review_count_suffix": MessageLookupByLibrary.simpleMessage("則評論"),
    "review_summary_cons": MessageLookupByLibrary.simpleMessage("注意事項"),
    "review_summary_empty": MessageLookupByLibrary.simpleMessage("暫無評論情報"),
    "review_summary_failed": MessageLookupByLibrary.simpleMessage(
      "AI 評論情報暫時無法取得",
    ),
    "review_summary_highlights": MessageLookupByLibrary.simpleMessage("招牌推薦"),
    "review_summary_pros": MessageLookupByLibrary.simpleMessage("值得一試"),
    "review_summary_retry": MessageLookupByLibrary.simpleMessage("重試"),
    "review_summary_title": MessageLookupByLibrary.simpleMessage("AI 評論情報"),
    "route_navigation": MessageLookupByLibrary.simpleMessage("導航"),
    "settings_title": MessageLookupByLibrary.simpleMessage("設定"),
    "signin_btn_title": MessageLookupByLibrary.simpleMessage("登入"),
    "signin_header_subtitle": MessageLookupByLibrary.simpleMessage("您的頂級餐飲嚮導"),
    "signin_or_signup_title": MessageLookupByLibrary.simpleMessage("登入 / 註冊"),
    "signin_page_title": MessageLookupByLibrary.simpleMessage("登入/註冊"),
    "signin_success_msg": MessageLookupByLibrary.simpleMessage("登入成功"),
    "signinup_with_apple": MessageLookupByLibrary.simpleMessage("使用Apple繼續"),
    "signinup_with_apple_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Apple登入成功",
    ),
    "signinup_with_fb": MessageLookupByLibrary.simpleMessage("使用Facebook繼續"),
    "signinup_with_fb_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Facebook登入成功",
    ),
    "signinup_with_google": MessageLookupByLibrary.simpleMessage("使用Google繼續"),
    "signinup_with_google_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Google登入成功",
    ),
    "signup_title": MessageLookupByLibrary.simpleMessage("註冊新帳號"),
    "street_view": MessageLookupByLibrary.simpleMessage("街景視圖"),
    "version_tile_title": MessageLookupByLibrary.simpleMessage("版本"),
    "weekday_friday": MessageLookupByLibrary.simpleMessage("星期五"),
    "weekday_monday": MessageLookupByLibrary.simpleMessage("星期一"),
    "weekday_saturday": MessageLookupByLibrary.simpleMessage("星期六"),
    "weekday_sunday": MessageLookupByLibrary.simpleMessage("星期日"),
    "weekday_thursday": MessageLookupByLibrary.simpleMessage("星期四"),
    "weekday_tuesday": MessageLookupByLibrary.simpleMessage("星期二"),
    "weekday_wednesday": MessageLookupByLibrary.simpleMessage("星期三"),
  };
}
