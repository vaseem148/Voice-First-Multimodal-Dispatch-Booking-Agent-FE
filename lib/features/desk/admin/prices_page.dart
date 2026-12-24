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
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/catalog.dart';
import 'package:nida_app/state/desk_admin.dart';

/// What the company does and what it costs. A row opens the service.
class PricesPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final format = context.format;
    final ask = context.deskAddress.queryParameters;
    final category = Category.read(ask['category']);
    final text = (ask['q'] ?? '').trim();
    final needle = text.toLowerCase();
    final services = ref.watch(allServicesProvider);
    bool fits(Service it) =>
        (category == Category.other || it.category == category) &&
        (needle.isEmpty || it.name.en.toLowerCase().contains(needle) || it.name.ar.contains(needle));
    final shown = services.value?.where(fits).toList();
    void clear() => context.ask({'category': null, 'q': null});
    void open(Service it) =>
        showNSheet<void>(context, title: context.local(it.name), builder: (context) => ServiceForm(it));

    return DeskSheet(
      title: words.navPrices,
      subtitle: shown == null ? null : words.total(format.number(shown.length)),
      under: ListFilters(
        search: ListSearch(
          text: text,
          label: words.searchServices,
          onChanged: (text) => context.askQuietly({'q': text}),
        ),
        onClear: category == Category.other ? null : clear,
        filters: [
          FilterMenu<Category>(
            label: words.columnKind,
            value: category == Category.other ? null : category,
            choices: Category.values.where((it) => it != Category.other).toList(),
            nameOf: context.categoryOf,
            onChanged: (it) => context.ask({'category': it?.code}),
          ),
        ],
      ),
      child: Loaded<List<Service>>(
        value: services,
        again: () => ref.invalidate(allServicesProvider),
        bones: const ListBones(),
        builder: (context, all, {required fresh}) {
          final rows = all.where(fits).toList();
          if (rows.isEmpty) {
            return ListEmpty(
              text: text,
              filtered: category != Category.other,
              empty: words.boardAllWell,
              onClear: clear,
            );
          }
          return _Rows(rows, onOpen: open);
        },
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const new(this.services, {required this.onOpen});

  final List<Service> services;
  final ValueChanged<Service> onOpen;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final small = context.type.small;
    Widget yes(BuildContext context, {required bool value, required String label}) => Semantics(
      label: value ? label : null,
      child: value
          ? NIcon(NIcons.check, size: 20, color: colors.good)
          : Text('–', style: small.copyWith(color: colors.inkSoft)),
    );
    return ListRows<Service>(
      label: words.navPrices,
      rows: services,
      onOpen: onOpen,
      isOpen: (_) => false,
      columns: (width) => [
        NColumn(
          words.columnService,
          flex: 3,
          cell: (context, it) => Row(
            children: [
              NIcon(iconOfService(it.ref), size: 22, color: it.active ? null : colors.inkSoft),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Text(
                  context.local(it.name),
                  style: context.type.strong.copyWith(fontSize: 14.5, color: it.active ? null : colors.inkSoft),
                ),
              ),
            ],
          ),
        ),
        NColumn(
          words.columnKind,
          width: 108,
          cell: (context, it) => Text(context.categoryOf(it.category), style: small),
        ),
        NColumn(
          words.priceOfWork,
          width: 124,
          figures: true,
          cell: (context, it) =>
              Text(format.money(it.priceFils), style: small.copyWith(fontWeight: FontWeight.w600).tabular),
        ),
        NColumn(
          words.columnMinutes,
          width: 76,
          figures: true,
          cell: (context, it) => Text(format.number(it.durationMin), style: small.tabular),
        ),
        if (width > 860) ...[
          NColumn(
            words.urgentVisit,
            width: 96,
            cell: (c, it) => yes(c, value: it.urgent, label: words.urgentVisit),
          ),
          NColumn(
            words.scheduledVisit,
            width: 128,
            cell: (c, it) => yes(c, value: it.scheduled, label: words.scheduledVisit),
          ),
        ],
        NColumn(
          words.columnActive,
          width: 84,
          cell: (c, it) => yes(c, value: it.active, label: words.serviceActive),
        ),
      ],
      row: (context, it) => NRow(
        leading: NPic(iconOfService(it.ref), size: 44),
        title: context.local(it.name),
        subtitle:
            '${format.money(it.priceFils)}, ${format.duration(Duration(minutes: it.durationMin))}'
            '${it.active ? '' : '\n${words.serviceNotActive}'}',
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: Space.x3),
        onPressed: () => onOpen(it),
      ),
    );
  }
}

