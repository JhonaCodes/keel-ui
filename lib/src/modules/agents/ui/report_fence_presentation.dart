import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence.dart';
import 'package:keel_ui/src/modules/agents/model/report_fence_kind.dart';

extension ReportFenceKindPresentation on ReportFenceKind {
  String toTitle(AppLocalizations t) => switch (this) {
    ReportFenceKind.agent => t.reportFenceAgent,
    ReportFenceKind.counterfactuals => t.counterfactualsTitle,
    ReportFenceKind.coverage => t.threadCoverageTitle,
    ReportFenceKind.done => t.reportFenceDone,
    ReportFenceKind.station => t.reportFenceStation,
    ReportFenceKind.verification => t.verificationTitle,
    ReportFenceKind.plan => t.reportFencePlan,
    ReportFenceKind.project => t.reportFenceProject,
    ReportFenceKind.rule => t.reportFenceRule,
    ReportFenceKind.skill => t.reportFenceSkill,
    ReportFenceKind.workflow => t.reportFenceWorkflow,
  };

  IconData get icon => switch (this) {
    ReportFenceKind.agent => Icons.smart_toy_outlined,
    ReportFenceKind.counterfactuals => Icons.table_rows_outlined,
    ReportFenceKind.coverage => Icons.grid_view,
    ReportFenceKind.done => Icons.task_alt,
    ReportFenceKind.station || ReportFenceKind.project => Icons.folder_outlined,
    ReportFenceKind.plan => Icons.checklist,
    ReportFenceKind.rule => Icons.gavel_outlined,
    ReportFenceKind.skill => Icons.bolt,
    ReportFenceKind.workflow => Icons.account_tree_outlined,
    ReportFenceKind.verification => Icons.check,
  };
}

/// La etiqueta de un campo. Las claves son las del formato del bloque (en
/// español, sin tildes); una que no se conoce se muestra tal cual, con
/// mayúscula, porque es dato del agente y no texto de la app.
extension ReportFenceFieldLabel on ReportFenceField {
  static const previewLines = 6;

  String toLabel(AppLocalizations t) => switch (key) {
    'agentes' => t.reportFieldAgents,
    'capacidades' => t.reportFieldCapabilities,
    'carpeta' => t.reportFieldFolder,
    'conocimiento' || 'saber' => t.reportFieldKnowledge,
    'contenido' => t.reportFieldContent,
    'cuando' => t.reportFieldWhen,
    'gates' => t.reportFieldGates,
    'global' => t.reportFieldGlobal,
    'handle' => t.reportFieldHandle,
    'instrucciones' => t.reportFieldInstructions,
    'mcps' => t.reportFieldMcps,
    'nombre' => t.reportFieldName,
    'proposito' => t.reportFieldPurpose,
    'puntos' => t.reportFieldPoints,
    'reglas' => t.reportFieldRules,
    'responsable' => t.reportFieldOwner,
    'rol' => t.reportFieldRole,
    'skills' => t.reportFieldSkills,
    'tipo' => t.reportFieldType,
    'tools' => t.reportFieldTools,
    'workflows' => t.reportFieldWorkflows,
    'hooks' => t.reportFieldHooks,
    'mantenido' => t.reportFieldMaintained,
    'proveedor' => t.reportFieldProvider,
    'modelo' => t.reportFieldModel,
    'esfuerzo' => t.reportFieldEffort,
    'constructor' => t.reportFieldBuilder,
    'construye_roadmap' => t.reportFieldBuildsRoadmap,
    _ => '${key[0].toUpperCase()}${key.substring(1).replaceAll('_', ' ')}',
  };

  /// Lo que se ve del valor en la tarjeta: las primeras líneas. El bloque
  /// entero se lee con «Ver».
  List<String> get previewValueLines => lines.take(previewLines).toList();
}
