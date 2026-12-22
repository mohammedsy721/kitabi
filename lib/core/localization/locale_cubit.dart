import 'dart:ui' as ui;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// Immutable state representing the active Kitabi locale and layout direction.
class LocaleState extends Equatable {
  const LocaleState({
    required this.locale,
    this.isInitialized = false,
  });

  final Locale locale;
  final bool isInitialized;

  String get languageCode => locale.languageCode;
  bool get isArabic => languageCode == 'ar';
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  LocaleState copyWith({
    Locale? locale,
    bool? isInitialized,
  }) {
    return LocaleState(
      locale: locale ?? this.locale,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }

  @override
  List<Object?> get props => [locale.languageCode, isInitialized];
}

/// Manages active language (Arabic / English) with automatic device-language
/// detection on first launch, instant RTL/LTR switching from Profile settings,
/// and persistence via [SharedPreferences].
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit({
    SharedPreferences? preferences,
    List<Locale> Function()? deviceLocalesProvider,
  })  : _preferences = preferences,
        _deviceLocalesProvider = deviceLocalesProvider,
        super(
          LocaleState(
            locale: Locale(
              _resolveSystemLanguageCode(deviceLocalesProvider),
            ),
          ),
        );

  SharedPreferences? _preferences;
  final List<Locale> Function()? _deviceLocalesProvider;

  /// Resolves the best matching supported language code from the device's
  /// preferred locales, falling back to [AppConfig.defaultLocaleCode].
  static String _resolveSystemLanguageCode(
    List<Locale> Function()? deviceLocalesProvider,
  ) {
    final List<Locale> systemLocales;
    if (deviceLocalesProvider != null) {
      systemLocales = deviceLocalesProvider();
    } else {
      final dispatcher = ui.PlatformDispatcher.instance;
      systemLocales = dispatcher.locales.isNotEmpty
          ? dispatcher.locales
          : <Locale>[dispatcher.locale];
    }

    for (final locale in systemLocales) {
      final code = locale.languageCode.toLowerCase();
      if (AppConfig.supportedLocaleCodes.contains(code)) {
        return code;
      }
    }

    return AppConfig.defaultLocaleCode;
  }

  /// Loads the previously persisted locale from [SharedPreferences], or
  /// defaults to the phone's system language on first launch.
  Future<void> loadSavedLocale() async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    final savedCode = prefs.getString(AppConfig.localeStorageKey);
    final resolvedCode =
        savedCode != null && AppConfig.supportedLocaleCodes.contains(savedCode)
            ? savedCode
            : _resolveSystemLanguageCode(_deviceLocalesProvider);

    emit(
      LocaleState(
        locale: Locale(resolvedCode),
        isInitialized: true,
      ),
    );
  }

  /// Sets the active locale explicitly and persists it locally.
  Future<void> setLocale(Locale locale) async {
    if (!AppConfig.supportedLocaleCodes.contains(locale.languageCode)) return;
    if (state.locale.languageCode == locale.languageCode &&
        state.isInitialized) {
      return;
    }

    emit(LocaleState(locale: locale, isInitialized: true));

    final prefs = _preferences ??= await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.localeStorageKey, locale.languageCode);
  }

  /// Toggles seamlessly between Arabic (`ar`) and English (`en`).
  Future<void> toggleLocale() async {
    final nextCode = state.isArabic ? 'en' : 'ar';
    await setLocale(Locale(nextCode));
  }
}
