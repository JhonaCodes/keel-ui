import 'package:flutter/material.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/shared/num_extension.dart';
import 'package:keel_ui/src/modules/agents/model/github_ref.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/agents/model/counterfactual_entry.dart';
import 'package:keel_ui/src/modules/agents/model/markdown_table.dart';
import 'package:keel_ui/src/modules/agents/model/renderable_markdown.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence_kind.dart';
import 'package:keel_ui/src/modules/agents/model/verification_check.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/collapsible_code_block.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/report_fence_card.dart';
import 'package:keel_ui/src/integrations/chat_elements/chat_elements.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/mermaid_diagram.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/svg_diagram.dart';
import 'package:keel_core/shared/shared.dart';

/// Texto de un agente, leído como lo escribió: markdown, no `##` y `**`.
///
/// Todo lo que sale de un modelo viene en markdown — encabezados, listas,
/// negritas, bloques de código— y mostrarlo crudo es mostrar el andamiaje en
/// vez del contenido. Esto era el cuerpo de una burbuja de chat y nada más;
/// ahora es el widget que usan todos los lugares donde se lee lo que dijo un
/// agente: la burbuja, la ficha de un nodo del mapa y el hilo de un
/// requerimiento.
///
/// Lo que aporta arriba de un `GptMarkdown` pelado:
///
/// - **La escala del contenedor.** Sin esto los encabezados salen del
///   `textTheme` de Material y un `#` se pinta como `headlineLarge` (32px)
///   adentro de una caja cuyo párrafo mide 12.6.
/// - **El color de quien habla.** El markdown de un mensaje tuyo vive sobre
///   otro fondo que el de un agente.
/// - **Las URLs peladas.** El renderer solo hace clickeable lo que ya trae
///   sintaxis de enlace, y las que importan llegan crudas: el PR que abre el
///   último paso viene tal como lo imprime `gh`.
/// - **Los diagramas.** Un bloque ```mermaid o ```svg se dibuja en vez de
///   mostrarse como código, en su tarjeta; el renglón corto que lo
///   presenta («Lógica del plan») pasa a ser el título de la tarjeta.
/// - **Los reportes.** Un ```cobertura se dibuja como la matriz de áreas
///   —todos los del mensaje juntos en una sola— y los bloques de
///   declaración (```plan, ```agente, ```regla…) como tarjeta con sus
///   campos. Un ```verificacion y un ```contrafactuales, como sus tarjetas
///   de filas.
/// - **Las tablas.** Toda tabla markdown pasa a una tarjeta por fila (ver
///   `MarkdownTableFences`): nunca más una grilla que obliga a desplazarse
///   de costado. El código común queda como estaba.
/// - **Las referencias.** Dentro de un [CodeReferenceScope] (el hilo de una
///   sesión, un chat), un `código` que nombra un archivo, una carpeta o un
///   símbolo que existe se abre ahí mismo, debajo de su párrafo.
///
/// No trae `SelectionArea`: lo pone quien lo muestra. En un hilo vivo va uno
/// por mensaje, nunca alrededor de la lista: el delegado de selección de un
/// `Scrollable` pierde la cuenta de sus hijos cuando una lista perezosa
/// cambia bajo una selección, y rompe en cada frame.
class MarkdownText extends StatelessWidget {
  const MarkdownText(
    this.text, {
    super.key,
    required this.color,
    this.fontSize = 14,
  });

  final String text;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final markdown = linkifyBareUrls(
      text
          .toRenderableMarkdown()
          .withMergedCoverageFences()
          .withTablesAsFences()
          .withGithubRefsAsFences()
          .withTitledDiagrams(),
    );

