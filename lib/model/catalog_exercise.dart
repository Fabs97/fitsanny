import 'package:equatable/equatable.dart';

/// A muscle worked by a catalog exercise. [share] is relative, 1.0 is the
/// main muscle. It is not a measurement.
class CatalogMuscle extends Equatable {
  const CatalogMuscle({required this.name, required this.share});

  factory CatalogMuscle.fromJson(Map<String, dynamic> json) => CatalogMuscle(
    name: json['name'] as String,
    share: (json['share'] as num).toDouble(),
  );

  final String name;
  final double share;

  @override
  List<Object?> get props => [name, share];
}

/// A common form mistake the 3D player can show for a catalog exercise.
class CatalogMistake extends Equatable {
  const CatalogMistake({
    required this.id,
    required this.label,
    required this.region,
  });

  factory CatalogMistake.fromJson(Map<String, dynamic> json) => CatalogMistake(
    id: json['id'] as String,
    label: json['label'] as String,
    region: json['region'] as String,
  );

  final String id;
  final String label;
  final String region;

  @override
  List<Object?> get props => [id, label, region];
}

/// One entry of the bundled upstream exercise list (talktofit-3d-exercises).
class CatalogExercise extends Equatable {
  const CatalogExercise({
    required this.id,
    required this.name,
    required this.muscles,
    required this.mistakes,
    required this.frames,
    required this.fps,
    required this.set,
  });

  factory CatalogExercise.fromJson(Map<String, dynamic> json) =>
      CatalogExercise(
        id: json['id'] as String,
        name: json['name'] as String,
        muscles: [
          for (final muscle in json['muscles'] as List<dynamic>)
            CatalogMuscle.fromJson(muscle as Map<String, dynamic>),
        ],
        mistakes: [
          for (final mistake in json['mistakes'] as List<dynamic>)
            CatalogMistake.fromJson(mistake as Map<String, dynamic>),
        ],
        frames: json['frames'] as int,
        fps: json['fps'] as int,
        set: json['set'] as String,
      );

  /// Upstream slug, for example `barbell-bench-press`.
  final String id;

  /// English name.
  final String name;
  final List<CatalogMuscle> muscles;
  final List<CatalogMistake> mistakes;
  final int frames;
  final int fps;

  /// Animation set the clip belongs to.
  final String set;

  /// The muscle with the largest share, if any.
  CatalogMuscle? get primaryMuscle {
    if (muscles.isEmpty) return null;
    return muscles.reduce((a, b) => b.share > a.share ? b : a);
  }

  @override
  List<Object?> get props => [id, name, muscles, mistakes, frames, fps, set];
}
