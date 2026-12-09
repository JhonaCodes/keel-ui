import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/inline_rename_field.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_band_members.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/modules/sidebar_layout/model/sidebar_layout.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/sidebar_presentation.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_heading.dart';
import 'package:keel_ui/src/modules/sidebar_layout/ui/widget/sidebar_pulse.dart';

/// El encabezado de un grupo de proyectos (trabajo, personal…).
///
/// Sin banda de color llena: galón, una muestra cuadrada del color del grupo,
/// el nombre tal cual lo escribió el usuario y, a la derecha, cuántas
/// sesiones corren adentro y cuántos proyectos tiene. El color sigue ahí,
/// en la muestra y en la guía lateral del cuerpo, sin teñir la fila.
///
/// Un clic lo pliega, el doble clic lo renombra y el botón derecho abre su
/// menú. No navega: un grupo no es un lugar.
class SidebarGroupBand extends StatefulWidget {
  const SidebarGroupBand({
    super.key,
    required this.group,
    required this.onToggle,
    required this.onRename,
    required this.onRemove,
    required this.members,
    this.renameNow = false,
  });

  final SidebarGroupSlot group;
  final VoidCallback onToggle;
  final String? Function(String name) onRename;

  /// Quita el grupo; sus proyectos quedan sueltos donde estaba.
  final VoidCallback onRemove;

  /// Recién creado: entra directo a escribir su nombre.
  final bool renameNow;

  /// El grupo ya resuelto: cuántas sesiones corren adentro —plegado, es lo
  /// único que lo dice— y cuántos proyectos tiene.
  final SidebarBandMembers members;

  @override
  State<SidebarGroupBand> createState() => _SidebarGroupBandState();
}

class _SidebarGroupBandState extends State<SidebarGroupBand> {
  final _rename = InlineRenameHandle();

  @override
  void initState() {
    super.initState();
    if (widget.renameNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rename.start();
      });
    }
  }

  @override
  void dispose() {
    _rename.dispose();
    super.dispose();
  }

  Future<void> _openMenu(Offset position) async {
    final overlay = Overlay.of(context).context.findRenderObject();
    if (overlay is! RenderBox) return;
    final t = AppLocalizations.of(context);
    final choice = await showMenu<_BandAction>(
      context: context,
      position: RelativeRect.fromRect(
        position & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(value: .rename, child: Text(t.sidebarMenuRename)),
        PopupMenuItem(value: .remove, child: Text(t.sidebarMenuRemoveGroup)),
      ],
    );
    if (!mounted) return;
    switch (choice) {
      case .rename:
        _rename.start();
      case .remove:
        widget.onRemove();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: SidebarMetrics.smallSize,
      fontWeight: .w400,
      color: scheme.onSurfaceVariant,
    );

    return Material(
      // Cerrado con lo abierto adentro: el encabezado se ve seleccionado,
      // igual que la fila del proyecto cuando el grupo está abierto.
      color: widget.members.holdsSelection
          ? scheme.surfaceContainerHigh
          : Colors.transparent,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: InkWell(
        onTap: widget.onToggle,
        onDoubleTap: _rename.start,
        onSecondaryTapDown: (details) => _openMenu(details.globalPosition),
        hoverColor: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              SidebarChevron(expanded: !widget.group.collapsed),
              const SizedBox(width: 8),
              _Swatch(color: memberColorFor(widget.members.paletteIndex)),
              const SizedBox(width: 8),
              Expanded(
                child: InlineRenameField(
                  value: widget.group.name,
                  handle: _rename,
                  onRename: widget.onRename,
                  hintText: t.sidebarGroupNameHint,
                  tooltip: t.sidebarGroupTooltip,
                  style: TextStyle(
                    fontSize: SidebarMetrics.rowSize,
                    fontWeight: .w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (widget.members.isRunning) ...[
                const SizedBox(width: 8),
                SidebarRunningCount(
                  label: t.sidebarCount(widget.members.runningSessions),
                ),
              ],
              const SizedBox(width: 8),
              Text(t.sidebarCount(widget.members.total), style: countStyle),
            ],
          ),
        ),
      ),
    );
  }
}

/// La muestra cuadrada del color del grupo.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SidebarMetrics.swatch,
      height: SidebarMetrics.swatch,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(SidebarMetrics.swatchRadius),
      ),
    );
  }
}

/// El cuerpo de un grupo abierto: lo que cuelga de él, con una guía lateral
/// de su color para que se lea qué proyecto es de qué grupo sin teñir nada.
class SidebarGroupGuide extends StatelessWidget {
  const SidebarGroupGuide({
    super.key,
    required this.color,
    required this.children,
  });

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 13),
      padding: const EdgeInsets.only(left: 9),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            width: SidebarMetrics.guideWidth,
            color: color.withValues(alpha: SidebarMetrics.guideAlpha),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: children,
      ),
    );
  }
}

/// «+ N más»: los proyectos del grupo que no entran en la vista previa. Un
/// clic los muestra todos.
class SidebarGroupMore extends StatelessWidget {
  const SidebarGroupMore({
    super.key,
    required this.hidden,
    required this.onTap,
  });

  final int hidden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      hoverColor: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(SidebarMetrics.rowRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          AppLocalizations.of(context).sidebarMoreProjects(hidden),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: SidebarMetrics.sectionSize,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Lo que se ve adentro de un grupo abierto que todavía no tiene nada.
class SidebarGroupBandEmpty extends StatelessWidget {
  const SidebarGroupBandEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        AppLocalizations.of(context).sidebarGroupEmpty,
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: SidebarMetrics.sectionSize,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

enum _BandAction { rename, remove }
