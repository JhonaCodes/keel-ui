import 'package:flutter/material.dart';

import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/form_panel.dart';
import 'package:keel_ui/src/modules/memory/ui/widget/memory_kind_label.dart';
import 'package:keel_ui/src/modules/memory/viewmodel/memories_viewmodel.dart';

Future<void> openMemoryFormScreen(
  BuildContext context, {
  required String projectId,
  ProjectMemory? initial,
}) => showFormPanel<void>(
  context,
  child: MemoryFormScreen(projectId: projectId, initial: initial),
);

/// One memory of a project, new or existing.
class MemoryFormScreen extends StatefulWidget {
  const MemoryFormScreen({super.key, required this.projectId, this.initial});

  final String projectId;
  final ProjectMemory? initial;

  @override
  State<MemoryFormScreen> createState() => _MemoryFormScreenState();
}

class _MemoryFormScreenState extends State<MemoryFormScreen> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _description = TextEditingController(
    text: widget.initial?.description,
  );
  late final _content = TextEditingController(text: widget.initial?.content);
  late MemoryKind _kind = widget.initial?.kind ?? MemoryKind.preference;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final error = await MemoriesService.instance.notifier.save(
      projectId: widget.projectId,
      initial: widget.initial,
      name: _name.text,
      description: _description.text,
      content: _content.text,
      kind: _kind,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initial == null ? t.memoryNewTitle : t.memoryEditTitle,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: FilledButton(onPressed: _submit, child: Text(t.buttonSave)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  autofocus: widget.initial == null,
                  decoration: InputDecoration(
                    labelText: t.formName,
                    border: border,
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<MemoryKind>(
                    showSelectedIcon: false,
                    segments: [
                      for (final kind in MemoryKind.values)
                        ButtonSegment(
                          value: kind,
                          label: Text(memoryKindLabel(kind, t)),
                        ),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (selection) =>
                        setState(() => _kind = selection.single),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _description,
                  maxLength: kMemoryDescriptionMaxChars,
                  decoration: InputDecoration(
                    labelText: t.memoryDescriptionLabel,
                    helperText: t.memoryDescriptionHelp,
                    border: border,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TextField(
                    controller: _content,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      labelText: t.memoryContentLabel,
                      alignLabelWithHint: true,
                      border: border,
                    ),
                  ),
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
