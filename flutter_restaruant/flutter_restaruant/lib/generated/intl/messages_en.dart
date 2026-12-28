// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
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
  String get localeName => 'en';

  static String m0(error) => "Error connecting to assistant: ${error}";

  static String m1(error) => "Error loading suggestions: ${error}";

  static String m2(winner) =>
      "🎲 Decision roulette selected the top choice for you:\n👉 **${winner}** 👈\nWishing you a delightful dining experience!";

  static String m3(km) => "${km} km";

  static String m4(meters) => "${meters} m";

  static String m5(count) => "Selected ${count} / 4";

  static String m6(title) => "Added to \"${title}\"";

  static String m7(title) => "Already in \"${title}\"";

  static String m8(title) => "You are already in \"${title}\"";

  static String m9(code) => "Invite code copied: ${code}";

  static String m10(title) => "Created map \"${title}\"";

  static String m11(title) =>
      "Delete \"${title}\"? All recommendations and votes will be permanently removed.";

  static String m12(count) => "Import Selected (${count})";

  static String m13(added) => "Imported ${added} restaurants";

  static String m14(count) => "${count} restaurants";

  static String m15(title) => "Joined map \"${title}\"";

  static String m16(title) => "Leave \"${title}\"?";

  static String m17(count) => "${count} members";

  static String m18(name) => "Recommended by ${name}";

  static String m19(name) => "Remove \"${name}\" from this map?";

  static String m20(error) => "Menu recognition failed: ${error}";

  static String m21(error) => "Retry analysis failed: ${error}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "a2ui_action_chip_group_title": MessageLookupByLibrary.simpleMessage(
      "Quick Actions",
    ),
    "a2ui_comparison_item_name": MessageLookupByLibrary.simpleMessage(
      "Selected Restaurant",
    ),
    "a2ui_comparison_matrix_title": MessageLookupByLibrary.simpleMessage(
      "Recommended Restaurant Comparison",
    ),
    "a2ui_dish_catalog_empty": MessageLookupByLibrary.simpleMessage(
      "Menu data is empty",
    ),
    "a2ui_error_unknown_component": MessageLookupByLibrary.simpleMessage(
      "Unrecognized GenUI component structure",
    ),
    "account_section_title": MessageLookupByLibrary.simpleMessage("Account"),
    "ai_foodie_assistant_tooltip": MessageLookupByLibrary.simpleMessage(
      "AI Foodie Assistant",
    ),
    "ai_foodie_chip_budget_label": MessageLookupByLibrary.simpleMessage(
      "💰 Great value for money",
    ),
    "ai_foodie_chip_budget_prompt": MessageLookupByLibrary.simpleMessage(
      "Recommend nearby restaurants that are affordable and great value",
    ),
    "ai_foodie_chip_date_label": MessageLookupByLibrary.simpleMessage(
      "🍷 Romantic date night",
    ),
    "ai_foodie_chip_date_prompt": MessageLookupByLibrary.simpleMessage(
      "Recommend nearby restaurants with a great atmosphere for a date for two",
    ),
    "ai_foodie_chip_group_label": MessageLookupByLibrary.simpleMessage(
      "🍻 Group dinner, easy to chat",
    ),
    "ai_foodie_chip_group_prompt": MessageLookupByLibrary.simpleMessage(
      "Recommend nearby restaurants where a group of 4 can eat and chat comfortably",
    ),
    "ai_foodie_chip_late_night_label": MessageLookupByLibrary.simpleMessage(
      "🌙 Late-night eats",
    ),
    "ai_foodie_chip_late_night_prompt": MessageLookupByLibrary.simpleMessage(
      "Recommend nearby places for a late-night meal",
    ),
    "ai_foodie_close_tooltip": MessageLookupByLibrary.simpleMessage("Close"),
    "ai_foodie_default_intro": MessageLookupByLibrary.simpleMessage(
      "Here are some recommendations for you:",
    ),
    "ai_foodie_error_connect_assistant": m0,
    "ai_foodie_error_load_suggestions": m1,
    "ai_foodie_fallback_highlight": MessageLookupByLibrary.simpleMessage(
      "Top pick",
    ),
    "ai_foodie_fallback_intro": MessageLookupByLibrary.simpleMessage(
      "Here are some picks from the restaurants loaded nearby:",
    ),
    "ai_foodie_fallback_matrix_title": MessageLookupByLibrary.simpleMessage(
      "Nearby picks compared",
    ),
    "ai_foodie_fallback_no_candidates": MessageLookupByLibrary.simpleMessage(
      "I don\'t have enough nearby restaurants to compare right now. Load some restaurants on the home screen first, then ask me again!",
    ),
    "ai_foodie_fallback_roulette_label": MessageLookupByLibrary.simpleMessage(
      "🎲 Spin to decide where to eat",
    ),
    "ai_foodie_input_hint": MessageLookupByLibrary.simpleMessage(
      "Enter scenario, e.g. 4 people wanting izakaya to chat...",
    ),
    "ai_foodie_loading_hint": MessageLookupByLibrary.simpleMessage(
      "AI is curating and comparing culinary gems for you...",
    ),
    "ai_foodie_reset_tooltip": MessageLookupByLibrary.simpleMessage("Reset"),
    "ai_foodie_response_language": MessageLookupByLibrary.simpleMessage(
      "English",
    ),
    "ai_foodie_roulette_awesome": MessageLookupByLibrary.simpleMessage(
      "Awesome!",
    ),
    "ai_foodie_roulette_default_title": MessageLookupByLibrary.simpleMessage(
      "What to eat tonight? Decision Roulette",
    ),
    "ai_foodie_roulette_hint": MessageLookupByLibrary.simpleMessage(
      "Tap the button below and let destiny choose!",
    ),
    "ai_foodie_roulette_result_msg": m2,
    "ai_foodie_roulette_spin_again": MessageLookupByLibrary.simpleMessage(
      "Spin Again",
    ),
    "ai_foodie_roulette_spin_btn": MessageLookupByLibrary.simpleMessage(
      "🎲 Spin the Wheel!",
    ),
    "ai_foodie_roulette_spinning": MessageLookupByLibrary.simpleMessage(
      "The roulette wheel is spinning rapidly...",
    ),
    "ai_foodie_roulette_spinning_btn": MessageLookupByLibrary.simpleMessage(
      "Spinning...",
    ),
    "ai_foodie_roulette_winner_title": MessageLookupByLibrary.simpleMessage(
      "🎉 Destiny decided! Tonight we eat:",
    ),
    "ai_foodie_sheet_subtitle": MessageLookupByLibrary.simpleMessage(
      "Contextual Recommendations · Menu Comparison · Decision Roulette",
    ),
    "ai_foodie_sheet_title": MessageLookupByLibrary.simpleMessage(
      "AI Foodie Assistant",
    ),
    "ai_foodie_welcome_message": MessageLookupByLibrary.simpleMessage(
      "Hi! I\'m your AI foodie assistant 🍽️\nWhether it\'s a group dinner, a late-night craving or a date you want to get right, tell me the occasion and your budget and I\'ll help you pick from restaurants nearby!",
    ),
    "allergen_risk_contains": MessageLookupByLibrary.simpleMessage("Contains"),
    "allergen_risk_may_contain": MessageLookupByLibrary.simpleMessage(
      "May Contain",
    ),
    "allergen_risk_none": MessageLookupByLibrary.simpleMessage("Free"),
    "announcement_close": MessageLookupByLibrary.simpleMessage("Close"),
    "announcement_open_store": MessageLookupByLibrary.simpleMessage(
      "Go to store",
    ),
    "announcement_open_store_failed": MessageLookupByLibrary.simpleMessage(
      "Unable to open the store. Please search for this app in the store.",
    ),
    "announcement_recheck": MessageLookupByLibrary.simpleMessage("Check again"),
    "announcement_title": MessageLookupByLibrary.simpleMessage("Announcement"),
    "app_error_network": MessageLookupByLibrary.simpleMessage(
      "No network connection. Please check your connection and try again.",
    ),
    "app_error_not_found": MessageLookupByLibrary.simpleMessage(
      "This restaurant could not be found.",
    ),
    "app_error_server": MessageLookupByLibrary.simpleMessage(
      "The server is temporarily unavailable. Please try again later.",
    ),
    "app_error_timeout": MessageLookupByLibrary.simpleMessage(
      "The server took too long to respond. Please try again later.",
    ),
    "app_error_unauthorized": MessageLookupByLibrary.simpleMessage(
      "Unable to access the service (authorization failed).",
    ),
    "apply": MessageLookupByLibrary.simpleMessage("Apply"),
    "auth_error_account_exists_different_credential":
        MessageLookupByLibrary.simpleMessage(
          "An account already exists with a different credential. Please sign in using the original provider",
        ),
    "auth_error_biometric_failed": MessageLookupByLibrary.simpleMessage(
      "Biometric authentication failed, please try again",
    ),
    "auth_error_email_already_in_use": MessageLookupByLibrary.simpleMessage(
      "Email already registered, please use another email to register",
    ),
    "auth_error_email_not_verified": MessageLookupByLibrary.simpleMessage(
      "Email not verified yet. Please check your verification email before signing in",
    ),
    "auth_error_invalid_email": MessageLookupByLibrary.simpleMessage(
      "Invalid email, please enter again",
    ),
    "auth_error_sign_in_failed": MessageLookupByLibrary.simpleMessage(
      "Sign in failed, please try again",
    ),
    "auth_error_user_not_found": MessageLookupByLibrary.simpleMessage(
      "Account not found or not registered, please try again",
    ),
    "auth_error_weak_password": MessageLookupByLibrary.simpleMessage(
      "Password security is low, please use another character combination",
    ),
    "auth_error_wrong_password": MessageLookupByLibrary.simpleMessage(
      "Incorrect password, please try again",
    ),
    "autocomplete_businesses_title": MessageLookupByLibrary.simpleMessage(
      "Businesses",
    ),
    "autocomplete_categories_title": MessageLookupByLibrary.simpleMessage(
      "Categories",
    ),
    "autocomplete_no_results": MessageLookupByLibrary.simpleMessage(
      "No suggestions found",
    ),
    "autocomplete_search_hint": MessageLookupByLibrary.simpleMessage(
      "Search restaurants, cuisines...",
    ),
    "autocomplete_suggestions_title": MessageLookupByLibrary.simpleMessage(
      "Suggestions",
    ),
    "biometric_prompt_reason": MessageLookupByLibrary.simpleMessage(
      "Please authenticate to sign in",
    ),
    "business_hour": MessageLookupByLibrary.simpleMessage("Business Hour"),
    "business_status_closed": MessageLookupByLibrary.simpleMessage("CLOSED"),
    "business_status_open": MessageLookupByLibrary.simpleMessage("OPEN"),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "comments": MessageLookupByLibrary.simpleMessage("Reviews"),
    "confirm": MessageLookupByLibrary.simpleMessage("Ok"),
    "continue_as_guest": MessageLookupByLibrary.simpleMessage(
      "Continue As Guest",
    ),
    "delete_account_email_body": MessageLookupByLibrary.simpleMessage(
      "Dear Team, I am writing to formally request the deletion of my account and all associated personal data. Please find the details of my account:",
    ),
    "delete_account_email_subject": MessageLookupByLibrary.simpleMessage(
      "Request for Account Deletion and Data Removal",
    ),
    "delete_account_title": MessageLookupByLibrary.simpleMessage(
      "Delete Account",
    ),
    "dish_card_ingredients_prefix": MessageLookupByLibrary.simpleMessage(
      "Main Ingredients: ",
    ),
    "dish_card_spice_level_prefix": MessageLookupByLibrary.simpleMessage(
      "Spiciness: ",
    ),
    "dish_category_appetizer": MessageLookupByLibrary.simpleMessage(
      "Appetizer",
    ),
    "dish_category_beverage": MessageLookupByLibrary.simpleMessage("Beverage"),
    "dish_category_dessert": MessageLookupByLibrary.simpleMessage("Dessert"),
    "dish_category_main": MessageLookupByLibrary.simpleMessage("Main"),
    "dish_category_other": MessageLookupByLibrary.simpleMessage("Other"),
    "dish_category_soup": MessageLookupByLibrary.simpleMessage("Soup"),
    "email_invalid_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Please input email",
    ),
    "email_invalid_hint_title": MessageLookupByLibrary.simpleMessage(
      "Email Account",
    ),
    "email_signup_success_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Account created successfully, please receive the confirmation link in the email and verification",
    ),
    "email_signup_success_hint_title": MessageLookupByLibrary.simpleMessage(
      "Email signup successfully",
    ),
    "empty_data_retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "empty_data_subtitle": MessageLookupByLibrary.simpleMessage(
      "Try adjusting your keywords or filters",
    ),
    "empty_data_title": MessageLookupByLibrary.simpleMessage(
      "No Data Available",
    ),
    "error": MessageLookupByLibrary.simpleMessage("Error"),
    "error_and_retry": MessageLookupByLibrary.simpleMessage(
      "Please retry again.",
    ),
    "favorite_store_add": MessageLookupByLibrary.simpleMessage(
      "Add in favorite list",
    ),
    "favorite_store_remove": MessageLookupByLibrary.simpleMessage(
      "Remove from favorite list",
    ),
    "favorite_store_toggle_failed": MessageLookupByLibrary.simpleMessage(
      "Failed to update favorites. Please try again later.",
    ),
    "favorite_stores": MessageLookupByLibrary.simpleMessage("favorite stores"),
    "filter_business_hour": MessageLookupByLibrary.simpleMessage(
      "Business Hour",
    ),
    "filter_cuisine_all": MessageLookupByLibrary.simpleMessage("All"),
    "filter_cuisine_category": MessageLookupByLibrary.simpleMessage(
      "Cuisine Category",
    ),
    "filter_open_now": MessageLookupByLibrary.simpleMessage("Open Now"),
    "filter_open_now_subtitle": MessageLookupByLibrary.simpleMessage(
      "Show only restaurants open right now (ignores specific time)",
    ),
    "filter_price": MessageLookupByLibrary.simpleMessage("Price Rule"),
    "filter_price_level1": MessageLookupByLibrary.simpleMessage("\$"),
    "filter_price_level2": MessageLookupByLibrary.simpleMessage("\$\$"),
    "filter_price_level3": MessageLookupByLibrary.simpleMessage("\$\$\$"),
    "filter_price_level4": MessageLookupByLibrary.simpleMessage("\$\$\$\$"),
    "filter_radius_kilometers": m3,
    "filter_radius_meters": m4,
    "filter_radius_unlimited": MessageLookupByLibrary.simpleMessage(
      "Unlimited",
    ),
    "filter_rules": MessageLookupByLibrary.simpleMessage("Filter Rules"),
    "filter_search_radius": MessageLookupByLibrary.simpleMessage(
      "Search Radius",
    ),
    "filter_sorting_rating": MessageLookupByLibrary.simpleMessage("Rating"),
    "filter_sorting_review_count": MessageLookupByLibrary.simpleMessage(
      "Review Count",
    ),
    "filter_sorting_rule": MessageLookupByLibrary.simpleMessage("Sorting Rule"),
    "filter_sorting_rule_best_match": MessageLookupByLibrary.simpleMessage(
      "Best Match",
    ),
    "filter_sorting_rule_distance": MessageLookupByLibrary.simpleMessage(
      "Distance",
    ),
    "food_crawl_add_calendar_btn": MessageLookupByLibrary.simpleMessage(
      "Add to Calendar",
    ),
    "food_crawl_date_label": MessageLookupByLibrary.simpleMessage("Date"),
    "food_crawl_failed_hint": MessageLookupByLibrary.simpleMessage(
      "Failed to generate itinerary. Please try again.",
    ),
    "food_crawl_generate_btn": MessageLookupByLibrary.simpleMessage(
      "Generate Itinerary",
    ),
    "food_crawl_launch_failed": MessageLookupByLibrary.simpleMessage(
      "Unable to open external link",
    ),
    "food_crawl_loading_hint": MessageLookupByLibrary.simpleMessage(
      "Checking opening hours and planning your route...",
    ),
    "food_crawl_max_selection_hint": MessageLookupByLibrary.simpleMessage(
      "You can select up to 4 restaurants",
    ),
    "food_crawl_min_favors_hint": MessageLookupByLibrary.simpleMessage(
      "Save at least 2 favorite restaurants to plan a food crawl",
    ),
    "food_crawl_mode_drive": MessageLookupByLibrary.simpleMessage("Drive"),
    "food_crawl_mode_transit": MessageLookupByLibrary.simpleMessage("Transit"),
    "food_crawl_mode_walk": MessageLookupByLibrary.simpleMessage("Walk"),
    "food_crawl_open_maps_btn": MessageLookupByLibrary.simpleMessage(
      "Open Route in Google Maps",
    ),
    "food_crawl_recommended_prefix": MessageLookupByLibrary.simpleMessage(
      "Try: ",
    ),
    "food_crawl_retry_btn": MessageLookupByLibrary.simpleMessage("Retry"),
    "food_crawl_select_at_least_two": MessageLookupByLibrary.simpleMessage(
      "Select at least 2 restaurants",
    ),
    "food_crawl_selection_title": m5,
    "food_crawl_sheet_title": MessageLookupByLibrary.simpleMessage(
      "AI Food Crawl Itinerary",
    ),
    "food_crawl_start_time_label": MessageLookupByLibrary.simpleMessage(
      "Start Time",
    ),
    "food_crawl_tips_title": MessageLookupByLibrary.simpleMessage("Tips"),
    "food_crawl_tooltip": MessageLookupByLibrary.simpleMessage(
      "AI Food Crawl Planner",
    ),
    "food_maps_add_sheet_create_new": MessageLookupByLibrary.simpleMessage(
      "Create New Map & Add",
    ),
    "food_maps_add_sheet_submit": MessageLookupByLibrary.simpleMessage(
      "Add to Selected Map",
    ),
    "food_maps_add_sheet_title": MessageLookupByLibrary.simpleMessage(
      "Add to Collaborative Map",
    ),
    "food_maps_add_to_map_tooltip": MessageLookupByLibrary.simpleMessage(
      "Add to Food Map",
    ),
    "food_maps_added_success": m6,
    "food_maps_already_in_map": m7,
    "food_maps_already_member": m8,
    "food_maps_code_copied": m9,
    "food_maps_copy_code_tooltip": MessageLookupByLibrary.simpleMessage(
      "Copy Invite Code",
    ),
    "food_maps_create_action": MessageLookupByLibrary.simpleMessage(
      "Create Map",
    ),
    "food_maps_create_dialog_title": MessageLookupByLibrary.simpleMessage(
      "Create Collaborative Map",
    ),
    "food_maps_created_success": m10,
    "food_maps_delete_confirm": m11,
    "food_maps_delete_map": MessageLookupByLibrary.simpleMessage("Delete Map"),
    "food_maps_deleted_success": MessageLookupByLibrary.simpleMessage(
      "Food map deleted",
    ),
    "food_maps_description_hint": MessageLookupByLibrary.simpleMessage(
      "Briefly describe this food map",
    ),
    "food_maps_description_label": MessageLookupByLibrary.simpleMessage(
      "Description (optional)",
    ),
    "food_maps_detail_empty": MessageLookupByLibrary.simpleMessage(
      "No restaurants yet. Add from restaurant details or import from favorites!",
    ),
    "food_maps_edit_note": MessageLookupByLibrary.simpleMessage(
      "Edit Recommendation Note",
    ),
    "food_maps_empty_subtitle": MessageLookupByLibrary.simpleMessage(
      "Create a themed food map or enter a friend\'s invite code to collaborate",
    ),
    "food_maps_empty_title": MessageLookupByLibrary.simpleMessage(
      "No collaborative food maps yet",
    ),
    "food_maps_error_generic": MessageLookupByLibrary.simpleMessage(
      "Something went wrong, please try again",
    ),
    "food_maps_error_invalid_input": MessageLookupByLibrary.simpleMessage(
      "Please check your input and character limits",
    ),
    "food_maps_error_invalid_invite_code": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid 8-character invite code",
    ),
    "food_maps_error_item_not_found": MessageLookupByLibrary.simpleMessage(
      "This restaurant is no longer in the map",
    ),
    "food_maps_error_map_not_found": MessageLookupByLibrary.simpleMessage(
      "Food map or invite code not found",
    ),
    "food_maps_error_permission_denied": MessageLookupByLibrary.simpleMessage(
      "You do not have permission for this action",
    ),
    "food_maps_import_already_added": MessageLookupByLibrary.simpleMessage(
      "Already added",
    ),
    "food_maps_import_favorites_action": MessageLookupByLibrary.simpleMessage(
      "Import Favorites",
    ),
    "food_maps_import_favorites_empty": MessageLookupByLibrary.simpleMessage(
      "No favorite restaurants available to import",
    ),
    "food_maps_import_favorites_title": MessageLookupByLibrary.simpleMessage(
      "Import from Favorites",
    ),
    "food_maps_import_submit": m12,
    "food_maps_import_success": m13,
    "food_maps_invite_code_hint": MessageLookupByLibrary.simpleMessage(
      "Enter invite code from a friend",
    ),
    "food_maps_invite_code_label": MessageLookupByLibrary.simpleMessage(
      "8-Character Invite Code",
    ),
    "food_maps_item_count": m14,
    "food_maps_join_action": MessageLookupByLibrary.simpleMessage(
      "Join with Code",
    ),
    "food_maps_join_dialog_title": MessageLookupByLibrary.simpleMessage(
      "Join Food Map",
    ),
    "food_maps_joined_success": m15,
    "food_maps_leave_confirm": m16,
    "food_maps_leave_map": MessageLookupByLibrary.simpleMessage("Leave Map"),
    "food_maps_left_success": MessageLookupByLibrary.simpleMessage(
      "Left food map",
    ),
    "food_maps_member_count": m17,
    "food_maps_name_hint": MessageLookupByLibrary.simpleMessage(
      "e.g. Late Night Ramen Spots",
    ),
    "food_maps_name_label": MessageLookupByLibrary.simpleMessage("Map Name"),
    "food_maps_no_coordinates": MessageLookupByLibrary.simpleMessage(
      "No restaurants with coordinates yet. Switch back to list view.",
    ),
    "food_maps_note_hint": MessageLookupByLibrary.simpleMessage(
      "Share must-order dishes or tips...",
    ),
    "food_maps_note_label": MessageLookupByLibrary.simpleMessage(
      "Recommendation Note (optional)",
    ),
    "food_maps_note_updated": MessageLookupByLibrary.simpleMessage(
      "Recommendation note updated",
    ),
    "food_maps_owner_badge": MessageLookupByLibrary.simpleMessage("Owner"),
    "food_maps_recommended_by": m18,
    "food_maps_remove_restaurant": MessageLookupByLibrary.simpleMessage(
      "Remove Restaurant",
    ),
    "food_maps_remove_restaurant_confirm": m19,
    "food_maps_restaurant_removed": MessageLookupByLibrary.simpleMessage(
      "Restaurant removed",
    ),
    "food_maps_title": MessageLookupByLibrary.simpleMessage("Food Maps"),
    "food_maps_toggle_list_view": MessageLookupByLibrary.simpleMessage(
      "List View",
    ),
    "food_maps_toggle_map_view": MessageLookupByLibrary.simpleMessage(
      "Map View",
    ),
    "information_section_title": MessageLookupByLibrary.simpleMessage(
      "Information",
    ),
    "keyword_search": MessageLookupByLibrary.simpleMessage("Keyword Search"),
    "keyword_search_hint": MessageLookupByLibrary.simpleMessage(
      "Store/Category/Street...",
    ),
    "list_mode": MessageLookupByLibrary.simpleMessage("List Mode"),
    "loading": MessageLookupByLibrary.simpleMessage("Loading..."),
    "logout_section_title": MessageLookupByLibrary.simpleMessage("Logout"),
    "main_page_title": MessageLookupByLibrary.simpleMessage("FindRestaurant"),
    "map_mode": MessageLookupByLibrary.simpleMessage("Map Mode"),
    "map_my_loc_title": MessageLookupByLibrary.simpleMessage("I am here"),
    "master_detail_placeholder": MessageLookupByLibrary.simpleMessage(
      "Select an item from the list to view details",
    ),
    "menu_vision_btn_camera": MessageLookupByLibrary.simpleMessage(
      "Take Photo to Recognize",
    ),
    "menu_vision_btn_gallery": MessageLookupByLibrary.simpleMessage(
      "Choose from Gallery",
    ),
    "menu_vision_btn_gallery_short": MessageLookupByLibrary.simpleMessage(
      "Gallery",
    ),
    "menu_vision_btn_reselect_gallery": MessageLookupByLibrary.simpleMessage(
      "Choose from gallery",
    ),
    "menu_vision_btn_retake": MessageLookupByLibrary.simpleMessage("Retake"),
    "menu_vision_btn_retry_photo": MessageLookupByLibrary.simpleMessage(
      "Retry this photo",
    ),
    "menu_vision_btn_take_photo_short": MessageLookupByLibrary.simpleMessage(
      "Camera",
    ),
    "menu_vision_cancelled_subtitle": MessageLookupByLibrary.simpleMessage(
      "Whenever you are ready, click below to start",
    ),
    "menu_vision_cancelled_title": MessageLookupByLibrary.simpleMessage(
      "Photo selection cancelled",
    ),
    "menu_vision_empty_dishes": MessageLookupByLibrary.simpleMessage(
      "No dish items recognized. Please ensure photo is clear and try again",
    ),
    "menu_vision_error_analyze_failed": m20,
    "menu_vision_error_retry_failed": m21,
    "menu_vision_error_unexpected_format": MessageLookupByLibrary.simpleMessage(
      "Unexpected component format",
    ),
    "menu_vision_failure_title": MessageLookupByLibrary.simpleMessage(
      "Recognition Failed",
    ),
    "menu_vision_loading_subtitle": MessageLookupByLibrary.simpleMessage(
      "Translating dishes, marking allergens, and breaking down ingredients. Takes a few seconds",
    ),
    "menu_vision_loading_title": MessageLookupByLibrary.simpleMessage(
      "Gemini is analyzing the menu...",
    ),
    "menu_vision_prompt_subtitle": MessageLookupByLibrary.simpleMessage(
      "Supports cross-border menu translation, ingredient breakdown, allergen alerts, and spiciness analysis",
    ),
    "menu_vision_prompt_title": MessageLookupByLibrary.simpleMessage(
      "Snap Menu, AI Recognizes Instantly",
    ),
    "menu_vision_tab_all": MessageLookupByLibrary.simpleMessage("All"),
    "menu_vision_title": MessageLookupByLibrary.simpleMessage(
      "AI Menu Visual Translation",
    ),
    "menu_vision_tooltip_camera": MessageLookupByLibrary.simpleMessage(
      "Take photo",
    ),
    "menu_vision_tooltip_close": MessageLookupByLibrary.simpleMessage("Close"),
    "menu_vision_tooltip_gallery": MessageLookupByLibrary.simpleMessage(
      "Choose from gallery",
    ),
    "navigation_choice": MessageLookupByLibrary.simpleMessage(
      "Navigation Choice",
    ),
    "note_detail_title": MessageLookupByLibrary.simpleMessage("Note Detail"),
    "note_restaurant_sheet_error": MessageLookupByLibrary.simpleMessage(
      "Unable to load restaurant summary",
    ),
    "note_restaurant_sheet_open_maps": MessageLookupByLibrary.simpleMessage(
      "Navigate with Google Maps",
    ),
    "note_restaurant_sheet_unlinked_hint": MessageLookupByLibrary.simpleMessage(
      "This note isn\'t linked to a restaurant profile yet. You can still navigate via Google Maps.",
    ),
    "note_restaurant_sheet_view_detail": MessageLookupByLibrary.simpleMessage(
      "View Restaurant Details",
    ),
    "note_video_error": MessageLookupByLibrary.simpleMessage(
      "Failed to load video",
    ),
    "notes_feed_empty": MessageLookupByLibrary.simpleMessage(
      "No foodie notes yet",
    ),
    "notes_feed_title": MessageLookupByLibrary.simpleMessage("Foodie Notes"),
    "open_in_yelp": MessageLookupByLibrary.simpleMessage("Open in Yelp"),
    "passwd_invalid_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Please input password",
    ),
    "passwd_invalid_hint_title": MessageLookupByLibrary.simpleMessage(
      "Password",
    ),
    "photo_viewer_title": MessageLookupByLibrary.simpleMessage("Photo Viewer"),
    "restaurant_detail_menu_vision_tooltip":
        MessageLookupByLibrary.simpleMessage("AI Menu Vision Recognition"),
    "review_count_suffix": MessageLookupByLibrary.simpleMessage(" reviews"),
    "review_summary_cons": MessageLookupByLibrary.simpleMessage(
      "Considerations",
    ),
    "review_summary_empty": MessageLookupByLibrary.simpleMessage(
      "No review summary available",
    ),
    "review_summary_failed": MessageLookupByLibrary.simpleMessage(
      "Failed to generate AI review summary",
    ),
    "review_summary_highlights": MessageLookupByLibrary.simpleMessage(
      "Highlights",
    ),
    "review_summary_pros": MessageLookupByLibrary.simpleMessage("Pros"),
    "review_summary_retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "review_summary_title": MessageLookupByLibrary.simpleMessage(
      "AI Review Intelligence",
    ),
    "route_navigation": MessageLookupByLibrary.simpleMessage(
      "Route Navigation",
    ),
    "settings_title": MessageLookupByLibrary.simpleMessage("Settings"),
    "signin_btn_title": MessageLookupByLibrary.simpleMessage("SignIn"),
    "signin_header_subtitle": MessageLookupByLibrary.simpleMessage(
      "Your premium dining concierge.",
    ),
    "signin_or_signup_title": MessageLookupByLibrary.simpleMessage(
      "SignIn / SignUp",
    ),
    "signin_page_title": MessageLookupByLibrary.simpleMessage("SignIn/SignUp"),
    "signin_success_msg": MessageLookupByLibrary.simpleMessage(
      "SignIn successfully",
    ),
    "signinup_with_apple": MessageLookupByLibrary.simpleMessage(
      "Continue with Apple",
    ),
    "signinup_with_apple_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Apple SignIn",
    ),
    "signinup_with_fb": MessageLookupByLibrary.simpleMessage(
      "Continue with Facebook",
    ),
    "signinup_with_fb_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Facebook SignIn",
    ),
    "signinup_with_google": MessageLookupByLibrary.simpleMessage(
      "Continue with Google",
    ),
    "signinup_with_google_hint_msg": MessageLookupByLibrary.simpleMessage(
      "Google SignIn",
    ),
    "signup_title": MessageLookupByLibrary.simpleMessage("SignUp"),
    "street_view": MessageLookupByLibrary.simpleMessage("Street View"),
    "version_tile_title": MessageLookupByLibrary.simpleMessage("Version"),
    "weekday_friday": MessageLookupByLibrary.simpleMessage("Friday"),
    "weekday_monday": MessageLookupByLibrary.simpleMessage("Monday"),
    "weekday_saturday": MessageLookupByLibrary.simpleMessage("Saturday"),
    "weekday_sunday": MessageLookupByLibrary.simpleMessage("Sunday"),
    "weekday_thursday": MessageLookupByLibrary.simpleMessage("Thursday"),
    "weekday_tuesday": MessageLookupByLibrary.simpleMessage("Tuesday"),
    "weekday_wednesday": MessageLookupByLibrary.simpleMessage("Wednesday"),
  };
}
