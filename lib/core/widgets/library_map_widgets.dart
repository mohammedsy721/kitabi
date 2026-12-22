import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../localization/app_localizations.dart';
import '../theme/app_colors.dart';
import 'kitabi_animated_button.dart';

/// Default map center (Damascus) used when no initial coordinates are provided.
const LatLng kDefaultLibraryMapCenter = LatLng(33.5138, 36.2765);

bool get _isRunningInWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Category icon classification for real geocoded place hints.
enum MapPlaceCategory {
  city,
  neighborhood,
  street,
  landmark,
  general,
}

/// Structured real geocoded place hint returned by [LibraryPlaceSearchService].
class MapPlaceSuggestion {
  const MapPlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.fullAddress,
    required this.point,
    this.category = MapPlaceCategory.general,
  });

  final String title;
  final String subtitle;
  final String fullAddress;
  final LatLng point;
  final MapPlaceCategory category;
}

typedef LibraryPlaceSearchCallback = Future<List<MapPlaceSuggestion>> Function(
  String query, {
  required LatLng biasCenter,
  required String languageCode,
});

/// Immutable result returned by [LibraryMapPickerSheet].
class PickedMapLocation {
  const PickedMapLocation({
    required this.latitude,
    required this.longitude,
    this.suggestedAddress,
  });

  final double latitude;
  final double longitude;
  final String? suggestedAddress;

  LatLng get latLng => LatLng(latitude, longitude);

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}

/// Dual-engine resilient OpenStreetMap geocoding service combining:
/// 1) **Photon (Komoot)** for ultra-fast live autocomplete hints biased near
///    the active map viewport, and
/// 2) **Nominatim (OSM)** as an Arabic-rich complement & fallback.
class LibraryPlaceSearchService {
  LibraryPlaceSearchService()
      : _photonDio = Dio(
          BaseOptions(
            baseUrl: 'https://photon.komoot.io',
            connectTimeout: const Duration(seconds: 7),
            receiveTimeout: const Duration(seconds: 7),
            headers: const <String, String>{
              'User-Agent': 'KitabiLibraryApp/1.0 (https://kitabi.app)',
              'Accept': 'application/json',
            },
          ),
        ),
        _nominatimDio = Dio(
          BaseOptions(
            baseUrl: 'https://nominatim.openstreetmap.org',
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
            headers: const <String, String>{
              'User-Agent': 'KitabiLibraryApp/1.0 (https://kitabi.app)',
              'Accept': 'application/json',
            },
          ),
        );

  final Dio _photonDio;
  final Dio _nominatimDio;

  void dispose() {
    _photonDio.close(force: true);
    _nominatimDio.close(force: true);
  }

