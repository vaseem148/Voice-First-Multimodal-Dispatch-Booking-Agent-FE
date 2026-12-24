import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/desk/board/promises.dart';
import 'package:nida_app/features/desk/parts.dart';
import 'package:nida_app/features/desk/spot_panel.dart';
import 'package:nida_app/features/desk/writer.dart';
import 'package:nida_app/features/media/place_picker.dart';
import 'package:nida_app/features/parts/in_order.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/desk_simulator.dart';

/// A customer on WhatsApp, played by the staff, and next to it what a real connection would exchange. In our look, not in the one of WhatsApp, and it says on top
/// that nothing here is connected.
class SimulatorPage extends ConsumerWidget {
  const new({super.key});

  static const _phoneWidth = 400.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final talk = ref.watch(simulatorProvider);
    final wire = context.deskAddress.queryParameters['show'] == 'wire';
    return DeskSheet(
      title: words.navSimulator,
      fills: true,
      back: () => context.open(Paths.deskConversations),
      actions: [
        NButton.mist(
          words.simulatorAgain,
          icon: NIcons.user,
          size: ButtonSize.small,
          onPressed: talk.lines.isEmpty ? null : ref.read(simulatorProvider.notifier).startAgain,
        ),
      ],
      under: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _NotConnected(),
          if (!context.isWide) ...[
            const SizedBox(height: Space.x3),
            NTabs(
              flat: true,
              value: wire,
              onChanged: (wire) => context.ask({'show': wire ? 'wire' : null}),
              tabs: [
                NTab(false, words.columnCustomer),
                NTab(true, words.simulatorJson, count: context.format.number(talk.wires.length)),
              ],
            ),
          ],
        ],
      ),
      child: context.isWide
          ? PartsInOrder(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: _phoneWidth,
                    child: InOrder(1, child: _Phone(talk)),
                  ),
                  const SizedBox(width: Space.x5),
                  Expanded(child: InOrder(2, child: _Wires(talk.wires))),
                ],
              ),
            )
          : wire
          ? _Wires(talk.wires)
          : _Phone(talk),
    );
  }
}

class _NotConnected extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: 10),
    decoration: BoxDecoration(color: context.colors.warnMist, borderRadius: BorderRadius.circular(Radii.field)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NIcon(NIcons.device, size: 20, color: context.colors.warn),
        const SizedBox(width: Space.x2),
        Flexible(
          child: Text(context.words.simulatorNote, style: context.type.strong.copyWith(color: context.colors.warn)),
        ),
      ],
    ),
  );
}

class _Phone extends ConsumerStatefulWidget {
  const new(this.talk);

  final PhoneTalk talk;

  @override
  ConsumerState<_Phone> createState() => _PhoneState();
}

class _PhoneState extends ConsumerState<_Phone> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  Simulator get _simulator => ref.read(simulatorProvider.notifier);

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _write() async {
    final text = _text.text.trim();
    _text.clear();
    // What has not arrived stands in the field again, unless something new has been begun there.
    if (!await _simulator.write(text) && mounted && _text.text.isEmpty) _text.text = text;
  }

  Future<void> _place() async {
    final pin = await askForPlace(context, title: context.words.placeTitle);
    if (pin != null) await _simulator.place(pin);
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    final talk = widget.talk;
    final idle = !talk.isWaiting;
    final last = talk.lines.length - 1;
    // Only what came after the last word of the customer can still be answered with a button.
    final own = talk.lines.lastIndexWhere((line) => line.isOwn);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(context.isWide ? 36 : Radii.card),
        border: Border.all(color: colors.lineStrong, width: context.isWide ? 2 : 1),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const NPic(NIcons.user, size: 40),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(words.simulatorPhone, style: type.strong),
                      Ltr(talk.number, style: type.small.copyWith(color: colors.inkSoft)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.x3),
            Expanded(
              child: talk.lines.isEmpty
                  ? _Empty(words.simulatorHello, icon: NIcons.chat)
                  : ListView.separated(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: Space.x2),
                      itemCount: talk.lines.length + (idle ? 0 : 1),
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (!idle && index == 0) {
                          return Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Semantics(
                              label: words.loading,
                              child: const NBone(width: 72, height: 40, radius: 20),
                            ),
                          );
                        }
                        final at = last - (index - (idle ? 0 : 1));
                        return _Line(
                          talk.lines[at],
                          onButton: idle && at > own ? (button) => unawaited(_simulator.press(button)) : null,
                          onPlace: idle && at > own ? () => unawaited(_place()) : null,
                        );
                      },
                    ),
            ),
            if (talk.failure case final failure?) ...[const SizedBox(height: Space.x2), FailureNote(failure)],
            const SizedBox(height: Space.x2),
            Writer(
              label: words.writeHere,
              hint: words.writeHere,
              text: _text,
              focus: _focus,
              onSend: idle ? () => unawaited(_write()) : null,
              more: NRound(NIcons.pin, label: words.simulatorPlace, onPressed: idle ? () => unawaited(_place()) : null),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const new(this.title, {required this.icon});

  final String title;
  final NIconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: NEmpty(title: title, icon: icon),
    ),
  );
}

