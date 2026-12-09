import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_core/modules/agents/model/permission_request.dart';
import 'package:keel_ui/src/shared/num_extension.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';

/// Lo que un agente te pide para poder seguir.
///
/// Los botones NO se deshabilitan porque el turno esté corriendo, y ese es
/// el punto: mientras hay un pedido en pantalla, el turno está corriendo
/// JUSTAMENTE porque te está esperando. La tool que lo pidió está suspendida
/// hasta que contestes. Atarlos a `isStreaming` —como estaban— dejaba los
/// dos botones grises hasta que el pedido expiraba solo a los diez minutos:
/// la única forma de contestar era no poder contestar.
///
/// Lo único que los apaga es haber contestado ya, para que un doble click no
/// mande la respuesta dos veces en el instante que la tarjeta tarda en irse.
class PermissionRequestBanner extends StatefulWidget {
  const PermissionRequestBanner({
    super.key,
    required this.request,
    required this.onRespond,
    this.onGrantAlways,
    this.onDismiss,
  });

  final PermissionRequest request;
  final void Function(bool grant) onRespond;

  /// "Always allow" for a request a live turn is waiting on (Keel's gate).
  /// Null where the caller cannot grant for good: then only once/deny.
  final VoidCallback? onGrantAlways;

  /// Sacar del hilo un aviso que NO espera respuesta —hoy, el bloqueo de un
  /// hook—. Nulo donde el hilo todavía no sabe descartar: entonces la tarjeta
  /// va sin botón de cerrar en vez de ofrecer uno que no haría nada.
  final VoidCallback? onDismiss;

  @override
  State<PermissionRequestBanner> createState() =>
      _PermissionRequestBannerState();
}

class _PermissionRequestBannerState extends State<PermissionRequestBanner> {
  bool _answered = false;

  void _respond(bool grant) {
    if (_answered) return;
    setState(() => _answered = true);
    widget.onRespond(grant);
  }

  void _grantAlways() {
    if (_answered) return;
    setState(() => _answered = true);
    widget.onGrantAlways?.call();
  }

