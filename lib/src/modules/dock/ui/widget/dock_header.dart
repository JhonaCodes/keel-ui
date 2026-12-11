import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';

/// El encabezado de una vista de la columna: título, un dato opcional en
/// píldora y las acciones a la derecha.
class DockHeader extends StatelessWidget {
  const DockHeader({
    super.key,
    required this.title,
    this.pill,
    this.bottom,
    this.actions = const [],
  });

  final String title;
  final Widget? pill;
  final Widget? bottom;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: .w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (pill case final Widget content) ...[
                      const SizedBox(width: 8),
                      Flexible(child: content),
                    ],
                  ],
                ),
              ),
              ...actions,
            ],
          ),
          ?bottom,
        ],
      ),
    );
  }
}

/// Un botón de ícono del encabezado de la columna, 28 × 28.
class DockHeaderAction extends StatelessWidget {
  const DockHeaderAction({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      color: AppColors.inkSoft,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
      padding: .zero,
    );
  }
}

/// La píldora gris del encabezado (sesión del flujo, por ejemplo).
class DockPill extends StatelessWidget {
  const DockPill({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.rule),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: .ellipsis,
          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
      ),
    );
  }
}
