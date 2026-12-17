import 'package:flutter/material.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_core/integrations/llm/openai_compatible/remote_model_catalog.dart';
import 'package:keel_core/modules/agent_profiles/model/agent_profile.dart';
import 'package:keel_ui/src/modules/agent_profiles/viewmodel/agent_profiles_viewmodel.dart';
import 'package:keel_ui/src/modules/agent_profiles/ui/widget/role_field.dart';
import 'package:keel_core/modules/agents/model/agent_engine.dart';
import 'package:keel_core/modules/agents/model/agent_provider.dart';
import 'package:keel_core/modules/agents/model/agent_model_option.dart';
import 'package:keel_ui/src/modules/mcp_servers/ui/widget/mcp_server_multi_select.dart';
import 'package:keel_core/modules/agents/model/effort_level.dart';
import 'package:keel_core/integrations/hook_delivery/hook_delivery.dart';
import 'package:keel_ui/src/modules/hooks/ui/widget/hook_multi_select.dart';
import 'package:keel_ui/src/modules/rules/ui/widget/rule_multi_select.dart';
import 'package:keel_ui/src/modules/skills/ui/widget/skill_multi_select.dart';
import 'package:keel_ui/src/modules/tools/ui/widget/tool_multi_select.dart';
import 'package:keel_ui/src/modules/agents/ui/widget/engine_chain_editor.dart';
import 'package:keel_ui/src/modules/agents/viewmodel/model_catalog_viewmodel.dart';

Future<void> openAgentProfileFormScreen(
  BuildContext context, {
  AgentProfile? initial,
}) {
  return showFormPanel<void>(
    context,
    child: AgentProfileFormScreen(initial: initial),
  );
}

class AgentProfileFormScreen extends StatefulWidget {
  const AgentProfileFormScreen({super.key, this.initial, this.catalog});

  final AgentProfile? initial;
  final RemoteModelCatalog? catalog;

  @override
  State<AgentProfileFormScreen> createState() => _AgentProfileFormScreenState();
}

class _AgentProfileFormScreenState extends State<AgentProfileFormScreen> {
  late final _nameController = TextEditingController(
    text: widget.initial?.name,
  );
  late final _roleController = TextEditingController(
    text: widget.initial?.role,
  );
  late final _systemPromptController = TextEditingController(
    text: widget.initial?.systemPrompt,
  );
  late List<String> _skills = [...?widget.initial?.skills];
  late List<String> _rules = [...?widget.initial?.rules];
  late List<String> _hooks = [...?widget.initial?.hooks];
  late List<String> _tools = [...?widget.initial?.tools];
  late List<String> _mcpServers = [...?widget.initial?.mcpServers];
  late bool _canManageSystem = widget.initial?.canManageSystem ?? false;
  late AgentProvider _provider =
      widget.initial?.provider ?? AgentProvider.claude;

  /// Normalized against the provider: a codex agent created before the
  /// catalogs were split still carries a Claude alias, and offering it back
  /// would keep a value codex cannot run.
  late String _model = initialModelFor(
    widget.initial?.provider ?? AgentProvider.claude,
    widget.initial?.model ?? kDefaultClaudeModelAlias,
  );
  late String _effort = widget.initial?.effort ?? kDefaultEffortAlias;
  late List<AgentEngine> _fallbackEngines = [
    ...?widget.initial?.fallbackEngines,
  ];
  late Future<List<AgentModelOption>> _models = _loadModels(_provider);
  String? _nameError;
  String? _formError;

  /// The shared catalog, unless a test handed its own.
  Future<List<AgentModelOption>> _loadModels(AgentProvider provider) =>
      widget.catalog?.load(provider) ??
      ModelCatalogService.instance.notifier.load(provider);

