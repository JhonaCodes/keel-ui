import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/app_theme.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/integrations/catalog_bridge/catalog_bridge.dart';
import 'package:keel_ui/src/integrations/gpt_mcp_node/gpt_mcp_node.dart';
import 'package:keel_ui/src/integrations/jobs_api/jobs_api.dart';
import 'package:keel_ui/src/integrations/system_vault/system_vault.dart';
import 'package:keel_ui/src/modules/catalog_locks/ui/screen/catalog_locks_screen.dart';
import 'package:keel_ui/src/modules/settings/model/app_settings.dart';
import 'package:keel_ui/src/modules/settings/model/keel_about.dart';
import 'package:keel_ui/src/modules/settings/model/settings_navigation_state.dart';
import 'package:keel_ui/src/modules/settings/model/settings_section.dart';
import 'package:keel_ui/src/modules/settings/ui/settings_presentation.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_section_menu.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/terms_panel.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_navigation_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/viewmodel/settings_viewmodel.dart';

/// Ajustes en dos paneles: el menú de secciones a la izquierda y la sección
/// abierta a la derecha. Más ancho que un formulario porque lleva los dos.
Future<void> openSettingsPanel(BuildContext context) {
  return showFormPanel<void>(context, width: 900, child: const SettingsPanel());
}

