import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_graph.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/flowchart_syntax.dart';

/// Un bloque ```mermaid ya leído: el título (del frontmatter `title:` de
/// mermaid, o el que puso el markdown a partir del texto de arriba), el
/// código sin ese frontmatter y, si es un flowchart que se sabe dibujar, el
/// grafo.
///
/// Transitorio: se arma al dibujar y nunca se guarda, por eso no lleva JSON.
class MermaidDiagramSource {
  const MermaidDiagramSource({
    required this.code,
    this.title = '',
    this.flowchart,
  });

  factory MermaidDiagramSource.parse(String raw) {
    final frontMatter = _frontMatter.firstMatch(raw);
    final code = (frontMatter == null ? raw : raw.substring(frontMatter.end))
        .trim();
    final title =
        _titleLine
            .firstMatch(frontMatter?.group(1) ?? '')
            ?.group(1)
            ?.trim()
            .replaceAll(_wrappingQuotes, '') ??
        '';
    return MermaidDiagramSource(
      code: code,
      title: title,
      flowchart: code.toFlowchartGraph(),
    );
  }

  static final _frontMatter = RegExp(r'^\s*---[ \t]*\n([\s\S]*?)\n---[ \t]*');
  static final _titleLine = RegExp(r'^title:(.*)$', multiLine: true);
  static final _wrappingQuotes = RegExp(r'''^["']|["']$''');

  final String code;
  final String title;

  /// Null cuando el código no es un flowchart, o trae algo que el dibujo
  /// propio no sabe leer: va por la imagen de mermaid.ink.
  final FlowchartGraph? flowchart;

  MermaidDiagramSource copyWith({
    String? code,
    String? title,
    FlowchartGraph? flowchart,
  }) => MermaidDiagramSource(
    code: code ?? this.code,
    title: title ?? this.title,
    flowchart: flowchart ?? this.flowchart,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MermaidDiagramSource &&
          code == other.code &&
          title == other.title &&
          flowchart == other.flowchart;

  @override
  int get hashCode => Object.hash(code, title, flowchart);
}