  /// The shared catalog's providers, unless a test handed its own. The
  /// stored provider stays listed so the dropdown can start at it.
  List<AgentProvider> _providers() =>
      widget.catalog?.providers(keep: widget.initial?.provider) ??
      ModelCatalogService.instance.notifier.providers(
        keep: widget.initial?.provider,
      );

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    setState(() {
      _nameError = validateAgentProfileName(value.trim());
      _formError = null;
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    final nameError = validateAgentProfileName(name);
    if (nameError != null) {
      setState(() => _nameError = nameError);
      return;
    }

    final viewmodel = AgentProfilesService.instance.notifier;
    final initial = widget.initial;
    final error = initial == null
        ? viewmodel.createProfile(
            name: name,
            role: _roleController.text,
            systemPrompt: _systemPromptController.text,
            skills: _skills,
            rules: _rules,
            hooks: _hooks,
            tools: _tools,
            mcpServers: _mcpServers,
            canManageSystem: _canManageSystem,
            provider: _provider,
            model: _model,
            effort: _effort,
            fallbackEngines: _fallbackEngines,
          )
        : viewmodel.updateProfile(
            initial.id,
            name: name,
            role: _roleController.text,
            systemPrompt: _systemPromptController.text,
            skills: _skills,
            rules: _rules,
            hooks: _hooks,
            tools: _tools,
            mcpServers: _mcpServers,
            canManageSystem: _canManageSystem,
            provider: _provider,
            model: _model,
            effort: _effort,
            fallbackEngines: _fallbackEngines,
          );

    if (error != null) {
      setState(() => _formError = error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initial != null;
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? t.formTitleEditAgent : t.formTitleRegisterAgent,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: FilledButton(
              onPressed: _submit,
              child: Text(isEditing ? t.buttonSave : t.buttonRegister),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameController,
                  autofocus: true,
                  onChanged: _onNameChanged,
                  decoration: InputDecoration(
                    labelText: t.formLabelAgentName,
                    errorText: _nameError,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                RoleField(controller: _roleController),
                const SizedBox(height: 16),
                TextField(
                  controller: _systemPromptController,
                  minLines: 10,
                  maxLines: 28,
                  decoration: InputDecoration(
                    labelText: t.formLabelSystemPrompt,
                    alignLabelWithHint: true,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SkillMultiSelect(
                  selectedNames: _skills,
                  onChanged: (skills) => setState(() => _skills = skills),
                ),
                const SizedBox(height: 16),
                RuleMultiSelect(
                  selectedNames: _rules,
                  onChanged: (rules) => setState(() => _rules = rules),
                ),
                const SizedBox(height: 16),
                HookMultiSelect(
                  selectedNames: _hooks,
                  onChanged: (hooks) => setState(() => _hooks = hooks),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    widget.initial?.name == kKeelAiHandleForHooks
                        ? t.formDescriptionKeelAiHooks
                        : t.formDescriptionHooks,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 16),
                ToolMultiSelect(
                  selectedNames: _tools,
                  onChanged: (tools) => setState(() => _tools = tools),
                ),
                const SizedBox(height: 16),
                McpServerMultiSelect(
                  selectedNames: _mcpServers,
                  onChanged: (servers) => setState(() => _mcpServers = servers),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: Text(t.formMessageCanManageSystem),
                  subtitle: Text(t.formDescriptionManageSystem),
                  contentPadding: EdgeInsets.zero,
                  value: _canManageSystem,
                  onChanged: (value) =>
                      setState(() => _canManageSystem = value),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<AgentProvider>(
                  initialValue: _provider,
                  decoration: InputDecoration(
                    labelText: t.formLabelProvider,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  items: [
                    for (final provider in _providers())
                      DropdownMenuItem(
                        value: provider,
                        child: Text(provider.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    // The two CLIs share no model names, so the current pick
                    // means nothing to the new provider: fall back to its
                    // own default instead of carrying a foreign alias over.
                    setState(() {
                      _provider = value;
                      _model = defaultModelFor(value);
                      _models = _loadModels(value);
                    });
                  },
                ),
                const SizedBox(height: 16),
                // Keyed by provider: a FutureBuilder keeps the previous
                // future's data while the next one loads.
                FutureBuilder<List<AgentModelOption>>(
                  key: ValueKey(_provider),
                  future: _models,
                  builder: (context, snapshot) {
                    final options =
                        (snapshot.data ?? modelOptionsFor(_provider)).including(
                          _provider,
                          _model,
                        );
                    return DropdownButtonFormField<String>(
                      key: ValueKey(_provider),
                      initialValue: _model,
                      decoration: InputDecoration(
                        labelText: t.formLabelModel(_provider.label),
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                        ),
                      ),
                      items: [
                        for (final option in options)
                          DropdownMenuItem(
                            value: option.alias,
                            child: Text(option.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _model = value);
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _effort,
                  decoration: InputDecoration(
                    labelText: t.formLabelEffort,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                  items: [
                    for (final level in kEffortLevels)
                      DropdownMenuItem(
                        value: level.alias,
                        child: Text(level.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _effort = value);
                  },
                ),
                const SizedBox(height: 20),
                EngineChainEditor(
                  engines: _fallbackEngines,
                  catalog: widget.catalog,
                  onChanged: (engines) =>
                      setState(() => _fallbackEngines = engines),
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _formError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
