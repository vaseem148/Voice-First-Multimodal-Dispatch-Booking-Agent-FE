import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/focus_soon.dart';
import 'package:nida_app/features/sign_in/email_field.dart';
import 'package:nida_app/features/sign_in/entry_attempt.dart';
import 'package:nida_app/features/sign_in/entry_card.dart';
import 'package:nida_app/features/sign_in/entry_draft.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/config.dart';

/// E-mail and password. Afterwards the router brings everybody to where they wanted to go, or to where their day begins.
class SignInPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> with EntryAttempt {
  late final EntryDraft _draft = ref.read(entryDraftProvider);
  late final _email = TextEditingController(text: _draft.email);
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _isChecked = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(() => _draft.email = _email.text);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _wrong(String field) {
    if (_isChecked) {
      final words = context.words;
      if (field == 'email') {
        if (emailProblem(words, _email.text) case final problem?) return problem;
      } else if (_password.text.isEmpty) {
        return words.fieldMissing;
      }
    }
    if (failure case final Refused refused) {
      if (refused.field(field) case final told?) return context.explainField(told);
    }
    return null;
  }

  void _signIn() {
    setState(() => _isChecked = true);
    if (_wrong('email') != null) return focusSoon(_emailFocus);
    if (_wrong('password') != null) return focusSoon(_passwordFocus);
    unawaited(
      attempt(
        (access) => access.signIn(email: _email.text.trim(), password: _password.text),
        onFailure: _again,
      ),
    );
  }

  /// Back into the password, all of it chosen: the next letter begins a new one.
  void _again(Failure failure) {
    if (_wrong('email') != null) return focusSoon(_emailFocus);
    if (failure is! Refused || failure.problem.status >= 500) return;
    _password.selection = TextSelection(baseOffset: 0, extentOffset: _password.text.length);
    focusSoon(_passwordFocus);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(entryDraftProvider);
    final words = context.words;
    final hasDemo = ref.watch(configProvider).value?.demo ?? true;
    final (email, password) = (_wrong('email'), _wrong('password'));
    return EntryCard(
      title: words.signIn,
      children: [
        AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EmailField(
                controller: _email,
                focusNode: _emailFocus,
                error: email,
                // On a phone the keyboard would hide half of the card before anybody has seen it.
                autofocus: context.isWide && _email.text.isEmpty,
                autofillHints: const [AutofillHints.username, AutofillHints.email],
                onChanged: written,
              ),
              const SizedBox(height: Space.x4),
              NField(
                label: words.fieldPassword,
                controller: _password,
                focusNode: _passwordFocus,
                error: password,
                secret: true,
                autofocus: context.isWide && _email.text.isNotEmpty,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                inputFormatters: [LengthLimitingTextInputFormatter(128)],
                onChanged: written,
                onSubmitted: (_) => _signIn(),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x5),
        entryButton(words.signIn, onPressed: _signIn, isSaid: email != null || password != null),
        const SizedBox(height: Space.x2),
        Center(child: NButton.bare(words.newHere, onPressed: () => openCard(context, Paths.register))),
        if (hasDemo) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.x3),
            child: NLine(),
          ),
          NButton.mist(words.tryDemo, expand: true, onPressed: () => context.open(Paths.welcome)),
        ],
      ],
    );
  }
}
