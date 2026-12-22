import 'package:flutter/material.dart';

import 'package:keel_core/modules/memory/model/project_memory.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_row.dart';
import 'package:keel_ui/src/core/ui/confirm_card.dart';
import 'package:keel_ui/src/modules/memory/ui/screen/memory_form_screen.dart';
import 'package:keel_ui/src/modules/memory/ui/widget/memory_kind_label.dart';
import 'package:keel_ui/src/modules/memory/viewmodel/memories_viewmodel.dart';

/// One memory in the list: its line, and open, its text with who wrote it and
/// when.
class MemoryTile extends StatelessWidget {
  const MemoryTile({super.key, required this.memory});

  final ProjectMemory memory;

  /// From here on the text scrolls inside its block.
  static const _maxLines = 24;

  Future<void> _confirmAndForget(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final confirmed = await confirmWithCard(
      context,
      title: t.memoryForgetTitle,
      body: t.memoryForgetBody(memory.name),
      destructive: true,
    );
    if (confirmed) await MemoriesService.instance.notifier.forget(memory.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final author = memory.author.isEmpty
        ? t.memoryAuthorPerson
        : '@${memory.author}';
    final date = MaterialLocalizations.of(
      context,
    ).formatShortDate(memory.updatedAt);
    return CatalogRow(
      listKey: MemoriesViewModel.listKeyOf(memory.projectId),
      id: memory.id,
      name: memory.name,
      tag: CatalogPill(label: memoryKindLabel(memory.kind, t)),
      meta: TextSpan(text: memory.description),
      actions: [
        CatalogIconAction(
          icon: Icons.edit_outlined,
          tooltip: t.buttonEdit,
          onPressed: () => openMemoryFormScreen(
            context,
            projectId: memory.projectId,
            initial: memory,
          ),
        ),
        CatalogIconAction(
          icon: Icons.delete_outline,
          tooltip: t.buttonDelete,
          danger: true,
          onPressed: () => _confirmAndForget(context),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          // `maxLines` reserves that height even for one line of text.
          CatalogCodeBlock(
            memory.content,
            maxLines: '\n'.allMatches(memory.content).length >= _maxLines
                ? _maxLines
                : null,
          ),
          CatalogDetailText(t.memoryWrittenBy(author, date), soft: true),
        ],
      ),
    );
  }
}
