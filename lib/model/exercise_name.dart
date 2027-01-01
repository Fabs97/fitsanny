import 'package:equatable/equatable.dart';

class ExerciseName extends Equatable {
  final int id;
  final String name;

  /// Upstream catalog id this exercise is linked to, if any. The user's own
  /// [name] stays; the library name shows only in the picker and exercise view.
  final String? catalogId;

  /// True for a user exercise that matched nothing in the catalog during the
  /// one-time mapping. Archived exercises stay pickable.
  final bool archived;

  const ExerciseName({
    required this.id,
    required this.name,
    this.catalogId,
    this.archived = false,
  });

  Map<String, Object?> toMap() {
    return {'id': id, 'name': name};
  }

  factory ExerciseName.fromMap(Map<String, dynamic> map) {
    return ExerciseName(
      id: map['id'] as int,
      name: map['name'] as String,
      catalogId: map['catalog_id'] as String?,
      archived: (map['archived'] as int? ?? 0) != 0,
    );
  }

  @override
  String toString() {
    return 'ExerciseName { id: $id, name: $name }';
  }

  @override
  List<Object?> get props => [id, name, catalogId, archived];
}
