import 'package:fitsanny/bloc/exercise_picker/exercise_picker_cubit.dart';
import 'package:fitsanny/model/exercise_name.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A picker cubit over a fixed list, for widget tests that do not need the
/// database or the bundled catalog.
class FakeExercisePickerCubit extends Cubit<ExercisePickerState>
    implements ExercisePickerCubit {
  FakeExercisePickerCubit(this.all) : super(const ExercisePickerInitial());

  /// Picker rows of the given stored exercises, as custom exercises.
  factory FakeExercisePickerCubit.ofNames(List<ExerciseName> names) =>
      FakeExercisePickerCubit([
        for (final name in names)
          PickerItem(
            kind: PickerItemKind.custom,
            name: name.name,
            exerciseName: name,
          ),
      ]);

  final List<PickerItem> all;

  /// Items passed to [choose].
  final chosen = <PickerItem>[];

  @override
  Future<List<PickerItem>> search(String query) async {
    final key = query.toLowerCase();
    final items =
        [
          for (final item in all)
            if (item.name.toLowerCase().contains(key)) item,
        ]..sort((a, b) {
          // Like the repository: archived rows last, each group by name.
          final archived = (a.kind == PickerItemKind.archived ? 1 : 0)
              .compareTo(b.kind == PickerItemKind.archived ? 1 : 0);
          return archived != 0
              ? archived
              : a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
    emit(ExercisePickerLoaded(items: items, query: query));
    return items;
  }

  @override
  Future<int> choose(PickerItem item) async {
    chosen.add(item);
    return item.exerciseName?.id ?? 1000 + chosen.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
