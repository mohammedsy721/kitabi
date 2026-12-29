import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/utils/json_parsers.dart';

/// Quick range presets for [ReportsScreen].
enum ReportDatePreset {
  last7Days,
  last30Days,
  last3Months,
  thisYear,
  custom,
}

/// Selected inclusive `[from, to]` date window for analytics queries.
class ReportDateRange extends Equatable {
  const ReportDateRange({
    required this.preset,
    required this.from,
    required this.to,
  });

  final ReportDatePreset preset;
  final DateTime from;
  final DateTime to;

  factory ReportDateRange.fromPreset(
    ReportDatePreset preset, [
    DateTime? referenceNow,
  ]) {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final DateTime start = switch (preset) {
      ReportDatePreset.last7Days => today.subtract(const Duration(days: 6)),
      ReportDatePreset.last30Days => today.subtract(const Duration(days: 29)),
      ReportDatePreset.last3Months => today.subtract(const Duration(days: 89)),
      ReportDatePreset.thisYear => DateTime(today.year, 1, 1),
      ReportDatePreset.custom => today.subtract(const Duration(days: 29)),
    };

    return ReportDateRange(
      preset: preset,
      from: start,
      to: today,
    );
  }

  int get spanDays => to.difference(from).inDays + 1;

  String get formattedApiFrom => _formatApiDate(from);
  String get formattedApiTo => _formatApiDate(to);

  static String _formatApiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [preset, from, to];
}

/// Single time bucket in the Orders vs. Borrowed Books grouped bar chart.
class TimeSeriesPoint extends Equatable {
  const TimeSeriesPoint({
    required this.label,
    required this.ordersCount,
    required this.borrowedBooksCount,
  });

  final String label;
  final int ordersCount;
  final int borrowedBooksCount;

  factory TimeSeriesPoint.fromJson(Map<String, dynamic> json) {
    return TimeSeriesPoint(
      label: json['label']?.toString() ?? '',
      ordersCount: _parseInt(json['orders_count'] ?? json['ordersCount']),
      borrowedBooksCount: _parseInt(
        json['borrowed_books_count'] ?? json['borrowedBooksCount'],
      ),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'label': label,
    'orders_count': ordersCount,
    'borrowed_books_count': borrowedBooksCount,
  };

  @override
  List<Object?> get props => [label, ordersCount, borrowedBooksCount];
}

/// Counts of orders by lifecycle status inside the selected window.
class StatusBreakdown extends Equatable {
  const StatusBreakdown({
    this.preparing = 0,
    this.sent = 0,
    this.received = 0,
    this.rejected = 0,
  });

  final int preparing;
  final int sent;
  final int received;
  final int rejected;

  int get total => preparing + sent + received + rejected;