  @override
  void didUpdateWidget(PermissionRequestBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Otro pedido, otra decisión: la tarjeta se reusa y no puede quedar
    // apagada por la respuesta anterior.
    if (oldWidget.request != widget.request) _answered = false;
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final busy = _answered;
    final onRespond = _respond;
    final scheme = Theme.of(context).colorScheme;
    // Un bloqueo de hook NO se destraba con un permiso: no fue el permiso lo
    // que frenó. Ofrecer "permitir" ahí manda al usuario a prender un ajuste
    // global que no cambia nada, y a quedarse sin entender por qué.
    if (request.isHookDenial) {
      return _HookDenialBanner(request: request, onDismiss: widget.onDismiss);
    }

    if (request.blocking) {
      return _ToolGateBanner(
        request: request,
        busy: busy,
        onRespond: onRespond,
        onGrantAlways: widget.onGrantAlways == null ? null : _grantAlways,
      );
    }

    if (request.isCatalogChange) {
      return _CatalogChangePermissionBanner(
        request: request,
        busy: busy,
        onRespond: onRespond,
      );
    }

    final grantLabel = request.isSandboxRestriction
        ? 'Dar acceso a todo el disco'
        : 'Permitir ${request.toolName}';

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHigh,
            shape: 16.smoothBorder(
              side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      request.message,
                      style: TextStyle(color: scheme.onSurface, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => onRespond(false),
                    child: const Text('Rechazar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => onRespond(true),
                    child: Text(grantLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tool the agent wants to run right now, with its turn suspended on the
/// answer: the command or the files it would touch, and once / always /
/// deny. "Always" grants the tool for every chat, like claude's allowed
/// tools.
class _ToolGateBanner extends StatelessWidget {
  const _ToolGateBanner({
    required this.request,
    required this.busy,
    required this.onRespond,
    required this.onGrantAlways,
  });

  final PermissionRequest request;
  final bool busy;
  final void Function(bool grant) onRespond;
  final VoidCallback? onGrantAlways;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final t = AppLocalizations.of(context);
    return Align(
      alignment: .centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHigh,
            shape: 16.smoothBorder(
              side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
            ),
          ),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.permissionGateTitle,
                      style: text.titleSmall?.copyWith(color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SelectableText(
                request.message,
                style: text.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFamily: AppFonts.mono,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: .end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => onRespond(false),
                    child: Text(t.permissionDeny),
                  ),
                  if (onGrantAlways case final grantAlways?)
                    OutlinedButton(
                      onPressed: busy ? null : grantAlways,
                      child: Text(t.permissionAllowAlways),
                    ),
                  FilledButton(
                    onPressed: busy ? null : () => onRespond(true),
                    child: Text(t.permissionAllowOnce),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogChangePermissionBanner extends StatelessWidget {
  const _CatalogChangePermissionBanner({
    required this.request,
    required this.busy,
    required this.onRespond,
  });

  final PermissionRequest request;
  final bool busy;
  final void Function(bool grant) onRespond;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.all(14),
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHigh,
            shape: 16.smoothBorder(
              side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Cambio sobre un elemento bloqueado',
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _CatalogDetail(
                label: 'Elemento',
                value: '${request.kind} · ${request.itemName}',
              ),
              _CatalogDetail(
                label: 'Intención',
                value: request.changeIntent ?? '',
              ),
              _CatalogDetail(
                label: 'Motivo',
                value: request.changeReason ?? '',
              ),
              _CatalogDetail(
                label: 'Solicitado por',
                value: request.requestedBy ?? 'Keel AI',
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: busy ? null : () => onRespond(false),
                    child: const Text('Rechazar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => onRespond(true),
                    child: const Text('Aprobar cambio'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogDetail extends StatelessWidget {
  const _CatalogDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      '$label: $value',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 12,
      ),
    ),
  );
}

/// Lo frenó un guardarraíl, no un permiso.
///
/// No tiene botón de conceder a propósito: lo que corresponde es mirar el
/// hook. Si sobra, se apaga desde su pantalla — o se le pide a Keel AI, que
/// corre sin hooks justamente para poder destrabar esto.
///
/// Va COLAPSADA a dos renglones. El stderr de un hook son quince líneas, y
/// un guardarraíl que dispara seguido las repetía enteras hasta dejar el
/// hilo ilegible: acá entra el titular y el arranque del motivo, y el resto
/// vive a un click, en el panel lateral.
class _HookDenialBanner extends StatelessWidget {
  const _HookDenialBanner({required this.request, this.onDismiss});

  final PermissionRequest request;
  final VoidCallback? onDismiss;

  String _title() {
    final hookName = request.blockingHookName;
    return hookName == null
        ? 'Un hook frenó ${request.toolName}.'
        : 'El hook "$hookName" frenó ${request.toolName}.';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dismiss = onDismiss;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerHigh,
            shape: 16.smoothBorder(
              side: BorderSide(color: scheme.error.withValues(alpha: 0.35)),
            ),
          ),
          child: InkWell(
            onTap: () => showFormPanel<void>(
              context,
              child: HookDenialDetailPanel(request: request),
            ),
            customBorder: 16.smoothBorder(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
              child: Row(
                children: [
                  Icon(Icons.gpp_maybe_outlined, size: 18, color: scheme.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _title(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          request.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (dismiss != null)
                    IconButton(
                      tooltip: 'Descartar',
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      onPressed: dismiss,
                      icon: Icon(Icons.close, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Todo lo que la tarjeta colapsada no muestra: el mensaje entero del hook
/// —con el comando que corrió y su marcador— y qué hacer al respecto.
class HookDenialDetailPanel extends StatelessWidget {
  const HookDenialDetailPanel({super.key, required this.request});

  final PermissionRequest request;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hookName = request.blockingHookName;

    return Scaffold(
      appBar: AppBar(
        title: Text(hookName == null ? 'Hook' : 'Hook "$hookName"'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            hookName == null
                ? 'Un hook frenó ${request.toolName}.'
                : 'El hook "$hookName" frenó ${request.toolName}.',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            request.message,
            style: TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No hay permiso que conceder: esto lo decidió un guardarraíl. Si '
            'sobra, apagalo en Hooks — o pedíselo a Keel AI, que corre sin '
            'hooks.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