/// Words, and under an answer its buttons.
class _Line extends StatelessWidget {
  const new(this.line, {required this.onButton, required this.onPlace});

  final PhoneLine line;
  final ValueChanged<PhoneButton>? onButton;
  final VoidCallback? onPlace;

  @override
  Widget build(BuildContext context) {
    // The customer may write in the other language, and then the answer is in it as well.
    Locale? localeOf(String text) {
      final arabic = RegExp('[\u0600-\u06FF]').hasMatch(text);
      return arabic == context.isArabic ? null : Locale(arabic ? 'ar' : 'en');
    }

    final chips = [
      if (line.asksForPlace)
        NChip(line.text, icon: NIcons.pin, flat: true, locale: localeOf(line.text), onPressed: onPlace),
      for (final button in line.buttons)
        NChip(
          button.title,
          flat: true,
          locale: localeOf(button.title),
          onPressed: onButton == null ? null : () => onButton!(button),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (line.isPlace)
          NBubble(context.words.simulatorSentPlace, by: Speaker.customer, icon: NIcons.pin)
        else if (line.text.isNotEmpty && !line.asksForPlace)
          NBubble(line.text, by: line.isOwn ? Speaker.customer : Speaker.nida, locale: localeOf(line.text)),
        if (chips.isNotEmpty) ...[
          if (!line.asksForPlace) const SizedBox(height: Space.x2),
          Wrap(spacing: 7, runSpacing: 7, children: chips),
        ],
      ],
    );
  }
}

/// The messages as JSON.
class _Wires extends StatelessWidget {
  const new(this.wires);

  final List<Wire> wires;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final colors = context.colors;
    final type = context.type;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.sheet, borderRadius: BorderRadius.circular(Radii.card)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColumnHead(title: words.simulatorMessages, count: wires.isEmpty ? null : wires.length),
          Expanded(
            child: wires.isEmpty
                // At the height of the drawing on the phone beside it, which has a field below it.
                ? Padding(
                    padding: EdgeInsets.only(bottom: context.isWide ? 52 : 0),
                    child: _Empty(words.simulatorNothing, icon: NIcons.chats),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    itemCount: wires.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.x4),
                    itemBuilder: (context, index) {
                      final (:isOut, :json) = wires[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(isOut ? words.simulatorOut : words.simulatorIn, style: type.strong),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(Space.x3),
                            decoration: BoxDecoration(
                              color: isOut ? colors.seaMist : colors.roadMist,
                              borderRadius: BorderRadius.circular(Radii.field),
                            ),
                            // Text to select, and for a screen reader still a text and not a field.
                            child: SelectionArea(
                              child: Text(
                                const JsonEncoder.withIndent('  ').convert(json),
                                textDirection: TextDirection.ltr,
                                style: type.small.copyWith(color: colors.ink, height: 1.45, locale: const Locale('en')),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
