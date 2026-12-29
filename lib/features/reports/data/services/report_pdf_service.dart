import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../orders/data/models/order_enums.dart';
import '../models/report_models.dart';

/// Generates an offline-ready, Arabic-RTL / English-LTR styled PDF summary of
/// [LibraryReportSummary] using the bundled Cairo TTF fonts and opens the
/// native share / save sheet via [Printing.sharePdf].
class ReportPdfService {
  const ReportPdfService();

  static const _espresso = PdfColor.fromInt(0xFF4A2C2A);
  static const _warmIvory = PdfColor.fromInt(0xFFFFFCF7);
  static const _parchmentCream = PdfColor.fromInt(0xFFFDF8F0);
  static const _softBeige = PdfColor.fromInt(0xFFF4ECDF);
  static const _border = PdfColor.fromInt(0xFFE5DAC9);
  static const _honeyGold = PdfColor.fromInt(0xFFC89B54);
  static const _deepInk = PdfColor.fromInt(0xFF2B1D1A);
  static const _mutedSepia = PdfColor.fromInt(0xFF6E5850);
  static const _success = PdfColor.fromInt(0xFF2F6F4E);
  static const _warning = PdfColor.fromInt(0xFFB37422);
  static const _info = PdfColor.fromInt(0xFF2D6586);
  static const _error = PdfColor.fromInt(0xFFA63A32);

