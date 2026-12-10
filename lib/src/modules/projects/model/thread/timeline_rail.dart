import 'package:keel_ui/src/modules/projects/model/thread/thread_step.dart';

/// Lo que dibuja una fila de la línea de tiempo en su riel izquierdo: el
/// punto del paso (solo la cabeza), la línea que baja hasta la fila de
/// abajo, o nada en la conversación suelta.
///
/// Transitorio: no se serializa.
class TimelineRail {
  const TimelineRail({
    this.isRailed = true,
    this.dot,
    this.continues = true,
    this.endsStep = false,
  });

  /// Sin riel: la conversación fuera de un paso ocupa todo el ancho.
  static const none = TimelineRail(isRailed: false, continues: false);

  final bool isRailed;

  /// El estado del paso, solo en la fila de su cabeza.
  final ThreadStepStatus? dot;

  /// La línea sigue hasta la fila de abajo: hay otro paso con riel después.
  final bool continues;

  /// La última fila del paso: deja el aire que separa un paso del próximo.
  final bool endsStep;

  TimelineRail copyWith({
    bool? isRailed,
    ThreadStepStatus? dot,
    bool? continues,
    bool? endsStep,
  }) => TimelineRail(
    isRailed: isRailed ?? this.isRailed,
    dot: dot ?? this.dot,
    continues: continues ?? this.continues,
    endsStep: endsStep ?? this.endsStep,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineRail &&
          isRailed == other.isRailed &&
          dot == other.dot &&
          continues == other.continues &&
          endsStep == other.endsStep;

  @override
  int get hashCode => Object.hash(isRailed, dot, continues, endsStep);
}