    return GptMarkdownTheme(
      gptThemeData: GptMarkdownTheme.of(context).copyWith(
        h1: _heading(fontSize * 1.45),
        h2: _heading(fontSize * 1.28),
        h3: _heading(fontSize * 1.14),
        h4: _heading(fontSize * 1.05),
        h5: _heading(fontSize),
        h6: _heading(fontSize),
        highlightColor: color.withValues(alpha: 0.14),
        hrLineColor: color.withValues(alpha: 0.25),
        linkColor: scheme.primary,
        linkHoverColor: scheme.primary,
      ),
      child: switch (CodeReferenceScope.maybeOf(context)) {
        final scope? => _ReferencedMarkdown(
          markdown: markdown,
          scope: scope,
          color: color,
          fontSize: fontSize,
        ),
        null => _MarkdownBody(
          markdown: markdown,
          color: color,
          fontSize: fontSize,
        ),
      },
    );
  }

  /// Un encabezado: más grande y más pesado que el párrafo, pero dentro de la
  /// misma escala. Un `#` no es un titular de portada.
  TextStyle _heading(double size) => TextStyle(
    color: color,
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );
}

/// El markdown ya preparado, dibujado. Un `código` que nombra algo del repo
/// se puede abrir si hay un [CodeReferenceScope] arriba; los bloques
/// cercados (reportes, diagramas, código) quedan fuera de ese alcance.
class _MarkdownBody extends StatelessWidget {
  const _MarkdownBody({
    required this.markdown,
    required this.color,
    required this.fontSize,
  });

  final String markdown;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) => GptMarkdown(
    markdown,
    style: TextStyle(color: color, fontSize: fontSize, height: 1.6),
    // Código en línea: un recuadro discreto, sin borde. El de fábrica
    // dibujaba cajas con borde que se partían entre líneas y volvían el
    // párrafo ilegible.
    highlightBuilder: (context, code, style) => ReferenceCode(
      code: code,
      fontSize: fontSize,
      child: InlineCodeChip(code: code, fontSize: fontSize),
    ),
    onLinkTap: (url, _) => openExternalUrl(url),
    codeBuilder: (context, name, code, closed) => CodeReferenceScope(
      context: null,
      child: FencedBlock(name: name, code: code, closed: closed),
    ),
  );
}

/// El markdown de un mensaje con referencias: las que están abiertas van
/// justo debajo del párrafo que las nombra, no al final del mensaje. Sin
/// ninguna abierta se dibuja entero, igual que siempre.
class _ReferencedMarkdown extends StatelessWidget {
  const _ReferencedMarkdown({
    required this.markdown,
    required this.scope,
    required this.color,
    required this.fontSize,
  });

  final String markdown;
  final CodeReferenceContext scope;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) =>
      ReactiveViewModelBuilder<ReferencePeekViewModel, ReferencePeekState>(
        viewmodel: ReferencePeekService.instance.notifier,
        build: (state, viewmodel, keep) => Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            ...viewmodel
                .segmentsOf(markdown, scope)
                .indexed
                .map(
                  (entry) => _MarkdownSegmentView(
                    segment: entry.$2,
                    isFirst: entry.$1 == 0,
                    color: color,
                    fontSize: fontSize,
                  ),
                ),
          ],
        ),
      );
}

/// Un tramo del texto y, debajo de su último párrafo, sus referencias
/// abiertas. Entre un tramo y el siguiente, el aire de un párrafo.
class _MarkdownSegmentView extends StatelessWidget {
  const _MarkdownSegmentView({
    required this.segment,
    required this.isFirst,
    required this.color,
    required this.fontSize,
  });

  final MarkdownSegment segment;
  final bool isFirst;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: isFirst ? 0 : fontSize * 0.6),
    child: Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (segment.text.isNotEmpty)
          _MarkdownBody(
            markdown: segment.text,
            color: color,
            fontSize: fontSize,
          ),
        ...segment.peeks.map(
          (peek) => ReferencePeekCard(key: ValueKey(peek.key), peek: peek),
        ),
      ],
    ),
  );
}

