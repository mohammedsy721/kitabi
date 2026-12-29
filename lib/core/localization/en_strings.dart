/// English localization map for Kitabi (كتابي).
///
/// Keep keys organized by feature prefix so upcoming modules can append
/// translations cleanly while maintaining parity with [arStrings].
const Map<String, String> enStrings = {
  // Brand & App
  'app_name': 'Kitabi',
  'app_name_dual': 'Kitabi • كتابي',
  'app_tagline': 'Your Warm Gateway to Knowledge & Borrowing',
  'language_en': 'EN',
  'language_ar': 'عربي',
  'switch_language_tooltip': 'Switch language (Arabic / English)',
  'app_version_label': 'Version',

  // Splash
  'splash_loading': 'Preparing your personal library...',
  'splash_bismillah': '“And say, My Lord, increase me in knowledge”',

  // Common Actions & Labels
  'common_continue': 'Continue',
  'common_cancel': 'Cancel',
  'common_retry': 'Retry',
  'common_save': 'Save Changes',
  'common_close': 'Close',
  'common_loading': 'Loading...',
  'common_mock_mode': 'Mock Mode Active',
  'common_live_api': 'Laravel API Live',
  'common_available': 'Available',
  'common_borrowed': 'Borrowed',
  'common_overdue': 'Overdue',
  'common_pending': 'Pending',
  'common_not_provided': 'Not specified yet',
  'common_upcoming_badge': 'Coming Soon',

  // Auth — Login & Registration
  'auth_sign_in': 'Sign In',
  'auth_register': 'Create Account',
  'auth_login_welcome': 'Welcome Back to Kitabi',
  'auth_login_subtitle':
      'Sign in with your mobile number to borrow volumes, track due dates, or manage your library.',
  'auth_register_title': 'Join Kitabi Library',
  'auth_register_subtitle':
      'Create a reader account with your mobile number and start borrowing curated books.',
  'auth_phone_label': 'Mobile Number',
  'auth_phone_hint': 'Mobile Number',
  'auth_password_label': 'Password',
  'auth_password_hint': 'Password',
  'auth_confirm_password_label': 'Confirm Password',
  'auth_confirm_password_hint': 'Confirm Password',
  'auth_full_name_label': 'Full Name',
  'auth_full_name_hint': 'Full Name',
  'auth_location_label': 'Delivery / Library Address',
  'auth_location_hint': 'Delivery Address',
  'auth_payment_label': 'Preferred Payment Method',
  'auth_payment_hint': 'Preferred Payment Method',
  'auth_no_account_prompt': 'New to Kitabi?',
  'auth_create_borrower_cta': 'Register as Reader',
  'auth_have_account_prompt': 'Already have an account?',
  'auth_login_cta': 'Sign In',
  'auth_demo_bar_title': 'Demo Quick-Fill (Mock Mode)',
  'auth_fill_borrower': 'Fill Borrower',
  'auth_fill_owner': 'Fill Library Owner',
  'auth_register_success': 'Welcome to Kitabi! Your reader account is ready.',
  'auth_section_account': 'Account Details',
  'auth_section_delivery': 'Delivery & Payment',
  'auth_section_security': 'Password & Security',
  'auth_password_weak': 'Weak',
  'auth_password_medium': 'Medium',
  'auth_password_strong': 'Strong',
  'auth_password_match': 'Passwords match',
  'auth_progress_label': 'Form Completion',
  'auth_login_card_hint': 'Enter your credentials to continue',
  'auth_account_type_label': 'Choose Account Type',
  'auth_role_customer': 'Customer (Borrower)',
  'auth_role_customer_sub': 'Browse and borrow books',
  'auth_role_library_owner': 'Library Owner',
  'auth_role_library_owner_sub': 'Manage catalog, orders & map pin',
  'auth_library_name_label': 'Library Name',
  'auth_library_name_hint': 'Library Name',
  'auth_error_library_name_required': 'Please enter your library name.',
  'auth_library_address_optional_label': 'Library Address (Optional)',
  'auth_library_address_hint': 'Library Address',
  'auth_section_library': 'Library Details',
  'auth_section_library_location': 'Library Map Location',
  'auth_owner_register_success':
      'Welcome to Kitabi! Your library account is ready.',
  'auth_owner_register_subtitle':
      'Register your library to manage books and orders. You can pin your real map location anytime from Profile settings.',
  'common_optional_tag': 'Optional',

  // Library Real Map Picker & Viewer
  'map_pick_location_title': 'Pin Library Location on Map',
  'map_pick_location_subtitle':
      'Add your library’s real location so customers can find you easily',
  'map_pick_location_cta': 'Pick on Map',
  'map_change_location_cta': 'Change Pin',
  'map_remove_location_cta': 'Remove',
  'map_picker_sheet_title': 'Pin Real Library Location',
  'map_picker_instruction':
      'Pan the map or tap directly on your library’s exact spot',
  'map_search_placeholder': 'Search city, neighborhood, or street...',
  'map_search_no_results': 'No places found for that search.',
  'map_search_hints_header': 'Search Results & Suggestions',
  'map_search_type_hint':
      'Type a city, neighborhood, or street for live place suggestions',
  'map_search_network_error':
      'Could not fetch search suggestions. Check your connection or pin directly on the map.',
  'map_quick_areas_label': 'Quick Areas',
  'map_confirm_location_btn': 'Confirm Library Location',
  'map_selected_coordinates': 'Selected Coordinates',
  'map_location_pinned_badge': 'Pinned on map',
  'map_library_location_heading': 'Library Location',
  'map_view_full_map_btn': 'View Full Map',
  'map_open_in_maps_btn': 'Open in Maps',
  'map_viewer_sheet_title': 'Real Library Location',
  'map_open_external_error':
      'Could not open an external maps application on this device.',

  // Auth Validation & Errors
  'auth_error_name_required': 'Please enter your full name.',
  'auth_error_phone_required': 'Please enter your mobile number.',
  'auth_error_phone_invalid':
      'Please enter a valid mobile number (at least 9 digits).',
  'auth_error_location_required': 'Please enter your delivery location.',
  'auth_error_payment_required':
      'Please specify your preferred payment method.',
  'auth_error_password_required': 'Please enter your password.',
  'auth_error_password_short': 'Password must be at least 6 characters.',
  'auth_error_password_mismatch': 'Passwords do not match.',
  'error_invalid_credentials':
      'Invalid mobile number or password. Please try again.',
  'error_phone_already_registered':
      'This mobile number is already registered in Kitabi.',

  // Roles
  'role_borrower': 'Reader (Borrower)',
  'role_owner': 'Library Owner',

  // Profile & Edit Profile Sheet
  'profile_title': 'My Profile',
  'profile_edit_btn': 'Edit Profile',
  'profile_edit_sheet_title': 'Edit Profile Details',
  'profile_edit_sheet_subtitle':
      'Update your display name, delivery address, and preferred payment method.',
  'profile_updated_success': 'Your profile has been updated successfully.',
  'profile_section_details': 'Account & Delivery Info',
  'profile_section_preferences': 'App Preferences',
  'profile_language_label': 'App Language',
  'profile_language_desc': 'Switch instantly between English & Arabic (RTL)',
  'profile_data_mode_label': 'Backend Connection',
  'profile_logout_btn': 'Sign Out',
  'profile_logout_confirm_title': 'Leave the Library?',
  'profile_logout_confirm_body':
      'You will need to sign in again with your mobile number to access your shelf and orders.',
  'profile_logout_confirm_action': 'Yes, Sign Out',

  // Main Shell Tabs & Placeholders
  'nav_library': 'Library',
  'nav_inventory': 'Inventory',
  'nav_orders': 'Orders',
  'nav_favorites': 'Favorites',
  'nav_reports': 'Reports',
  'nav_profile': 'Profile',
  'books_catalog': 'Book Catalog',
  'owner_inventory_title': 'Library Inventory',
  'orders_title': 'Borrowing Orders',
  'favorites_title': 'Saved Favorites',
  'notifications_title': 'Library Notifications',
  'reports_title': 'Analytics & Reports',
  'placeholder_books_desc':
      'Step 3 will introduce the searchable warm-paper book catalog, categories, and availability badges.',
  'placeholder_inventory_desc':
      'Step 3 will let library owners add, edit, and manage book copies and stock levels.',
  'placeholder_orders_desc':
      'Upcoming borrowing lifecycle management: active loans, approvals, extensions, and returns.',
  'placeholder_favorites_desc':
      'Your curated reading wishlist and bookmarked volumes will live right here.',
  'placeholder_reports_desc':
      'Interactive library analytics, borrowing trends, and overdue charts powered by fl_chart.',

  // Books Catalog & Search
  'catalog_greeting': 'Hello, {name}',
  'catalog_borrower_subtitle': 'Discover your next read',
  'catalog_owner_subtitle': 'Manage & browse your library',
  'catalog_search_hint': 'Search by book name or category...',
  'catalog_clear_search': 'Clear search',
  'catalog_all_categories': 'All',
  'catalog_notifications_tooltip': 'Notifications',
  'catalog_add_book': 'Add Book',
  'catalog_add_book_step5_toast': 'Add a new book to the library catalog',
  'catalog_empty_title': 'No matching books found',
  'catalog_empty_subtitle':
      'Try adjusting your search query or clearing the category filter.',
  'catalog_reset_filters': 'Reset Filters',
  'catalog_available_count': 'Available: {count}',
  'catalog_out_of_stock': 'Out of Stock',
  'catalog_books_count_label': '{count} books',
  'catalog_load_error_title': 'Could not load the library catalog',
  'currency_symbol': 'ل.س',

  // Book Details
  'book_details_title': 'Book Details',
  'book_details_price_label': 'Borrowing Fee',
  'book_details_available_label': 'Available Copies',
  'book_details_category_label': 'Category',
  'book_details_about_heading': 'About this book',
  'book_details_by_author': 'By {author}',
  'book_details_request_borrow': 'Request to Borrow',
  'book_details_step4_notice':
      'Add this book to your borrowing basket to select a return date',
  'book_details_owner_step5_notice':
      'Manage book details, borrowing fee, and available copies',
  'book_details_not_found': 'This book could not be found in the catalog.',

  // Favorites
  'favorites_subtitle': 'Your curated reading shelf',
  'favorites_empty_title': 'No favorite books yet',
  'favorites_empty_subtitle':
      'Tap the heart on any book in the library to save it to your shelf.',
  'favorites_explore_library': 'Explore Library',
  'favorites_added_toast': 'Added to your favorites',
  'favorites_removed_toast': 'Removed from favorites',
  'favorites_toggle_tooltip': 'Toggle favorite',

  // Borrowing Basket & Orders (Step 4)
  'order_status_preparing': 'Preparing',
  'order_status_sent': 'Sent',
  'order_status_received': 'Received',
  'payment_status_unpaid': 'Unpaid',
  'payment_status_paid': 'Paid',
  'book_details_added_to_basket': 'Added to Basket — View Basket',
  'book_details_added_toast': 'Added to your borrowing basket',
  'book_details_view_basket': 'View Basket',
  'cart_title': 'Borrowing Basket',
  'cart_subtitle': 'Choose a custom return date for each book',
  'cart_empty_title': 'Your borrowing basket is empty',
  'cart_empty_subtitle':
      'Explore the library shelves and add books to set individual return dates.',
  'cart_browse_books': 'Browse Books',
  'cart_return_date_label': 'Return Date',
  'cart_days_duration': '{days} days',
  'cart_change_date_hint': 'Tap to pick return date',
  'cart_delivery_payment_section': 'Delivery & Payment Details',
  'cart_total_books_label': 'Selected Books',
  'cart_total_cost_label': 'Total Borrowing Fee',
  'cart_confirm_button': 'Confirm Borrow Request',
  'cart_remove_item_tooltip': 'Remove from basket',
  'cart_max_stock_reached': 'Maximum available copies reached',
  'cart_out_of_stock_error': 'This book is currently out of stock.',
  'cart_success_title': 'Borrow Request Confirmed!',
  'cart_success_body':
      'Order {orderNumber} has been placed and is now being prepared.',
  'cart_go_to_orders': 'Go to My Orders',
  'cart_continue_browsing': 'Continue Browsing',
  'cart_basket_tooltip': 'Open borrowing basket',
  'cart_clear_all': 'Clear',
  'orders_subtitle': 'Track active loans & previously borrowed archive',
  'orders_filter_all': 'All',
  'orders_filter_active': 'Active',
  'orders_filter_archive': 'Archive',
  'orders_empty_all_title': 'No borrowing orders yet',
  'orders_empty_all_subtitle':
      'Add books from the library to place your first borrowing request.',
  'orders_empty_active_title': 'No active orders right now',
  'orders_empty_active_subtitle':
      'Orders currently preparing or on the way will appear here.',
  'orders_empty_archive_title': 'No archived borrowings yet',
  'orders_empty_archive_subtitle':
      'Completed orders marked as Received appear here as your borrowing history.',
  'orders_update_status_btn': 'Update Status',
  'orders_nearest_return': 'Nearest return: {date}',
  'orders_items_count': '{count} books',
  'orders_single_item': '1 book',
  'order_details_title': 'Order Details',
  'order_details_not_found': 'This borrowing order could not be found.',
  'order_details_timeline_heading': 'Order Progress',
  'order_details_status_switcher_heading': 'Manage Order Status',
  'order_details_status_switcher_hint': 'Update the current order stage.',
  'order_details_sent_stock_notice':
      'Marking an order as Sent automatically deducts ordered quantities from book stock.',
  'order_details_stock_deducted_badge': 'Stock Synced',
  'order_details_confirm_status_title': 'Update Order Status?',
  'order_details_confirm_status_body':
      'Change order {orderNumber} status to {status}?',
  'order_details_confirm_sent_body': 'Mark order {orderNumber} as Sent?',
  'order_details_status_updated': 'Order status updated to {status}.',
  'order_details_books_heading': 'Borrowed Books & Return Dates',
  'order_details_summary_heading': 'Delivery & Payment Summary',
  'order_details_qty_label': 'Qty: {count}',
  'order_details_days_remaining': '{days}d left',
  'order_details_due_today': 'Due today',
  'order_details_overdue_days': 'Overdue by {days}d',
  'order_details_returned_label': 'Archived',
  'order_details_placed_on': 'Placed on {date}',
  'error_insufficient_stock':
      'Insufficient stock for "{title}" to mark this order as Sent.',

  // Owner Inventory, Book Form & Orders Management (Step 5)
  'book_form_add_title': 'Add New Book',
  'book_form_edit_title': 'Edit Book',
  'book_form_subtitle_add': 'Publish a new volume to your library shelves.',
  'book_form_subtitle_edit': 'Update book details, pricing, and stock count.',
  'book_form_preview_heading': 'Live Shelf Preview',
  'book_form_details_heading': 'Book Information',
  'book_form_title_label': 'Book Title',
  'book_form_title_hint': 'Book Title',
  'book_form_author_label': 'Author Name',
  'book_form_author_hint': 'Author Name',
  'book_form_category_label': 'Category',
  'book_form_category_hint': 'Category',
  'book_form_category_existing_hint': 'Or choose an existing category',
  'book_form_category_icon_label': 'Choose Category Icon',
  'book_form_section_category': 'Category & Icon',
  'book_form_section_inventory': 'Stock & Pricing',
  'book_form_quantity_label': 'Available Copies',
  'book_form_price_label': 'Borrowing Price (ل.س)',
  'book_form_price_hint': 'Borrowing Price (ل.س)',
  'book_form_description_label': 'Book Synopsis',
  'book_form_description_hint': 'Book Synopsis',
  'book_form_cover_url_label': 'Cover Image URL (Optional)',
  'book_form_cover_url_hint': 'Cover Image URL',
  'book_form_cover_section_label': 'Book Cover',
  'book_form_cover_upload_title': 'Upload Cover Image from Files',
  'book_form_cover_upload_subtitle':
      'Optional — leave empty to use the classic embossed cover',
  'book_form_cover_change_btn': 'Change Image',
  'book_form_cover_remove_btn': 'Remove',
  'book_form_cover_selected_badge': 'Cover image selected',
  'book_form_cover_pick_error': 'Could not open device files to pick an image.',
  'book_form_submit_add': 'Add Book to Library',
  'book_form_submit_edit': 'Save Book Changes',
  'book_form_added_success': '"{title}" added to library inventory.',
  'book_form_updated_success': '"{title}" updated successfully.',
  'book_form_err_title_required': 'Please enter the book title.',
  'book_form_err_author_required': 'Please enter the author name.',
  'book_form_err_category_required': 'Please enter a category name.',
  'book_form_err_quantity_invalid': 'Enter a valid quantity (0 or more).',
  'book_form_err_price_invalid':
      'Please enter a borrowing price greater than 0.',
  'book_form_err_description_required': 'Please provide a short synopsis.',
  'book_form_err_cover_url_invalid':
      'Enter a valid http/https image URL or leave blank.',
  'book_details_edit_btn': 'Edit Book',
  'book_details_quick_stock_btn': 'Quick Stock',
  'quick_stock_title': 'Quick Stock Adjustment',
  'quick_stock_subtitle': 'Set exact available copies for borrowing.',
  'quick_stock_save_btn': 'Update Stock',
  'quick_stock_updated_toast': 'Stock updated to {count} copies.',
  'owner_orders_title': 'Incoming Orders',
  'owner_orders_subtitle':
      'Manage borrower requests, dispatch stock, and track payments',
  'owner_orders_status_filter_label': 'Order Status',
  'owner_orders_payment_filter_label': 'Payment',
  'owner_orders_all_payments': 'All Payments',
  'owner_orders_empty_title': 'No matching orders found',
  'owner_orders_empty_subtitle':
      'Try clearing the active status or payment filters to view all requests.',
  'owner_orders_reset_filters': 'Reset Filters',
  'owner_orders_payment_updated': 'Payment status marked as {status}.',
  'order_details_borrower_heading': 'Borrower Information',
  'order_details_borrower_name': 'Borrower',
  'order_details_borrower_phone': 'Phone Number',
  'order_details_payment_toggle_heading': 'Payment Settlement',
  'order_details_payment_toggle_hint':
      'Mark whether the borrowing fee has been collected.',

  // Notifications & Reminders (Step 6)
  'notifications_subtitle': 'Alerts, new requests & return-date reminders',
  'notifications_filter_all': 'All',
  'notifications_filter_unread': 'Unread',
  'notifications_mark_all_read': 'Mark All Read',
  'notifications_check_deadlines': 'Check Deadlines',
  'notifications_empty_all_title': 'You are all caught up!',
  'notifications_empty_all_subtitle':
      'Return reminders and order alerts will appear here automatically.',
  'notifications_empty_unread_title': 'No unread notifications',
  'notifications_empty_unread_subtitle':
      'Every notification has been reviewed.',
  'notifications_deadline_checked_none':
      'All return schedules are up to date.',
  'notifications_all_marked_read': 'All notifications marked as read.',
  'notifications_badge_overdue': 'Overdue',
  'notifications_badge_due_soon': 'Due Soon',
  'notifications_badge_new': 'New',
  'notifications_just_now': 'Just now',
  'notifications_minutes_ago': '{count}m ago',
  'notifications_hours_ago': '{count}h ago',
  'notifications_days_ago': '{count}d ago',

  // Reports & Analytics (Step 6)
  'reports_owner_subtitle': 'Library circulation, revenue & status breakdown',
  'reports_borrower_title': 'My Borrowing Reports',
  'reports_borrower_subtitle':
      'Track your reading activity and borrowed books over time',
  'reports_range_7d': '7 Days',
  'reports_range_30d': '30 Days',
  'reports_range_3m': '3 Months',
  'reports_range_year': 'This Year',
  'reports_range_custom': 'Custom',
  'reports_kpi_total_orders': 'Total Orders',
  'reports_kpi_borrowed_books': 'Borrowed Books',
  'reports_kpi_total_value': 'Total Value',
  'reports_kpi_paid_orders': 'Paid Orders',
  'reports_kpi_completed_orders': 'Completed Orders',
  'reports_bar_chart_title': 'Borrowed Books & Orders Report',
  'reports_bar_chart_subtitle':
      'Tap any bar to inspect exact orders and borrowed copies',
  'reports_legend_orders': 'Orders',
  'reports_legend_books': 'Borrowed Books',
  'reports_donut_chart_title': 'Order Status Distribution',
  'reports_donut_chart_subtitle': 'Tap a slice to highlight status breakdown',
  'reports_donut_center_total': 'Orders',
  'reports_top_categories_title': 'Top Borrowed Categories',
  'reports_top_categories_subtitle': 'Ranked by copies borrowed in period',
  'reports_books_count_unit': '{count} copies',
  'reports_empty_title': 'No activity in this date range',
  'reports_empty_subtitle':
      'Try selecting a wider period such as 30 Days or 3 Months.',
  'reports_profile_card_title': 'My Borrowing Reports',
  'reports_profile_card_subtitle':
      'View charts of your borrowed books & orders',

  // Design System Preview (Step 1 Verification Screen)
  'preview_title': 'Design System Foundation',
  'preview_subtitle':
      'Step 1 verification: Warm Paper theme, bilingual RTL/LTR typography, animated widgets & Laravel-ready networking.',
  'preview_section_palette': 'Library Color Palette',
  'preview_section_typography': 'Bilingual Typography',
  'preview_section_buttons': 'Tactile Animated Buttons',
  'preview_section_inputs': 'Animated Input & Validation',
  'preview_section_cards': 'Paper Cards & Staggered Motion',
  'preview_section_shimmer': 'Parchment Skeleton Shimmer',
  'preview_section_network': 'Backend & Locale Readiness',
  'preview_font_caption':
      'Active pairing: Playfair Display (Headings) + Plus Jakarta Sans (Body)',
  'preview_book_title_sample': 'The Art of Timeless Reading',
  'preview_book_author_sample': 'By Dr. Layla Al-Mansoor • Classic Literature',
  'preview_book_desc_sample':
      'A curated volume exploring quiet reading rooms, archival manuscripts, and the joy of shared books.',
  'preview_btn_primary': 'Borrow This Volume',
  'preview_btn_secondary': 'Save to Shelf',
  'preview_btn_accent': 'Explore Catalog',
  'preview_btn_toggle_loading': 'Simulate Loading',
  'preview_btn_trigger_error': 'Trigger Error Shake',
  'preview_btn_clear_error': 'Clear Error',
  'preview_input_label': 'Library Card or Email',
  'preview_input_hint': 'Library Card or Email',
  'preview_input_error_sample': 'Please enter a valid library email address.',
  'preview_network_mode_label': 'Data Source',
  'preview_network_url_label': 'Laravel Base URL',
  'preview_network_lang_label': 'Accept-Language Header',
  'preview_color_parchment': 'Parchment',
  'preview_color_ivory': 'Warm Ivory',
  'preview_color_beige': 'Soft Beige',
  'preview_color_espresso': 'Espresso',
  'preview_color_gold': 'Honey Gold',
  'preview_color_success': 'Success',
  'preview_color_warning': 'Warning',
  'preview_color_error': 'Error',
  'preview_color_info': 'Info',

  // Network & API Exceptions
  'error_network_connection':
      'Unable to reach the library server. Please check your internet connection.',
  'error_network_timeout':
      'The server took too long to respond. Please try again shortly.',
  'error_unauthorized':
      'Your session has expired. Please sign in again to continue.',
  'error_forbidden': 'You do not have permission to perform this action.',
  'error_not_found': 'The requested library resource could not be found.',
  'error_validation': 'Please review the highlighted fields and try again.',
  'error_too_many_requests':
      'Too many attempts. Please wait a moment before trying again.',
  'error_server':
      'A library server error occurred. Our team is looking into it.',
  'error_cancelled': 'The request was cancelled.',
  'error_unknown': 'An unexpected error occurred. Please try again.',
  'auth_session_expired_toast': 'Session expired, please log in again.',

  // Developer & Server Settings Sheet
  'server_config_title': 'Server Settings',
  'server_config_subtitle':
      'Switch cleanly between Demo Mode and a live Laravel Sanctum API.',
  'server_mode_demo_title': 'Demo Mode (Mock Data)',
  'server_mode_demo_subtitle':
      'Runs locally with pre-seeded books, orders, reminders & charts.',
  'server_mode_live_title': 'Live Laravel API',
  'server_mode_live_subtitle':
      'Connects directly to your Laravel Sanctum REST backend.',
  'server_url_label': 'Laravel API Base URL',
  'server_url_hint': 'Laravel API Base URL',
  'server_url_invalid': 'Enter a valid http:// or https:// API base URL.',
  'server_presets_label': 'Quick Server Presets',
  'server_preset_emulator': 'Android Emulator',
  'server_preset_localhost': 'Localhost / iOS',
  'server_preset_lan': 'LAN IP',
  'server_test_connection': 'Test Connection',
  'server_testing': 'Testing...',
  'server_connected_label': 'Connected • {ms} ms ({endpoint})',
  'server_unreachable_label': 'Server unreachable',
  'server_unreachable_hint':
      'Verify your Laravel server is running and reachable from this device.',
  'server_save_apply': 'Save & Apply',
  'server_applied_toast': 'Server configuration applied.',

  // Payment Methods & Sham Cash Electronic Payment
  'payment_method_cod_title': 'Cash on Delivery',
  'payment_method_cod_subtitle': 'Pay in cash when you receive the book',
  'payment_method_shamcash_title': 'Electronic Payment (Sham Cash)',
  'payment_method_shamcash_subtitle':
      'Transfer to the library owner’s Sham Cash account and send the operation number',
  'shamcash_owner_section_title': 'Sham Cash Account Image',
  'shamcash_owner_upload_title': 'Add Sham Cash Account Image',
  'shamcash_owner_upload_subtitle':
      'Shown to customers when they choose electronic payment',
  'shamcash_owner_change_btn': 'Change Image',
  'shamcash_owner_remove_btn': 'Remove',
  'shamcash_owner_ready_badge': 'Sham Cash account image active',
  'shamcash_owner_pick_error':
      'Could not open device files to pick the Sham Cash image.',
  'shamcash_customer_card_title': 'Library Owner’s Sham Cash Account',
  'shamcash_customer_tap_zoom': 'Tap image to enlarge',
  'shamcash_customer_not_added':
      'The library owner has not added their Sham Cash account image yet. You can contact the library or choose Cash on Delivery.',
  'shamcash_ref_label': 'Transaction Number (Sham Cash)',
  'shamcash_ref_hint': 'Transaction Number',
  'shamcash_ref_helper':
      'Your transaction number will be sent to the library owner to confirm electronic payment.',
  'shamcash_ref_required':
      'Please enter the transaction number to confirm Sham Cash payment.',
  'shamcash_ref_summary_label': 'Sham Cash Operation No.',
  'shamcash_ref_copy_btn': 'Copy',
  'shamcash_ref_copied_toast': 'Transaction number copied.',

  // Onboarding
  'onboarding_skip': 'Skip',
  'onboarding_next': 'Next',
  'onboarding_start': 'Get Started',
  'onboarding_create_account': 'Create a new account',
  'onboarding_slide_1_tag': 'Browse & Discover',
  'onboarding_slide_1_title': 'A Warm Library in Your Hands',
  'onboarding_slide_1_subtitle':
      'Explore carefully curated books by category and find your next read in the library effortlessly.',
  'onboarding_slide_2_tag': 'Borrow & Track',
  'onboarding_slide_2_title': 'Borrow & Track with Ease',
  'onboarding_slide_2_subtitle':
      'Add your favorite books to your basket, pick return dates that fit your pace, and receive gentle reminders.',
  'onboarding_slide_3_tag': 'Library & Payment',
  'onboarding_slide_3_title': 'Library Location & Flexible Payment',
  'onboarding_slide_3_subtitle':
      'View the library address and pay effortlessly on delivery or from your digital wallet.',

  // Forgot Password & OTP Verification
  'auth_forgot_password_cta': 'Forgot password?',
  'auth_forgot_title': 'Recover Your Password',
  'auth_forgot_subtitle':
      'Enter your registered mobile number and we will send a 6-digit OTP verification code.',
  'auth_forgot_send_otp_btn': 'Send Verification Code',
  'auth_otp_title': 'Enter OTP Verification Code',
  'auth_otp_subtitle': 'We sent a 6-digit verification code to {phone}',
  'auth_otp_verify_btn': 'Verify Code',
  'auth_otp_resend_btn': 'Resend Code',
  'auth_otp_resend_wait': 'Resend code in {seconds}s',
  'auth_otp_change_phone': 'Change phone number',
  'auth_otp_sent_toast': 'Verification code sent successfully.',
  'auth_reset_title': 'Set a New Password',
  'auth_reset_subtitle': 'Choose a strong new password for your Kitabi account.',
  'auth_reset_new_password_label': 'New Password',
  'auth_reset_new_password_hint': 'New Password',
  'auth_reset_confirm_password_label': 'Confirm New Password',
  'auth_reset_confirm_password_hint': 'Confirm New Password',
  'auth_reset_submit_btn': 'Save New Password',
  'auth_reset_success_toast':
      'Password updated successfully. You can sign in now.',
  'auth_forgot_step_phone': 'Phone',
  'auth_forgot_step_otp': 'OTP Code',
  'auth_forgot_step_reset': 'Password',
  'auth_error_phone_not_found': 'No account is registered with this mobile number.',
  'auth_error_otp_required': 'Please enter the 6-digit verification code.',
  'auth_error_otp_invalid': 'The verification code is invalid or expired.',

  // Registration OTP Verification & Success Animation
  'auth_register_step_details': 'Account',
  'auth_register_step_otp': 'Verify OTP',
  'auth_register_otp_title': 'Verify Your Mobile',
  'auth_register_otp_subtitle':
      'Enter the 6-digit OTP verification code sent to {phone} to finish creating your account.',
  'auth_register_otp_verify_btn': 'Verify & Create Account',
  'auth_register_edit_details': 'Edit details',
  'auth_register_otp_success_login':
      'Account created and verified successfully! You can sign in now.',
  'auth_otp_verified_title': 'Verified Successfully!',
  'auth_otp_verified_register_subtitle':
      'Welcome to Kitabi — taking you to the sign-in screen...',
  'auth_otp_verified_reset_subtitle':
      'Code confirmed — you can now set a new password for your account.',

  // Borrower Order Cancel & Return Countdown
  'orders_cancel_btn': 'Cancel Order',
  'orders_cancel_confirm_title': 'Cancel Borrow Order?',
  'orders_cancel_confirm_body':
      'Are you sure you want to cancel order {orderNumber}? You can only cancel before the library owner approves it.',
  'orders_cancel_confirm_action': 'Yes, Cancel Order',
  'orders_cancel_success_toast': 'Borrowing order cancelled successfully.',
  'orders_cancel_not_allowed':
      'Cannot cancel an order after the library owner has approved it.',
  'orders_cancel_pending_hint':
      'You can cancel this order before the library owner approves it.',
  'orders_return_countdown_title': 'Time Left to Return Book',
  'orders_return_countdown_compact_title': 'Return countdown',
  'orders_return_countdown_days': 'Days',
  'orders_return_countdown_hours': 'Hrs',
  'orders_return_countdown_minutes': 'Min',
  'orders_return_countdown_overdue_title': 'Book return is overdue',
  'orders_return_countdown_completed': 'Book returned & order completed',
  'orders_return_starts_on_receive': 'Countdown starts once received',

  // Wallet & Top-Up Requests
  'payment_method_wallet_title': 'Pay with Wallet',
  'payment_method_wallet_subtitle':
      'Instant deduction from your Kitabi wallet balance',
  'payment_method_wallet_balance_badge': 'Balance: {balance}',
  'payment_method_wallet_insufficient':
      'Your wallet balance is insufficient for this order. Please top up first.',
  'payment_method_wallet_topup_link': 'Top Up Wallet',
  'wallet_title': 'My Wallet',
  'wallet_subtitle': 'Top up your balance and track requests & transactions',
  'wallet_balance_label': 'Available Balance',
  'wallet_topup_btn': 'Top Up Wallet',
  'wallet_tab_requests': 'Top-Up Requests',
  'wallet_tab_transactions': 'Transactions',
  'wallet_topup_sheet_title': 'Wallet Top-Up Request',
  'wallet_topup_sheet_subtitle':
      'Transfer the amount to the library owner, then enter the amount and transfer reference for verification.',
  'wallet_owner_account_title': 'Library Owner Transfer Account',
  'wallet_owner_phone_label': 'Library Phone',
  'wallet_amount_label': 'Top-Up Amount (SYP)',
  'wallet_amount_hint': 'Top-Up Amount (SYP)',
  'wallet_amount_invalid': 'Please enter a valid amount greater than zero.',
  'wallet_transfer_ref_label': 'Transfer Reference Number',
  'wallet_transfer_ref_hint': 'Transfer Reference Number',
  'wallet_transfer_ref_required': 'Please enter the transfer reference number.',
  'wallet_notes_label': 'Notes (Optional)',
  'wallet_notes_hint': 'Notes',
  'wallet_submit_topup_btn': 'Submit Top-Up Request',
  'wallet_topup_submitted_toast':
      'Top-up request submitted and awaiting library owner verification.',
  'wallet_status_pending': 'Pending Review',
  'wallet_status_approved': 'Approved',
  'wallet_status_rejected': 'Rejected',
  'wallet_rejection_reason_label': 'Rejection Reason',
  'wallet_empty_requests_title': 'No Top-Up Requests Yet',
  'wallet_empty_requests_subtitle':
      'Tap Top Up Wallet to transfer funds and send your reference to the library owner.',
  'wallet_empty_tx_title': 'No Wallet Transactions Yet',
  'wallet_empty_tx_subtitle':
      'All wallet top-ups, order payments, and refunds will appear here.',
  'wallet_balance_after_label': 'Balance after: {balance}',
  'wallet_profile_card_title': 'My Digital Wallet',
  'wallet_profile_card_subtitle': 'Available: {balance} • Tap to top up & track',
  'wallet_transfer_ref_copied': 'Transfer reference copied.',

  // Owner Wallet Top-Up Review
  'owner_wallet_title': 'Wallet Top-Up Requests',
  'owner_wallet_subtitle':
      'Verify transfer reference numbers to approve or reject top-ups',
  'owner_wallet_profile_card_title': 'Customer Wallet Top-Ups',
  'owner_wallet_profile_card_subtitle':
      'Verify transfer references and approve or reject top-ups',
  'owner_wallet_pending_badge': '{count} pending',
  'owner_wallet_filter_pending': 'Pending',
  'owner_wallet_filter_all': 'All',
  'owner_wallet_filter_approved': 'Approved',
  'owner_wallet_filter_rejected': 'Rejected',
  'owner_wallet_approve_btn': 'Approve',
  'owner_wallet_reject_btn': 'Reject',
  'owner_wallet_approve_confirm_title': 'Confirm Top-Up Approval',
  'owner_wallet_approve_confirm_body':
      'Have you verified transfer #{reference} for {amount}? This will immediately credit {customer}\'s wallet.',
  'owner_wallet_reject_dialog_title': 'Reject Top-Up Request',
  'owner_wallet_reject_dialog_body':
      'You may provide an optional reason visible to the customer.',
  'owner_wallet_reject_reason_label': 'Rejection Reason (Optional)',
  'owner_wallet_reject_reason_hint': 'Rejection Reason',
  'owner_wallet_reject_confirm_btn': 'Confirm Rejection',
  'owner_wallet_approved_toast': 'Top-up approved and wallet credited.',
  'owner_wallet_rejected_toast': 'Top-up request rejected.',
  'owner_wallet_empty_title': 'No Top-Up Requests Here',
  'owner_wallet_empty_subtitle':
      'Customer wallet top-up requests will appear here once submitted.',
  'notifications_badge_wallet': 'Wallet',

  // Order Rejection (Owner & Borrower)
  'order_status_rejected': 'Rejected',
  'owner_order_reject_btn': 'Reject Order',
  'owner_order_reject_dialog_title': 'Reject Borrow Order',
  'owner_order_reject_dialog_body':
      'You may provide an optional reason visible to the customer.',
  'owner_order_reject_reason_label': 'Rejection Reason (Optional)',
  'owner_order_reject_reason_hint': 'Rejection Reason',
  'owner_order_reject_confirm_btn': 'Confirm Rejection',
  'owner_order_rejected_toast': 'Borrowing order rejected.',
  'order_rejected_banner_title': 'This order was rejected by the library',
  'order_rejection_reason_label': 'Rejection Reason',

  // Relative Elapsed Time (Owner Orders)
  'time_just_now': 'Just now',
  'time_minutes_ago': '{count}m ago',
  'time_minutes_ago_plural': '{count}m ago',
  'time_two_minutes_ago': '2m ago',
  'time_hours_ago': '{count}h ago',
  'time_hours_ago_plural': '{count}h ago',
  'time_two_hours_ago': '2h ago',
  'time_days_ago': '{count}d ago',
  'time_days_ago_plural': '{count}d ago',
  'time_two_days_ago': '2d ago',

  // PDF Report Export & Share
  'reports_export_pdf_btn': 'Export & Share PDF',
  'reports_export_pdf_generating': 'Generating PDF...',
  'reports_export_pdf_error': 'Could not generate or share the PDF report.',
  'reports_pdf_generated_on': 'Generated on',
  'reports_pdf_period_label': 'Reporting Period',
  'reports_pdf_summary_section': 'Key Performance Summary',
  'reports_pdf_status_section': 'Order Status Breakdown',
  'reports_pdf_activity_section': 'Borrowing Activity Log',
  'reports_pdf_categories_section': 'Top Borrowed Categories',
  'reports_pdf_col_period': 'Period',
  'reports_pdf_col_category': 'Category',
  'reports_pdf_col_status': 'Status',
  'reports_pdf_col_count': 'Count',
  'reports_pdf_col_share': 'Share',
};