extension on Service {
  ServiceRef get ref => ServiceRef(code: code, category: category, name: name);
}

/// Price, time and whether customers can book it. The name stands there in both languages, but it is not changed here.
class ServiceForm extends ConsumerStatefulWidget {
  const new(this.service, {super.key});

  final Service service;

  @override
  ConsumerState<ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends ConsumerState<ServiceForm> with Doing {
  static const _mostFils = 500000;
  static const ({int least, int most}) _minutes = (least: 15, most: 120);

  /// What the server has told last. The version of it goes with every change.
  late Service _known = widget.service;
  late final _price = TextEditingController(text: _amount(_known.priceFils));
  late final _time = TextEditingController(text: '${_known.durationMin}');
  late bool _active = _known.active;

  /// Somebody else was faster: what they have made of it.
  Service? _theirs;
  bool _checked = false;

  static String _amount(int fils) =>
      fils % 100 == 0 ? '${fils ~/ 100}' : '${fils ~/ 100}.${'${fils % 100}'.padLeft(2, '0')}';

  int? get _fils => switch (filsOf(_price.text)) {
    final fils? when fils <= _mostFils => fils,
    _ => null,
  };

  int? get _duration => switch (int.tryParse(plainNumber(_time.text))) {
    final minutes? when minutes >= _minutes.least && minutes <= _minutes.most => minutes,
    _ => null,
  };

  bool get _changed => _fils != _known.priceFils || _duration != _known.durationMin || _active != _known.active;

  @override
  void dispose() {
    _price.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final (fils, minutes) = (_fils, _duration);
    setState(() => _checked = true);
    if (fils == null || minutes == null) return;
    final navigator = Navigator.of(context);
    final done = await act('save', () async {
      await ref
          .read(apiProvider)
          .updateService(
            code: _known.code,
            body: UpdateServiceRequest(version: _known.version, priceFils: fils, durationMin: minutes, active: _active),
          );
    });
    if (!mounted) return;
    if (done) {
      ref
        ..invalidate(allServicesProvider)
        ..invalidate(servicesProvider);
      showNToast(context, context.words.saved, icon: NIcons.check);
      navigator.pop();
      return;
    }
    final problem = failure;
    if (problem is! Refused || problem.code != ProblemCode.conflict) return;
    final current = problem.detail<Json>('current');
    if (current == null) return;
    ref.invalidate(allServicesProvider);
    setState(() => _theirs = Service.fromJson(current));
  }

  /// The own numbers once more, now for the version that is there.
  Future<void> _mine() {
    setState(() {
      _known = _theirs!;
      _theirs = null;
    });
    return _save();
  }

  void _take() => setState(() {
    _known = _theirs!;
    _theirs = null;
    failure = null;
    _price.text = _amount(_known.priceFils);
    _time.text = '${_known.durationMin}';
    _active = _known.active;
  });

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final colors = context.colors;
    final small = context.type.small;
    final theirs = _theirs;
    final (fils, minutes) = (_fils, _duration);
    final failure = this.failure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final both = [
              _Told(words.nameEnglish, _known.name.en, _known.description.en, const Locale('en')),
              _Told(words.nameArabic, _known.name.ar, _known.description.ar, const Locale('ar')),
            ];
            return constraints.maxWidth < 400
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      both.first,
                      const SizedBox(height: Space.x3),
                      both.last,
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: both.first),
                      const SizedBox(width: Space.x4),
                      Expanded(child: both.last),
                    ],
                  );
          },
        ),
        const SizedBox(height: Space.x5),
        if (theirs != null)
          _Conflict(
            mine: (fils: fils ?? _known.priceFils, minutes: minutes ?? _known.durationMin, active: _active),
            now: (fils: theirs.priceFils, minutes: theirs.durationMin, active: theirs.active),
            onMine: _mine,
            onNow: _take,
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: NField(
                  label: words.priceOfWork,
                  prefix: words.currency,
                  controller: _price,
                  leftToRight: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [LengthLimitingTextInputFormatter(8)],
                  error: _checked && fils == null
                      ? words.fieldBetween(format.number(0), format.number(_mostFils ~/ 100))
                      : null,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: Space.x3),
              Expanded(
                flex: 2,
                child: NField(
                  label: words.durationMinutes,
                  controller: _time,
                  leftToRight: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [LengthLimitingTextInputFormatter(3)],
                  error: _checked && minutes == null
                      ? words.fieldBetween(format.number(_minutes.least), format.number(_minutes.most))
                      : null,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x2),
          Semantics(
            liveRegion: true,
            child: Text(
              // The call-out is what the least price has more than the work.
              fils == null ? '' : words.priceWithCallOut(format.money(_known.fromFils - _known.priceFils + fils)),
              style: small.copyWith(color: colors.inkSoft),
            ),
          ),
          const SizedBox(height: Space.x3),
          SwitchLine(
            words.serviceActive,
            value: _active,
            onChanged: doing != null ? null : (value) => setState(() => _active = value),
          ),
          const SizedBox(height: Space.x5),
          if (failure != null) ...[
            FailureNote(failure, again: failure is NoAnswer ? _save : null),
            const SizedBox(height: Space.x3),
          ],
          NButton(words.save, expand: true, busy: doing != null, onPressed: doing == null && _changed ? _save : null),
        ],
      ],
    );
  }
}

