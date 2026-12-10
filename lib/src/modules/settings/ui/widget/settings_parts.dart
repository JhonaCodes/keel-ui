/// Las piezas de Ajustes, Respaldo y Keel remoto: un panel con título,
/// tarjetas con filas, y cada fila con lo que es a la izquierda y su control
/// a la derecha.
library;

import 'package:flutter/material.dart';

import 'package:keel_ui/src/core/ui/app_theme.dart';

/// El contenido de una sección: título, una explicación corta y sus
/// tarjetas, con el relleno de la columna derecha de Ajustes.
class SettingsPane extends StatelessWidget {
  const SettingsPane({
    super.key,
    required this.children,
    this.title,
    this.description,
  });

  final List<Widget> children;
  final String? title;
  final String? description;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        if (title != null || description != null)
          SettingsPaneTitle(title: title, description: description),
        ...children,
      ],
    ),
  );
}

/// El título de una sección o de un grupo de tarjetas, con su explicación.
class SettingsPaneTitle extends StatelessWidget {
  const SettingsPaneTitle({super.key, this.title, this.description});

  final String? title;
  final String? description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 6,
    children: [
      if (title case final title?)
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: .w600,
            color: AppColors.ink,
          ),
        ),
      if (description case final description?)
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: AppColors.inkSoft,
            ),
          ),
        ),
    ],
  );
}

/// Una tarjeta de ajustes: título y bajada opcionales, y sus filas separadas
/// por una línea. Con [busy], una línea de carga arriba.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.busy = false,
  });

  final List<Widget> children;
  final String? title;
  final String? subtitle;
  final bool busy;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: .antiAlias,
    decoration: BoxDecoration(
      color: AppColors.bg,
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        SizedBox(
          height: 1.5,
          child: busy ? const LinearProgressIndicator(minHeight: 1.5) : null,
        ),
        if (title case final title?) _SettingsCardTitle(title: title),
        if (subtitle case final subtitle?)
          _SettingsCardSubtitle(subtitle: subtitle),
        ...children.indexed.map(
          (entry) =>
              _SettingsCardRowFrame(isFirst: entry.$1 == 0, child: entry.$2),
        ),
      ],
    ),
  );
}

class _SettingsCardTitle extends StatelessWidget {
  const _SettingsCardTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: .w600,
        color: AppColors.ink,
      ),
    ),
  );
}

class _SettingsCardSubtitle extends StatelessWidget {
  const _SettingsCardSubtitle({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
    child: Text(
      subtitle,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.5,
        color: AppColors.inkSoft,
      ),
    ),
  );
}

/// La línea entre dos filas de una tarjeta; la primera va sin línea.
class _SettingsCardRowFrame extends StatelessWidget {
  const _SettingsCardRowFrame({required this.isFirst, required this.child});

  final bool isFirst;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: isFirst
          ? null
          : const Border(top: BorderSide(color: AppColors.rule)),
    ),
    child: child,
  );
}

/// Un ajuste: qué es y su explicación corta a la izquierda, el control a la
/// derecha. [detail] va debajo de la explicación (un token, una ruta).
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.help,
    this.helpTone = SettingsHelpTone.soft,
    this.detail,
    this.controls = const [],
  });

  final String label;
  final String? help;
  final SettingsHelpTone helpTone;
  final Widget? detail;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      spacing: 16,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            spacing: 2,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: .w500,
                  color: AppColors.ink,
                ),
              ),
              if (help case final help?)
                Text(
                  help,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: helpTone.color,
                  ),
                ),
              ?detail,
            ],
          ),
        ),
        Row(mainAxisSize: .min, spacing: 8, children: controls),
      ],
    ),
  );
}

/// El color de la explicación de una fila: suave, o de error cuando dice
/// lo que falta.
enum SettingsHelpTone { soft, error }

extension SettingsHelpToneColor on SettingsHelpTone {
  Color get color => switch (this) {
    SettingsHelpTone.soft => AppColors.inkSoft,
    SettingsHelpTone.error => AppColors.errInk,
  };
}

/// Contenido libre dentro de una tarjeta, con su relleno.
class SettingsCardBody extends StatelessWidget {
  const SettingsCardBody({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 10, 14, 14),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(padding: padding, child: child);
}

/// Un dato con su etiqueta, en columnas: «Carpeta del vault · ruta ·
/// Cambiar». [content] reemplaza al texto cuando el valor no es solo texto.
class SettingsFactRow extends StatelessWidget {
  const SettingsFactRow({
    super.key,
    required this.label,
    this.value = '',
    this.isSoft = false,
    this.content,
    this.actions = const [],
  });

  final String label;
  final String value;
  final bool isSoft;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      spacing: 12,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
          ),
        ),
        Expanded(
          child:
              content ??
              Text(
                value,
                maxLines: 2,
                overflow: .ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: isSoft ? AppColors.inkSoft : AppColors.ink,
                ),
              ),
        ),
        Row(mainAxisSize: .min, spacing: 6, children: actions),
      ],
    ),
  );
}

