import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';

/// Displays the library name and plain-text address fetched from the backend.
class LibraryLocationCard extends StatelessWidget {
  const LibraryLocationCard({
    super.key,
    required this.libraryName,
    this.libraryAddress,
  });

  final String? libraryName;
  final String? libraryAddress;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final displayName = (libraryName != null && libraryName!.trim().isNotEmpty)
        ? libraryName!.trim()
        : l10n.appName;
    final displayAddress =
        (libraryAddress != null && libraryAddress!.trim().isNotEmpty)
            ? libraryAddress!.trim()
            : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.parchmentBorder, width: 1.1),
        boxShadow: palette.cardShadows,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.honeyGoldSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: palette.honeyGold.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              PhosphorIconsFill.storefront,
              size: 20,
              color: palette.espressoBrown,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (displayAddress != null) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.mapPin,
                        size: 14,
                        color: palette.mutedSepia,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          displayAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
