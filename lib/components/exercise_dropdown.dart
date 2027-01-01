import 'package:fitsanny/bloc/exercise_name/exercise_name_cubit.dart';
import 'package:fitsanny/bloc/exercise_picker/exercise_picker_cubit.dart';
import 'package:fitsanny/bloc/training/training_cubit.dart';
import 'package:fitsanny/components/exercise_picker_row.dart';
import 'package:fitsanny/l10n/app_localizations.dart';
import 'package:fitsanny/pages/training/exercise_form.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:go_router/go_router.dart';

class ExerciseDropdown extends StatefulWidget {
  const ExerciseDropdown({
    super.key,
    required this.name,
    required this.exerciseIndex,
  });

  final String name;
  final int exerciseIndex;

  @override
  State<ExerciseDropdown> createState() => _ExerciseDropdownState();
}

class _ExerciseDropdownState extends State<ExerciseDropdown> {
  final SearchController _searchController = SearchController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The picker rows for what is typed in the search view.
  Future<List<Widget>> _suggestions(
    BuildContext context,
    SearchController controller,
    FormFieldState<int> field,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final picker = context.read<ExercisePickerCubit>();
    final items = await picker.search(controller.text);
    final state = picker.state;
    if (state is ExercisePickerError) {
      return [ListTile(title: Text(l10n.errorPrefix(state.message)))];
    }
    if (items.isEmpty) {
      return [ListTile(title: Text(l10n.noExercisesFound))];
    }
    return pickerRows(
      items,
      onTap: (item) => _choose(context, controller, field, item),
      onPreview: (item) {
        final catalog = item.catalog;
        if (catalog != null) context.push('/exercise', extra: catalog);
      },
    );
  }

  Future<void> _choose(
    BuildContext context,
    SearchController controller,
    FormFieldState<int> field,
    PickerItem item,
  ) async {
    final picker = context.read<ExercisePickerCubit>();
    final names = context.read<ExerciseNameCubit>();
    final training = context.read<TrainingCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    try {
      final id = await picker.choose(item);
      // The form shows the stored name, so the name list must know the id.
      await names.loadExerciseNames();
      training.changeExerciseInNewTraining(widget.exerciseIndex, id);
      field.didChange(id);
      controller.closeView(item.name);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorPrefix('$e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<ExerciseNameCubit, ExerciseNamesState>(
      builder: (context, exerciseNameState) {
        if (exerciseNameState is ExerciseNamesError) {
          return Center(
            child: Text(l10n.errorPrefix(exerciseNameState.message)),
          );
        }
        return BlocBuilder<TrainingCubit, TrainingState>(
          builder: (context, trainingState) {
            if (trainingState is NewTraining) {
              final currentExercise =
                  trainingState.newTraining.exercises[widget.exerciseIndex];

              // Find current name to display
              String? currentName;
              if (exerciseNameState is ExerciseNamesLoaded) {
                final found = exerciseNameState.exerciseNames
                    .where((e) => e.id == currentExercise.exerciseNameId)
                    .firstOrNull;
                currentName = found?.name;
              }

              // Update controller text if it doesn't match
              // We use addPostFrameCallback to ensure the SearchAnchor is attached
              // before checking isOpen, avoiding "isAttached is not true" error.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!context.mounted) return;
                try {
                  if (currentName != null &&
                      _searchController.text != currentName) {
                    if (!_searchController.isOpen) {
                      _searchController.text = currentName;
                    }
                  } else if (currentExercise.exerciseNameId == 0 &&
                      !_searchController.isOpen) {
                    _searchController.clear();
                  }
                } catch (e) {
                  // Ignore if controller is not attached yet
                }
              });

              return FormBuilderField<int>(
                name: widget.name,
                initialValue: currentExercise.exerciseNameId <= 0
                    ? null
                    : currentExercise.exerciseNameId,
                validator: (value) =>
                    value == null || value <= 0 ? l10n.selectExercise : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SearchAnchor(
                            searchController: _searchController,
                            viewHintText: l10n.selectExercise,
                            builder:
                                (
                                  BuildContext context,
                                  SearchController controller,
                                ) {
                                  return SearchBar(
                                    controller: controller,
                                    hintText: l10n.selectExercise,
                                    leading: const Icon(Icons.search),
                                    onTap: () => controller.openView(),
                                    onChanged: (_) => controller.openView(),
                                  );
                                },
                            suggestionsBuilder:
                                (
                                  BuildContext context,
                                  SearchController controller,
                                ) {
                                  return _suggestions(
                                    context,
                                    controller,
                                    field,
                                  );
                                },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) => ExerciseForm(
                                onComplete: (id) {
                                  context
                                      .read<TrainingCubit>()
                                      .changeExerciseInNewTraining(
                                        widget.exerciseIndex,
                                        id,
                                      );
                                  field.didChange(id);
                                },
                              ),
                            );
                          },
                          child: Text(l10n.create),
                        ),
                      ],
                    ),
                    if (field.errorText != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 12, top: 4),
                        child: Text(
                          field.errorText!,
                          style: Theme.of(
                            context,
                          ).inputDecorationTheme.errorStyle,
                        ),
                      ),
                  ],
                ),
              );
            } else {
              return const SizedBox.shrink();
            }
          },
        );
      },
    );
  }
}