/// El encabezado de estado de una tarjeta: una línea grande, sus datos
/// abajo, una pastilla al lado y las acciones a la derecha.
class SettingsStatusHeader extends StatelessWidget {
  const SettingsStatusHeader({
    super.key,
    required this.headline,
    this.lines = const [],
    this.pill,
    this.actions = const [],
  });

  final String headline;
  final List<String> lines;
  final Widget? pill;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            spacing: 4,
            children: [
              Row(
                spacing: 8,
                children: [
                  Flexible(
                    child: Text(
                      headline,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: .w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  ?pill,
                ],
              ),
              ...lines.map(
                (line) => Text(
                  line,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
        Wrap(spacing: 6, runSpacing: 6, children: actions),
      ],
    ),
  );
}

/// Los botones al pie de una tarjeta.
class SettingsActionBar extends StatelessWidget {
  const SettingsActionBar({
    super.key,
    required this.children,
    this.alignEnd = false,
  });

  final List<Widget> children;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
    child: Wrap(
      alignment: alignEnd ? .end : .start,
      spacing: 8,
      runSpacing: 8,
      children: children,
    ),
  );
}

/// Una advertencia en rojo, con borde: lo que se pisa, lo que no sale de
/// esta máquina.
class SettingsWarning extends StatelessWidget {
  const SettingsWarning({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.removed),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.55,
        color: AppColors.errInk,
      ),
    ),
  );
}

/// Una casilla con su texto. Toda la fila se puede tocar.
class SettingsCheck extends StatelessWidget {
  const SettingsCheck({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(6),
    onTap: enabled ? () => onChanged(!value) : null,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          SizedBox.square(
            dimension: 18,
            child: Checkbox(
              value: value,
              visualDensity: .compact,
              materialTapTargetSize: .shrinkWrap,
              side: const BorderSide(color: AppColors.userBubbleBorder),
              onChanged: enabled
                  ? (checked) => onChanged(checked ?? false)
                  : null,
            ),
          ),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Casillas en columnas parejas, como la grilla de permisos.
class SettingsCheckGrid extends StatelessWidget {
  const SettingsCheckGrid({
    super.key,
    required this.children,
    this.columns = 3,
  });

  static const _gap = 12.0;

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: _gap,
      runSpacing: 4,
      children: [
        ...children.map(
          (child) => SizedBox(
            width: (constraints.maxWidth - (columns - 1) * _gap) / columns,
            child: child,
          ),
        ),
      ],
    ),
  );
}

/// Un selector de opciones en píldora, con la elegida en latón.
class SettingsSegmented<T> extends StatelessWidget {
  const SettingsSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  /// Cada opción con su texto, ya escrito.
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
    showSelectedIcon: false,
    style: SegmentedButton.styleFrom(
      visualDensity: .compact,
      selectedBackgroundColor: AppColors.brass,
      selectedForegroundColor: AppColors.onBrass,
      foregroundColor: AppColors.inkSoft,
      side: const BorderSide(color: AppColors.userBubbleBorder),
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: .w600),
    ),
    segments: [
      ...options.map(
        (option) => ButtonSegment<T>(value: option.$1, label: Text(option.$2)),
      ),
    ],
    selected: {selected},
    onSelectionChanged: switch (onSelected) {
      final select? => (picked) => select(picked.first),
      null => null,
    },
  );
}

/// Un texto chico en un recuadro oscuro: un token, una URL.
class SettingsToken extends StatelessWidget {
  const SettingsToken({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.void_,
      border: Border.all(color: AppColors.rule),
      borderRadius: BorderRadius.circular(6),
    ),
    child: SelectableText(
      text,
      style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
    ),
  );
}

/// Un campo de texto compacto, con el borde de los de catálogo.
class SettingsTextField extends StatelessWidget {
  const SettingsTextField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.enabled = true,
    this.obscureText = false,
    this.isSensitive = false,
    this.minLines,
    this.maxLines = 1,
    this.keyboardType,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final bool enabled;
  final bool obscureText;

  /// Sin sugerencias ni autocorrección (un código, un token), aunque se vea.
  final bool isSensitive;
  final int? minLines;
  final int? maxLines;

  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    enabled: enabled,
    obscureText: obscureText,
    enableSuggestions: !(obscureText || isSensitive),
    autocorrect: !(obscureText || isSensitive),
    minLines: minLines,
    maxLines: maxLines,
    keyboardType: keyboardType,
    autofillHints: autofillHints,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
    decoration: InputDecoration(
      isDense: true,
      alignLabelWithHint: minLines != null,
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint),
      filled: true,
      fillColor: AppColors.panel,
      contentPadding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.userBubbleBorder),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.brass),
      ),
    ),
  );
}

/// El encabezado de las pantallas de este lenguaje: título a 16, fondo del
/// panel y una línea abajo.
class SettingsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SettingsAppBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: AppColors.bg,
    title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: .w600)),
    actions: [...actions, const SizedBox(width: 8)],
    bottom: bottom,
    shape: const Border(bottom: BorderSide(color: AppColors.rule)),
  );
}
