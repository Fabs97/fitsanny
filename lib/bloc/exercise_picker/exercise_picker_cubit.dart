import 'package:equatable/equatable.dart';
import 'package:fitsanny/repositories/exercise_picker_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'exercise_picker_state.dart';

/// The exercise picker list: library entries, the user's own exercises and
/// the archived ones, filtered by a search query.
///
/// UI -> this cubit -> [ExercisePickerRepository] -> database.
class ExercisePickerCubit extends Cubit<ExercisePickerState> {
  ExercisePickerCubit(this._repository) : super(const ExercisePickerInitial());

  final ExercisePickerRepository _repository;

  /// Loads the rows that match [query] (everything when empty), emits them
  /// and returns them. On failure emits an error and returns no rows.
  Future<List<PickerItem>> search(String query) async {
    try {
      final items = await _repository.pickerList(query: query);
      emit(ExercisePickerLoaded(items: items, query: query));
      return items;
    } catch (e) {
      emit(ExercisePickerError('$e'));
      return const [];
    }
  }

  /// The `exercise_name` id to use for [item]. A library row nobody picked
  /// yet is stored first, under the library name.
  Future<int> choose(PickerItem item) =>
      _repository.resolveExerciseNameId(item);
}
