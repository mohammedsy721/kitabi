import 'package:intl/intl.dart';
import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/data/models/order_model.dart';
import 'package:kitabi/features/reports/data/models/report_models.dart';
import 'package:kitabi/features/reports/data/repositories/reports_repository.dart';

import 'test_memory_store.dart';

/// Dynamic mock analytics aggregator computing real-time metrics, time-series
/// buckets, status breakdown, and category rankings from [MockDatabase].
class MockReportsRepository implements ReportsRepository {
  MockReportsRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 280),
  }) : _database = database ?? MockDatabase.instance,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode);

  final MockDatabase _database;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  @override
  Future<LibraryReportSummary> getReportSummary({
    required ReportDateRange range,
    required UserRole role,
    int? userId,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final startBoundary = DateTime(
      range.from.year,
      range.from.month,
      range.from.day,
    );
    final endBoundary = DateTime(
      range.to.year,
      range.to.month,
      range.to.day,
      23,
      59,
      59,
      999,
    );

    final matchingOrders = _database.orders.value
        .map(OrderModel.fromJson)
        .where((order) {
          if (role == UserRole.borrower &&
              userId != null &&
              order.borrowerId != userId) {
            return false;
          }
          return !order.createdAt.isBefore(startBoundary) &&
              !order.createdAt.isAfter(endBoundary);
        })
        .toList();

    var totalBorrowedBooks = 0;
    var totalValue = 0.0;
    var paidOrders = 0;
    var unpaidOrders = 0;
    var preparing = 0;
    var sent = 0;
    var received = 0;
    var rejected = 0;

    final bookCategoryById = <int, int>{};
    for (final book in _database.books.value) {
      final bookId = _toInt(book['id']);
      final catId = _toInt(book['category_id']);
      bookCategoryById[bookId] = catId;
    }

    final categoryMetaById = <int, Map<String, dynamic>>{
      for (final cat in _database.categories.value) _toInt(cat['id']): cat,
    };

    final booksByCategory = <int, int>{};
    final orderIdsByCategory = <int, Set<int>>{};

    for (final order in matchingOrders) {
      totalBorrowedBooks += order.totalBooksCount;
      totalValue += order.totalPrice;

      if (order.paymentStatus == PaymentStatus.paid) {
        paidOrders++;
      } else {
        unpaidOrders++;
      }

      switch (order.status) {
        case OrderStatus.preparing:
          preparing++;
        case OrderStatus.sent:
          sent++;
        case OrderStatus.received:
          received++;
        case OrderStatus.rejected:
          rejected++;
      }

      for (final item in order.items) {
        final categoryId = bookCategoryById[item.bookId] ?? 0;
        if (categoryId > 0) {
          booksByCategory[categoryId] =
              (booksByCategory[categoryId] ?? 0) + item.quantity;
          orderIdsByCategory.putIfAbsent(categoryId, () => <int>{}).add(
            order.id,
          );
        }
      }
    }

    final categoryStats = <CategoryBorrowStat>[];
    for (final entry in booksByCategory.entries) {
      final meta = categoryMetaById[entry.key];
      categoryStats.add(
        CategoryBorrowStat(
          categoryId: entry.key,
          nameAr: meta?['name_ar']?.toString() ?? '',
          nameEn: meta?['name_en']?.toString() ?? '',
          borrowedBooksCount: entry.value,
          ordersCount: orderIdsByCategory[entry.key]?.length ?? 0,
        ),
      );
    }
    categoryStats.sort(
      (a, b) => b.borrowedBooksCount.compareTo(a.borrowedBooksCount),
    );

    final timeSeries = _buildTimeSeries(
      range: range,
      orders: matchingOrders,
      localeCode: _localeProvider(),
    );

    return LibraryReportSummary(
      fromDate: startBoundary,
      toDate: range.to,
      totalOrdersCount: matchingOrders.length,
      totalBorrowedBooksCount: totalBorrowedBooks,
      totalValue: totalValue,
      paidOrdersCount: paidOrders,
      unpaidOrdersCount: unpaidOrders,
      timeSeries: List<TimeSeriesPoint>.unmodifiable(timeSeries),
      statusBreakdown: StatusBreakdown(
        preparing: preparing,
        sent: sent,
        received: received,
        rejected: rejected,
      ),
      categoryStats: List<CategoryBorrowStat>.unmodifiable(categoryStats),
    );
  }

  List<TimeSeriesPoint> _buildTimeSeries({
    required ReportDateRange range,
    required List<OrderModel> orders,
    required String localeCode,
  }) {
    final start = DateTime(range.from.year, range.from.month, range.from.day);
    final end = DateTime(range.to.year, range.to.month, range.to.day);
    final spanDays = range.spanDays;

    if (spanDays <= 10) {
      // Daily buckets
      final points = <TimeSeriesPoint>[];
      for (var i = 0; i < spanDays; i++) {
        final day = start.add(Duration(days: i));
        var orderCount = 0;
        var bookCount = 0;
        for (final order in orders) {
          final d = order.createdAt;
          if (d.year == day.year && d.month == day.month && d.day == day.day) {
            orderCount++;
            bookCount += order.totalBooksCount;
          }
        }
        points.add(
          TimeSeriesPoint(
            label: '${day.day}/${day.month}',
            ordersCount: orderCount,
            borrowedBooksCount: bookCount,
          ),
        );
      }
      return points;
    }

    if (spanDays <= 56) {
      // Weekly buckets (up to 8 buckets)
      final points = <TimeSeriesPoint>[];
      var cursor = start;
      while (!cursor.isAfter(end)) {
        final rawBucketEnd = cursor.add(const Duration(days: 6));
        final bucketEnd = rawBucketEnd.isAfter(end) ? end : rawBucketEnd;
        final bucketEndInclusive = DateTime(
          bucketEnd.year,
          bucketEnd.month,
          bucketEnd.day,
          23,
          59,
          59,
          999,
        );

        var orderCount = 0;
        var bookCount = 0;
        for (final order in orders) {
          if (!order.createdAt.isBefore(cursor) &&
              !order.createdAt.isAfter(bucketEndInclusive)) {
            orderCount++;
            bookCount += order.totalBooksCount;
          }
        }
        points.add(
          TimeSeriesPoint(
            label: '${cursor.day}/${cursor.month}',
            ordersCount: orderCount,
            borrowedBooksCount: bookCount,
          ),
        );
        cursor = cursor.add(const Duration(days: 7));
      }
      return points;
    }

    // Monthly buckets for 3 Months / This Year / long custom periods
    final points = <TimeSeriesPoint>[];
    var monthCursor = DateTime(start.year, start.month, 1);
    final endMonth = DateTime(end.year, end.month, 1);

    while (!monthCursor.isAfter(endMonth)) {
      var orderCount = 0;
      var bookCount = 0;
      for (final order in orders) {
        if (order.createdAt.year == monthCursor.year &&
            order.createdAt.month == monthCursor.month) {
          orderCount++;
          bookCount += order.totalBooksCount;
        }
      }
      final label = DateFormat.MMM(localeCode).format(monthCursor);
      points.add(
        TimeSeriesPoint(
          label: label,
          ordersCount: orderCount,
          borrowedBooksCount: bookCount,
        ),
      );
      monthCursor = DateTime(monthCursor.year, monthCursor.month + 1, 1);
    }
    return points;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