  /// Builds the PDF document bytes for [summary].
  Future<Uint8List> buildReportPdf({
    required LibraryReportSummary summary,
    required AppLocalizations l10n,
    required Locale locale,
    required String libraryName,
    DateTime? generatedAt,
  }) async {
    final (regularFont, boldFont) = await _loadFonts();
    final isArabic = locale.languageCode == 'ar';
    final textDirection = isArabic
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final dateFmt = DateFormat('yyyy-MM-dd', 'en');
    final fromLabel = dateFmt.format(summary.fromDate);
    final toLabel = dateFmt.format(summary.toDate);
    final generatedLabel = DateFormat(
      'yyyy-MM-dd HH:mm',
      'en',
    ).format(generatedAt ?? DateTime.now());

    final document = pw.Document(
      title: l10n.reportsTitle,
      author: libraryName,
      creator: l10n.appNameDual,
    );

    final pdfTheme = pw.ThemeData.withFont(
      base: regularFont,
      bold: boldFont,
    );

    final breakdown = summary.statusBreakdown;
    final breakdownTotal = breakdown.total;

    String sharePct(int count) {
      if (breakdownTotal <= 0) return '0%';
      return '${((count / breakdownTotal) * 100).round()}%';
    }

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pdfTheme,
        textDirection: textDirection,
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: _border, width: 0.8)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                l10n.appNameDual,
                style: const pw.TextStyle(fontSize: 9, color: _mutedSepia),
              ),
              pw.Text(
                '${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 9, color: _mutedSepia),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Header banner
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: _espresso,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: _honeyGold, width: 1.2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  libraryName.trim().isNotEmpty
                      ? libraryName.trim()
                      : l10n.appNameDual,
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: _honeyGold,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  l10n.reportsTitle,
                  style: pw.TextStyle(
                    fontSize: 20,
                    color: _warmIvory,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${l10n.reportsPdfPeriodLabel}: $fromLabel  -  $toLabel',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: _softBeige,
                      ),
                    ),
                    pw.Text(
                      '${l10n.reportsPdfGeneratedOn}: $generatedLabel',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: _softBeige,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // KPI Summary Section
          _sectionTitle(l10n.reportsPdfSummarySection),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _kpiCard(
                  label: l10n.reportsKpiTotalOrders,
                  value: '${summary.totalOrdersCount}',
                  accent: _espresso,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiCard(
                  label: l10n.reportsKpiBorrowedBooks,
                  value: '${summary.totalBorrowedBooksCount}',
                  accent: _honeyGold,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiCard(
                  label: l10n.reportsKpiTotalValue,
                  value: l10n.formatPrice(summary.totalValue),
                  accent: _info,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _kpiCard(
                  label: l10n.reportsKpiPaidOrders,
                  value: '${summary.paidOrdersCount}',
                  accent: _success,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Status Breakdown Table
          _sectionTitle(l10n.reportsPdfStatusSection),
          pw.SizedBox(height: 8),
          _styledTable(
            headers: [
              l10n.reportsPdfColStatus,
              l10n.reportsPdfColCount,
              l10n.reportsPdfColShare,
            ],
            flexes: const [4, 2, 2],
            rows: [
              [
                OrderStatus.preparing.localizedLabel(l10n),
                '${breakdown.preparing}',
                sharePct(breakdown.preparing),
              ],
              [
                OrderStatus.sent.localizedLabel(l10n),
                '${breakdown.sent}',
                sharePct(breakdown.sent),
              ],
              [
                OrderStatus.received.localizedLabel(l10n),
                '${breakdown.received}',
                sharePct(breakdown.received),
              ],
              [
                OrderStatus.rejected.localizedLabel(l10n),
                '${breakdown.rejected}',
                sharePct(breakdown.rejected),
              ],
            ],
            rowAccents: const [_warning, _info, _success, _error],
          ),

          if (summary.categoryStats.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _sectionTitle(l10n.reportsPdfCategoriesSection),
            pw.SizedBox(height: 8),
            _styledTable(
              headers: [
                l10n.reportsPdfColCategory,
                l10n.reportsKpiBorrowedBooks,
                l10n.reportsKpiTotalOrders,
              ],
              flexes: const [4, 2, 2],
              rows: [
                for (final stat in summary.categoryStats)
                  [
                    stat.localizedName(locale),
                    '${stat.borrowedBooksCount}',
                    '${stat.ordersCount}',
                  ],
              ],
            ),
          ],

          if (summary.timeSeries.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _sectionTitle(l10n.reportsPdfActivitySection),
            pw.SizedBox(height: 8),
            _styledTable(
              headers: [
                l10n.reportsPdfColPeriod,
                l10n.reportsLegendOrders,
                l10n.reportsLegendBooks,
              ],
              flexes: const [4, 2, 2],
              rows: [
                for (final point in summary.timeSeries)
                  [
                    point.label,
                    '${point.ordersCount}',
                    '${point.borrowedBooksCount}',
                  ],
              ],
            ),
          ],
        ],
      ),
    );

    return document.save();
  }

  /// Generates the PDF and opens the native share/export sheet.
  Future<void> exportAndShareReport({
    required LibraryReportSummary summary,
    required AppLocalizations l10n,
    required Locale locale,
    required String libraryName,
  }) async {
    final bytes = await buildReportPdf(
      summary: summary,
      l10n: l10n,
      locale: locale,
      libraryName: libraryName,
    );
    final dateFmt = DateFormat('yyyy-MM-dd', 'en');
    final fileName =
        'kitabi_report_${dateFmt.format(summary.fromDate)}_to_${dateFmt.format(summary.toDate)}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  Future<(pw.Font, pw.Font)> _loadFonts() async {
    try {
      final regularData = await rootBundle.load(
        'assets/fonts/Cairo-Regular.ttf',
      );
      final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      return (pw.Font.ttf(regularData), pw.Font.ttf(boldData));
    } catch (_) {
      return (pw.Font.helvetica(), pw.Font.helveticaBold());
    }
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Row(
      children: [
        pw.Container(
          width: 4,
          height: 14,
          decoration: pw.BoxDecoration(
            color: _honeyGold,
            borderRadius: pw.BorderRadius.circular(2),
          ),
        ),
        pw.SizedBox(width: 6),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 13,
            color: _espresso,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _kpiCard({
    required String label,
    required String value,
    required PdfColor accent,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: pw.BoxDecoration(
        color: _parchmentCream,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _border, width: 0.9),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 18,
            height: 3,
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 13,
              color: _deepInk,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8.5, color: _mutedSepia),
          ),
        ],
      ),
    );
  }

  pw.Widget _styledTable({
    required List<String> headers,
    required List<int> flexes,
    required List<List<String>> rows,
    List<PdfColor>? rowAccents,
  }) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _border, width: 0.9),
      ),
      child: pw.Column(
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: const pw.BoxDecoration(
              color: _softBeige,
              borderRadius: pw.BorderRadius.vertical(
                top: pw.Radius.circular(7),
              ),
            ),
            child: pw.Row(
              children: [
                for (var i = 0; i < headers.length; i++)
                  pw.Expanded(
                    flex: flexes[i],
                    child: pw.Text(
                      headers[i],
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: _espresso,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var r = 0; r < rows.length; r++) ...[
            pw.Container(height: 0.6, color: _border),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: pw.BoxDecoration(
                color: r.isEven ? _warmIvory : _parchmentCream,
                borderRadius: r == rows.length - 1
                    ? const pw.BorderRadius.vertical(
                        bottom: pw.Radius.circular(7),
                      )
                    : null,
              ),
              child: pw.Row(
                children: [
                  for (var c = 0; c < rows[r].length; c++)
                    pw.Expanded(
                      flex: flexes[c],
                      child: pw.Text(
                        rows[r][c],
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          color:
                              c == 0 &&
                                  rowAccents != null &&
                                  r < rowAccents.length
                              ? rowAccents[r]
                              : _deepInk,
                          fontWeight: c == 0
                              ? pw.FontWeight.bold
                              : pw.FontWeight.normal,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
