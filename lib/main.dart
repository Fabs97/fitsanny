import 'dart:io';

import 'package:fitsanny/app.dart';
import 'package:fitsanny/bloc/catalog_migration/catalog_migration_cubit.dart';
import 'package:fitsanny/bloc/database/database_cubit.dart';
import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/exercise_picker/exercise_picker_cubit.dart';
import 'package:fitsanny/bloc/goal/goal_provider.dart';
import 'package:fitsanny/bloc/log/log_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/bloc/settings/settings_cubit.dart';
import 'package:fitsanny/pages/logger/logger_cubit.dart';
import 'package:fitsanny/repositories/catalog_migration_repository.dart';
import 'package:fitsanny/repositories/catalog_repository.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:fitsanny/services/file_service.dart';
import 'package:fitsanny/services/talktofit/talktofit_download_service.dart';
import 'package:fitsanny/services/talktofit/talktofit_http.dart';
import 'package:fitsanny/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DatabaseCubit()..initializeDatabase(),
      child: BlocBuilder<DatabaseCubit, DatabaseState>(
        builder: (context, state) {
          if (state is LoadedDatabaseState) {
            return MultiBlocProvider(
              providers: [
                TrainingProvider.provider,
                ExerciseNamesProvider.provider,
                LogProvider.provider,
                LoggerProvider.provider,
                GoalProvider.provider,
                BlocProvider(
                  create: (context) => SettingsCubit()..loadSettings(),
                ),
                RepositoryProvider(create: (context) => CatalogRepository()),
                // Downloaded animations live in the app's cache folder: not in
                // the database folder and not in backups or exports.
                RepositoryProvider(
                  create: (context) => TalkToFitDownloadService(
                    cacheRoot: Directory(
                      '${Directory.systemTemp.path}/exercise_animations',
                    ),
                    httpClient: DartIoTalkToFitHttpClient(),
                  ),
                ),
                BlocProvider(
                  create: (context) => ExercisePickerCubit(
                    ExercisePickerRepository(
                      context.read<DatabaseCubit>().database!,
                      context.read<CatalogRepository>(),
                    ),
                  ),
                ),
                BlocProvider(
                  create: (context) => CatalogMigrationCubit(
                    CatalogMigrationRepository.withBackup(
                      context.read<DatabaseCubit>().database!,
                      context.read<CatalogRepository>(),
                      fileService: FileService(),
                      databaseCubit: context.read<DatabaseCubit>(),
                    ),
                    context.read<CatalogRepository>(),
                  )..check(),
                ),
              ],
              child: App(),
            );
          } else if (state is ErrorDatabaseState) {
            return MaterialApp(
              theme: appTheme,
              darkTheme: appDarkTheme,
              home: Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Error: ${state.message}'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => FileService().openStorageSettings(),
                          child: const Text('Open storage settings'),
                        ),
                        TextButton(
                          onPressed: () => context
                              .read<DatabaseCubit>()
                              .initializeDatabase(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          } else {
            return MaterialApp(
              theme: appTheme,
              darkTheme: appDarkTheme,
              home: const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            );
          }
        },
      ),
    );
  }
}
