import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fitsanny/bloc/settings/settings_state.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit() : super(const SettingsInitial(Locale('en')));

  static const String _languageKey = 'language_code';
  static const String _previewBodyKey = 'preview_body';

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_languageKey);
    final previewBody = TalkToFitBody.values
        .asNameMap()[prefs.getString(_previewBodyKey)];

    // Default to English and the female body if nothing is saved.
    // In a real app, you might want to check Platform.localeName
    emit(
      SettingsLoaded(
        Locale(languageCode ?? 'en'),
        previewBody: previewBody ?? TalkToFitBody.female,
      ),
    );
  }

  Future<void> changeLanguage(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, locale.languageCode);
    emit(SettingsLoaded(locale, previewBody: state.previewBody));
  }

  /// Saved at once. Exercise previews use it the next time one opens.
  Future<void> changePreviewBody(TalkToFitBody body) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_previewBodyKey, body.name);
    emit(SettingsLoaded(state.locale, previewBody: body));
  }
}
