part of 'exercise_picker_cubit.dart';

sealed class ExercisePickerState extends Equatable {
  const ExercisePickerState();

  @override
  List<Object?> get props => const [];
}

class ExercisePickerInitial extends ExercisePickerState {
  const ExercisePickerInitial();
}

class ExercisePickerLoaded extends ExercisePickerState {
  const ExercisePickerLoaded({required this.items, required this.query});

  final List<PickerItem> items;
  final String query;

  @override
  List<Object?> get props => [items, query];
}

class ExercisePickerError extends ExercisePickerState {
  const ExercisePickerError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
