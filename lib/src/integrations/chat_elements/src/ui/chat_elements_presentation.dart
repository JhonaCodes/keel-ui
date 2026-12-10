import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_core/modules/agents/model/tool_call_status.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/modules/projects/model/member_color.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_agent_badge.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_subagent_view.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_row.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/model/thread_tool_total.dart';
import 'package:keel_ui/src/integrations/chat_elements/src/ui/thread_report_presentation.dart';

/// Los tonos propios de los elementos del chat, derivados de [AppColors] y de la
/// paleta de miembros como los de [ThreadTones].
abstract final class TimelineTones {
  static final runningHalo = AppColors.brass.withValues(alpha: 0.2);
  static final noticeWash = AppColors.brass.withValues(alpha: 0.06);
  static final noticeEdge = AppColors.brass.withValues(alpha: 0.3);
  static final serviceEdge = ThreadTones.serviceInk.withValues(alpha: 0.4);

  /// Cuánto se aclara el color del padre para su subagente.
  static const subagentLift = 0.4;
}

/// La etiqueta de una fila de herramienta, junto al nombre.
enum ToolRowTag { mcp, skill }

extension ToolRowTagPresentation on ToolRowTag {
  String toLabel(AppLocalizations t) => switch (this) {
    ToolRowTag.mcp => t.threadToolTagMcp,
    ToolRowTag.skill => t.threadToolTagSkill,
  };

  Color get ink => switch (this) {
    ToolRowTag.mcp => ThreadTones.serviceInk,
    ToolRowTag.skill => AppColors.brass,
  };

  Color get border => switch (this) {
    ToolRowTag.mcp => TimelineTones.serviceEdge,
    ToolRowTag.skill => ThreadTones.brassEdge,
  };
}

extension ThreadToolRowPresentation on ThreadToolRow {
  /// La clave con que se recuerda si la llamada está desplegada: el id del
  /// proveedor o, si no vino, cuándo empezó.
  String get detailKey => call.id.isEmpty
      ? 'tool:${call.name}:${call.startedAt.microsecondsSinceEpoch}'
      : 'tool:${call.id}';

  /// «Bash», «linear · get_issue», «Skill».
  String get title => switch (category) {
    ThreadToolCategory.mcp || ThreadToolCategory.keel
        when call.server.isNotEmpty =>
      '${call.server} · ${call.tool}',
    ThreadToolCategory.internal ||
    ThreadToolCategory.skill ||
    ThreadToolCategory.mcp ||
    ThreadToolCategory.keel => call.name,
  };

  /// Sobre qué actuó, en una línea.
  String get argsLine => call.target.replaceAll(RegExp(r'\s+'), ' ').trim();

  ToolRowTag? get tag => switch (category) {
    ThreadToolCategory.mcp => ToolRowTag.mcp,
    ThreadToolCategory.skill => ToolRowTag.skill,
    ThreadToolCategory.internal || ThreadToolCategory.keel => null,
  };

  /// Lo que va a la derecha de la fila: «✓ 1627 pasan» si corrió tests,
  /// «✗ 2 fallan» si falló, «…» mientras corre, el resumen o la duración si
  /// no hay nada mejor que decir.
  String toOutcomeLabel(AppLocalizations t) {
    final summary = call.resultSummary.trim();
    return switch ((call.status, isTestRun, summary.isEmpty)) {
      (ToolCallStatus.running, _, _) => t.threadToolRunning,
      (ToolCallStatus.error, _, true) => t.threadToolErrorPlain,
      (ToolCallStatus.error, _, false) => t.threadToolError(summary),
      (ToolCallStatus.ok, true, true) => t.threadToolOkPlain,
      (ToolCallStatus.ok, true, false) => t.threadToolOk(summary),
      (ToolCallStatus.ok, false, false) => summary,
      (ToolCallStatus.ok, false, true) =>
        call.durationMs?.toToolDuration(t) ?? '',
    };
  }

  Color get outcomeInk => switch ((call.status, isTestRun)) {
    (ToolCallStatus.running, _) => AppColors.brass,
    (ToolCallStatus.error, _) => AppColors.errInk,
    (ToolCallStatus.ok, true) => AppColors.added,
    (ToolCallStatus.ok, false) => AppColors.inkFaint,
  };

  String toStatusLabel(AppLocalizations t) => switch (call.status) {
    ToolCallStatus.running => t.threadToolStatusRunning,
    ToolCallStatus.ok => t.threadToolStatusOk,
    ToolCallStatus.error => t.threadToolStatusError,
  };

  String toStartedLabel(AppLocalizations t) =>
      DateFormat.Hms(t.localeName).format(call.startedAt);
}

extension ToolDurationLabel on int {
  /// La duración de una llamada: «820 ms», «0,8 s» no; «1,4 s», «38 min».
  String toToolDuration(AppLocalizations t) => switch (this) {
    < 1000 => t.threadToolMillis(this),
    < 60000 => t.threadToolSeconds(
      NumberFormat('0.0', t.localeName).format(this / 1000),
    ),
    _ => toDurationLabel(t),
  };
}

extension ThreadToolTotalPresentation on ThreadToolTotal {
  bool get isMcp => category == ThreadToolCategory.mcp;
}

extension ThreadToolCategoryPresentation on ThreadToolCategory {
  String toLabel(AppLocalizations t) => switch (this) {
    ThreadToolCategory.internal => t.threadToolCategoryInternal,
    ThreadToolCategory.skill => t.threadToolCategorySkill,
    ThreadToolCategory.mcp => t.threadToolCategoryMcp,
    ThreadToolCategory.keel => t.threadToolCategoryKeel,
  };
}

extension ThreadAgentBadgePresentation on ThreadAgentBadge {
  Color get color => memberColorFor(paletteIndex);

  bool get isKeelAi => name == kKeelAiHandle;
}

extension SubagentColor on Color {
  /// El color del padre, aclarado: la rama es del mismo agente, pero no es
  /// él.
  Color toSubagentTint() =>
      Color.lerp(this, AppColors.ink, TimelineTones.subagentLift) ?? this;
}

extension ThreadSubagentViewPresentation on ThreadSubagentView {
  Color get color => memberColorFor(parentPaletteIndex).toSubagentTint();

  Color get wash => color.withValues(alpha: 0.16);

  /// «2 min · 18 herramientas».
  String toMeta(AppLocalizations t) => [
    durationMs.toDurationLabel(t),
    if (tools.rows.isNotEmpty) t.threadToolCount(tools.rows.length),
  ].join(' · ');

  String toUnfoldLabel(AppLocalizations t) => tools.rows.isEmpty
      ? t.threadSubagentShowAll
      : t.threadSubagentShowTools(tools.rows.length);
}