class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: SettingsAppBar(title: t.pageTitleSettings),
      body:
          ReactiveViewModelBuilder<
            SettingsNavigationViewModel,
            SettingsNavigationState
          >(
            viewmodel: SettingsNavigationService.instance.notifier,
            build: (navigation, viewmodel, keep) => Row(
              crossAxisAlignment: .stretch,
              children: [
                SettingsSectionMenu(
                  state: navigation,
                  onSelect: viewmodel.select,
                ),
                Expanded(
                  child: _SettingsSectionPane(
                    section: navigation.section,
                    lockedCount: navigation.lockedCount,
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

/// La sección abierta, a la derecha del menú.
class _SettingsSectionPane extends StatelessWidget {
  const _SettingsSectionPane({
    required this.section,
    required this.lockedCount,
  });

  final SettingsSection section;
  final int lockedCount;

  @override
  Widget build(BuildContext context) => switch (section) {
    SettingsSection.general => const _GeneralSection(),
    SettingsSection.agents => const _AgentsSection(),
    SettingsSection.codex => const _CodexSection(),
    SettingsSection.laya => const _LayaSection(),
    SettingsSection.rea => const _ReaSection(),
    SettingsSection.jobsApi => const _JobsApiSection(),
    SettingsSection.chatGpt => const ChatGptCatalogSection(),
    SettingsSection.gptMcp => const GptMcpSection(),
    SettingsSection.backup => const VaultBackupPage(),
    SettingsSection.locks => _LocksSection(count: lockedCount),
    SettingsSection.about => const _AboutKeel(),
  };
}

/// Letra de la app, letra del chat e idioma.
class _GeneralSection extends StatelessWidget {
  const _GeneralSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) => SettingsPane(
        title: t.settingsSectionGeneral,
        children: [
          SettingsCard(
            children: [
              SettingsRow(
                label: t.settingAppTextSize,
                help: t.settingAppTextSizeHint,
                controls: [
                  SettingsSegmented<AppTextSize>(
                    options: [
                      ...AppTextSize.values.map(
                        (size) => (size, size.toLabel(t)),
                      ),
                    ],
                    selected: settings.textSize,
                    onSelected: viewmodel.setTextSize,
                  ),
                ],
              ),
              SettingsRow(
                label: t.settingChatTextSize,
                help: t.settingsChatTextSizeHelp,
                controls: [_ChatScaleSlider(scale: settings.chatFontScale)],
              ),
              SettingsRow(
                label: t.settingLanguage,
                controls: [_LanguageDropdown(choice: viewmodel.languageChoice)],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatScaleSlider extends StatelessWidget {
  const _ChatScaleSlider({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: .min,
    children: [
      SizedBox(
        width: 180,
        child: Slider(
          value: scale,
          min: SettingsViewModel.chatFontScaleMin,
          max: SettingsViewModel.chatFontScaleMax,
          divisions: SettingsViewModel.chatFontScaleSteps,
          label: scale.toPercentLabel(),
          onChanged: SettingsService.instance.notifier.setChatFontScale,
        ),
      ),
      SizedBox(
        width: 52,
        child: Text(
          scale.toPercentLabel(),
          textAlign: .end,
          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
        ),
      ),
    ],
  );
}

/// Selector del idioma persistido de la aplicación.
class _LanguageDropdown extends StatelessWidget {
  const _LanguageDropdown({required this.choice});

  final String choice;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return DropdownButton<String>(
      value: choice,
      isDense: true,
      underline: const SizedBox.shrink(),
      borderRadius: BorderRadius.circular(8),
      dropdownColor: AppColors.raise,
      style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
      items: [
        DropdownMenuItem(
          value: SettingsViewModel.spanishLanguage,
          child: Text(t.languageSpanish),
        ),
        DropdownMenuItem(
          value: SettingsViewModel.englishLanguage,
          child: Text(t.languageEnglish),
        ),
      ],
      onChanged: SettingsService.instance.notifier.chooseLanguage,
    );
  }
}

/// Qué pueden modificar los agentes, para todos a la vez.
class _AgentsSection extends StatelessWidget {
  const _AgentsSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) => SettingsPane(
        title: t.labelAgents,
        children: [
          SettingsCard(
            title: t.settingWritePermissions,
            subtitle: t.descriptionWritePermissions,
            children: [
              SettingsCardBody(
                child: SettingsCheckGrid(
                  children: [
                    ...kAvailableExtraTools.map(
                      (tool) => SettingsCheck(
                        label: tool,
                        value: viewmodel.isExtraToolEnabled(tool),
                        onChanged: (enabled) =>
                            viewmodel.setExtraToolEnabled(tool, enabled),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cómo corre cada turno de codex: permiso, red y disco.
class _CodexSection extends StatelessWidget {
  const _CodexSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) {
        final codex = settings.codex;
        return SettingsPane(
          title: t.settingCodex,
          description: t.descriptionCodexSettings,
          children: [
            SettingsCard(
              children: [
                SettingsRow(
                  label: t.codexAskPermission,
                  help: t.codexAskPermissionHelp,
                  controls: [
                    Switch(
                      value: codex.askPermission,
                      onChanged: (value) => viewmodel.setCodexSettings(
                        codex.copyWith(askPermission: value),
                      ),
                    ),
                  ],
                ),
                SettingsRow(
                  label: t.codexNetworkAccess,
                  help: t.codexNetworkAccessHelp,
                  controls: [
                    Switch(
                      value: codex.networkAccess,
                      onChanged: (value) => viewmodel.setCodexSettings(
                        codex.copyWith(networkAccess: value),
                      ),
                    ),
                  ],
                ),
                SettingsRow(
                  label: t.codexFullDiskAccess,
                  help: t.codexFullDiskAccessHelp,
                  controls: [
                    Switch(
                      value: codex.fullDiskAccess,
                      onChanged: (value) => viewmodel.setCodexSettings(
                        codex.copyWith(fullDiskAccess: value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Laya: si los agentes la pueden usar. El usuario la usa siempre.
class _LayaSection extends StatelessWidget {
  const _LayaSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) => SettingsPane(
        title: t.settingLaya,
        description: t.descriptionLayaSettings,
        children: [
          SettingsCard(
            children: [
              SettingsRow(
                label: t.layaForAgents,
                help: t.layaForAgentsHelp,
                controls: [
                  Switch(
                    value: settings.layaForAgents,
                    onChanged: viewmodel.setLayaForAgents,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// REA: si los agentes lo reciben. Apagado, ningún turno lo tiene, ni los
/// pasos del workflow `rea` ni un MCP externo llamado `rea`.
class _ReaSection extends StatelessWidget {
  const _ReaSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<SettingsViewModel, AppSettings>(
      viewmodel: SettingsService.instance.notifier,
      build: (settings, viewmodel, keep) => SettingsPane(
        title: t.settingRea,
        description: t.descriptionReaSettings,
        children: [
          SettingsCard(
            children: [
              SettingsRow(
                label: t.reaForAgents,
                help: t.reaForAgentsHelp,
                controls: [
                  Switch(
                    value: settings.reaForAgents,
                    onChanged: viewmodel.setReaForAgents,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// La API local para schedulers externos: si corre, dónde, y su token.
class _JobsApiSection extends StatelessWidget {
  const _JobsApiSection();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ReactiveViewModelBuilder<JobsApiViewModel, JobsApiState>(
      viewmodel: JobsApiService.instance.notifier,
      build: (api, viewmodel, keep) => SettingsPane(
        title: t.settingsSectionJobsApi,
        description: t.descriptionScheduledJobsApi,
        children: [
          SettingsCard(
            children: [
              if (api.port case final port?) ...[
                SettingsRow(
                  label: t.settingsStatusLabel,
                  help: t.messageApiUrl(port),
                  controls: [
                    CatalogPill(
                      label: t.settingsJobsApiRunning,
                      tone: CatalogTone.green,
                    ),
                  ],
                ),
                SettingsRow(
                  label: t.settingsTokenLabel,
                  detail: SettingsToken(text: api.token.toMaskedToken()),
                  controls: [
                    _CopyTextAction(text: api.token),
                    CatalogTextAction(
                      label: t.settingsRegenerate,
                      onPressed: viewmodel.regenerateToken,
                    ),
                  ],
                ),
              ] else
                SettingsRow(
                  label: t.settingsStatusLabel,
                  help: t.messageApiNotRunning,
                  controls: [
                    CatalogPill(
                      label: t.settingsJobsApiStopped,
                      tone: CatalogTone.faint,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// «Copiar»: lleva [text] al portapapeles y lo confirma abajo.
class _CopyTextAction extends StatelessWidget {
  const _CopyTextAction({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return CatalogTextAction(
      label: t.chatCopy,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(ClipboardData(text: text));
        messenger.showSnackBar(
          SnackBar(content: Text(t.messageCopiedToClipboard)),
        );
      },
    );
  }
}

/// Cuántos elementos hay bloqueados, y la lista completa a un clic.
class _LocksSection extends StatelessWidget {
  const _LocksSection({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsPane(
      title: t.labelLockedElements,
      description: t.descriptionLockedElements,
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: t.settingsLockedCount(count),
              controls: [
                CatalogTextAction(
                  label: t.buttonViewLocked,
                  onPressed: () => openCatalogLocksPanel(context),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// Quién hizo esto, dónde se habla de esto, y con qué permiso se usa.
///
/// El aviso de licencia va acá y no escondido en un archivo del repositorio
/// porque es lo único que ve quien recibe la app compilada: el `LICENSE` lo
/// lee quien clona, y quien clona no es a quien hay que avisarle.
class _AboutKeel extends StatelessWidget {
  const _AboutKeel();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SettingsPane(
      title: t.labelAboutKeel,
      children: [
        SettingsCard(
          children: [
            SettingsRow(
              label: t.settingsAboutCommunity,
              help: KeelAbout.community,
              controls: [
                CatalogTextAction(
                  label: t.buttonOpen,
                  onPressed: () => openExternalUrl(KeelAbout.community),
                ),
              ],
            ),
            SettingsRow(
              label: t.settingsAboutWebsite,
              help: KeelAbout.website,
              controls: [
                CatalogTextAction(
                  label: t.buttonOpen,
                  onPressed: () => openExternalUrl(KeelAbout.website),
                ),
              ],
            ),
            SettingsRow(
              label: t.pageTitleTermsOfUse,
              controls: [
                CatalogTextAction(
                  label: t.buttonOpen,
                  onPressed: () => openTermsPanel(context),
                ),
              ],
            ),
          ],
        ),
        const SettingsCard(
          children: [
            SettingsCardBody(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: .start,
                spacing: 6,
                children: [
                  CatalogDetailText(KeelAbout.copyright, soft: true),
                  CatalogDetailText(KeelAbout.licenseNotice, soft: true),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
