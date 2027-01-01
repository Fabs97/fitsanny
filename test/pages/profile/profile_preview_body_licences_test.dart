import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/profile/profile_page.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SettingsCubit settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsCubit();
    await settings.loadSettings();
  });

  tearDown(() async {
    await settings.close();
  });

  Future<void> pumpProfile(WidgetTester tester, {Locale? locale}) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settings,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  SegmentedButton<TalkToFitBody> bodyControl(WidgetTester tester) =>
      tester.widget<SegmentedButton<TalkToFitBody>>(
        find.byType(SegmentedButton<TalkToFitBody>),
      );

  group('3D preview body', () {
    testWidgets('is Female until the user changes it', (tester) async {
      await pumpProfile(tester);

      expect(find.text('3D preview body'), findsOneWidget);
      expect(find.text('Used in exercise previews.'), findsOneWidget);
      expect(bodyControl(tester).selected, {TalkToFitBody.female});
      expect(settings.state.previewBody, TalkToFitBody.female);
    });

    testWidgets('Male is saved at once and kept for the next launch', (
      tester,
    ) async {
      await pumpProfile(tester);

      await tester.tap(find.text('Male'));
      await tester.pumpAndSettle();

      expect(bodyControl(tester).selected, {TalkToFitBody.male});
      expect(settings.state.previewBody, TalkToFitBody.male);
      final restarted = SettingsCubit();
      addTearDown(restarted.close);
      await restarted.loadSettings();
      expect(restarted.state.previewBody, TalkToFitBody.male);
    });

    testWidgets('sits between Language and Export data', (tester) async {
      await pumpProfile(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('Language'), lessThan(top('3D preview body')));
      expect(top('3D preview body'), lessThan(top('Export data')));
    });
  });

  group('Licences', () {
    testWidgets('a small button at the bottom of Profile opens the dialog', (
      tester,
    ) async {
      await pumpProfile(tester);

      final button = find.widgetWithText(TextButton, 'Licences');
      expect(button, findsOneWidget);
      expect(
        tester.getBottomLeft(button).dy,
        greaterThan(tester.getBottomLeft(find.text('Export data')).dy),
      );
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('the dialog shows both licences and never the upstream name', (
      tester,
    ) async {
      await pumpProfile(tester);
      await tester.tap(find.text('Licences'));
      await tester.pumpAndSettle();

      expect(
        find.text('Exercises, animations and body models'),
        findsOneWidget,
      );
      expect(
        find.text('Copyright (c) 2026 Mustafa Cihat Aykaş'),
        findsOneWidget,
      );
      expect(find.text('Gym machine and bench models (gym3d)'), findsOneWidget);
      expect(find.text('Copyright (c) 2026 devteamdrew'), findsOneWidget);
      expect(find.text('MIT License'), findsNWidgets(2));
      expect(
        find.textContaining('Permission is hereby granted, free of charge'),
        findsNWidgets(2),
      );
      // Not the name, in any case, and no logo.
      expect(
        find.textContaining(RegExp('talk\\s*to\\s*fit', caseSensitive: false)),
        findsNothing,
      );
      expect(find.byType(Image), findsNothing);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('the dialog text can be scrolled and Close stays in view', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        BlocProvider<SettingsCubit>.value(
          value: settings,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ProfilePage(),
          ),
        ),
      );
      await tester.tap(find.text('Licences'));
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      expect(find.text('Copyright (c) 2026 devteamdrew'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the Licences label is translated, the texts are not', (
      tester,
    ) async {
      await pumpProfile(tester, locale: const Locale('de'));

      await tester.tap(find.text('Lizenzen'));
      await tester.pumpAndSettle();

      expect(find.text('Lizenztexte'), findsNothing); // a semantics label only
      expect(
        find.text('Copyright (c) 2026 Mustafa Cihat Aykaş'),
        findsOneWidget,
      );
      expect(find.text('MIT License'), findsNWidgets(2));
    });
  });
}
