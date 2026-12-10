/// Qué tandas de herramientas del hilo están abiertas. Una clave por paso de
/// una sesión, por mensaje de un chat o por subagente.
///
/// Estado de la vista: transitorio, no se serializa.
class ThreadFoldState {
  const ThreadFoldState({this.openKeys = const {}});

  final Set<String> openKeys;

  bool isOpen(String key) => openKeys.contains(key);

  ThreadFoldState toggled(String key) => ThreadFoldState(
    openKeys: isOpen(key) ? ({...openKeys}..remove(key)) : {...openKeys, key},
  );

  ThreadFoldState copyWith({Set<String>? openKeys}) =>
      ThreadFoldState(openKeys: openKeys ?? this.openKeys);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadFoldState &&
          openKeys.length == other.openKeys.length &&
          openKeys.containsAll(other.openKeys);

  @override
  int get hashCode => Object.hashAllUnordered(openKeys);
}
