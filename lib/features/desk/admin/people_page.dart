import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/admin/form_parts.dart';
import 'package:nida_app/features/desk/lists/list_parts.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/l10n/desk_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/board.dart';
import 'package:nida_app/state/desk_admin.dart';

const List<Role> _staff = [Role.technician, Role.dispatcher, Role.admin];

/// Who works here. A row opens the person.
class PeoplePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final ask = context.deskAddress.queryParameters;
    final role = Role.read(ask['role']);
    final query = (
      role: _staff.contains(role) ? role : null,
      text: ask['q'] ?? '',
      page: int.tryParse(ask['page'] ?? '') ?? 1,
    );
    final people = ref.watch(peopleProvider(query));
    void clear() => context.ask({'role': null, 'q': null, 'page': null});
    return DeskSheet(
      title: words.navPeople,
      subtitle: people.value == null ? null : words.total(context.format.number(people.value!.total)),
      actions: [
        NButton(
          words.newPerson,
          icon: NIcons.plus,
          size: ButtonSize.small,
          onPressed: () =>
              unawaited(showNSheet<void>(context, title: words.newPerson, builder: (context) => const NewPersonForm())),
        ),
      ],
      under: ListFilters(
        search: ListSearch(
          text: query.text,
          label: words.searchPeople,
          onChanged: (text) => context.askQuietly({'q': text, 'page': null}),
        ),
        onClear: query.role == null ? null : clear,
        filters: [
          FilterMenu<Role>(
            label: words.columnRole,
            value: query.role,
            choices: _staff,
            nameOf: context.roleOf,
            onChanged: (role) => context.ask({'role': role?.code, 'page': null}),
          ),
        ],
      ),
      child: Loaded<UserPage>(
        value: people,
        again: () => ref.invalidate(peopleProvider(query)),
        bones: const ListBones(),
        builder: (context, page, {required fresh}) => page.items.isEmpty
            ? ListEmpty(text: query.text, filtered: query.role != null, empty: words.boardAllWell, onClear: clear)
            : Column(
                children: [
                  _Rows(page.items),
                  Pager(
                    page: page.page,
                    total: page.total,
                    rows: page.limit,
                    onPage: (page) => context.ask({'page': page == 1 ? null : '$page'}),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const new(this.people);

  final List<User> people;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final small = context.type.small;
    void open(User it) => unawaited(
      showNSheet<void>(context, title: context.local(it.name), width: 440, builder: (context) => PersonSheet(it)),
    );
    String seen(User it) => switch (it.lastSeenAt) {
      final at? => '${format.dayShort(at)} ${format.time24(at)}',
      null => words.neverSignedIn,
    };
    Widget active(User it) => it.disabled ? NBadge.warn(words.accountOff) : NBadge.good(words.accountOn);
    return ListRows<User>(
      label: words.navPeople,
      rows: people,
      onOpen: open,
      isOpen: (_) => false,
      columns: (width) => [
        NColumn(
          words.columnName,
          flex: 3,
          cell: (context, it) => Text(context.local(it.name), style: context.type.strong.copyWith(fontSize: 14.5)),
        ),
        NColumn(words.columnRole, flex: 2, cell: (context, it) => Text(context.roleOf(it.role), style: small)),
        NColumn(words.fieldEmail, flex: 4, cell: (context, it) => Ltr(it.email, style: small)),
        NColumn(
          words.columnUnit,
          width: 84,
          cell: (context, it) => it.unit == null ? Text('–', style: small) : Ltr(it.unit!.code, style: small),
        ),
        if (width > 860)
          NColumn(words.columnLastSignIn, width: 140, cell: (context, it) => Text(seen(it), style: small.tabular)),
        NColumn(words.columnActive, width: 116, cell: (context, it) => active(it)),
      ],
      row: (context, it) => NRow(
        title: context.local(it.name),
        subtitle:
            '${context.roleOf(it.role)}${it.unit == null ? '' : ' \u2066${it.unit!.code}\u2069'}\n\u2066${it.email}\u2069',
        trailing: active(it),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: Space.x3),
        onPressed: () => open(it),
      ),
    );
  }
}

/// One person: afterwards only the role can be changed, and the account can be switched off and on.
class PersonSheet extends ConsumerStatefulWidget {
  const new(this.person, {super.key});

  final User person;

  @override
  ConsumerState<PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends ConsumerState<PersonSheet> with Doing {
  late User _known = widget.person;
  late Role _role = _known.role;

  Future<void> _change(Object what, {Role? role, bool? disabled}) async {
    final done = await act(what, () async {
      final person = await ref
          .read(apiProvider)
          .updateUser(
            id: _known.id,
            body: UpdateUserRequest(version: _known.version, role: role, disabled: disabled),
          );
      if (mounted) setState(() => _known = person);
    });
    if (!mounted) return;
    ref.invalidate(peopleProvider);
    if (done) {
      _role = _known.role;
      showNToast(context, context.words.saved, icon: NIcons.check);
      return;
    }
    // Somebody was faster: what they have made of it is shown, and the next tap goes on from there.
    if (failure case final Refused refused when refused.code == ProblemCode.conflict) {
      if (refused.detail<Json>('current') case final current?) {
        setState(() {
          _known = User.fromJson(current);
          _role = _known.role;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final failure = this.failure;
    final phone = _known.phone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Facts([
          Fact(NIcons.user, context.roleOf(_known.role)),
          Fact(NIcons.send, _known.email, ltr: true),
          if (phone != null) Fact(NIcons.phone, phone, ltr: true),
          if (_known.unit case final unit?) Fact(NIcons.van, '\u2066${unit.code}\u2069 ${context.local(unit.name)}'),
          Fact(NIcons.clock, switch (_known.lastSeenAt) {
            final at? => '${words.columnLastSignIn}: ${format.dayShort(at)} ${format.time24(at)}',
            null => '${words.columnLastSignIn}: ${words.neverSignedIn}',
          }),
        ]),
        const SizedBox(height: Space.x5),
        if (_known.sharedDemo)
          Text(words.problemDemoReadOnly, style: context.type.small.copyWith(color: context.colors.inkSoft))
        else ...[
          Text(words.columnRole, style: context.type.small.copyWith(color: context.colors.inkSoft)),
          const SizedBox(height: Space.x2),
          _RoleChoice(value: _role, onChanged: doing != null ? null : (role) => setState(() => _role = role)),
          const SizedBox(height: Space.x5),
          if (failure != null) ...[FailureNote(failure), const SizedBox(height: Space.x3)],
          NButton(
            words.save,
            expand: true,
            busy: doing == 'role',
            onPressed: doing == null && _role != _known.role ? () => _change('role', role: _role) : null,
          ),
          const SizedBox(height: Space.x2),
          NButton.mist(
            _known.disabled ? words.switchOn : words.switchOff,
            danger: !_known.disabled,
            expand: true,
            busy: doing == 'account',
            onPressed: doing == null ? () => _change('account', disabled: !_known.disabled) : null,
          ),
        ],
      ],
    );
  }
}

class _RoleChoice extends StatelessWidget {
  const new({required this.value, required this.onChanged});

  final Role? value;
  final ValueChanged<Role>? onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: Space.x2,
    runSpacing: Space.x2,
    children: [
      for (final role in _staff)
        NChip(
          context.roleOf(role),
          selected: role == value,
          flat: true,
          onPressed: onChanged == null ? null : () => onChanged!(role),
        ),
    ],
  );
}

/// A new colleague. The role comes first, because everything else depends on it.
class NewPersonForm extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<NewPersonForm> createState() => _NewPersonFormState();
}

class _NewPersonFormState extends ConsumerState<NewPersonForm> with Doing {
  static const _leastPassword = 10;
  static final _mail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _number = RegExp(r'^\+[1-9][0-9]{7,14}$');
  static const _exampleNumber = '+971501234567';

  final _name = TextEditingController();
  final _nameAr = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  Role? _role;
  Unit? _unit;
  bool _checked = false;

  @override
  void dispose() {
    for (final field in [_name, _nameAr, _email, _phone, _password]) {
      field.dispose();
    }
    super.dispose();
  }

  String get _dialled => plainNumber(_phone.text).replaceAll(RegExp('[()-]'), '');

  /// What is wrong with a field, by its name in the contract: found here before anything is sent, or told by the server.
  String? _wrong(String field) {
    final words = context.words;
    if (_checked) {
      final problem = switch (field) {
        'name' when _name.text.trim().isEmpty => words.fieldMissing,
        'email' when _email.text.trim().isEmpty => words.fieldMissing,
        'email' when !_mail.hasMatch(_email.text.trim()) => words.fieldEmailFormat,
        'phone' when _phone.text.trim().isNotEmpty && !_number.hasMatch(_dialled) => words.fieldPhoneFormat(
          '\u2066$_exampleNumber\u2069',
        ),
        'password' when _password.text.length < _leastPassword => words.fieldTooShort(
          context.format.number(_leastPassword),
        ),
        _ => null,
      };
      if (problem != null) return problem;
    }
    if (failure case final Refused refused) {
      if (field == 'email' && refused.code == ProblemCode.emailTaken) return words.problemEmailTaken;
      final told = refused.field(field);
      if (told != null) {
        return context.explainField(
          told,
          limit: field == 'password' ? _leastPassword : null,
          example: field == 'phone' ? _exampleNumber : null,
        );
      }
    }
    return null;
  }

  void _suggest() {
    // Without letters and digits that look alike. Four groups can be read out on the phone.
    const letters = 'abcdefghjkmnpqrstuvwxyz23456789';
    final dice = math.Random.secure();
    String group() => [for (var i = 0; i < 4; i++) letters[dice.nextInt(letters.length)]].join();
    setState(() => _password.text = [for (var i = 0; i < 4; i++) group()].join('-'));
  }

  /// A remark goes as soon as its field is put right, and so does what the server said about the last attempt.
  void _typed(String _) => setState(() => failure = null);

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _password.text));
    if (mounted) showNToast(context, context.words.copied, icon: NIcons.check);
  }

  Future<void> _create() async {
    final role = _role;
    setState(() {
      _checked = true;
      failure = null;
    });
    if (role == null || ['name', 'email', 'phone', 'password'].any((field) => _wrong(field) != null)) return;
    if (role == Role.technician && _unit == null) return;
    final navigator = Navigator.of(context);
    final arabic = _nameAr.text.trim();
    User? person;
    await act('create', () async {
      person = await ref
          .read(apiProvider)
          .createUser(
            body: CreateUserRequest(
              role: role,
              name: _name.text.trim(),
              nameAr: arabic.isEmpty ? null : arabic,
              email: _email.text.trim(),
              phone: _dialled.isEmpty ? null : _dialled,
              password: _password.text,
              unitId: role == Role.technician ? _unit?.id : null,
            ),
          );
    });
    if (!mounted || person == null) return;
    ref.invalidate(peopleProvider);
    unawaited(ref.read(boardProvider.notifier).load());
    showNToast(context, context.words.personAdded(context.local(person!.name)), icon: NIcons.check);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final small = context.type.small.copyWith(color: context.colors.inkSoft);
    final failure = this.failure;
    final idle = doing == null;
    // What belongs to a field stands at the field.
    final elsewhere = switch (failure) {
      final Refused refused => refused.code != ProblemCode.emailTaken && refused.problem.fields.isEmpty,
      null => false,
      _ => true,
    };
    const gap = SizedBox(height: Space.x4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(words.columnRole, style: small),
        const SizedBox(height: Space.x2),
        _RoleChoice(value: _role, onChanged: idle ? (role) => setState(() => _role = role) : null),
        if (_checked && _role == null) _Wrong(words.fieldMissing),
        if (_role == Role.technician) ...[
          gap,
          _UnitChoice(value: _unit, onChanged: idle ? (unit) => setState(() => _unit = unit) : null),
          if (_checked && _unit == null) _Wrong(words.fieldMissing),
        ],
        if (_role != null) ...[
          gap,
          NField(
            label: words.nameEnglish,
            controller: _name,
            error: _wrong('name'),
            enabled: idle,
            maxLength: 80,
            onChanged: _typed,
          ),
          gap,
          NField(
            label: words.nameArabic,
            controller: _nameAr,
            error: _wrong('name_ar'),
            enabled: idle,
            maxLength: 80,
            onChanged: _typed,
          ),
          gap,
          NField(
            label: words.fieldEmail,
            controller: _email,
            error: _wrong('email'),
            keyboardType: TextInputType.emailAddress,
            leftToRight: true,
            enabled: idle,
            onChanged: _typed,
          ),
          gap,
          NField(
            label: words.fieldPhone,
            controller: _phone,
            error: _wrong('phone'),
            example: _exampleNumber,
            keyboardType: TextInputType.phone,
            leftToRight: true,
            enabled: idle,
            onChanged: _typed,
          ),
          gap,
          NField(
            label: words.firstPassword,
            controller: _password,
            error: _wrong('password'),
            help: _password.text.isEmpty ? words.passwordHelp : words.passwordOnce,
            leftToRight: true,
            enabled: idle,
            onChanged: _typed,
          ),
          const SizedBox(height: Space.x2),
          Wrap(
            spacing: Space.x2,
            runSpacing: Space.x2,
            children: [
              NButton.mist(words.suggestPassword, size: ButtonSize.small, onPressed: idle ? _suggest : null),
              NButton.mist(
                words.copy,
                size: ButtonSize.small,
                icon: NIcons.copy,
                onPressed: _password.text.isEmpty ? null : _copy,
              ),
            ],
          ),
          const SizedBox(height: Space.x5),
          if (failure != null && elsewhere) ...[
            FailureNote(failure, again: failure is NoAnswer ? _create : null),
            const SizedBox(height: Space.x3),
          ],
          NButton(words.createAccount, expand: true, busy: !idle, onPressed: idle ? _create : null),
        ],
      ],
    );
  }
}

