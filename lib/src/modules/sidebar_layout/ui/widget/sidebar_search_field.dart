import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';
import 'package:keel_ui/src/modules/sidebar_layout/viewmodel/projects_sidebar_viewmodel.dart';

/// «Buscar proyectos», con ⌘K desde cualquier lugar de la ventana.
///
/// Filtra proyectos y sesiones por nombre; el filtro lo hace
/// [ProjectsSidebarViewModel], acá solo se escribe. Esc borra la búsqueda y
/// devuelve el foco.
class SidebarSearchField extends StatefulWidget {
  const SidebarSearchField({super.key});

  @override
  State<SidebarSearchField> createState() => _SidebarSearchFieldState();
}

class _SidebarSearchFieldState extends State<SidebarSearchField> {
  ProjectsSidebarViewModel get _search =>
      ProjectsSidebarService.instance.notifier;

  late final _controller = TextEditingController(text: _search.data.query);
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // El atajo es de la ventana entera, no del campo: ⌘K tiene que llegar
    // aunque el foco esté en el chat.
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    final isShortcut =
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyK &&
        HardwareKeyboard.instance.isMetaPressed;
    if (!isShortcut) return false;
    _focusNode.requestFocus();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    return true;
  }

  void _clear() {
    _controller.clear();
    _search.clearSearch();
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: SidebarMetrics.rowSize,
      color: scheme.onSurface,
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(SidebarMetrics.fieldRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 13, color: scheme.outline),
          const SizedBox(width: 8),
          Expanded(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): _clear,
              },
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: _search.search,
                style: textStyle,
                cursorHeight: SidebarMetrics.rowSize,
                decoration: InputDecoration(
                  isDense: true,
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: t.sidebarSearchHint,
                  hintStyle: textStyle?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          const _ShortcutKey(),
        ],
      ),
    );
  }
}

/// La tecla «⌘K» al final del campo.
class _ShortcutKey extends StatelessWidget {
  const _ShortcutKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(SidebarMetrics.keyRadius),
      ),
      child: Text(
        AppLocalizations.of(context).sidebarSearchShortcut,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: SidebarMetrics.tinySize,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
