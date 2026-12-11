/// Los elementos del chat del diseño nuevo, uno solo para todas las
/// superficies de conversación de keel-ui: el hilo de una sesión de
/// proyecto, el chat 1:1 con un agente y Keel AI (ventana y acoplado).
///
/// Acá vive lo que no depende de la superficie: la fila de herramienta y su
/// panel, las tandas plegables y su resumen, la sigla del agente, la rama de
/// un subagente, el aviso del sistema, los reportes (cambios, impacto,
/// cobertura, uso, veredicto), los resúmenes estructurados (verificación,
/// contrafactuales, tablas como tarjeta por fila), los diagramas mermaid
/// (los flowcharts se dibujan acá, con la letra y los colores de la app),
/// la corrida de tests en vivo, las referencias a archivos y símbolos que se abren ahí mismo, y los
/// modelos y el lector de actividad que los alimentan. Lo que solo tiene
/// sentido en una sesión —el riel de pasos, las pestañas, el equipo, la
/// tarjeta de cierre— se queda en el módulo de proyectos.
///
/// Las superficies importan solo este archivo.
library;

export 'src/model/code_reference_context.dart';
export 'src/model/code_reference.dart';
export 'src/model/code_reference_state.dart';
export 'src/model/diagram_fit.dart';
export 'src/model/diff_line.dart';
export 'src/model/diff_row.dart';
export 'src/model/file_diff.dart';
export 'src/model/flowchart_edge.dart';
export 'src/model/flowchart_graph.dart';
export 'src/model/flowchart_group.dart';
export 'src/model/flowchart_label_lines.dart';
export 'src/model/flowchart_layout.dart';
export 'src/model/flowchart_node.dart';
export 'src/model/flowchart_syntax.dart';
export 'src/model/impact_graph_layout.dart';
export 'src/model/message_body_part.dart';
export 'src/model/markdown_segment.dart';
export 'src/model/mermaid_diagram_source.dart';
export 'src/model/pull_request_check.dart';
export 'src/model/pull_request_live.dart';
export 'src/model/pull_request_status_state.dart';
export 'src/model/test_file_group.dart';
export 'src/model/reference_folder_entry.dart';
export 'src/model/reference_peek.dart';
export 'src/model/reference_peek_content.dart';
export 'src/model/reference_peek_row.dart';
export 'src/model/reference_peek_state.dart';
export 'src/model/reference_resolution.dart';
export 'src/model/reference_target.dart';
export 'src/model/test_run_filter.dart';
export 'src/model/test_run_view.dart';
export 'src/model/test_run_view_state.dart';
export 'src/model/thread_agent_badge.dart';
export 'src/model/thread_fold_state.dart';
export 'src/model/thread_report.dart';
export 'src/model/thread_subagent_view.dart';
export 'src/model/thread_tool_row.dart';
export 'src/model/thread_tool_run.dart';
export 'src/model/thread_tool_total.dart';
export 'src/test_run_view_viewmodel.dart';
export 'src/pull_request_status_repository.dart';
export 'src/pull_request_status_viewmodel.dart';
export 'src/code_reference_resolver.dart';
export 'src/code_reference_viewmodel.dart';
export 'src/flowchart_scene_cache.dart';
export 'src/reference_peek_viewmodel.dart';
export 'src/line_count_cache.dart';
export 'src/thread_activity_reader.dart';
export 'src/thread_fold_viewmodel.dart';
export 'src/ui/agent_badge.dart';
export 'src/ui/chat_elements_presentation.dart';
export 'src/ui/code_reference_scope.dart';
export 'src/ui/counterfactuals_card.dart';
export 'src/ui/coverage_matrix_card.dart';
export 'src/ui/dashed_underline_painter.dart';
export 'src/ui/diagram_card.dart';
export 'src/ui/diagram_expanded_panel.dart';
export 'src/ui/diff_minimap_painter.dart';
export 'src/ui/file_change_actions.dart';
export 'src/ui/file_change_view.dart';
export 'src/ui/file_edit_panel.dart';
export 'src/ui/flowchart_edges_painter.dart';
export 'src/ui/flowchart_presentation.dart';
export 'src/ui/flowchart_scene.dart';
export 'src/ui/flowchart_view.dart';
export 'src/ui/impact_edges_painter.dart';
export 'src/ui/impact_graph_card.dart';
export 'src/ui/markdown_table_card.dart';
export 'src/ui/pull_request_status_card.dart';
export 'src/ui/pull_request_status_presentation.dart';
export 'src/ui/reference_code.dart';
export 'src/ui/reference_peek_card.dart';
export 'src/ui/reference_presentation.dart';
export 'src/ui/report_elements_presentation.dart';
export 'src/ui/report_row.dart';
export 'src/ui/session_usage_card.dart';
export 'src/ui/step_changes_card.dart';
export 'src/ui/subagent_branch_card.dart';
export 'src/ui/test_run_card.dart';
export 'src/ui/thread_notice_box.dart';
export 'src/ui/thread_report_card.dart';
export 'src/ui/thread_report_presentation.dart';
export 'src/ui/tool_call_details.dart';
export 'src/ui/tool_call_row.dart';
export 'src/ui/tool_call_run.dart';
export 'src/ui/tool_icon.dart';
export 'src/ui/tool_icon_presentation.dart';
export 'src/ui/tool_totals_strip.dart';
export 'src/ui/verdict_event.dart';
export 'src/ui/verification_card.dart';