class _Wrong extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x1),
    child: Text(text, style: context.type.small.copyWith(color: context.colors.bad)),
  );
}

/// The unit that a technician drives. Only one that nobody signs in for yet.
class _UnitChoice extends ConsumerWidget {
  const new({required this.value, required this.onChanged});

  final Unit? value;
  final ValueChanged<Unit>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final small = context.type.small.copyWith(color: context.colors.inkSoft);
    final all = ref.watch(boardProvider.select((now) => now.board?.units.values.toList())) ?? const <Unit>[];
    final free = all.where((unit) => !unit.hasAccount).toList()..sort((a, b) => a.code.compareTo(b.code));
    String name(Unit unit) => '\u2066${unit.code}\u2069 ${context.local(unit.name)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(words.columnUnit, style: small),
        const SizedBox(height: Space.x2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: NMenu(
            title: words.columnUnit,
            items: [
              for (final unit in free)
                NMenuItem(
                  name(unit),
                  icon: unit.id == value?.id ? NIcons.check : null,
                  onPressed: () => onChanged?.call(unit),
                ),
            ],
            builder: (context, open) => NChip(
              value == null ? words.columnUnit : name(value!),
              icon: NIcons.down,
              flat: true,
              selected: value != null,
              onPressed: free.isEmpty || onChanged == null ? null : open,
            ),
          ),
        ),
        const SizedBox(height: Space.x1),
        Text(free.isEmpty ? words.unitsAllTaken : words.unitsWithoutAccount, style: small),
      ],
    );
  }
}
