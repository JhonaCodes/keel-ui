/// Cómo se leen los ajustes en pantalla: cada palabra sale de los ARB, y
/// cada decisión de redacción vive acá y no adentro de un `build()`.
library;

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/model/settings_navigation_state.dart';
import 'package:keel_ui/src/modules/settings/model/settings_section.dart';

extension SettingsSectionText on SettingsSection {
  String toLabel(AppLocalizations t) => switch (this) {
    SettingsSection.general => t.settingsSectionGeneral,
    SettingsSection.agents => t.labelAgents,
    SettingsSection.codex => t.settingCodex,
    SettingsSection.laya => t.settingLaya,
    SettingsSection.rea => t.settingRea,
    SettingsSection.jobsApi => t.settingsSectionJobsApi,
    SettingsSection.chatGpt => t.settingsSectionChatGpt,
    SettingsSection.gptMcp => t.settingGptMcp,
    SettingsSection.backup => t.pageTitleBackup,
    SettingsSection.locks => t.settingsSectionLocks,
    SettingsSection.about => t.labelAboutKeel,
  };
}

extension SettingsNavigationStateText on SettingsNavigationState {
  /// Lo que el menú avisa al lado de [section], o null si no hay nada que
  /// avisar.
  String? badgeFor(SettingsSection section, AppLocalizations t) =>
      switch (section) {
        SettingsSection.chatGpt =>
          isChatGptWorkerMissing ? t.settingsBadgeNoWorker : null,
        SettingsSection.locks => lockedCount > 0 ? '$lockedCount' : null,
        SettingsSection.general ||
        SettingsSection.agents ||
        SettingsSection.codex ||
        SettingsSection.laya ||
        SettingsSection.rea ||
        SettingsSection.jobsApi ||
        SettingsSection.gptMcp ||
        SettingsSection.backup ||
        SettingsSection.about => null,
      };
}

extension AppTextSizeText on AppTextSize {
  String toLabel(AppLocalizations t) => switch (this) {
    AppTextSize.normal => t.textSizeNormal,
    AppTextSize.large => t.textSizeLarge,
    AppTextSize.larger => t.textSizeLarger,
  };
}

extension SettingsScaleText on double {
  /// `1.1` → `110 %`.
  String toPercentLabel() => '${(this * 100).round()} %';
}

extension SettingsTokenText on String {
  /// El token con el medio tapado: `kl_9f2c…a71e`. El completo se copia.
  String toMaskedToken() =>
      length <= 12 ? this : '${substring(0, 7)}…${substring(length - 4)}';
}