  /// Searches for live real place hints matching [query].
  Future<List<MapPlaceSuggestion>> searchPlaces(
    String query, {
    required LatLng biasCenter,
    required String languageCode,
    CancelToken? cancelToken,
    bool forceFullSearch = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <MapPlaceSuggestion>[];

    final results = <MapPlaceSuggestion>[];
    var photonFailed = false;
    var nominatimFailed = false;

    // 1. Primary fast autocomplete via Photon biased toward current map center.
    try {
      final photonResponse = await _photonDio.get<dynamic>(
        '/api',
        cancelToken: cancelToken,
        queryParameters: <String, dynamic>{
          'q': trimmed,
          'limit': 7,
          'lat': biasCenter.latitude,
          'lon': biasCenter.longitude,
        },
      );
      results.addAll(_parsePhotonResponse(photonResponse.data));
    } on DioException catch (err) {
      if (CancelToken.isCancel(err)) rethrow;
      photonFailed = true;
    } catch (_) {
      photonFailed = true;
    }

    // 2. Complement or fallback via Nominatim (rich localized Arabic/English names).
    if (forceFullSearch || photonFailed || results.length < 3) {
      try {
        final nominatimResponse = await _nominatimDio.get<dynamic>(
          '/search',
          cancelToken: cancelToken,
          queryParameters: <String, dynamic>{
            'q': trimmed,
            'format': 'jsonv2',
            'addressdetails': 1,
            'limit': 6,
            'accept-language': languageCode == 'ar' ? 'ar,en' : 'en,ar',
          },
        );
        final nominatimPlaces = _parseNominatimResponse(nominatimResponse.data);
        for (final place in nominatimPlaces) {
          if (!_isDuplicatePlace(results, place)) {
            results.add(place);
          }
        }
      } on DioException catch (err) {
        if (CancelToken.isCancel(err)) rethrow;
        nominatimFailed = true;
      } catch (_) {
        nominatimFailed = true;
      }
    }

    if (results.isEmpty && photonFailed && nominatimFailed) {
      throw const _GeocodingNetworkException();
    }

    return results.take(7).toList();
  }

  /// Resolves a human-readable street/neighborhood address from [point].
  Future<String?> reverseGeocode(
    LatLng point, {
    required String languageCode,
  }) async {
    // 1. Nominatim reverse geocoding (best localized Arabic/English labels).
    try {
      final response = await _nominatimDio.get<dynamic>(
        '/reverse',
        queryParameters: <String, dynamic>{
          'lat': point.latitude,
          'lon': point.longitude,
          'format': 'jsonv2',
          'addressdetails': 1,
          'accept-language': languageCode == 'ar' ? 'ar,en' : 'en,ar',
        },
      );
      final data = response.data;
      if (data is Map) {
        final formatted = _formatNominatimAddress(data);
        if (formatted != null && formatted.isNotEmpty) {
          return formatted;
        }
      }
    } catch (_) {
      // Fall through to Photon reverse geocoding.
    }

    // 2. Photon reverse geocoding fallback.
    try {
      final response = await _photonDio.get<dynamic>(
        '/reverse',
        queryParameters: <String, dynamic>{
          'lat': point.latitude,
          'lon': point.longitude,
        },
      );
      final parsed = _parsePhotonResponse(response.data);
      if (parsed.isNotEmpty) {
        return parsed.first.fullAddress;
      }
    } catch (_) {
      // Offline or rate-limited reverse geocoding is non-fatal.
    }

    return null;
  }

  List<MapPlaceSuggestion> _parsePhotonResponse(dynamic raw) {
    if (raw is! Map || raw['features'] is! List) {
      return const <MapPlaceSuggestion>[];
    }
    final features = raw['features'] as List;
    final parsed = <MapPlaceSuggestion>[];

    for (final feature in features) {
      if (feature is! Map) continue;
      final geometry = feature['geometry'];
      final props = feature['properties'];
      if (geometry is! Map || props is! Map) continue;

      final coords = geometry['coordinates'];
      if (coords is! List || coords.length < 2) continue;
      final lon = double.tryParse('${coords[0]}');
      final lat = double.tryParse('${coords[1]}');
      if (lat == null || lon == null) continue;

      final name = _cleanString(props['name']);
      final street = _cleanString(props['street']);
      final district =
          _cleanString(props['district']) ?? _cleanString(props['locality']);
      final city =
          _cleanString(props['city']) ?? _cleanString(props['county']);
      final state = _cleanString(props['state']);
      final country = _cleanString(props['country']);

      final title = name ?? street ?? district ?? city ?? state;
      if (title == null) continue;

      final subtitleParts = <String>[
        if (street != null && street != title) street,
        if (district != null && district != title) district,
        if (city != null && city != title) city,
        if (state != null && state != title && state != city) state,
        if (country != null && country != title) country,
      ];
      final subtitle = subtitleParts.take(3).join('، ');
      final fullParts = <String>[
        if (city != null && city != title) city,
        title,
        if (street != null && street != title && street != city) street,
      ];
      final fullAddress =
          fullParts.isEmpty ? title : fullParts.take(3).join(' - ');

      final candidate = MapPlaceSuggestion(
        title: title,
        subtitle: subtitle.isNotEmpty ? subtitle : title,
        fullAddress: fullAddress,
        point: LatLng(lat, lon),
        category: _classifyCategory(
          props['osm_key']?.toString(),
          props['osm_value']?.toString(),
        ),
      );

      if (!_isDuplicatePlace(parsed, candidate)) {
        parsed.add(candidate);
      }
    }

    return parsed;
  }

  List<MapPlaceSuggestion> _parseNominatimResponse(dynamic raw) {
    if (raw is! List) return const <MapPlaceSuggestion>[];
    final parsed = <MapPlaceSuggestion>[];

    for (final item in raw) {
      if (item is! Map) continue;
      final lat = double.tryParse('${item['lat']}');
      final lon = double.tryParse('${item['lon']}');
      if (lat == null || lon == null) continue;

      final displayName = _cleanString(item['display_name']);
      final rawName = _cleanString(item['name']);
      final segments = (displayName ?? '')
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final title = rawName ?? (segments.isNotEmpty ? segments.first : null);
      if (title == null) continue;

      final addressMap = item['address'] is Map ? item['address'] as Map : null;
      final uniqueSubtitles = <String>[];
      if (addressMap != null) {
        final candidates = <String?>[
          _cleanString(addressMap['suburb']),
          _cleanString(addressMap['neighbourhood']),
          _cleanString(
            addressMap['city'] ?? addressMap['town'] ?? addressMap['village'],
          ),
          _cleanString(addressMap['state']),
          _cleanString(addressMap['country']),
        ];
        for (final part in candidates) {
          if (part != null && part != title && !uniqueSubtitles.contains(part)) {
            uniqueSubtitles.add(part);
          }
        }
      }

      final fallbackSubtitle =
          segments.skip(1).take(3).join('، ');
      final subtitle = uniqueSubtitles.isNotEmpty
          ? uniqueSubtitles.take(3).join('، ')
          : (fallbackSubtitle.isNotEmpty ? fallbackSubtitle : title);

      final fullAddress =
          _formatNominatimAddress(item) ?? segments.take(3).join(' - ');

      final candidate = MapPlaceSuggestion(
        title: title,
        subtitle: subtitle,
        fullAddress: fullAddress.isNotEmpty ? fullAddress : title,
        point: LatLng(lat, lon),
        category: _classifyCategory(
          item['category']?.toString(),
          item['type']?.toString(),
        ),
      );

      if (!_isDuplicatePlace(parsed, candidate)) {
        parsed.add(candidate);
      }
    }

    return parsed;
  }

  String? _formatNominatimAddress(Map<dynamic, dynamic> data) {
    final address = data['address'];
    if (address is Map) {
      final city = _cleanString(
        address['city'] ??
            address['town'] ??
            address['village'] ??
            address['state'],
      );
      final district = _cleanString(
        address['suburb'] ??
            address['neighbourhood'] ??
            address['city_district'] ??
            address['quarter'],
      );
      final road = _cleanString(
        address['road'] ?? address['pedestrian'] ?? address['amenity'],
      );
      final parts = <String>[];
      for (final part in [city, district, road]) {
        if (part != null && !parts.contains(part)) {
          parts.add(part);
        }
      }
      if (parts.isNotEmpty) return parts.join(' - ');
    }

    final displayName = _cleanString(data['display_name']);
    if (displayName == null) return null;
    final parts = displayName
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .take(3)
        .toList();
    return parts.isEmpty ? displayName : parts.join(' - ');
  }

  String? _cleanString(dynamic value) {
    final s = value?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  bool _isDuplicatePlace(
    List<MapPlaceSuggestion> existing,
    MapPlaceSuggestion candidate,
  ) {
    for (final item in existing) {
      final dLat = (item.point.latitude - candidate.point.latitude).abs();
      final dLon = (item.point.longitude - candidate.point.longitude).abs();
      if (dLat < 0.0014 && dLon < 0.0014) {
        return true;
      }
    }
    return false;
  }

  MapPlaceCategory _classifyCategory(String? key, String? value) {
    final k = (key ?? '').toLowerCase();
    final v = (value ?? '').toLowerCase();
    if (v == 'city' || v == 'town' || v == 'state' || v == 'administrative') {
      return MapPlaceCategory.city;
    }
    if (v == 'suburb' ||
        v == 'neighbourhood' ||
        v == 'quarter' ||
        v == 'district' ||
        v == 'village') {
      return MapPlaceCategory.neighborhood;
    }
    if (k == 'highway' || v == 'road' || v == 'residential' || v == 'street') {
      return MapPlaceCategory.street;
    }
    if (k == 'amenity' || k == 'shop' || k == 'tourism' || k == 'building') {
      return MapPlaceCategory.landmark;
    }
    return MapPlaceCategory.general;
  }
}

class _GeocodingNetworkException implements Exception {
  const _GeocodingNetworkException();
}

class _QuickAreaPreset {
  const _QuickAreaPreset({
    required this.nameAr,
    required this.nameEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.point,
  });

  final String nameAr;
  final String nameEn;
  final String subtitleAr;
  final String subtitleEn;
  final LatLng point;

  String labelFor(bool isArabic) => isArabic ? nameAr : nameEn;
  String subtitleFor(bool isArabic) => isArabic ? subtitleAr : subtitleEn;

  MapPlaceSuggestion toSuggestion(bool isArabic) => MapPlaceSuggestion(
        title: labelFor(isArabic),
        subtitle: subtitleFor(isArabic),
        fullAddress: labelFor(isArabic),
        point: point,
        category: MapPlaceCategory.neighborhood,
      );
}

const List<_QuickAreaPreset> _kQuickAreaPresets = <_QuickAreaPreset>[
  _QuickAreaPreset(
    nameAr: 'دمشق - البرامكة',
    nameEn: 'Damascus - Al-Baramkeh',
    subtitleAr: 'دمشق، سوريا',
    subtitleEn: 'Damascus, Syria',
    point: LatLng(33.5104, 36.2896),
  ),
  _QuickAreaPreset(
    nameAr: 'دمشق - المزة',
    nameEn: 'Damascus - Al-Mazzeh',
    subtitleAr: 'دمشق، سوريا',
    subtitleEn: 'Damascus, Syria',
    point: LatLng(33.5038, 36.2474),
  ),
  _QuickAreaPreset(
    nameAr: 'دمشق - المالكي',
    nameEn: 'Damascus - Al-Malki',
    subtitleAr: 'دمشق، سوريا',
    subtitleEn: 'Damascus, Syria',
    point: LatLng(33.5204, 36.2764),
  ),
  _QuickAreaPreset(
    nameAr: 'حلب',
    nameEn: 'Aleppo',
    subtitleAr: 'محافظة حلب، سوريا',
    subtitleEn: 'Aleppo, Syria',
    point: LatLng(36.2021, 37.1343),
  ),
  _QuickAreaPreset(
    nameAr: 'حمص',
    nameEn: 'Homs',
    subtitleAr: 'محافظة حمص، سوريا',
    subtitleEn: 'Homs, Syria',
    point: LatLng(34.7324, 36.7137),
  ),
  _QuickAreaPreset(
    nameAr: 'اللاذقية',
    nameEn: 'Latakia',
    subtitleAr: 'محافظة اللاذقية، سوريا',
    subtitleEn: 'Latakia, Syria',
    point: LatLng(35.5317, 35.7901),
  ),
  _QuickAreaPreset(
    nameAr: 'حماة',
    nameEn: 'Hama',
    subtitleAr: 'محافظة حماة، سوريا',
    subtitleEn: 'Hama, Syria',
    point: LatLng(35.1318, 36.7578),
  ),
  _QuickAreaPreset(
    nameAr: 'طرطوس',
    nameEn: 'Tartus',
    subtitleAr: 'محافظة طرطوس، سوريا',
    subtitleEn: 'Tartus, Syria',
    point: LatLng(34.8959, 35.8867),
  ),
];

/// Opens Google Maps / the platform's default map app pinned at [latitude],
/// [longitude].
Future<void> launchLibraryExternalMaps(
  BuildContext context, {
  required double latitude,
  required double longitude,
  String? label,
}) async {
  final palette = context.kitabiColors;
  final l10n = context.l10n;
  final query = '$latitude,$longitude';
  final uri = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
  );

  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      final fallback = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!fallback && context.mounted) {
        _showMapErrorSnackBar(context, l10n.mapOpenExternalError, palette);
      }
    }
  } catch (_) {
    if (context.mounted) {
      _showMapErrorSnackBar(context, l10n.mapOpenExternalError, palette);
    }
  }
}

