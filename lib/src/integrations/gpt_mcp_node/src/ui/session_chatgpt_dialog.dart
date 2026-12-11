part of '../../gpt_mcp_node.dart';

class SessionChatGptDialog extends StatefulWidget {
  const SessionChatGptDialog({
    super.key,
    required this.projectId,
    required this.session,
  });
  final String projectId;
  final Session session;

  @override
  State<SessionChatGptDialog> createState() => _SessionChatGptDialogState();
}

class _SessionChatGptDialogState extends State<SessionChatGptDialog> {
  final _draft = TextEditingController();
  late final _thread = KeelPcThread(
    Directory(GptMcpNodeViewModel.workspaceDir),
    widget.projectId,
    widget.session.id,
  );
  List<KeelPcTurn> _turns = [];
  final _answers = <String, String>{};
  Timer? _timer;
  bool _busy = true;
  bool _polling = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      _turns = await _thread.turns();
      await _poll();
      if (mounted) {
        _timer = Timer.periodic(
          const Duration(seconds: 2),
          (_) => unawaited(_poll()),
        );
      }
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _poll() async {
    if (_polling) return;
    _polling = true;
    try {
      for (final turn
          in _turns
              .where((turn) => !_answers.containsKey(turn.directory.path))
              .toList()) {
        final reply = await turn.readReply();
        if (reply != null && mounted) {
          setState(() => _answers[turn.directory.path] = reply);
        }
      }
    } catch (error) {
      if (mounted && _error != error.toString()) {
        setState(() => _error = error.toString());
      }
    } finally {
      _polling = false;
    }
  }

  String _excerpt(String value) => String.fromCharCodes(value.runes.take(2000));

  Future<void> _send([KeelPcTurn? retry]) async {
    if (_busy) return;
    final t = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final node = GptMcpNodeService.instance.notifier;
      await node.refresh();
      final grants =
          node.data.grants
              .where(
                (grant) =>
                    p.equals(grant.path, _thread.directory.path) ||
                    p.isWithin(grant.path, _thread.directory.path),
              )
              .toList()
            ..sort((a, b) => b.path.length.compareTo(a.path.length));
      if (node.data.connection != GptMcpConnection.connected ||
          grants.firstOrNull?.mode != GptAccessMode.write) {
        throw StateError(t.chatPcDisconnected);
      }
      final history = widget.session.messages.reversed
          .where(
            (msg) =>
                (msg.role == ChatRole.user || msg.role == ChatRole.assistant) &&
                msg.text.trim().isNotEmpty,
          )
          .take(8);
      final turn =
          retry ??
          await _thread.send(
            _draft.text,
            context: {
              'projectId': widget.projectId,
              'sessionId': widget.session.id,
              'title': widget.session.title,
              'messages': [
                for (final msg in history.toList().reversed)
                  {'role': msg.role.name, 'text': _excerpt(msg.text)},
              ],
              'chatgpt': [
                for (final old
                    in _turns.reversed
                        .where(
                          (item) => _answers.containsKey(item.directory.path),
                        )
                        .take(4)
                        .toList()
                        .reversed)
                  {
                    'user': _excerpt(old.message),
                    'assistant': _excerpt(_answers[old.directory.path]!),
                  },
              ],
            },
          );
      if (!mounted) return;
      if (retry == null) {
        _turns = [..._turns, turn];
        _draft.clear();
      }
      final dispatched = await turn.sendInBrowser(t);
      if (!dispatched) _error = t.chatPcAlreadySent;
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: const Text('ChatGPT · Keel-PC'),
      content: SizedBox(
        width: 540,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(t.chatPcContext),
            for (final turn in _turns) ...[
              const Divider(),
              SelectableText(
                turn.message,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (_answers[turn.directory.path] case final answer?)
                SelectionArea(child: Text(answer))
              else ...[
                Text(t.chatPcWaiting),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: _busy ? null : () => _send(turn),
                      child: Text(t.chatPcReopen),
                    ),
                    TextButton(
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: turn.prompt)),
                      child: Text(t.chatPcCopy),
                    ),
                  ],
                ),
              ],
            ],
            if (_error case final error?) SelectableText(error),
            TextField(
              controller: _draft,
              minLines: 1,
              maxLines: 4,
              maxLength: 16000,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: t.chatProbeMessage),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
        FilledButton(
          onPressed: _busy || _draft.text.trim().isEmpty ? null : _send,
          child: Text(t.chatProbeSendMessage),
        ),
      ],
    );
  }
}
