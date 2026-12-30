// SPIKE (throwaway): entry point that skips the database and the real app.
import 'package:fitsanny/spike/talktofit_spike_page.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SpikeApp());
}
