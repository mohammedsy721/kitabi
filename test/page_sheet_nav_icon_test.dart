import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/features/shell/presentation/widgets/page_sheet_nav_icon.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'PageSheetNavIcon renders active and inactive states cleanly in LTR and RTL',
      (tester) async {
    for (final textDirection in [TextDirection.rtl, TextDirection.ltr]) {
      final locale = textDirection == TextDirection.rtl
          ? const Locale('ar')
          : const Locale('en');

      await tester.pumpWidget(
        MaterialApp(
          theme: KitabiTheme.light(locale),
          home: Directionality(
            textDirection: textDirection,
            child: const Scaffold(
              body: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PageSheetNavIcon(
                      icon: PhosphorIconsRegular.books,
                      activeIcon: PhosphorIconsFill.books,
                      isSelected: true,
                    ),
                    SizedBox(width: 12),
                    PageSheetNavIcon(
                      icon: PhosphorIconsRegular.heart,
                      activeIcon: PhosphorIconsFill.heart,
                      isSelected: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(PageSheetNavIcon), findsNWidgets(2));
      expect(find.byIcon(PhosphorIconsFill.books), findsOneWidget);
      expect(find.byIcon(PhosphorIconsRegular.heart), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
