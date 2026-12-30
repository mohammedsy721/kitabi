// مسارات نقاط الاتصال مع خادم Laravel

abstract final class ApiEndpoints {
  static const String health = '/health';

  static const String login = '/login';
  static const String register = '/register';
  static const String registerSendOtp = '/register/send-otp';
  static const String registerVerifyOtp = '/register/verify-otp';
  static const String logout = '/logout';
  static const String user = '/user';
  static const String updateProfile = '/profile';
  static const String refreshToken = '/refresh';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';

  static const String books = '/books';
  static String bookDetail(int id) => '/books/$id';
  static const String featuredBooks = '/books/featured';
  static const String popularBooks = '/books/popular';
  static const String searchBooks = '/books/search';
  static String bookAvailability(int id) => '/books/$id/availability';

  static const String categories = '/categories';
  static String categoryBooks(int id) => '/categories/$id/books';

  static const String ownerBooks = '/owner/books';
  static String ownerBookDetail(int id) => '/owner/books/$id';
  static String ownerBookStock(int id) => '/owner/books/$id/stock';
  static const String ownerOrders = '/owner/orders';
  static String ownerOrderStatus(int id) => '/owner/orders/$id/status';
  static String ownerRejectOrder(int id) => '/owner/orders/$id/reject';
  static String ownerOrderPaymentStatus(int id) =>
      '/owner/orders/$id/payment-status';

  static const String orders = '/orders';
  static String orderDetail(int id) => '/orders/$id';
  static const String createOrder = '/orders';
  static String updateOrderStatus(int id) => '/orders/$id/status';
  static String cancelOrder(int id) => '/orders/$id/cancel';
  static String returnBook(int id) => '/orders/$id/return';
  static String extendBorrow(int id) => '/orders/$id/extend';

  static const String favorites = '/favorites';
  static String toggleFavorite(int bookId) => '/favorites/$bookId/toggle';

  static const String notifications = '/notifications';
  static const String checkNotificationDeadlines =
      '/notifications/check-deadlines';
  static String markNotificationRead(String id) => '/notifications/$id/read';
  static const String markAllNotificationsRead = '/notifications/read-all';

  static const String wallet = '/wallet';
  static const String walletTopupRequests = '/wallet/topup-requests';
  static const String ownerWalletTopupRequests = '/owner/wallet/topup-requests';
  static String ownerApproveWalletTopup(int id) =>
      '/owner/wallet/topup-requests/$id/approve';
  static String ownerRejectWalletTopup(int id) =>
      '/owner/wallet/topup-requests/$id/reject';

  static const String reportsSummary = '/reports/summary';
  static const String borrowingTrends = '/reports/borrowing-trends';
  static const String popularBooksReport = '/reports/popular-books';
  static const String overdueReport = '/reports/overdue';
}
