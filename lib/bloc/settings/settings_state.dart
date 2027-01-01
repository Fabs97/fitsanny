import 'package:equatable/equatable.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter/material.dart';

abstract class SettingsState extends Equatable {
  final Locale locale;

  /// Body model of the 3D exercise previews. Female until the user changes it.
  final TalkToFitBody previewBody;

  const SettingsState(this.locale, {this.previewBody = TalkToFitBody.female});

  @override
  List<Object> get props => [locale, previewBody];
}

class SettingsInitial extends SettingsState {
  const SettingsInitial(super.locale, {super.previewBody});
}

class SettingsLoaded extends SettingsState {
  const SettingsLoaded(super.locale, {super.previewBody});
}