/// Lo que va en lugar de un bloque cercado: un reporte como tarjeta, un
/// diagrama dibujado, o el bloque de código compacto de siempre.
///
/// Un reporte se dibuja aunque el bloque todavía no cerró (el mensaje está
/// llegando): leer los campos que ya llegaron no rompe nada, y así la
/// tarjeta no cambia de forma al cerrarse. Un diagrama espera al cierre,
/// porque medio diagrama no se puede dibujar.
class FencedBlock extends StatelessWidget {
  const FencedBlock({
    super.key,
    required this.name,
    required this.code,
    required this.closed,
  });

  final String name;
  final String code;
  final bool closed;

  @override
  Widget build(BuildContext context) =>
      switch ((ReportFenceKind.fromFence(name), name.fenceLanguage)) {
        (ReportFenceKind.coverage, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: CoverageMatrixCard(items: code.toCoverageItems()),
        ),
        (ReportFenceKind.verification, _) => VerificationCard(
          checks: code.toVerificationChecks(),
        ),
        (ReportFenceKind.counterfactuals, _) => CounterfactualsCard(
          entries: code.toCounterfactuals(),
        ),
        (null, MarkdownTableFences.fence) => MarkdownTableCard(
          table: MarkdownTable.parse(code),
        ),
        (final ReportFenceKind kind, _) => ReportFenceCard(
          fence: ReportFence.parse(kind, code),
          source: code,
        ),
        (null, GithubRef.fence) => switch (GithubRef.tryParse(code)) {
          final GithubRef ref when ref.isPullRequest => PullRequestStatusCard(
            ref: ref,
          ),
          final GithubRef ref => GithubRefCard(ref: ref),
          null => CollapsibleCodeBlock(name: name, code: code),
        },
        (null, _svgFence) when closed => SvgDiagram(code: code),
        (null, _mermaidFence) when closed => MermaidDiagram(
          code: code,
          title: name.fenceTitle,
        ),
        (null, _) => CollapsibleCodeBlock(name: name, code: code),
      };

  static const _svgFence = 'svg';
  static const _mermaidFence = 'mermaid';
}

/// Una corrida de `código` dentro de un párrafo.
class InlineCodeChip extends StatelessWidget {
  const InlineCodeChip({super.key, required this.code, required this.fontSize});

  final String code;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 1),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.raise,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      code,
      style: TextStyle(
        fontFamily: AppFonts.mono,
        fontSize: fontSize * 0.9,
        height: 1.3,
        color: AppColors.brass,
      ),
    ),
  );
}

/// «Issue #786 · nuimarkets/con-app» con el logo de GitHub y «Abrir», en vez
/// de la URL suelta en el texto. Un PR va en vivo: [PullRequestStatusCard].
class GithubRefCard extends StatelessWidget {
  const GithubRefCard({super.key, required this.ref});

  final GithubRef ref;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: ShapeDecoration(
          color: AppColors.panel,
          shape: AppRadius.control.smoothBorder(
            side: const BorderSide(color: AppColors.rule),
          ),
        ),
        child: Row(
          spacing: 10,
          children: [
            const ToolIcon(name: 'github', server: 'github', size: 20),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: ref.isPullRequest
                          ? t.githubRefPull(ref.number)
                          : t.githubRefIssue(ref.number),
                      style: const TextStyle(fontWeight: .w600),
                    ),
                    TextSpan(
                      text: '  ${ref.owner}/${ref.repo}',
                      style: const TextStyle(color: AppColors.inkSoft),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: .ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
              ),
            ),
            OutlinedButton(
              onPressed: () => openExternalUrl(ref.url),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.userBubbleBorder),
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: AppRadius.control.smoothBorder(),
                textStyle: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 11.5,
                  fontWeight: .w600,
                ),
              ),
              child: Text(t.buttonOpen, maxLines: 1, softWrap: false),
            ),
          ],
        ),
      ),
    );
  }
}