void _showMapErrorSnackBar(
  BuildContext context,
  String message,
  KitabiPalette palette,
) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.error,
        content: Text(message),
      ),
    );
}

/// Embedded miniature interactive/static map preview showing a real library
/// pin at [latitude], [longitude].
class LibraryMapPreviewCard extends StatelessWidget {
  const LibraryMapPreviewCard({
    super.key,
    required this.latitude,
    required this.longitude,
    this.height = 156,
    this.borderRadius = 16,
    this.onTap,
    this.badgeLabel,
  });

  final double latitude;
  final double longitude;
  final double height;
  final double borderRadius;
  final VoidCallback? onTap;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final point = LatLng(latitude, longitude);
    final coordsText =
        '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: palette.softBeige,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: palette.parchmentBorder, width: 1.1),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _ParchmentMapGridPainter(palette: palette)),
            IgnorePointer(
              child: FlutterMap(
                key: ValueKey('map_preview_${latitude}_$longitude'),
                options: MapOptions(
                  initialCenter: point,
                  initialZoom: 15.2,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  if (!_isRunningInWidgetTest)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.kitabi.app',
                      maxNativeZoom: 19,
                      errorTileCallback: (tile, error, stackTrace) {},
                    ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point,
                        width: 48,
                        height: 54,
                        alignment: Alignment.topCenter,
                        child: const _KitabiLibraryPin(),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Top-start pinned badge or coordinates pill.
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.warmIvory.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.parchmentBorder),
                  boxShadow: [
                    BoxShadow(
                      color: palette.espressoDark.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.mapPin,
                      size: 13,
                      color: palette.honeyGold,
                    ),
                    const SizedBox(width: 5),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        badgeLabel ?? coordsText,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (onTap != null)
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    child: Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: Container(
                        margin: const EdgeInsets.all(10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: palette.espressoBrown.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: palette.honeyGoldLight.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsRegular.arrowsOutSimple,
                              size: 13,
                              color: palette.honeyGoldLight,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              context.l10n.mapViewFullMapBtn,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.warmIvory,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Customer-facing Library Location Card displayed on book details so borrowers
/// can view the library's real pinned location and launch map directions.
class LibraryLocationCard extends StatelessWidget {
  const LibraryLocationCard({
    super.key,
    required this.libraryName,
    this.libraryAddress,
    this.latitude,
    this.longitude,
  });

  final String? libraryName;
  final String? libraryAddress;
  final double? latitude;
  final double? longitude;

  bool get _hasCoordinates => latitude != null && longitude != null;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
          if (_hasCoordinates) ...[
            const SizedBox(height: 14),
            LibraryMapPreviewCard(
              latitude: latitude!,
              longitude: longitude!,
              height: 162,
              onTap: () => LibraryMapViewerSheet.show(
                context,
                libraryName: displayName,
                libraryAddress: displayAddress,
                latitude: latitude!,
                longitude: longitude!,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => LibraryMapViewerSheet.show(
                      context,
                      libraryName: displayName,
                      libraryAddress: displayAddress,
                      latitude: latitude!,
                      longitude: longitude!,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(PhosphorIconsRegular.mapTrifold, size: 17),
                    label: Text(
                      l10n.mapViewFullMapBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => launchLibraryExternalMaps(
                      context,
                      latitude: latitude!,
                      longitude: longitude!,
                      label: displayName,
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(
                      PhosphorIconsRegular.navigationArrow,
                      size: 17,
                    ),
                    label: Text(
                      l10n.mapOpenInMapsBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive real-map location picker modal allowing Library Owners to see
/// live real-time autocomplete place suggestions, quick area hints, pan/zoom,
/// tap exact coordinates, and confirm their real map pin.
class LibraryMapPickerSheet extends StatefulWidget {
  const LibraryMapPickerSheet({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialSearchQuery,
    this.searchProvider,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialSearchQuery;
  final LibraryPlaceSearchCallback? searchProvider;

  static Future<PickedMapLocation?> show(
    BuildContext context, {
    double? initialLatitude,
    double? initialLongitude,
    String? initialSearchQuery,
    LibraryPlaceSearchCallback? searchProvider,
  }) {
    return showModalBottomSheet<PickedMapLocation>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LibraryMapPickerSheet(
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
        initialSearchQuery: initialSearchQuery,
        searchProvider: searchProvider,
      ),
    );
  }

  @override
  State<LibraryMapPickerSheet> createState() => _LibraryMapPickerSheetState();
}

class _LibraryMapPickerSheetState extends State<LibraryMapPickerSheet> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LibraryPlaceSearchService _searchService = LibraryPlaceSearchService();

  late LatLng _selectedPoint;
  double _zoom = 14.5;
  String? _resolvedAddress;
  bool _isSearching = false;
  bool _isResolvingAddress = false;
  bool _searchedEmpty = false;
  bool _searchNetworkError = false;
  bool _suppressNextChange = false;
  List<MapPlaceSuggestion> _searchResults = const <MapPlaceSuggestion>[];
  Timer? _searchDebounce;
  Timer? _reverseDebounce;
  CancelToken? _activeCancelToken;

  @override
  void initState() {
    super.initState();
    _selectedPoint =
        widget.initialLatitude != null && widget.initialLongitude != null
            ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
            : kDefaultLibraryMapCenter;

    final initialQuery = widget.initialSearchQuery?.trim() ?? '';
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _performSearch(initialQuery, forceFullSearch: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reverseDebounce?.cancel();
    _activeCancelToken?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _searchService.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String value) {
    if (_suppressNextChange) {
      _suppressNextChange = false;
      return;
    }

    final trimmed = value.trim();
    _searchDebounce?.cancel();
    _activeCancelToken?.cancel();

    if (trimmed.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = const <MapPlaceSuggestion>[];
        _searchedEmpty = false;
        _searchNetworkError = false;
      });
      return;
    }

    // Surface immediate local regional hints right away while live results load.
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final localMatches = _matchQuickPresets(trimmed, isArabic: isArabic);
    if (localMatches.isNotEmpty) {
      setState(() {
        _searchResults = localMatches;
        _searchedEmpty = false;
        _searchNetworkError = false;
      });
    }

    if (trimmed.length < 2) {
      setState(() => _isSearching = false);
      return;
    }

    setState(() {
      _isSearching = true;
      _searchNetworkError = false;
    });

    _searchDebounce = Timer(const Duration(milliseconds: 320), () {
      if (mounted) {
        _performSearch(trimmed, forceFullSearch: false);
      }
    });
  }

  List<MapPlaceSuggestion> _matchQuickPresets(
    String query, {
    required bool isArabic,
  }) {
    final q = query.toLowerCase();
    return _kQuickAreaPresets
        .where(
          (preset) =>
              preset.nameAr.toLowerCase().contains(q) ||
              preset.nameEn.toLowerCase().contains(q) ||
              preset.subtitleAr.toLowerCase().contains(q) ||
              preset.subtitleEn.toLowerCase().contains(q),
        )
        .map((preset) => preset.toSuggestion(isArabic))
        .toList();
  }

  Future<void> _performSearch(
    String rawQuery, {
    required bool forceFullSearch,
  }) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return;

    _activeCancelToken?.cancel();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    final lang = Localizations.localeOf(context).languageCode;
    final isArabic = lang == 'ar';
    final localMatches = _matchQuickPresets(query, isArabic: isArabic);

    setState(() {
      _isSearching = true;
      _searchedEmpty = false;
      _searchNetworkError = false;
    });

    try {
      List<MapPlaceSuggestion> remoteResults;
      if (widget.searchProvider != null) {
        remoteResults = await widget.searchProvider!(
          query,
          biasCenter: _selectedPoint,
          languageCode: lang,
        );
      } else if (_isRunningInWidgetTest) {
        remoteResults = localMatches;
      } else {
        remoteResults = await _searchService.searchPlaces(
          query,
          biasCenter: _selectedPoint,
          languageCode: lang,
          cancelToken: cancelToken,
          forceFullSearch: forceFullSearch,
        );
      }

      if (!mounted || cancelToken.isCancelled) return;

      // Merge remote results with any matching local presets if remote was sparse.
      final merged = <MapPlaceSuggestion>[...remoteResults];
      for (final preset in localMatches) {
        final alreadyPresent = merged.any(
          (item) =>
              (item.point.latitude - preset.point.latitude).abs() < 0.01 &&
              (item.point.longitude - preset.point.longitude).abs() < 0.01,
        );
        if (!alreadyPresent) {
          merged.add(preset);
        }
      }

      setState(() {
        _searchResults = merged.take(7).toList();
        _searchedEmpty = merged.isEmpty;
        _searchNetworkError = false;
      });
    } on DioException catch (err) {
      if (CancelToken.isCancel(err) || !mounted) return;
      setState(() {
        _searchResults = localMatches;
        _searchNetworkError = localMatches.isEmpty;
        _searchedEmpty = false;
      });
    } on _GeocodingNetworkException {
      if (!mounted) return;
      setState(() {
        _searchResults = localMatches;
        _searchNetworkError = localMatches.isEmpty;
        _searchedEmpty = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchResults = localMatches;
        _searchNetworkError = localMatches.isEmpty;
        _searchedEmpty = false;
      });
    } finally {
      if (mounted && !cancelToken.isCancelled) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _selectSuggestion(MapPlaceSuggestion place) {
    FocusScope.of(context).unfocus();
    _searchDebounce?.cancel();
    _activeCancelToken?.cancel();
    _suppressNextChange = true;
    _searchController.text = place.title;

    final targetZoom = place.category == MapPlaceCategory.city ? 13.5 : 16.0;
    setState(() {
      _selectedPoint = place.point;
      _zoom = targetZoom;
      _resolvedAddress = place.fullAddress;
      _searchResults = const <MapPlaceSuggestion>[];
      _searchedEmpty = false;
      _searchNetworkError = false;
      _isSearching = false;
    });
    _mapController.move(place.point, targetZoom);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _activeCancelToken?.cancel();
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _searchResults = const <MapPlaceSuggestion>[];
      _searchedEmpty = false;
      _searchNetworkError = false;
    });
  }

  void _updateSelectedPoint(LatLng next, {bool moveCamera = false}) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedPoint = next;
      _searchResults = const <MapPlaceSuggestion>[];
      _searchedEmpty = false;
      _searchNetworkError = false;
    });
    if (moveCamera) {
      _mapController.move(next, _zoom);
    }
    _scheduleReverseGeocode(next);
  }

  void _scheduleReverseGeocode(LatLng point) {
    if (_isRunningInWidgetTest) return;
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      setState(() => _isResolvingAddress = true);
      final lang = Localizations.localeOf(context).languageCode;
      final address = await _searchService.reverseGeocode(
        point,
        languageCode: lang,
      );
      if (!mounted) return;
      setState(() {
        if (address != null && address.isNotEmpty) {
          _resolvedAddress = address;
        }
        _isResolvingAddress = false;
      });
    });
  }

  void _zoomBy(double delta) {
    final nextZoom = (_zoom + delta).clamp(3.0, 18.5);
    setState(() => _zoom = nextZoom);
    _mapController.move(_selectedPoint, nextZoom);
  }

  void _confirmSelection() {
    Navigator.of(context).pop(
      PickedMapLocation(
        latitude: _selectedPoint.latitude,
        longitude: _selectedPoint.longitude,
        suggestedAddress: _resolvedAddress,
      ),
    );
  }

  IconData _iconForCategory(MapPlaceCategory category) {
    return switch (category) {
      MapPlaceCategory.city => PhosphorIconsRegular.buildings,
      MapPlaceCategory.neighborhood => PhosphorIconsFill.mapPin,
      MapPlaceCategory.street => PhosphorIconsRegular.signpost,
      MapPlaceCategory.landmark => PhosphorIconsRegular.storefront,
      MapPlaceCategory.general => PhosphorIconsRegular.compass,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.90;
    final coordsLabel =
        '${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}';
    final showSuggestionsOverlay = _searchResults.isNotEmpty ||
        _searchedEmpty ||
        _searchNetworkError;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: Container(
        height: (sheetHeight - viewInsetsBottom).clamp(360.0, sheetHeight),
        decoration: BoxDecoration(
          color: palette.parchmentCream,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: palette.parchmentBorder, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.parchmentBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 6),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette.honeyGoldSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      PhosphorIconsFill.mapPinArea,
                      size: 19,
                      color: palette.espressoBrown,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.mapPickerSheetTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: palette.espressoBrown,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.mapPickerInstruction,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      PhosphorIconsRegular.x,
                      color: palette.espressoBrown,
                    ),
                  ),
                ],
              ),
            ),

            // Live Autocomplete Search Bar.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const ValueKey('map-picker-search-field'),
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchQueryChanged,
                    onSubmitted: (value) {
                      FocusScope.of(context).unfocus();
                      _performSearch(value, forceFullSearch: true);
                    },
                    decoration: InputDecoration(
                      hintText: l10n.mapSearchPlaceholder,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      prefixIcon: Icon(
                        PhosphorIconsRegular.magnifyingGlass,
                        size: 18,
                        color: palette.espressoBrown.withValues(alpha: 0.78),
                      ),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              key: const ValueKey('map-picker-clear-search'),
                              onPressed: _clearSearch,
                              icon: Icon(
                                PhosphorIconsRegular.xCircle,
                                size: 18,
                                color: palette.mutedSepia,
                              ),
                            ),
                          IconButton(
                            key: const ValueKey('map-picker-submit-search'),
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              _performSearch(
                                _searchController.text,
                                forceFullSearch: true,
                              );
                            },
                            icon: Icon(
                              isRtl
                                  ? PhosphorIconsRegular.arrowLeft
                                  : PhosphorIconsRegular.arrowRight,
                              size: 18,
                              color: palette.espressoBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_isSearching)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          backgroundColor: palette.softBeige,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            palette.honeyGold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Quick Regional Hint Chips (visible when search dropdown is closed).
            if (!showSuggestionsOverlay)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _kQuickAreaPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (context, index) {
                    final preset = _kQuickAreaPresets[index];
                    return ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: palette.warmIvory,
                      side: BorderSide(color: palette.parchmentBorder),
                      avatar: Icon(
                        PhosphorIconsRegular.mapPin,
                        size: 13,
                        color: palette.honeyGold,
                      ),
                      label: Text(
                        preset.labelFor(isArabic),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () =>
                          _selectSuggestion(preset.toSuggestion(isArabic)),
                    );
                  },
                ),
              ),

            const SizedBox(height: 8),

            // Interactive Map Area + Floating Live Autocomplete Suggestions Card.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.softBeige,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: palette.parchmentBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: _ParchmentMapGridPainter(palette: palette),
                        ),
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _selectedPoint,
                            initialZoom: _zoom,
                            onTap: (_, latLng) => _updateSelectedPoint(latLng),
                            onPositionChanged: (camera, hasGesture) {
                              _zoom = camera.zoom;
                              if (hasGesture) {
                                setState(() => _selectedPoint = camera.center);
                                _scheduleReverseGeocode(camera.center);
                              }
                            },
                          ),
                          children: [
                            if (!_isRunningInWidgetTest)
                              TileLayer(
                                urlTemplate:
                                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                userAgentPackageName: 'com.kitabi.app',
                                maxNativeZoom: 19,
                                errorTileCallback: (tile, error, stackTrace) {},
                              ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: _selectedPoint,
                                  width: 52,
                                  height: 58,
                                  alignment: Alignment.topCenter,
                                  child: const _KitabiLibraryPin(isLarge: true),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Floating Real-Time Search Results & Autocomplete Hints Card.
                        if (showSuggestionsOverlay)
                          Positioned(
                            top: 8,
                            left: 8,
                            right: 8,
                            bottom: 8,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Material(
                                elevation: 8,
                                shadowColor: palette.espressoDark
                                    .withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(16),
                                color: palette.warmIvory,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: palette.parchmentBorder,
                                    ),
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 245,
                                    ),
                                    child: _searchNetworkError
                                        ? Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                      PhosphorIconsRegular
                                                          .wifiSlash,
                                                      size: 18,
                                                      color: palette.warning,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        l10n.mapSearchNetworkError,
                                                        style: theme
                                                            .textTheme.bodySmall
                                                            ?.copyWith(
                                                          color:
                                                              palette.deepInk,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Align(
                                                  alignment:
                                                      AlignmentDirectional
                                                          .centerEnd,
                                                  child: TextButton.icon(
                                                    onPressed: () =>
                                                        _performSearch(
                                                      _searchController.text,
                                                      forceFullSearch: true,
                                                    ),
                                                    icon: const Icon(
                                                      PhosphorIconsRegular
                                                          .arrowClockwise,
                                                      size: 15,
                                                    ),
                                                    label:
                                                        Text(l10n.commonRetry),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : _searchedEmpty
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.all(14),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      PhosphorIconsRegular
                                                          .magnifyingGlass,
                                                      size: 18,
                                                      color: palette.mutedSepia,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        l10n.mapSearchNoResults,
                                                        style: theme
                                                            .textTheme.bodySmall
                                                            ?.copyWith(
                                                          color: palette
                                                              .mutedSepia,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Padding(
                                                    padding: const EdgeInsets
                                                        .fromLTRB(
                                                      12,
                                                      9,
                                                      12,
                                                      6,
                                                    ),
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          PhosphorIconsFill
                                                              .sparkle,
                                                          size: 13,
                                                          color:
                                                              palette.honeyGold,
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            l10n.mapSearchHintsHeader,
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                              color: palette
                                                                  .mutedSepia,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          '${_searchResults.length}',
                                                          style: theme
                                                              .textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color: palette
                                                                .espressoBrown,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const Divider(height: 1),
                                                  Flexible(
                                                    child: ListView.separated(
                                                      shrinkWrap: true,
                                                      padding:
                                                          const EdgeInsets
                                                              .symmetric(
                                                        vertical: 2,
                                                      ),
                                                      itemCount:
                                                          _searchResults.length,
                                                      separatorBuilder:
                                                          (_, _) =>
                                                              const Divider(
                                                        height: 1,
                                                        indent: 48,
                                                      ),
                                                      itemBuilder:
                                                          (context, idx) {
                                                        final place =
                                                            _searchResults[idx];
                                                        return InkWell(
                                                          key: ValueKey(
                                                            'map-suggestion-$idx',
                                                          ),
                                                          onTap: () =>
                                                              _selectSuggestion(
                                                            place,
                                                          ),
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .symmetric(
                                                              horizontal: 12,
                                                              vertical: 9,
                                                            ),
                                                            child: Row(
                                                              children: [
                                                                Container(
                                                                  width: 30,
                                                                  height: 30,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: palette
                                                                        .honeyGoldSoft,
                                                                    borderRadius:
                                                                        BorderRadius
                                                                            .circular(
                                                                      9,
                                                                    ),
                                                                  ),
                                                                  child: Icon(
                                                                    _iconForCategory(
                                                                      place
                                                                          .category,
                                                                    ),
                                                                    size: 15,
                                                                    color: palette
                                                                        .espressoBrown,
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                  width: 10,
                                                                ),
                                                                Expanded(
                                                                  child: Column(
                                                                    crossAxisAlignment:
                                                                        CrossAxisAlignment
                                                                            .start,
                                                                    children: [
                                                                      Text(
                                                                        place
                                                                            .title,
                                                                        maxLines:
                                                                            1,
                                                                        overflow:
                                                                            TextOverflow
                                                                                .ellipsis,
                                                                        style: theme
                                                                            .textTheme
                                                                            .labelMedium
                                                                            ?.copyWith(
                                                                          color:
                                                                              palette.deepInk,
                                                                          fontWeight:
                                                                              FontWeight.w700,
                                                                        ),
                                                                      ),
                                                                      const SizedBox(
                                                                        height:
                                                                            1,
                                                                      ),
                                                                      Text(
                                                                        place
                                                                            .subtitle,
                                                                        maxLines:
                                                                            1,
                                                                        overflow:
                                                                            TextOverflow
                                                                                .ellipsis,
                                                                        style: theme
                                                                            .textTheme
                                                                            .bodySmall
                                                                            ?.copyWith(
                                                                          fontSize:
                                                                              11,
                                                                          color:
                                                                              palette.mutedSepia,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                  width: 6,
                                                                ),
                                                                Icon(
                                                                  isRtl
                                                                      ? PhosphorIconsRegular
                                                                          .caretLeft
                                                                      : PhosphorIconsRegular
                                                                          .caretRight,
                                                                  size: 14,
                                                                  color: palette
                                                                      .mutedSepia,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Floating Zoom Controls.
                        if (!showSuggestionsOverlay)
                          PositionedDirectional(
                            bottom: 14,
                            end: 12,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _MapZoomButton(
                                  icon: PhosphorIconsRegular.plus,
                                  onTap: () => _zoomBy(1.2),
                                ),
                                const SizedBox(height: 8),
                                _MapZoomButton(
                                  icon: PhosphorIconsRegular.minus,
                                  onTap: () => _zoomBy(-1.2),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Coordinates Summary + Confirm CTA.
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: palette.warmIvory,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.parchmentBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            PhosphorIconsFill.crosshair,
                            size: 17,
                            color: palette.honeyGold,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _resolvedAddress ??
                                      l10n.mapSelectedCoordinates,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: palette.espressoBrown,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    coordsLabel,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.mutedSepia,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isResolvingAddress)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    KitabiAnimatedButton(
                      key: const ValueKey('confirm-map-location-btn'),
                      label: l10n.mapConfirmLocationBtn,
                      leadingIcon: PhosphorIconsRegular.check,
                      enableShimmer: false,
                      expanded: true,
                      onPressed: _confirmSelection,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-height interactive map viewer sheet for customers to inspect the real
/// library location and launch external Maps navigation.
class LibraryMapViewerSheet extends StatefulWidget {
  const LibraryMapViewerSheet({
    super.key,
    required this.libraryName,
    required this.latitude,
    required this.longitude,
    this.libraryAddress,
  });

  final String libraryName;
  final String? libraryAddress;
  final double latitude;
  final double longitude;

  static Future<void> show(
    BuildContext context, {
    required String libraryName,
    required double latitude,
    required double longitude,
    String? libraryAddress,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LibraryMapViewerSheet(
        libraryName: libraryName,
        libraryAddress: libraryAddress,
        latitude: latitude,
        longitude: longitude,
      ),
    );
  }

  @override
  State<LibraryMapViewerSheet> createState() => _LibraryMapViewerSheetState();
}

class _LibraryMapViewerSheetState extends State<LibraryMapViewerSheet> {
  final MapController _mapController = MapController();
  double _zoom = 15.5;

  LatLng get _point => LatLng(widget.latitude, widget.longitude);

  void _zoomBy(double delta) {
    final nextZoom = (_zoom + delta).clamp(3.0, 18.5);
    setState(() => _zoom = nextZoom);
    _mapController.move(_point, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: palette.parchmentCream,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: palette.parchmentBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: palette.parchmentBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: palette.honeyGoldSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    PhosphorIconsFill.storefront,
                    size: 19,
                    color: palette.espressoBrown,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.libraryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.libraryAddress ?? l10n.mapViewerSheetTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedSepia,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    PhosphorIconsRegular.x,
                    color: palette.espressoBrown,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.softBeige,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.parchmentBorder),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        painter: _ParchmentMapGridPainter(palette: palette),
                      ),
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _point,
                          initialZoom: _zoom,
                          onPositionChanged: (camera, _) {
                            _zoom = camera.zoom;
                          },
                        ),
                        children: [
                          if (!_isRunningInWidgetTest)
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.kitabi.app',
                              maxNativeZoom: 19,
                              errorTileCallback: (tile, error, stackTrace) {},
                            ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _point,
                                width: 52,
                                height: 58,
                                alignment: Alignment.topCenter,
                                child: const _KitabiLibraryPin(isLarge: true),
                              ),
                            ],
                          ),
                        ],
                      ),
                      PositionedDirectional(
                        bottom: 14,
                        end: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MapZoomButton(
                              icon: PhosphorIconsRegular.plus,
                              onTap: () => _zoomBy(1.2),
                            ),
                            const SizedBox(height: 8),
                            _MapZoomButton(
                              icon: PhosphorIconsRegular.minus,
                              onTap: () => _zoomBy(-1.2),
                            ),
                            const SizedBox(height: 8),
                            _MapZoomButton(
                              icon: PhosphorIconsRegular.crosshair,
                              onTap: () => _mapController.move(_point, 15.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: KitabiAnimatedButton(
                label: l10n.mapOpenInMapsBtn,
                leadingIcon: PhosphorIconsRegular.navigationArrow,
                enableShimmer: false,
                expanded: true,
                onPressed: () => launchLibraryExternalMaps(
                  context,
                  latitude: widget.latitude,
                  longitude: widget.longitude,
                  label: widget.libraryName,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Material(
      color: palette.warmIvory.withValues(alpha: 0.95),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: palette.parchmentBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 18, color: palette.espressoBrown),
        ),
      ),
    );
  }
}

class _KitabiLibraryPin extends StatelessWidget {
  const _KitabiLibraryPin({this.isLarge = false});

  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final badgeSize = isLarge ? 38.0 : 34.0;
    final iconSize = isLarge ? 19.0 : 17.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.espressoBrown, palette.espressoDark],
            ),
            border: Border.all(color: palette.honeyGoldLight, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: palette.espressoDark.withValues(alpha: 0.32),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            PhosphorIconsFill.books,
            size: iconSize,
            color: palette.honeyGoldLight,
          ),
        ),
        CustomPaint(
          size: const Size(14, 9),
          painter: _PinPointerPainter(
            fillColor: palette.espressoDark,
            strokeColor: palette.honeyGoldLight,
          ),
        ),
        Container(
          width: 12,
          height: 4,
          decoration: BoxDecoration(
            color: palette.espressoDark.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ],
    );
  }
}

class _PinPointerPainter extends CustomPainter {
  const _PinPointerPainter({
    required this.fillColor,
    required this.strokeColor,
  });

  final Color fillColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(covariant _PinPointerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.strokeColor != strokeColor;
}

class _ParchmentMapGridPainter extends CustomPainter {
  const _ParchmentMapGridPainter({required this.palette});

  final KitabiPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = palette.softBeige.withValues(alpha: 0.65);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = palette.parchmentBorder.withValues(alpha: 0.55)
      ..strokeWidth = 0.9;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParchmentMapGridPainter oldDelegate) =>
      oldDelegate.palette != palette;
}
