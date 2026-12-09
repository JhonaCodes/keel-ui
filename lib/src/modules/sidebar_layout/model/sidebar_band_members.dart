import 'package:keel_core/shared/collection_equality.dart';

/// Un grupo de proyectos ya resuelto para dibujarse: si se ve, qué
/// proyectos muestra, cuántos quedan detrás de «+ N más», si lleva el aviso
/// de vacío y cuántas sesiones corren adentro.
///
/// Estado transitorio de dibujo: se calcula en cada pasada y nunca se guarda,
/// así que no lleva `toJson` / `fromJson`.
class SidebarBandMembers {
  const SidebarBandMembers({
    this.isVisible = true,
    this.shown = const [],
    this.hidden = 0,
    this.showsEmptyHint = false,
    this.runningSessions = 0,
    this.total = 0,
    this.paletteIndex = 0,
    this.holdsSelection = false,
  });

  /// Buscando, un grupo sin nada que coincida no se dibuja.
  final bool isVisible;

  /// Los ids a dibujar, en el orden del grupo.
  final List<String> shown;

  /// Cuántos quedan escondidos.
  final int hidden;

  /// Abierto, sin nada adentro y sin búsqueda.
  final bool showsEmptyHint;

  /// Cuántas sesiones corren en los proyectos del grupo.
  final int runningSessions;

  /// Cuántos proyectos tiene el grupo, se vean o no.
  final int total;

  /// El lugar del grupo en la paleta de proyectos. Sale del id, así el color
  /// no cambia al renombrarlo ni al reordenar.
  final int paletteIndex;

  /// El grupo está cerrado y lo que tenés abierto está adentro: el
  /// encabezado se marca como seleccionado en lugar de asomar el proyecto.
  final bool holdsSelection;

  bool get hasHidden => hidden > 0;

  bool get isRunning => runningSessions > 0;

  /// Si el cuerpo con la guía lateral tiene algo que mostrar.
  bool get hasBody => shown.isNotEmpty || showsEmptyHint || hasHidden;

  SidebarBandMembers copyWith({
    bool? isVisible,
    List<String>? shown,
    int? hidden,
    bool? showsEmptyHint,
    int? runningSessions,
    int? total,
    int? paletteIndex,
    bool? holdsSelection,
  }) => SidebarBandMembers(
    isVisible: isVisible ?? this.isVisible,
    shown: shown ?? this.shown,
    hidden: hidden ?? this.hidden,
    showsEmptyHint: showsEmptyHint ?? this.showsEmptyHint,
    runningSessions: runningSessions ?? this.runningSessions,
    total: total ?? this.total,
    paletteIndex: paletteIndex ?? this.paletteIndex,
    holdsSelection: holdsSelection ?? this.holdsSelection,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SidebarBandMembers &&
          isVisible == other.isVisible &&
          hidden == other.hidden &&
          showsEmptyHint == other.showsEmptyHint &&
          runningSessions == other.runningSessions &&
          total == other.total &&
          paletteIndex == other.paletteIndex &&
          holdsSelection == other.holdsSelection &&
          CollectionEquality.list(shown, other.shown);

  @override
  int get hashCode => Object.hash(
    isVisible,
    Object.hashAll(shown),
    hidden,
    showsEmptyHint,
    runningSessions,
    total,
    paletteIndex,
    holdsSelection,
  );
}