/// Name and description in one language, written the way that language is written.
class _Told extends StatelessWidget {
  const new(this.label, this.name, this.text, this.locale);

  final String label;
  final String name;
  final String text;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final small = context.type.small;
    final arabic = locale.languageCode == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: small.copyWith(color: context.colors.inkSoft)),
        const SizedBox(height: Space.x1),
        Directionality(
          textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(name, locale: locale, style: context.type.strong),
              Text(text, locale: locale, style: small),
            ],
          ),
        ),
      ],
    );
  }
}

typedef _Version = ({int fils, int minutes, bool active});

/// Both versions next to each other. Nothing is saved before somebody has decided.
class _Conflict extends StatelessWidget {
  const new({required this.mine, required this.now, required this.onMine, required this.onNow});

  final _Version mine;
  final _Version now;
  final VoidCallback onMine;
  final VoidCallback onNow;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final type = context.type;
    Widget version(String title, _Version it) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type.small.copyWith(color: context.colors.inkSoft)),
          Text(format.money(it.fils), style: type.heading.tabular),
          Text(format.duration(Duration(minutes: it.minutes)), style: type.small),
          Text(it.active ? words.serviceActive : words.serviceNotActive, style: type.small),
        ],
      ),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NIcon(NIcons.warning, color: context.colors.warnMark),
              const SizedBox(width: Space.x2),
              Expanded(child: Text(words.problemConflict, style: type.strong)),
            ],
          ),
          const SizedBox(height: Space.x4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              version(words.versionMine, mine),
              const SizedBox(width: Space.x4),
              version(words.versionNow, now),
            ],
          ),
          const SizedBox(height: Space.x5),
          NButton(words.useMine, expand: true, onPressed: onMine),
          const SizedBox(height: Space.x2),
          NButton.mist(words.useTheirs, expand: true, onPressed: onNow),
        ],
      ),
    );
  }
}
