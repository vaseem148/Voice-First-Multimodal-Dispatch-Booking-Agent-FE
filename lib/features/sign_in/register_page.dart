import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/focus_soon.dart';
import 'package:nida_app/features/parts/phone_field.dart';
import 'package:nida_app/features/parts/phone_number.dart';
import 'package:nida_app/features/sign_in/email_field.dart';
import 'package:nida_app/features/sign_in/entry_attempt.dart';
import 'package:nida_app/features/sign_in/entry_card.dart';
import 'package:nida_app/features/sign_in/entry_draft.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';

/// An account of one's own: a name, a phone for the technician, an e-mail address and a password that only has to be long.
class RegisterPage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

enum _Field { name, phone, email, password }

class _RegisterPageState extends ConsumerState<RegisterPage> with EntryAttempt {
  static const _shortest = 10;
  static const _longest = 128;

  late final EntryDraft _draft = ref.read(entryDraftProvider);
  late final _name = TextEditingController(text: _draft.name);
  late final _phone = TextEditingController(text: _draft.phone);
  late final _email = TextEditingController(text: _draft.email);
  final _password = TextEditingController();
  final Map<_Field, FocusNode> _focus = {for (final field in _Field.values) field: FocusNode()};
  bool _isChecked = false;

  /// An address that has an account already. It stays wrong until another one stands there.
  String? _taken;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => _draft.name = _name.text);
    _phone.addListener(() => _draft.phone = _phone.text);
    _email.addListener(() => _draft.email = _email.text);
  }

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _password]) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _isTaken => _taken != null && _email.text.trim() == _taken;

  /// Letters as people count them: an emoji is one, for the server as well.
  int get _length => _password.text.characters.length;

  String? _wrong(_Field field) {
    final (words, format) = (context.words, context.format);
    if (field == _Field.email && _isTaken) return words.problemEmailTaken;
    if (_isChecked) {
      final problem = switch (field) {
        _Field.name => _name.text.trim().isEmpty ? words.fieldMissing : null,
        _Field.phone when _phone.text.trim().isEmpty => words.fieldMissing,
        _Field.phone when phoneOf(_phone.text) == null => words.fieldPhoneFormat('\u2066${PhoneField.example}\u2069'),
        _Field.phone => null,
        _Field.email => emailProblem(words, _email.text),
        _Field.password when _length < _shortest => words.fieldTooShort(format.number(_shortest)),
        _Field.password when _length > _longest => words.fieldTooLong(format.number(_longest)),
        _Field.password => null,
      };
      if (problem != null) return problem;
    }
    if (failure case final Refused refused) {
      if (refused.field(field.name) case final told?) {
        final limit = field == _Field.password ? (told.code == .tooLong ? _longest : _shortest) : null;
        return context.explainField(told, limit: limit, example: PhoneField.example);
      }
    }
    return null;
  }

  /// To the first field that is not right yet. False when there is none.
  bool _goToWrong() {
    for (final field in _Field.values) {
      if (_wrong(field) == null) continue;
      focusSoon(_focus[field]!);
      return true;
    }
    return false;
  }

  void _register() {
    setState(() => _isChecked = true);
    if (_goToWrong()) return;
    final language = context.language;
    unawaited(
      attempt(
        (access) => access.register(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: phoneOf(_phone.text)!,
          password: _password.text,
          language: language,
        ),
        onFailure: (failure) {
          if (failure case Refused(code: ProblemCode.emailTaken)) setState(() => _taken = _email.text.trim());
          _goToWrong();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(entryDraftProvider);
    final words = context.words;
    const gap = SizedBox(height: Space.x4);
    return EntryCard(
      title: words.newAccount,
      children: [
        AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NField(
                label: words.fieldName,
                controller: _name,
                focusNode: _focus[_Field.name],
                error: _wrong(_Field.name),
                autofocus: context.isWide && _name.text.isEmpty,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                inputFormatters: [LengthLimitingTextInputFormatter(80)],
                onChanged: written,
              ),
              gap,
              PhoneField(
                controller: _phone,
                focusNode: _focus[_Field.phone],
                error: _wrong(_Field.phone),
                textInputAction: TextInputAction.next,
                onChanged: written,
              ),
              gap,
              EmailField(
                controller: _email,
                focusNode: _focus[_Field.email]!,
                error: _wrong(_Field.email),
                autofillHints: const [AutofillHints.email, AutofillHints.newUsername],
                onChanged: written,
              ),
              if (_isTaken)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: NButton.bare(
                    words.signInInstead,
                    size: ButtonSize.small,
                    onPressed: () => openCard(context, Paths.signIn),
                  ),
                ),
              gap,
              NField(
                label: words.fieldPassword,
                controller: _password,
                focusNode: _focus[_Field.password],
                error: _wrong(_Field.password),
                help: words.passwordHelp,
                secret: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: written,
                onSubmitted: (_) => _register(),
              ),
              const SizedBox(height: Space.x2),
              _LengthBar(_length / _shortest),
            ],
          ),
        ),
        const SizedBox(height: Space.x5),
        entryButton(
          words.createAccount,
          onPressed: _register,
          isSaid: _Field.values.any((field) => _wrong(field) != null),
        ),
        const SizedBox(height: Space.x2),
        Center(child: NButton.bare(words.haveAccount, onPressed: () => openCard(context, Paths.signIn))),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: Space.x3),
          child: NLine(),
        ),
        // Here people leave their real name and phone, so it is said once more.
        Text(words.notReal, style: context.type.small.copyWith(color: context.colors.inkSoft)),
      ],
    );
  }
}

/// How much of the shortest password is there. The words above it say the same, so a screen reader does not hear of it.
class _LengthBar extends StatelessWidget {
  const new(this.share);

  final double share;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 5,
      alignment: AlignmentDirectional.centerStart,
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: colors.sunken),
      child: AnimatedFractionallySizedBox(
        duration: context.isStill ? Duration.zero : Motion.quick,
        alignment: AlignmentDirectional.centerStart,
        widthFactor: share.clamp(0, 1),
        heightFactor: 1,
        child: DecoratedBox(
          decoration: ShapeDecoration(shape: const StadiumBorder(), color: share < 1 ? colors.seaDeep : colors.good),
        ),
      ),
    );
  }
}
