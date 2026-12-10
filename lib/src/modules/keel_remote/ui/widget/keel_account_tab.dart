import 'package:flutter/material.dart';
import 'package:reactive_notifier/reactive_notifier.dart';

import 'package:keel_ui/l10n/generated/app_localizations.dart';
import 'package:keel_ui/src/core/ui/catalog/catalog_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/model/keel_account_state.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/keel_remote_presentation.dart';
import 'package:keel_ui/src/modules/keel_remote/ui/widget/keel_remote_parts.dart';
import 'package:keel_ui/src/modules/keel_remote/viewmodel/keel_account_viewmodel.dart';
import 'package:keel_ui/src/modules/settings/ui/widget/settings_parts.dart';

/// «Conexión»: signing this machine in to the person's own Keel API, or
/// out. «Esta PC como nodo» has its own part of the Keel section.
class KeelAccountTab extends StatelessWidget {
  const KeelAccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ReactiveViewModelBuilder<KeelAccountViewModel, KeelAccountState>(
      viewmodel: KeelAccountService.instance.notifier,
      build: (account, viewmodel, keep) => SettingsPane(
        description: AppLocalizations.of(context).keelApiIntro,
        children: [_AccountCard(account: account)],
      ),
    );
  }
}

/// The connection as a status card: who is signed in and where, with the
/// way out; or the sign-in form while nobody is.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});

  final KeelAccountState account;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final connection = account.connection;
    return SettingsCard(
      busy: account.isSigningIn,
      children: [
        SettingsStatusHeader(
          headline: account.headline(t),
          pill: CatalogPill(
            label: connection.pillLabel(t),
            tone: connection.tone,
          ),
          actions: [
            if (account.isSignedIn)
              CatalogTextAction(
                label: t.keelApiSignOut,
                onPressed: KeelAccountService.instance.notifier.signOut,
              ),
          ],
        ),
        if (account.isSignedIn) ...[
          SettingsFactRow(label: t.keelApiServerLabel, value: account.host),
          if (account.deviceName case final device?)
            SettingsFactRow(label: t.remoteDeviceLabel, value: device),
        ] else
          SettingsCardBody(child: _SignInForm(account: account)),
      ],
    );
  }
}

/// Server, username, password and authenticator code. The password and the
/// code are write-only: never prefilled, cleared after every attempt.
class _SignInForm extends StatefulWidget {
  const _SignInForm({required this.account});

  final KeelAccountState account;

  @override
  State<_SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<_SignInForm> {
  late final _server = TextEditingController(text: widget.account.origin);
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _server.dispose();
    _username.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final password = _password.text;
    final code = _code.text;
    _password.clear();
    _code.clear();
    await KeelAccountService.instance.notifier.signIn(
      origin: _server.text,
      username: _username.text,
      password: password,
      code: code,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final account = widget.account;
    final busy = account.isSigningIn;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          SettingsTextField(
            controller: _server,
            enabled: !busy,
            keyboardType: TextInputType.url,
            label: t.keelApiServerLabel,
          ),
          SettingsTextField(
            controller: _username,
            enabled: !busy,
            autofillHints: const [AutofillHints.username],
            label: t.keelApiUsernameLabel,
          ),
          SettingsTextField(
            controller: _password,
            enabled: !busy,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            label: t.keelApiPasswordLabel,
          ),
          SettingsTextField(
            controller: _code,
            enabled: !busy,
            isSensitive: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            label: t.keelApiCodeLabel,
            onSubmitted: (_) => _submit(),
          ),
          if (account.failure case final failure?)
            KeelFailureText(failure: failure),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: CatalogDetailText(t.keelApiCredentialsNote, soft: true),
              ),
              CatalogTextAction(
                label: t.keelApiSignIn,
                primary: true,
                onPressed: busy ? null : _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
