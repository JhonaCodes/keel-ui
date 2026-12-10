import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/inline_rename_field.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_session_item.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_plan_mini.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_session_status_icon.dart';

/// La fila de una sesión del proyecto abierto: su estado, el ticket primero
/// si el título lo trae («**CON-2797** · resto»), y el avance del plan.
///
/// Doble clic renombra ahí mismo. La cruz para cerrarla aparece al pasar el
/// mouse, en el lugar del avance: sigue estando, sin ensuciar la lista que
/// el mockup dibuja limpia.
class SidebarSessionRow extends StatefulWidget {
  const SidebarSessionRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onRename,
    required this.onClose,
    required this.openEmptyWhen,
  });

  /// La sesión ya resuelta por el ViewModel.
  final SidebarSessionItem item;
  final VoidCallback onTap;

  /// Devuelve el error, o null si salió bien.
  final String? Function(String name) onRename;
  final VoidCallback onClose;

  /// El título por defecto: renombrar una sesión con ese título abre vacío.
  final String openEmptyWhen;

  @override
  State<SidebarSessionRow> createState() => _SidebarSessionRowState();
}

class _SidebarSessionRowState extends State<SidebarSessionRow> {
  final _rename = InlineRenameHandle();
  bool _hovering = false;

  /// El título rico (ticket en negrita) no se puede editar: mientras se
  /// renombra se cambia por el campo, y vuelve cuando el foco se va.
  bool _editing = false;

  @override
  void dispose() {
    _rename.dispose();
    super.dispose();
  }

  void _startRename() {
    setState(() => _editing = true);
    // El campo escucha al disparador desde que existe: hay que esperar al
    // cuadro en que aparece.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _rename.start();
    });
  }

  void _onEditFocus(bool hasFocus) {
    if (!hasFocus) setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = widget.item;
    final isLit = item.isOpen || _hovering;
    final style = TextStyle(
      fontSize: SidebarMetrics.rowSize,
      color: isLit ? scheme.onSurface : scheme.onSurfaceVariant,
    );

    return Material(
      color: item.isOpen ? scheme.surfaceContainerHigh : Colors.transparent,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: InkWell(
        onTap: widget.onTap,
        onDoubleTap: _startRename,
        onHover: (hovering) => setState(() => _hovering = hovering),
        hoverColor: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SidebarMetrics.sessionIndent,
            5,
            8,
            5,
          ),
          child: Row(
            children: [
              SidebarSessionStatusIcon(state: item.state),
              const SizedBox(width: 7),
              Expanded(
                child: _editing
                    ? Focus(
                        onFocusChange: _onEditFocus,
                        child: InlineRenameField(
                          value: item.session.title,
                          handle: _rename,
                          hintText: AppLocalizations.of(
                            context,
                          ).hintSessionName,
                          openEmptyWhen: widget.openEmptyWhen,
                          onRename: widget.onRename,
                          style: style,
                        ),
                      )
                    : _SessionTitle(item: item, style: style),
              ),
              // Al pasar el mouse la cruz ocupa el lugar del avance: es el
              // momento de actuar sobre la fila, no de leerla, y así la fila
              // no salta de ancho.
              if (_hovering)
                _CloseButton(onPressed: widget.onClose)
              else if (item.hasPlan) ...[
                const SizedBox(width: 7),
                SidebarPlanMini(
                  done: item.planDone,
                  total: item.planTotal,
                  ratio: item.planRatio,
                  isComplete: item.isPlanComplete,
                  showsBar: !item.showsPlan,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// «**CON-2797** · A location a buyer…», con el título completo en el
/// tooltip.
class _SessionTitle extends StatelessWidget {
  const _SessionTitle({required this.item, required this.style});

  final SidebarSessionItem item;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: item.session.title,
      waitDuration: const Duration(milliseconds: 600),
      child: Text.rich(
        TextSpan(
          children: [
            if (item.ticketId case final ticket?) ...[
              TextSpan(
                text: ticket,
                style: TextStyle(fontWeight: .w600, color: scheme.onSurface),
              ),
              if (item.hasTitleRest) ...[
                const TextSpan(text: SidebarGlyphs.separator),
                TextSpan(text: item.titleRest),
              ],
            ] else
              TextSpan(text: item.titleRest),
          ],
        ),
        maxLines: 1,
        overflow: .ellipsis,
        style: style,
      ),
    );
  }
}

/// La cruz que cierra la sesión.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: IconButton(
        tooltip: AppLocalizations.of(context).labelCloseSession,
        icon: const Icon(Icons.close, size: 13),
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        constraints: const BoxConstraints.tightFor(width: 20, height: 20),
        padding: EdgeInsets.zero,
        style: const ButtonStyle(tapTargetSize: .shrinkWrap),
        onPressed: onPressed,
      ),
    );
  }
}
