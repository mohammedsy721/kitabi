/// Centralized Laravel Sanctum REST API endpoint definitions for Kitabi.
///
/// Combined with [AppConfig.baseUrl] (`.../api`), these paths resolve to
/// `/api/register`, `/api/login`, `/api/logout`, `/api/user`, `/api/profile`, etc.
abstract final class ApiEndpoints {
  // Health & Diagnostics
  static const String health = '/health';

  // Authentication & Profile (Laravel Sanctum)
  static const String login = '/login';
  static const String register = '/register';
  static const String logout = '/logout';
  static const String user = '/user';
  static const String updateProfile = '/profile';
  static const String refreshToken = '/refresh';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';

  // Books Catalog
  static const String books = '/books';
  static String bookDetail(int id) => '/books/$id';
  static const String featuredBooks = '/books/featured';
  static const String popularBooks = '/books/popular';
  static const String searchBooks = '/books/search';
  static String bookAvailability(int id) => '/books/$id/availability';

  // Categories
  static const String categories = '/categories';
  static String categoryBooks(int id) => '/categories/$id/books';

  // Owner Inventory & Orders Management (Step 5)
  static const String ownerBooks = '/owner/books';
  static String ownerBookDetail(int id) => '/owner/books/$id';
  static String ownerBookStock(int id) => '/owner/books/$id/stock';
  static const String ownerOrders = '/owner/orders';
  static String ownerOrderStatus(int id) => '/owner/orders/$id/status';
  static String ownerOrderPaymentStatus(int id) =>
      '/owner/orders/$id/payment-status';

  // Borrowing Orders
  static const String orders = '/orders';
  static String orderDetail(int id) => '/orders/$id';
  static const String createOrder = '/orders';
  static String updateOrderStatus(int id) => '/orders/$id/status';
  static String cancelOrder(int id) => '/orders/$id/cancel';
  static String returnBook(int id) => '/orders/$id/return';
  static String extendBorrow(int id) => '/orders/$id/extend';

  // Favorites / Reading Shelf
  static const String favorites = '/favorites';
  static String toggleFavorite(int bookId) => '/favorites/$bookId/toggle';

  // Notifications
  static const String notifications = '/notifications';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';

  // Reports & Library Analytics
  static const String reportsSummary = '/reports/summary';
  static const String borrowingTrends = '/reports/borrowing-trends';
  static const String popularBooksReport = '/reports/popular-books';
  static const String overdueReport = '/reports/overdue';
}