  factory StatusBreakdown.fromJson(Map<String, dynamic> json) {
    return StatusBreakdown(
      preparing: _parseInt(json['preparing']),
      sent: _parseInt(json['sent']),
      received: _parseInt(json['received']),
      rejected: _parseInt(json['rejected']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'preparing': preparing,
    'sent': sent,
    'received': received,
    'rejected': rejected,
  };

  @override
  List<Object?> get props => [preparing, sent, received, rejected];
}

/// Borrowed volume statistics for a single book category.
class CategoryBorrowStat extends Equatable {
  const CategoryBorrowStat({
    required this.categoryId,
    required this.nameAr,
    required this.nameEn,
    required this.borrowedBooksCount,
    required this.ordersCount,
  });

  final int categoryId;
  final String nameAr;
  final String nameEn;
  final int borrowedBooksCount;
  final int ordersCount;

  String localizedName(Locale locale) {
    if (locale.languageCode == 'ar') {
      return nameAr.isNotEmpty ? nameAr : nameEn;
    }
    return nameEn.isNotEmpty ? nameEn : nameAr;
  }

  factory CategoryBorrowStat.fromJson(Map<String, dynamic> json) {
    final fallback = json['name']?.toString() ?? '';
    return CategoryBorrowStat(
      categoryId: _parseInt(json['category_id'] ?? json['categoryId']),
      nameAr: (json['name_ar'] ?? json['nameAr'])?.toString() ?? fallback,
      nameEn: (json['name_en'] ?? json['nameEn'])?.toString() ?? fallback,
      borrowedBooksCount: _parseInt(
        json['borrowed_books_count'] ?? json['borrowedBooksCount'],
      ),
      ordersCount: _parseInt(json['orders_count'] ?? json['ordersCount']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'category_id': categoryId,
    'name_ar': nameAr,
    'name_en': nameEn,
    'borrowed_books_count': borrowedBooksCount,
    'orders_count': ordersCount,
  };

  @override
  List<Object?> get props => [
    categoryId,
    nameAr,
    nameEn,
    borrowedBooksCount,
    ordersCount,
  ];
}

/// Complete role-scoped analytics summary rendered by [ReportsScreen].
class LibraryReportSummary extends Equatable {
  const LibraryReportSummary({
    required this.fromDate,
    required this.toDate,
    required this.totalOrdersCount,
    required this.totalBorrowedBooksCount,
    required this.totalValue,
    required this.paidOrdersCount,
    required this.unpaidOrdersCount,
    required this.timeSeries,
    required this.statusBreakdown,
    required this.categoryStats,
  });

  final DateTime fromDate;
  final DateTime toDate;
  final int totalOrdersCount;
  final int totalBorrowedBooksCount;
  final double totalValue;
  final int paidOrdersCount;
  final int unpaidOrdersCount;
  final List<TimeSeriesPoint> timeSeries;
  final StatusBreakdown statusBreakdown;
  final List<CategoryBorrowStat> categoryStats;

  bool get isEmpty => totalOrdersCount == 0;

  factory LibraryReportSummary.fromJson(Map<String, dynamic> json) {
    final rawSeries = json['time_series'] ?? json['timeSeries'];
    final series = <TimeSeriesPoint>[];
    if (rawSeries is List) {
      for (final item in rawSeries) {
        if (item is Map) {
          series.add(TimeSeriesPoint.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawCategories = json['category_stats'] ?? json['categoryStats'];
    final categories = <CategoryBorrowStat>[];
    if (rawCategories is List) {
      for (final item in rawCategories) {
        if (item is Map) {
          categories.add(
            CategoryBorrowStat.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawBreakdown = json['status_breakdown'] ?? json['statusBreakdown'];
    final breakdown = rawBreakdown is Map
        ? StatusBreakdown.fromJson(Map<String, dynamic>.from(rawBreakdown))
        : const StatusBreakdown();

    final parsedFrom = JsonParsers.parseDateTime(
      json['from_date'] ?? json['from'],
    );
    final parsedTo = JsonParsers.parseDateTime(
      json['to_date'] ?? json['to'],
    );

    return LibraryReportSummary(
      fromDate: parsedFrom,
      toDate: parsedTo,
      totalOrdersCount: JsonParsers.parseInt(
        json['total_orders_count'] ?? json['totalOrdersCount'],
      ),
      totalBorrowedBooksCount: JsonParsers.parseInt(
        json['total_borrowed_books_count'] ?? json['totalBorrowedBooksCount'],
      ),
      totalValue: JsonParsers.parseDouble(
        json['total_value'] ?? json['totalValue'],
      ),
      paidOrdersCount: JsonParsers.parseInt(
        json['paid_orders_count'] ?? json['paidOrdersCount'],
      ),
      unpaidOrdersCount: JsonParsers.parseInt(
        json['unpaid_orders_count'] ?? json['unpaidOrdersCount'],
      ),
      timeSeries: List<TimeSeriesPoint>.unmodifiable(series),
      statusBreakdown: breakdown,
      categoryStats: List<CategoryBorrowStat>.unmodifiable(categories),
    );
  }

  @override
  List<Object?> get props => [
    fromDate,
    toDate,
    totalOrdersCount,
    totalBorrowedBooksCount,
    totalValue,
    paidOrdersCount,
    unpaidOrdersCount,
    timeSeries,
    statusBreakdown,
    categoryStats,
  ];
}

int _parseInt(dynamic value) => JsonParsers.parseInt(value);
