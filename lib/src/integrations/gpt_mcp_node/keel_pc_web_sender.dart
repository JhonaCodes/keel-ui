import 'dart:io';
import 'package:flutter/services.dart';
import 'package:keel_core/core/services/external_link_service.dart';
import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'keel_pc_chat_turn.dart';

extension KeelPcWebSender on KeelPcTurn {
  static const _sender = MethodChannel('keel/chatgpt-draft');

  Future<bool> sendInBrowser(AppLocalizations t) {
    return dispatch(
      open: (url) async {
        if (!Platform.isMacOS) throw DraftNotSubmitted(t.chatPcAutoMac);
        try {
          await _sender.invokeMethod<void>('checkPermission');
        } on PlatformException catch (error) {
          if (error.code == 'accessibility') {
            throw DraftNotSubmitted(t.chatPcAccess);
          }
          rethrow;
        }
        await openExternalUrl(url.toString());
      },
      submitDraft: (draft) async {
        try {
          await _sender.invokeMethod<void>('submitDraft', draft);
        } on PlatformException catch (error) {
          if (error.code == 'accessibility') {
            throw DraftNotSubmitted(t.chatPcAccess);
          }
          if (error.code == 'draft' || error.code == 'browser') {
            throw DraftNotSubmitted(t.chatPcNoDraft);
          }
          throw StateError(t.chatPcAlreadySent);
        }
      },
    );
  }
}
