import 'dart:async';

import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/modules/settings/model/app_settings.dart';
import 'package:keel_core/modules/settings/service/settings_store.dart';
import 'package:keel_ui/src/core/services/store_mirror_view_model.dart';

class SettingsViewModel extends StoreMirrorViewModel<AppSettings> {
  SettingsViewModel() : super(SettingsStore.instance);

  Future<void> get ready => SettingsStore.instance.ready;

  void setVaultPath(String path) => SettingsStore.instance.setVaultPath(path);

  /// Si ya se eligió una carpeta para el vault.
  bool get hasVaultFolder => data.vaultPath.trim().isNotEmpty;

  void setVaultRepoUrl(String url) =>
      SettingsStore.instance.setVaultRepoUrl(url);

  void markVaultOnboardingDone() =>
      SettingsStore.instance.markVaultOnboardingDone();

  void setKnowledgeRepoUrl(String url) =>
      SettingsStore.instance.setKnowledgeRepoUrl(url);

  void setTextSize(AppTextSize size) =>
      SettingsStore.instance.setTextSize(size);

  /// ⌘+: un paso más grande, sin pasar del último.
  void growText() => setTextSize(data.textSize.bigger);

  /// ⌘−: un paso más chico, sin bajar del de hoy.
  void shrinkText() => setTextSize(data.textSize.smaller);

  /// ⌘0: vuelve al tamaño de hoy.
  void resetText() => setTextSize(AppTextSize.normal);

  void setChatFontScale(double scale) =>
      SettingsStore.instance.setChatFontScale(scale);

  /// El rango del tamaño del chat: de 80 % a 140 %, de a 5 %.
  static const chatFontScaleMin = 0.8;
  static const chatFontScaleMax = 1.4;
  static const chatFontScaleSteps = 12;

  static const spanishLanguage = 'es_CO';
  static const englishLanguage = 'en';

  /// El idioma que muestra el selector: cualquier variante de español cae
  /// en [spanishLanguage]; lo demás, en [englishLanguage].
  String get languageChoice =>
      data.language.startsWith('es') ? spanishLanguage : englishLanguage;

  /// `'en'`, `'es_CO'`, o `''` para seguir el idioma del sistema.
  void setLanguage(String language) =>
      SettingsStore.instance.setLanguage(language);

  /// Lo que elige el selector de idioma; sin elección no cambia nada.
  void chooseLanguage(String? language) {
    if (language case final chosen?) setLanguage(chosen);
  }

  bool isExtraToolEnabled(String tool) => data.extraAllowedTools.contains(tool);

  void applyRestored(AppSettings restored) =>
      SettingsStore.instance.applyRestored(restored);

  void setCodexSettings(CodexSettings codex) =>
      SettingsStore.instance.setCodexSettings(codex);

  void setLayaForAgents(bool enabled) =>
      SettingsStore.instance.setLayaForAgents(enabled);

  void setReaForAgents(bool enabled) =>
      SettingsStore.instance.setReaForAgents(enabled);

  void setExtraToolEnabled(String tool, bool enabled) =>
      SettingsStore.instance.setExtraToolEnabled(tool, enabled);
}

mixin SettingsService {
  static final ReactiveNotifier<SettingsViewModel> instance =
      ReactiveNotifier<SettingsViewModel>(() => SettingsViewModel());
}
