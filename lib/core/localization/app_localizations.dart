import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import 'ar_strings.dart';
import 'en_strings.dart';

/// Bilingual (Arabic / English) localization delegate and lookup helper for Kitabi.
///
/// Access translations anywhere inside a widget tree via `context.l10n` or
/// `AppLocalizations.of(context)`.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
  ];

  static AppLocalizations of(BuildContext context) {
    final instance =
        Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(instance != null, 'AppLocalizations not found in widget tree.');
    return instance!;
  }

  static final Map<String, Map<String, String>> _localizedValues = {
    'en': enStrings,
    'ar': arStrings,
  };

  bool get isArabic => locale.languageCode == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  /// Looks up a translation key directly for the active [locale], falling back
  /// gracefully to English if missing.
  String translate(String key, [Map<String, String>? params]) {
    final activeMap =
        _localizedValues[locale.languageCode] ?? _localizedValues['en']!;
    var value = activeMap[key] ?? _localizedValues['en']![key] ?? key;

    if (params != null) {
      params.forEach((paramKey, paramValue) {
        value = value.replaceAll('{$paramKey}', paramValue);
      });
    }
    return value;
  }

  /// Resolves a key for an explicit [languageCode] without needing a [BuildContext].
  /// Helpful inside core layers such as Dio interceptors and mock repositories.
  static String translateForLocale(String languageCode, String key) {
    final activeMap =
        _localizedValues[languageCode] ?? _localizedValues['en']!;
    return activeMap[key] ?? _localizedValues['en']![key] ?? key;
  }

  // Typed Getters — Brand & App
  String get appName => translate('app_name');
  String get appNameDual => translate('app_name_dual');
  String get appTagline => translate('app_tagline');
  String get languageEn => translate('language_en');
  String get languageAr => translate('language_ar');
  String get switchLanguageTooltip => translate('switch_language_tooltip');
  String get appVersionLabel => translate('app_version_label');

  // Splash
  String get splashLoading => translate('splash_loading');
  String get splashBismillah => translate('splash_bismillah');

  // Common
  String get commonContinue => translate('common_continue');
  String get commonCancel => translate('common_cancel');
  String get commonRetry => translate('common_retry');
  String get commonSave => translate('common_save');
  String get commonClose => translate('common_close');
  String get commonLoading => translate('common_loading');
  String get commonMockMode => translate('common_mock_mode');
  String get commonLiveApi => translate('common_live_api');
  String get commonAvailable => translate('common_available');
  String get commonBorrowed => translate('common_borrowed');
  String get commonOverdue => translate('common_overdue');
  String get commonPending => translate('common_pending');
  String get commonNotProvided => translate('common_not_provided');
  String get commonUpcomingBadge => translate('common_upcoming_badge');

  // Auth
  String get authSignIn => translate('auth_sign_in');
  String get authRegister => translate('auth_register');
  String get authLoginWelcome => translate('auth_login_welcome');
  String get authLoginSubtitle => translate('auth_login_subtitle');
  String get authRegisterTitle => translate('auth_register_title');
  String get authRegisterSubtitle => translate('auth_register_subtitle');
  String get authPhoneLabel => translate('auth_phone_label');
  String get authPhoneHint => translate('auth_phone_hint');
  String get authPasswordLabel => translate('auth_password_label');
  String get authPasswordHint => translate('auth_password_hint');
  String get authConfirmPasswordLabel =>
      translate('auth_confirm_password_label');
  String get authConfirmPasswordHint =>
      translate('auth_confirm_password_hint');
  String get authFullNameLabel => translate('auth_full_name_label');
  String get authFullNameHint => translate('auth_full_name_hint');
  String get authLocationLabel => translate('auth_location_label');
  String get authLocationHint => translate('auth_location_hint');
  String get authPaymentLabel => translate('auth_payment_label');
  String get authPaymentHint => translate('auth_payment_hint');
  String get authNoAccountPrompt => translate('auth_no_account_prompt');
  String get authCreateBorrowerCta => translate('auth_create_borrower_cta');
  String get authHaveAccountPrompt => translate('auth_have_account_prompt');
  String get authLoginCta => translate('auth_login_cta');
  String get authDemoBarTitle => translate('auth_demo_bar_title');
  String get authFillBorrower => translate('auth_fill_borrower');
  String get authFillOwner => translate('auth_fill_owner');
  String get authRegisterSuccess => translate('auth_register_success');
  String get authSectionAccount => translate('auth_section_account');
  String get authSectionDelivery => translate('auth_section_delivery');
  String get authSectionSecurity => translate('auth_section_security');
  String get authPasswordWeak => translate('auth_password_weak');
  String get authPasswordMedium => translate('auth_password_medium');
  String get authPasswordStrong => translate('auth_password_strong');
  String get authPasswordMatch => translate('auth_password_match');
  String get authProgressLabel => translate('auth_progress_label');
  String get authLoginCardHint => translate('auth_login_card_hint');
  String get authAccountTypeLabel => translate('auth_account_type_label');
  String get authRoleCustomer => translate('auth_role_customer');
  String get authRoleCustomerSub => translate('auth_role_customer_sub');
  String get authRoleLibraryOwner => translate('auth_role_library_owner');
  String get authRoleLibraryOwnerSub =>
      translate('auth_role_library_owner_sub');
  String get authLibraryNameLabel => translate('auth_library_name_label');
  String get authLibraryNameHint => translate('auth_library_name_hint');
  String get authErrorLibraryNameRequired =>
      translate('auth_error_library_name_required');
  String get authLibraryAddressOptionalLabel =>
      translate('auth_library_address_optional_label');
  String get authLibraryAddressHint => translate('auth_library_address_hint');
  String get authSectionLibrary => translate('auth_section_library');
  String get authSectionLibraryLocation =>
      translate('auth_section_library_location');
  String get authOwnerRegisterSuccess =>
      translate('auth_owner_register_success');
  String get authOwnerRegisterSubtitle =>
      translate('auth_owner_register_subtitle');
  String get commonOptionalTag => translate('common_optional_tag');

  // Library Real Map Picker & Viewer
  String get mapPickLocationTitle => translate('map_pick_location_title');
  String get mapPickLocationSubtitle => translate('map_pick_location_subtitle');
  String get mapPickLocationCta => translate('map_pick_location_cta');
  String get mapChangeLocationCta => translate('map_change_location_cta');
  String get mapRemoveLocationCta => translate('map_remove_location_cta');
  String get mapPickerSheetTitle => translate('map_picker_sheet_title');
  String get mapPickerInstruction => translate('map_picker_instruction');
  String get mapSearchPlaceholder => translate('map_search_placeholder');
  String get mapSearchNoResults => translate('map_search_no_results');
  String get mapSearchHintsHeader => translate('map_search_hints_header');
  String get mapSearchTypeHint => translate('map_search_type_hint');
  String get mapSearchNetworkError => translate('map_search_network_error');
  String get mapQuickAreasLabel => translate('map_quick_areas_label');
  String get mapConfirmLocationBtn => translate('map_confirm_location_btn');
  String get mapSelectedCoordinates => translate('map_selected_coordinates');
  String get mapLocationPinnedBadge => translate('map_location_pinned_badge');
  String get mapLibraryLocationHeading =>
      translate('map_library_location_heading');
  String get mapViewFullMapBtn => translate('map_view_full_map_btn');
  String get mapOpenInMapsBtn => translate('map_open_in_maps_btn');
  String get mapViewerSheetTitle => translate('map_viewer_sheet_title');
  String get mapOpenExternalError => translate('map_open_external_error');
  String get authErrorNameRequired => translate('auth_error_name_required');
  String get authErrorPhoneRequired => translate('auth_error_phone_required');
  String get authErrorPhoneInvalid => translate('auth_error_phone_invalid');
  String get authErrorLocationRequired =>
      translate('auth_error_location_required');
  String get authErrorPaymentRequired =>
      translate('auth_error_payment_required');
  String get authErrorPasswordRequired =>
      translate('auth_error_password_required');
  String get authErrorPasswordShort => translate('auth_error_password_short');
  String get authErrorPasswordMismatch =>
      translate('auth_error_password_mismatch');

  // Roles
  String get roleBorrower => translate('role_borrower');
  String get roleOwner => translate('role_owner');

  // Profile & Edit Profile Sheet
  String get profileTitle => translate('profile_title');
  String get profileEditBtn => translate('profile_edit_btn');
  String get profileEditSheetTitle => translate('profile_edit_sheet_title');
  String get profileEditSheetSubtitle =>
      translate('profile_edit_sheet_subtitle');
  String get profileUpdatedSuccess => translate('profile_updated_success');
  String get profileSectionDetails => translate('profile_section_details');
  String get profileSectionPreferences =>
      translate('profile_section_preferences');
  String get profileLanguageLabel => translate('profile_language_label');
  String get profileLanguageDesc => translate('profile_language_desc');
  String get profileDataModeLabel => translate('profile_data_mode_label');
  String get profileLogoutBtn => translate('profile_logout_btn');
  String get profileLogoutConfirmTitle =>
      translate('profile_logout_confirm_title');
  String get profileLogoutConfirmBody =>
      translate('profile_logout_confirm_body');
  String get profileLogoutConfirmAction =>
      translate('profile_logout_confirm_action');

  // Shell Tabs & Placeholders
  String get navLibrary => translate('nav_library');
  String get navInventory => translate('nav_inventory');
  String get navOrders => translate('nav_orders');
  String get navFavorites => translate('nav_favorites');
  String get navReports => translate('nav_reports');
  String get navProfile => translate('nav_profile');
  String get booksCatalog => translate('books_catalog');
  String get ownerInventoryTitle => translate('owner_inventory_title');
  String get ordersTitle => translate('orders_title');
  String get favoritesTitle => translate('favorites_title');
  String get notificationsTitle => translate('notifications_title');
  String get reportsTitle => translate('reports_title');
  String get placeholderBooksDesc => translate('placeholder_books_desc');
  String get placeholderInventoryDesc =>
      translate('placeholder_inventory_desc');
  String get placeholderOrdersDesc => translate('placeholder_orders_desc');
  String get placeholderFavoritesDesc =>
      translate('placeholder_favorites_desc');
  String get placeholderReportsDesc => translate('placeholder_reports_desc');

  // Books Catalog & Search
  String catalogGreeting(String name) =>
      translate('catalog_greeting', {'name': name});
  String get catalogBorrowerSubtitle => translate('catalog_borrower_subtitle');
  String get catalogOwnerSubtitle => translate('catalog_owner_subtitle');
  String get catalogSearchHint => translate('catalog_search_hint');
  String get catalogClearSearch => translate('catalog_clear_search');
  String get catalogAllCategories => translate('catalog_all_categories');
  String get catalogNotificationsTooltip =>
      translate('catalog_notifications_tooltip');
  String get catalogAddBook => translate('catalog_add_book');
  String get catalogAddBookStep5Toast =>
      translate('catalog_add_book_step5_toast');
  String get catalogEmptyTitle => translate('catalog_empty_title');
  String get catalogEmptySubtitle => translate('catalog_empty_subtitle');
  String get catalogResetFilters => translate('catalog_reset_filters');
  String catalogAvailableCount(int count) =>
      translate('catalog_available_count', {'count': '$count'});
  String get catalogOutOfStock => translate('catalog_out_of_stock');
  String catalogBooksCountLabel(int count) =>
      translate('catalog_books_count_label', {'count': '$count'});
  String get catalogLoadErrorTitle => translate('catalog_load_error_title');
  String get currencySymbol => translate('currency_symbol');
  String formatPrice(double price) {
    final formatted = NumberFormat('#,##0.##', 'en').format(price);
    return '$formatted $currencySymbol';
  }

  // Book Details
  String get bookDetailsTitle => translate('book_details_title');
  String get bookDetailsPriceLabel => translate('book_details_price_label');
  String get bookDetailsAvailableLabel =>
      translate('book_details_available_label');
  String get bookDetailsCategoryLabel =>
      translate('book_details_category_label');
  String get bookDetailsAboutHeading =>
      translate('book_details_about_heading');
  String bookDetailsByAuthor(String author) =>
      translate('book_details_by_author', {'author': author});
  String get bookDetailsRequestBorrow =>
      translate('book_details_request_borrow');
  String get bookDetailsStep4Notice => translate('book_details_step4_notice');
  String get bookDetailsOwnerStep5Notice =>
      translate('book_details_owner_step5_notice');
  String get bookDetailsNotFound => translate('book_details_not_found');

  // Favorites
  String get favoritesSubtitle => translate('favorites_subtitle');
  String get favoritesEmptyTitle => translate('favorites_empty_title');
  String get favoritesEmptySubtitle => translate('favorites_empty_subtitle');
  String get favoritesExploreLibrary => translate('favorites_explore_library');
  String get favoritesAddedToast => translate('favorites_added_toast');
  String get favoritesRemovedToast => translate('favorites_removed_toast');
  String get favoritesToggleTooltip => translate('favorites_toggle_tooltip');

  // Borrowing Basket & Orders (Step 4)
  String get orderStatusPreparing => translate('order_status_preparing');
  String get orderStatusSent => translate('order_status_sent');
  String get orderStatusReceived => translate('order_status_received');
  String get paymentStatusUnpaid => translate('payment_status_unpaid');
  String get paymentStatusPaid => translate('payment_status_paid');
  String get bookDetailsAddedToBasket =>
      translate('book_details_added_to_basket');
  String get bookDetailsAddedToast => translate('book_details_added_toast');
  String get bookDetailsViewBasket => translate('book_details_view_basket');
  String get cartTitle => translate('cart_title');
  String get cartSubtitle => translate('cart_subtitle');
  String get cartEmptyTitle => translate('cart_empty_title');
  String get cartEmptySubtitle => translate('cart_empty_subtitle');
  String get cartBrowseBooks => translate('cart_browse_books');
  String get cartReturnDateLabel => translate('cart_return_date_label');
  String cartDaysDuration(int days) =>
      translate('cart_days_duration', {'days': '$days'});
  String get cartChangeDateHint => translate('cart_change_date_hint');
  String get cartDeliveryPaymentSection =>
      translate('cart_delivery_payment_section');
  String get cartTotalBooksLabel => translate('cart_total_books_label');
  String get cartTotalCostLabel => translate('cart_total_cost_label');
  String get cartConfirmButton => translate('cart_confirm_button');
  String get cartRemoveItemTooltip => translate('cart_remove_item_tooltip');
  String get cartMaxStockReached => translate('cart_max_stock_reached');
  String get cartOutOfStockError => translate('cart_out_of_stock_error');
  String get cartSuccessTitle => translate('cart_success_title');
  String cartSuccessBody(String orderNumber) =>
      translate('cart_success_body', {'orderNumber': orderNumber});
  String get cartGoToOrders => translate('cart_go_to_orders');
  String get cartContinueBrowsing => translate('cart_continue_browsing');
  String get cartBasketTooltip => translate('cart_basket_tooltip');
  String get cartClearAll => translate('cart_clear_all');
  String get ordersSubtitle => translate('orders_subtitle');
  String get ordersFilterAll => translate('orders_filter_all');
  String get ordersFilterActive => translate('orders_filter_active');
  String get ordersFilterArchive => translate('orders_filter_archive');
  String get ordersEmptyAllTitle => translate('orders_empty_all_title');
  String get ordersEmptyAllSubtitle => translate('orders_empty_all_subtitle');
  String get ordersEmptyActiveTitle => translate('orders_empty_active_title');
  String get ordersEmptyActiveSubtitle =>
      translate('orders_empty_active_subtitle');
  String get ordersEmptyArchiveTitle => translate('orders_empty_archive_title');
  String get ordersEmptyArchiveSubtitle =>
      translate('orders_empty_archive_subtitle');
  String get ordersUpdateStatusBtn => translate('orders_update_status_btn');
  String ordersNearestReturn(String date) =>
      translate('orders_nearest_return', {'date': date});
  String ordersItemsCount(int count) => count == 1
      ? translate('orders_single_item')
      : translate('orders_items_count', {'count': '$count'});
  String get orderDetailsTitle => translate('order_details_title');
  String get orderDetailsNotFound => translate('order_details_not_found');
  String get orderDetailsTimelineHeading =>
      translate('order_details_timeline_heading');
  String get orderDetailsStatusSwitcherHeading =>
      translate('order_details_status_switcher_heading');
  String get orderDetailsStatusSwitcherHint =>
      translate('order_details_status_switcher_hint');
  String get orderDetailsSentStockNotice =>
      translate('order_details_sent_stock_notice');
  String get orderDetailsStockDeductedBadge =>
      translate('order_details_stock_deducted_badge');
  String get orderDetailsConfirmStatusTitle =>
      translate('order_details_confirm_status_title');
  String orderDetailsConfirmStatusBody(String orderNumber, String status) =>
      translate('order_details_confirm_status_body', {
        'orderNumber': orderNumber,
        'status': status,
      });
  String orderDetailsConfirmSentBody(String orderNumber) =>
      translate('order_details_confirm_sent_body', {'orderNumber': orderNumber});
  String orderDetailsStatusUpdated(String status) =>
      translate('order_details_status_updated', {'status': status});
  String get orderDetailsBooksHeading =>
      translate('order_details_books_heading');
  String get orderDetailsSummaryHeading =>
      translate('order_details_summary_heading');
  String orderDetailsQtyLabel(int count) =>
      translate('order_details_qty_label', {'count': '$count'});
  String orderDetailsDaysRemaining(int days) =>
      translate('order_details_days_remaining', {'days': '$days'});
  String get orderDetailsDueToday => translate('order_details_due_today');
  String orderDetailsOverdueDays(int days) =>
      translate('order_details_overdue_days', {'days': '$days'});
  String get orderDetailsReturnedLabel =>
      translate('order_details_returned_label');
  String orderDetailsPlacedOn(String date) =>
      translate('order_details_placed_on', {'date': date});

  // Owner Inventory, Book Form & Orders Management (Step 5)
  String get bookFormAddTitle => translate('book_form_add_title');
  String get bookFormEditTitle => translate('book_form_edit_title');
  String get bookFormSubtitleAdd => translate('book_form_subtitle_add');
  String get bookFormSubtitleEdit => translate('book_form_subtitle_edit');
  String get bookFormPreviewHeading => translate('book_form_preview_heading');
  String get bookFormDetailsHeading => translate('book_form_details_heading');
  String get bookFormTitleLabel => translate('book_form_title_label');
  String get bookFormTitleHint => translate('book_form_title_hint');
  String get bookFormAuthorLabel => translate('book_form_author_label');
  String get bookFormAuthorHint => translate('book_form_author_hint');
  String get bookFormCategoryLabel => translate('book_form_category_label');
  String get bookFormCategoryHint => translate('book_form_category_hint');
  String get bookFormCategoryExistingHint =>
      translate('book_form_category_existing_hint');
  String get bookFormCategoryIconLabel =>
      translate('book_form_category_icon_label');
  String get bookFormSectionCategory => translate('book_form_section_category');
  String get bookFormSectionInventory =>
      translate('book_form_section_inventory');
  String get bookFormQuantityLabel => translate('book_form_quantity_label');
  String get bookFormPriceLabel => translate('book_form_price_label');
  String get bookFormPriceHint => translate('book_form_price_hint');
  String get bookFormDescriptionLabel =>
      translate('book_form_description_label');
  String get bookFormDescriptionHint => translate('book_form_description_hint');
  String get bookFormCoverUrlLabel => translate('book_form_cover_url_label');
  String get bookFormCoverUrlHint => translate('book_form_cover_url_hint');
  String get bookFormCoverSectionLabel =>
      translate('book_form_cover_section_label');
  String get bookFormCoverUploadTitle =>
      translate('book_form_cover_upload_title');
  String get bookFormCoverUploadSubtitle =>
      translate('book_form_cover_upload_subtitle');
  String get bookFormCoverChangeBtn => translate('book_form_cover_change_btn');
  String get bookFormCoverRemoveBtn => translate('book_form_cover_remove_btn');
  String get bookFormCoverSelectedBadge =>
      translate('book_form_cover_selected_badge');
  String get bookFormCoverPickError => translate('book_form_cover_pick_error');
  String get bookFormSubmitAdd => translate('book_form_submit_add');
  String get bookFormSubmitEdit => translate('book_form_submit_edit');
  String bookFormAddedSuccess(String title) =>
      translate('book_form_added_success', {'title': title});
  String bookFormUpdatedSuccess(String title) =>
      translate('book_form_updated_success', {'title': title});
  String get bookFormErrTitleRequired =>
      translate('book_form_err_title_required');
  String get bookFormErrAuthorRequired =>
      translate('book_form_err_author_required');
  String get bookFormErrCategoryRequired =>
      translate('book_form_err_category_required');
  String get bookFormErrQuantityInvalid =>
      translate('book_form_err_quantity_invalid');
  String get bookFormErrPriceInvalid =>
      translate('book_form_err_price_invalid');
  String get bookFormErrDescriptionRequired =>
      translate('book_form_err_description_required');
  String get bookFormErrCoverUrlInvalid =>
      translate('book_form_err_cover_url_invalid');
  String get bookDetailsEditBtn => translate('book_details_edit_btn');
  String get bookDetailsQuickStockBtn =>
      translate('book_details_quick_stock_btn');
  String get quickStockTitle => translate('quick_stock_title');
  String get quickStockSubtitle => translate('quick_stock_subtitle');
  String get quickStockSaveBtn => translate('quick_stock_save_btn');
  String quickStockUpdatedToast(int count) =>
      translate('quick_stock_updated_toast', {'count': '$count'});
  String get ownerOrdersTitle => translate('owner_orders_title');
  String get ownerOrdersSubtitle => translate('owner_orders_subtitle');
  String get ownerOrdersStatusFilterLabel =>
      translate('owner_orders_status_filter_label');
  String get ownerOrdersPaymentFilterLabel =>
      translate('owner_orders_payment_filter_label');
  String get ownerOrdersAllPayments => translate('owner_orders_all_payments');
  String get ownerOrdersEmptyTitle => translate('owner_orders_empty_title');
  String get ownerOrdersEmptySubtitle =>
      translate('owner_orders_empty_subtitle');
  String get ownerOrdersResetFilters => translate('owner_orders_reset_filters');
  String ownerOrdersPaymentUpdated(String status) =>
      translate('owner_orders_payment_updated', {'status': status});
  String get orderDetailsBorrowerHeading =>
      translate('order_details_borrower_heading');
  String get orderDetailsBorrowerName =>
      translate('order_details_borrower_name');
  String get orderDetailsBorrowerPhone =>
      translate('order_details_borrower_phone');
  String get orderDetailsPaymentToggleHeading =>
      translate('order_details_payment_toggle_heading');
  String get orderDetailsPaymentToggleHint =>
      translate('order_details_payment_toggle_hint');

  // Notifications & Reminders (Step 6)
  String get notificationsSubtitle => translate('notifications_subtitle');
  String get notificationsFilterAll => translate('notifications_filter_all');
  String get notificationsFilterUnread =>
      translate('notifications_filter_unread');
  String get notificationsMarkAllRead =>
      translate('notifications_mark_all_read');
  String get notificationsCheckDeadlines =>
      translate('notifications_check_deadlines');
  String get notificationsEmptyAllTitle =>
      translate('notifications_empty_all_title');
  String get notificationsEmptyAllSubtitle =>
      translate('notifications_empty_all_subtitle');
  String get notificationsEmptyUnreadTitle =>
      translate('notifications_empty_unread_title');
  String get notificationsEmptyUnreadSubtitle =>
      translate('notifications_empty_unread_subtitle');
  String get notificationsDeadlineCheckedNone =>
      translate('notifications_deadline_checked_none');
  String get notificationsAllMarkedRead =>
      translate('notifications_all_marked_read');
  String get notificationsBadgeOverdue =>
      translate('notifications_badge_overdue');
  String get notificationsBadgeDueSoon =>
      translate('notifications_badge_due_soon');
  String get notificationsBadgeNew => translate('notifications_badge_new');
  String get notificationsJustNow => translate('notifications_just_now');
  String notificationsMinutesAgo(int count) =>
      translate('notifications_minutes_ago', {'count': '$count'});
  String notificationsHoursAgo(int count) =>
      translate('notifications_hours_ago', {'count': '$count'});
  String notificationsDaysAgo(int count) =>
      translate('notifications_days_ago', {'count': '$count'});

  // Reports & Analytics (Step 6)
  String get reportsOwnerSubtitle => translate('reports_owner_subtitle');
  String get reportsBorrowerTitle => translate('reports_borrower_title');
  String get reportsBorrowerSubtitle => translate('reports_borrower_subtitle');
  String get reportsRange7d => translate('reports_range_7d');
  String get reportsRange30d => translate('reports_range_30d');
  String get reportsRange3m => translate('reports_range_3m');
  String get reportsRangeYear => translate('reports_range_year');
  String get reportsRangeCustom => translate('reports_range_custom');
  String get reportsKpiTotalOrders => translate('reports_kpi_total_orders');
  String get reportsKpiBorrowedBooks => translate('reports_kpi_borrowed_books');
  String get reportsKpiTotalValue => translate('reports_kpi_total_value');
  String get reportsKpiPaidOrders => translate('reports_kpi_paid_orders');
  String get reportsKpiCompletedOrders =>
      translate('reports_kpi_completed_orders');
  String get reportsBarChartTitle => translate('reports_bar_chart_title');
  String get reportsBarChartSubtitle => translate('reports_bar_chart_subtitle');
  String get reportsLegendOrders => translate('reports_legend_orders');
  String get reportsLegendBooks => translate('reports_legend_books');
  String get reportsDonutChartTitle => translate('reports_donut_chart_title');
  String get reportsDonutChartSubtitle =>
      translate('reports_donut_chart_subtitle');
  String get reportsDonutCenterTotal =>
      translate('reports_donut_center_total');
  String get reportsTopCategoriesTitle =>
      translate('reports_top_categories_title');
  String get reportsTopCategoriesSubtitle =>
      translate('reports_top_categories_subtitle');
  String reportsBooksCountUnit(int count) =>
      translate('reports_books_count_unit', {'count': '$count'});
  String get reportsEmptyTitle => translate('reports_empty_title');
  String get reportsEmptySubtitle => translate('reports_empty_subtitle');
  String get reportsProfileCardTitle => translate('reports_profile_card_title');
  String get reportsProfileCardSubtitle =>
      translate('reports_profile_card_subtitle');

  // Preview Screen
  String get previewTitle => translate('preview_title');
  String get previewSubtitle => translate('preview_subtitle');
  String get previewSectionPalette => translate('preview_section_palette');
  String get previewSectionTypography => translate('preview_section_typography');
  String get previewSectionButtons => translate('preview_section_buttons');
  String get previewSectionInputs => translate('preview_section_inputs');
  String get previewSectionCards => translate('preview_section_cards');
  String get previewSectionShimmer => translate('preview_section_shimmer');
  String get previewSectionNetwork => translate('preview_section_network');
  String get previewFontCaption => translate('preview_font_caption');
  String get previewBookTitleSample => translate('preview_book_title_sample');
  String get previewBookAuthorSample =>
      translate('preview_book_author_sample');
  String get previewBookDescSample => translate('preview_book_desc_sample');
  String get previewBtnPrimary => translate('preview_btn_primary');
  String get previewBtnSecondary => translate('preview_btn_secondary');
  String get previewBtnAccent => translate('preview_btn_accent');
  String get previewBtnToggleLoading =>
      translate('preview_btn_toggle_loading');
  String get previewBtnTriggerError => translate('preview_btn_trigger_error');
  String get previewBtnClearError => translate('preview_btn_clear_error');
  String get previewInputLabel => translate('preview_input_label');
  String get previewInputHint => translate('preview_input_hint');
  String get previewInputErrorSample =>
      translate('preview_input_error_sample');
  String get previewNetworkModeLabel =>
      translate('preview_network_mode_label');
  String get previewNetworkUrlLabel => translate('preview_network_url_label');
  String get previewNetworkLangLabel =>
      translate('preview_network_lang_label');
  String get previewColorParchment => translate('preview_color_parchment');
  String get previewColorIvory => translate('preview_color_ivory');
  String get previewColorBeige => translate('preview_color_beige');
  String get previewColorEspresso => translate('preview_color_espresso');
  String get previewColorGold => translate('preview_color_gold');
  String get previewColorSuccess => translate('preview_color_success');
  String get previewColorWarning => translate('preview_color_warning');
  String get previewColorError => translate('preview_color_error');
  String get previewColorInfo => translate('preview_color_info');

  // Session & Developer Server Settings (Step 7)
  String get authSessionExpiredToast => translate('auth_session_expired_toast');
  String get serverConfigTitle => translate('server_config_title');
  String get serverConfigSubtitle => translate('server_config_subtitle');
  String get serverModeDemoTitle => translate('server_mode_demo_title');
  String get serverModeDemoSubtitle => translate('server_mode_demo_subtitle');
  String get serverModeLiveTitle => translate('server_mode_live_title');
  String get serverModeLiveSubtitle => translate('server_mode_live_subtitle');
  String get serverUrlLabel => translate('server_url_label');
  String get serverUrlHint => translate('server_url_hint');
  String get serverUrlInvalid => translate('server_url_invalid');
  String get serverPresetsLabel => translate('server_presets_label');
  String get serverPresetEmulator => translate('server_preset_emulator');
  String get serverPresetLocalhost => translate('server_preset_localhost');
  String get serverPresetLan => translate('server_preset_lan');
  String get serverTestConnection => translate('server_test_connection');
  String get serverTesting => translate('server_testing');
  String serverConnectedLabel(int ms, String endpoint) => translate(
    'server_connected_label',
    {'ms': '$ms', 'endpoint': endpoint},
  );
  String get serverUnreachableLabel => translate('server_unreachable_label');
  String get serverUnreachableHint => translate('server_unreachable_hint');
  String get serverSaveApply => translate('server_save_apply');
  String get serverAppliedToast => translate('server_applied_toast');

  // Payment Methods & Sham Cash Electronic Payment
  String get paymentMethodCodTitle => translate('payment_method_cod_title');
  String get paymentMethodCodSubtitle =>
      translate('payment_method_cod_subtitle');
  String get paymentMethodShamCashTitle =>
      translate('payment_method_shamcash_title');
  String get paymentMethodShamCashSubtitle =>
      translate('payment_method_shamcash_subtitle');
  String get shamCashOwnerSectionTitle =>
      translate('shamcash_owner_section_title');
  String get shamCashOwnerUploadTitle =>
      translate('shamcash_owner_upload_title');
  String get shamCashOwnerUploadSubtitle =>
      translate('shamcash_owner_upload_subtitle');
  String get shamCashOwnerChangeBtn => translate('shamcash_owner_change_btn');
  String get shamCashOwnerRemoveBtn => translate('shamcash_owner_remove_btn');
  String get shamCashOwnerReadyBadge =>
      translate('shamcash_owner_ready_badge');
  String get shamCashOwnerPickError => translate('shamcash_owner_pick_error');
  String get shamCashCustomerCardTitle =>
      translate('shamcash_customer_card_title');
  String get shamCashCustomerTapZoom =>
      translate('shamcash_customer_tap_zoom');
  String get shamCashCustomerNotAdded =>
      translate('shamcash_customer_not_added');
  String get shamCashRefLabel => translate('shamcash_ref_label');
  String get shamCashRefHint => translate('shamcash_ref_hint');
  String get shamCashRefHelper => translate('shamcash_ref_helper');
  String get shamCashRefRequired => translate('shamcash_ref_required');
  String get shamCashRefSummaryLabel =>
      translate('shamcash_ref_summary_label');
  String get shamCashRefCopyBtn => translate('shamcash_ref_copy_btn');
  String get shamCashRefCopiedToast => translate('shamcash_ref_copied_toast');

  // Onboarding
  String get onboardingSkip => translate('onboarding_skip');
  String get onboardingNext => translate('onboarding_next');
  String get onboardingStart => translate('onboarding_start');
  String get onboardingCreateAccount => translate('onboarding_create_account');
  String get onboardingSlide1Tag => translate('onboarding_slide_1_tag');
  String get onboardingSlide1Title => translate('onboarding_slide_1_title');
  String get onboardingSlide1Subtitle =>
      translate('onboarding_slide_1_subtitle');
  String get onboardingSlide2Tag => translate('onboarding_slide_2_tag');
  String get onboardingSlide2Title => translate('onboarding_slide_2_title');
  String get onboardingSlide2Subtitle =>
      translate('onboarding_slide_2_subtitle');
  String get onboardingSlide3Tag => translate('onboarding_slide_3_tag');
  String get onboardingSlide3Title => translate('onboarding_slide_3_title');
  String get onboardingSlide3Subtitle =>
      translate('onboarding_slide_3_subtitle');

  // Forgot Password & OTP Verification
  String get authForgotPasswordCta => translate('auth_forgot_password_cta');
  String get authForgotTitle => translate('auth_forgot_title');
  String get authForgotSubtitle => translate('auth_forgot_subtitle');
  String get authForgotSendOtpBtn => translate('auth_forgot_send_otp_btn');
  String get authOtpTitle => translate('auth_otp_title');
  String authOtpSubtitle(String phone) =>
      translate('auth_otp_subtitle', {'phone': phone});
  String get authOtpVerifyBtn => translate('auth_otp_verify_btn');
  String get authOtpResendBtn => translate('auth_otp_resend_btn');
  String authOtpResendWait(int seconds) =>
      translate('auth_otp_resend_wait', {'seconds': '$seconds'});
  String get authOtpChangePhone => translate('auth_otp_change_phone');
  String get authOtpSentToast => translate('auth_otp_sent_toast');
  String get authResetTitle => translate('auth_reset_title');
  String get authResetSubtitle => translate('auth_reset_subtitle');
  String get authResetNewPasswordLabel =>
      translate('auth_reset_new_password_label');
  String get authResetNewPasswordHint =>
      translate('auth_reset_new_password_hint');
  String get authResetConfirmPasswordLabel =>
      translate('auth_reset_confirm_password_label');
  String get authResetConfirmPasswordHint =>
      translate('auth_reset_confirm_password_hint');
  String get authResetSubmitBtn => translate('auth_reset_submit_btn');
  String get authResetSuccessToast => translate('auth_reset_success_toast');
  String get authForgotStepPhone => translate('auth_forgot_step_phone');
  String get authForgotStepOtp => translate('auth_forgot_step_otp');
  String get authForgotStepReset => translate('auth_forgot_step_reset');
  String get authErrorPhoneNotFound => translate('auth_error_phone_not_found');
  String get authErrorOtpRequired => translate('auth_error_otp_required');
  String get authErrorOtpInvalid => translate('auth_error_otp_invalid');

  // Registration OTP Verification & Success Animation
  String get authRegisterStepDetails => translate('auth_register_step_details');
  String get authRegisterStepOtp => translate('auth_register_step_otp');
  String get authRegisterOtpTitle => translate('auth_register_otp_title');
  String authRegisterOtpSubtitle(String phone) =>
      translate('auth_register_otp_subtitle', {'phone': phone});
  String get authRegisterOtpVerifyBtn =>
      translate('auth_register_otp_verify_btn');
  String get authRegisterEditDetails => translate('auth_register_edit_details');
  String get authRegisterOtpSuccessLogin =>
      translate('auth_register_otp_success_login');
  String get authOtpVerifiedTitle => translate('auth_otp_verified_title');
  String get authOtpVerifiedRegisterSubtitle =>
      translate('auth_otp_verified_register_subtitle');
  String get authOtpVerifiedResetSubtitle =>
      translate('auth_otp_verified_reset_subtitle');

  // Borrower Order Cancel & Return Countdown
  String get ordersCancelBtn => translate('orders_cancel_btn');
  String get ordersCancelConfirmTitle =>
      translate('orders_cancel_confirm_title');
  String ordersCancelConfirmBody(String orderNumber) =>
      translate('orders_cancel_confirm_body', {'orderNumber': orderNumber});
  String get ordersCancelConfirmAction =>
      translate('orders_cancel_confirm_action');
  String get ordersCancelSuccessToast =>
      translate('orders_cancel_success_toast');
  String get ordersCancelNotAllowed => translate('orders_cancel_not_allowed');
  String get ordersCancelPendingHint => translate('orders_cancel_pending_hint');
  String get ordersReturnCountdownTitle =>
      translate('orders_return_countdown_title');
  String get ordersReturnCountdownCompactTitle =>
      translate('orders_return_countdown_compact_title');
  String get ordersReturnCountdownDays =>
      translate('orders_return_countdown_days');
  String get ordersReturnCountdownHours =>
      translate('orders_return_countdown_hours');
  String get ordersReturnCountdownMinutes =>
      translate('orders_return_countdown_minutes');
  String get ordersReturnCountdownOverdueTitle =>
      translate('orders_return_countdown_overdue_title');
  String get ordersReturnCountdownCompleted =>
      translate('orders_return_countdown_completed');
  String get ordersReturnStartsOnReceive =>
      translate('orders_return_starts_on_receive');

  // Wallet & Top-Up Requests
  String get paymentMethodWalletTitle =>
      translate('payment_method_wallet_title');
  String get paymentMethodWalletSubtitle =>
      translate('payment_method_wallet_subtitle');
  String paymentMethodWalletBalanceBadge(String balance) =>
      translate('payment_method_wallet_balance_badge', {'balance': balance});
  String get paymentMethodWalletInsufficient =>
      translate('payment_method_wallet_insufficient');
  String get paymentMethodWalletTopupLink =>
      translate('payment_method_wallet_topup_link');
  String get walletTitle => translate('wallet_title');
  String get walletSubtitle => translate('wallet_subtitle');
  String get walletBalanceLabel => translate('wallet_balance_label');
  String get walletTopupBtn => translate('wallet_topup_btn');
  String get walletTabRequests => translate('wallet_tab_requests');
  String get walletTabTransactions => translate('wallet_tab_transactions');
  String get walletTopupSheetTitle => translate('wallet_topup_sheet_title');
  String get walletTopupSheetSubtitle =>
      translate('wallet_topup_sheet_subtitle');
  String get walletOwnerAccountTitle => translate('wallet_owner_account_title');
  String get walletOwnerPhoneLabel => translate('wallet_owner_phone_label');
  String get walletAmountLabel => translate('wallet_amount_label');
  String get walletAmountHint => translate('wallet_amount_hint');
  String get walletAmountInvalid => translate('wallet_amount_invalid');
  String get walletTransferRefLabel => translate('wallet_transfer_ref_label');
  String get walletTransferRefHint => translate('wallet_transfer_ref_hint');
  String get walletTransferRefRequired =>
      translate('wallet_transfer_ref_required');
  String get walletNotesLabel => translate('wallet_notes_label');
  String get walletNotesHint => translate('wallet_notes_hint');
  String get walletSubmitTopupBtn => translate('wallet_submit_topup_btn');
  String get walletTopupSubmittedToast =>
      translate('wallet_topup_submitted_toast');
  String get walletStatusPending => translate('wallet_status_pending');
  String get walletStatusApproved => translate('wallet_status_approved');
  String get walletStatusRejected => translate('wallet_status_rejected');
  String get walletRejectionReasonLabel =>
      translate('wallet_rejection_reason_label');
  String get walletEmptyRequestsTitle =>
      translate('wallet_empty_requests_title');
  String get walletEmptyRequestsSubtitle =>
      translate('wallet_empty_requests_subtitle');
  String get walletEmptyTxTitle => translate('wallet_empty_tx_title');
  String get walletEmptyTxSubtitle => translate('wallet_empty_tx_subtitle');
  String walletBalanceAfterLabel(String balance) =>
      translate('wallet_balance_after_label', {'balance': balance});
  String get walletProfileCardTitle => translate('wallet_profile_card_title');
  String walletProfileCardSubtitle(String balance) =>
      translate('wallet_profile_card_subtitle', {'balance': balance});
  String get walletTransferRefCopied => translate('wallet_transfer_ref_copied');

  // Owner Wallet Top-Up Review
  String get ownerWalletTitle => translate('owner_wallet_title');
  String get ownerWalletSubtitle => translate('owner_wallet_subtitle');
  String get ownerWalletProfileCardTitle =>
      translate('owner_wallet_profile_card_title');
  String get ownerWalletProfileCardSubtitle =>
      translate('owner_wallet_profile_card_subtitle');
  String ownerWalletPendingBadge(int count) =>
      translate('owner_wallet_pending_badge', {'count': '$count'});
  String get ownerWalletFilterPending =>
      translate('owner_wallet_filter_pending');
  String get ownerWalletFilterAll => translate('owner_wallet_filter_all');
  String get ownerWalletFilterApproved =>
      translate('owner_wallet_filter_approved');
  String get ownerWalletFilterRejected =>
      translate('owner_wallet_filter_rejected');
  String get ownerWalletApproveBtn => translate('owner_wallet_approve_btn');
  String get ownerWalletRejectBtn => translate('owner_wallet_reject_btn');
  String get ownerWalletApproveConfirmTitle =>
      translate('owner_wallet_approve_confirm_title');
  String ownerWalletApproveConfirmBody({
    required String reference,
    required String amount,
    required String customer,
  }) => translate('owner_wallet_approve_confirm_body', {
    'reference': reference,
    'amount': amount,
    'customer': customer,
  });
  String get ownerWalletRejectDialogTitle =>
      translate('owner_wallet_reject_dialog_title');
  String get ownerWalletRejectDialogBody =>
      translate('owner_wallet_reject_dialog_body');
  String get ownerWalletRejectReasonLabel =>
      translate('owner_wallet_reject_reason_label');
  String get ownerWalletRejectReasonHint =>
      translate('owner_wallet_reject_reason_hint');
  String get ownerWalletRejectConfirmBtn =>
      translate('owner_wallet_reject_confirm_btn');
  String get ownerWalletApprovedToast =>
      translate('owner_wallet_approved_toast');
  String get ownerWalletRejectedToast =>
      translate('owner_wallet_rejected_toast');
  String get ownerWalletEmptyTitle => translate('owner_wallet_empty_title');
  String get ownerWalletEmptySubtitle =>
      translate('owner_wallet_empty_subtitle');
  String get notificationsBadgeWallet => translate('notifications_badge_wallet');

  // Order Rejection
  String get orderStatusRejected => translate('order_status_rejected');
  String get ownerOrderRejectBtn => translate('owner_order_reject_btn');
  String get ownerOrderRejectDialogTitle =>
      translate('owner_order_reject_dialog_title');
  String get ownerOrderRejectDialogBody =>
      translate('owner_order_reject_dialog_body');
  String get ownerOrderRejectReasonLabel =>
      translate('owner_order_reject_reason_label');
  String get ownerOrderRejectReasonHint =>
      translate('owner_order_reject_reason_hint');
  String get ownerOrderRejectConfirmBtn =>
      translate('owner_order_reject_confirm_btn');
  String get ownerOrderRejectedToast => translate('owner_order_rejected_toast');
  String get orderRejectedBannerTitle =>
      translate('order_rejected_banner_title');
  String get orderRejectionReasonLabel =>
      translate('order_rejection_reason_label');

  // Relative Elapsed Time (Owner Orders)
  String get timeJustNow => translate('time_just_now');

  /// Formats how long ago [createdAt] occurred in natural localized Arabic or
  /// English (e.g. `الآن` / `منذ 5 دقائق` / `منذ 1 ساعة` / `منذ يومين`).
  String formatRelativeTime(DateTime createdAt, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(createdAt);
    if (diff.isNegative || diff.inMinutes < 1) {
      return timeJustNow;
    }
    if (diff.inHours < 1) {
      final mins = diff.inMinutes;
      if (mins == 2) return translate('time_two_minutes_ago');
      if (mins >= 3 && mins <= 10) {
        return translate('time_minutes_ago_plural', {'count': '$mins'});
      }
      return translate('time_minutes_ago', {'count': '$mins'});
    }
    if (diff.inDays < 1) {
      final hours = diff.inHours;
      if (hours == 2) return translate('time_two_hours_ago');
      if (hours >= 3 && hours <= 10) {
        return translate('time_hours_ago_plural', {'count': '$hours'});
      }
      return translate('time_hours_ago', {'count': '$hours'});
    }
    final days = diff.inDays;
    if (days == 2) return translate('time_two_days_ago');
    if (days >= 3 && days <= 10) {
      return translate('time_days_ago_plural', {'count': '$days'});
    }
    return translate('time_days_ago', {'count': '$days'});
  }

  // PDF Report Export & Share
  String get reportsExportPdfBtn => translate('reports_export_pdf_btn');
  String get reportsExportPdfGenerating =>
      translate('reports_export_pdf_generating');
  String get reportsExportPdfError => translate('reports_export_pdf_error');
  String get reportsPdfGeneratedOn => translate('reports_pdf_generated_on');
  String get reportsPdfPeriodLabel => translate('reports_pdf_period_label');
  String get reportsPdfSummarySection =>
      translate('reports_pdf_summary_section');
  String get reportsPdfStatusSection => translate('reports_pdf_status_section');
  String get reportsPdfActivitySection =>
      translate('reports_pdf_activity_section');
  String get reportsPdfCategoriesSection =>
      translate('reports_pdf_categories_section');
  String get reportsPdfColPeriod => translate('reports_pdf_col_period');
  String get reportsPdfColCategory => translate('reports_pdf_col_category');
  String get reportsPdfColStatus => translate('reports_pdf_col_status');
  String get reportsPdfColCount => translate('reports_pdf_col_count');
  String get reportsPdfColShare => translate('reports_pdf_col_share');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Ergonomic localization access on [BuildContext].
extension KitabiLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
