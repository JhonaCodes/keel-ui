import 'package:reactive_notifier/reactive_notifier.dart';

/// Lo que eligió el usuario en una lista de catálogo: qué busca, qué filtro
/// tiene puesto y qué fila tiene abierta. Transitorio: no se guarda.
class CatalogListView {
  const CatalogListView({
    this.query = '',
    this.filter = CatalogListView.all,
    this.openId = '',
  });

  /// El filtro que deja pasar todo.
  static const all = 'all';

  final String query;
  final String filter;
  final String openId;

  /// Si un elemento con [text] (lo que se busca: nombre, descripción,
  /// skills…) y [tags] (los filtros a los que pertenece) entra en la vista.
  bool accepts(String text, {Set<String> tags = const {}}) {
    final needle = query.trim().toLowerCase();
    if (needle.isNotEmpty && !text.toLowerCase().contains(needle)) {
      return false;
    }
    return filter == all || tags.contains(filter);
  }

  CatalogListView copyWith({String? query, String? filter, String? openId}) =>
      CatalogListView(
        query: query ?? this.query,
        filter: filter ?? this.filter,
        openId: openId ?? this.openId,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogListView &&
          query == other.query &&
          filter == other.filter &&
          openId == other.openId;

  @override
  int get hashCode => Object.hash(query, filter, openId);
}

/// Las vistas de todas las listas de catálogo, por clave de lista
/// (`workflows`, `agents`…). Transitorio: no se guarda.
class CatalogListsState {
  const CatalogListsState({this.views = const {}});

  final Map<String, CatalogListView> views;

  CatalogListView viewOf(String key) => views[key] ?? const CatalogListView();

  CatalogListsState withView(String key, CatalogListView view) =>
      CatalogListsState(views: {...views, key: view});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogListsState &&
          views.length == other.views.length &&
          views.entries.every((entry) => other.views[entry.key] == entry.value);

  @override
  int get hashCode => Object.hashAll(
    views.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

/// Búsqueda, filtro y fila abierta de cada lista de catálogo. Los ViewModels
/// de cada módulo leen [viewOf] para armar su lista visible; los widgets del
/// kit (`CatalogListScaffold`, `CatalogRow`) escriben acá.
class CatalogListViewModel extends ViewModel<CatalogListsState> {
  CatalogListViewModel() : super(const CatalogListsState());

  @override
  void init() {}

  CatalogListView viewOf(String key) => data.viewOf(key);

  void setQuery(String key, String query) =>
      updateState(data.withView(key, viewOf(key).copyWith(query: query)));

  void setFilter(String key, String filter) =>
      updateState(data.withView(key, viewOf(key).copyWith(filter: filter)));

  /// Abre la fila [id] y cierra la que estaba abierta; si ya estaba abierta,
  /// la cierra. Una abierta a la vez.
  void toggleOpen(String key, String id) {
    final view = viewOf(key);
    updateState(
      data.withView(key, view.copyWith(openId: view.openId == id ? '' : id)),
    );
  }

  bool isOpen(String key, String id) => viewOf(key).openId == id;
}

mixin CatalogListService {
  static final ReactiveNotifier<CatalogListViewModel> instance =
      ReactiveNotifier<CatalogListViewModel>(CatalogListViewModel.new);
}
