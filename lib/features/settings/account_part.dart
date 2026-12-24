import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/focus_soon.dart';
import 'package:nida_app/features/parts/phone_field.dart';
import 'package:nida_app/features/parts/phone_number.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';

/// Name and phone. They are sent when somebody says so, and a button for it is only there while something has changed. An account of the demo stays as it is.
class AccountPart extends ConsumerStatefulWidget {
  const new(this.me, {super.key});

  final Me me;

  @override
  ConsumerState<AccountPart> createState() => _AccountPartState();
}

class _AccountPartState extends ConsumerState<AccountPart> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();

  /// What stands in the fields when nobody has changed anything.
  (String, String)? _known;
  bool _busy = false;
  bool _checked = false;
  Failure? _failure;

  bool get _isFixed => widget.me.sharedDemo || widget.me.guest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _take();
  }

  @override
  void didUpdateWidget(AccountPart old) {
    super.didUpdateWidget(old);
    _take();
  }

  /// Something newer from the server comes into the fields, but never over what somebody is writing.
  void _take() {
    final now = (context.local(widget.me.name), shortPhone(widget.me.phone ?? ''));
    if (now == _known) return;
    if (_known == null || _name.text == _known!.$1) _name.text = now.$1;
    if (_known == null || _phone.text == _known!.$2) _phone.text = now.$2;
    _known = now;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  bool get _hasName => _name.text.trim() != _known!.$1;
  bool get _hasPhone {
    if (_phone.text.trim() == _known!.$2) return false;
    final phone = phoneOf(_phone.text);
    // The same number, only written in another way.
    return phone == null || phone != widget.me.phone;
  }

  String? _wrong(String field) {
    final words = context.words;
    if (_checked) {
      if (field == 'name' && _name.text.trim().isEmpty) return words.fieldMissing;
      if (field == 'phone' && _hasPhone && phoneOf(_phone.text) == null) {
        return words.fieldPhoneFormat('\u2066${PhoneField.example}\u2069');
      }
    }
    if (_failure case final Refused refused) {
      if (refused.field(field) case final told?) return context.explainField(told, example: PhoneField.example);
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy || !(_hasName || _hasPhone)) return;
    setState(() {
      _checked = true;
      _failure = null;
    });
    if (_wrong('name') != null) return focusSoon(_nameFocus);
    if (_wrong('phone') != null) return focusSoon(_phoneFocus);
    setState(() => _busy = true);
    try {
      final me = await ref
          .read(apiProvider)
          .updateMe(
            body: UpdateMeRequest(
              name: _hasName ? _name.text.trim() : null,
              phone: _hasPhone ? phoneOf(_phone.text) : null,
            ),
          );
      if (!mounted) return;
      // What the server has made of it is what counts now.
      _known = (_name.text, _phone.text);
      ref.read(accessProvider.notifier).changed(me);
      _checked = false;
      showNToast(context, context.words.saved, icon: NIcons.check);
    } on Failure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final soft = context.type.small.copyWith(color: context.colors.inkSoft);
    void typed(String _) => setState(() => _failure = null);
    final failure = _failure;
    final isAtField = failure is Refused && (failure.field('name') != null || failure.field('phone') != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NField(
          label: words.fieldName,
          controller: _name,
          focusNode: _nameFocus,
          error: _wrong('name'),
          enabled: !_isFixed,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          inputFormatters: [LengthLimitingTextInputFormatter(80)],
          onChanged: typed,
        ),
        const SizedBox(height: Space.x4),
        PhoneField(
          controller: _phone,
          focusNode: _phoneFocus,
          error: _wrong('phone'),
          enabled: !_isFixed,
          textInputAction: TextInputAction.done,
          onChanged: typed,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: Space.x3),
        if (_isFixed) ...[
          Text(words.demoAccount, style: soft),
          if (widget.me.guest) Text(words.settingsGuestGone, style: soft),
        ] else ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Ltr(widget.me.email, style: soft),
          ),
          if (failure != null && !isAtField)
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Semantics(
                liveRegion: true,
                child: Text(context.explain(failure), style: soft.copyWith(color: context.colors.bad)),
              ),
            ),
          ListenableBuilder(
            listenable: Listenable.merge([_name, _phone]),
            builder: (context, _) => !(_hasName || _hasPhone || _busy)
                ? const SizedBox()
                : Padding(
                    padding: const EdgeInsets.only(top: Space.x3),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: NButton(words.save, busy: _busy, onPressed: _busy ? null : _save),
                    ),
                  ),
          ),
        ],
      ],
    );
  }
}
