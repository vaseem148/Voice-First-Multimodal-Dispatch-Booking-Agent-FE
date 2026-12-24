import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/calls.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/config.dart';

/// Which of the demo accounts is being opened. One at a time: a second tap while the first is on its way does nothing.
final NotifierProvider<Entrance, Role?> entranceProvider = NotifierProvider.autoDispose<Entrance, Role?>(Entrance.new);

class Entrance extends Notifier<Role?> {
  @override
  Role? build() => null;

  /// Opens the account of [role]. The answer is what went wrong, or null.
  Future<Failure?> enter(Role role, {required Language language}) async {
    if (state != null) return null;
    state = role;
    try {
      await ref.read(accessProvider.notifier).enter(role, language: language);
      return null;
    } on Failure catch (failure) {
      return failure;
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

/// Goes into the demo as [role], and says so when that does not work.
Future<void> enterDemo(BuildContext context, WidgetRef ref, Role role) async {
  final failure = await ref.read(entranceProvider.notifier).enter(role, language: context.language);
  if (failure != null && context.mounted) showNToast(context, context.explain(failure));
}

/// One tap into each experience, the way in for people with an account, and what everybody has to know about this company.
class Doors extends ConsumerWidget {
  const new({super.key});

  // The rows reach a little further to both sides, because they get a background when the pointer is on them.
  static const double _edge = Space.x1;

  static Widget _inside(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _edge),
    child: child,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final config = ref.watch(configProvider);
    final hasDemo = config.value?.demo ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (config case AsyncError(:final Failure error) when !config.hasValue)
          _inside(_Silent(error))
        else if (hasDemo)
          _Demo(isReady: config.value?.demoReady ?? true, isKnown: config.hasValue),
        _inside(
          Row(
            children: [
              Expanded(
                child: NButton(
                  words.signIn,
                  expand: true,
                  look: hasDemo ? ButtonLook.ink : ButtonLook.sun,
                  onPressed: () => context.open(Paths.signIn),
                ),
              ),
              const SizedBox(width: Space.x2),
              Expanded(
                child: NButton.mist(words.newAccount, expand: true, onPressed: () => context.open(Paths.register)),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.x5),
        if (config.value?.live case final live?) _inside(_Now(live)),
        _inside(Text(words.notReal, style: context.type.small.copyWith(color: context.colors.inkSoft))),
        const SizedBox(height: Space.x1),
        _Emergency(config.value?.emergencyNumbers),
      ],
    );
  }
}

/// The accounts of the demo. While its city is still being built, or the server wakes up, they are pale and it is said why.
class _Demo extends ConsumerWidget {
  const new({required this.isReady, required this.isKnown});

  final bool isReady;
  final bool isKnown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final reach = ref.watch(reachProvider);
    final entering = ref.watch(entranceProvider);
    void enter(Role role) => unawaited(enterDemo(context, ref, role));
    return ListenableBuilder(
      listenable: reach,
      builder: (context, _) {
        final isWaking = reach.isWaking && !isKnown;
        final isOpen = isReady && !isWaking;
        final canTap = isOpen && entering == null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Doors._inside(Semantics(header: true, child: Text(words.welcomeTryAs, style: context.type.title))),
            const SizedBox(height: Space.x2),
            if (isWaking) const _Waking() else if (!isReady) const _Building(),
            AnimatedOpacity(
              duration: context.isStill ? Duration.zero : Motion.move,
              opacity: isOpen ? 1 : .42,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (role, icon, title, text) in [
                    (Role.customer, NIcons.chats, words.roleCustomer, words.roleCustomerText),
                    (Role.technician, NIcons.van, words.roleTechnician, words.roleTechnicianText),
                    (Role.dispatcher, NIcons.map, words.roleDispatcher, words.roleDispatcherText),
                  ])
                    NRow(
                      title: title,
                      subtitle: text,
                      leading: NPic(icon),
                      trailing: entering == role
                          ? const RollingDot(size: 22)
                          : NIcon(NIcons.forward, size: 20, color: canTap ? null : context.colors.inkFaint),
                      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: Doors._edge),
                      onPressed: canTap ? () => enter(role) : null,
                    ),
                  // Its word stands below the words of the rows.
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: Doors._edge + 52 + 13 - Space.x3),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: NButton.bare(
                        words.roleAdmin,
                        trailing: NIcons.forward,
                        busy: entering == Role.admin,
                        onPressed: canTap ? () => enter(Role.admin) : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Space.x4, horizontal: Doors._edge),
              child: NLine(),
            ),
          ],
        );
      },
    );
  }
}

class _Building extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => _Reason(sign: const RollingDot(size: 30), text: context.words.demoBuilding);
}

/// The free server sleeps when nobody was here for a while. A bowl fills up over the minute that it may take.
class _Waking extends StatefulWidget {
  const new();

  @override
  State<_Waking> createState() => _WakingState();
}

class _WakingState extends State<_Waking> {
  static const int _longest = 60;

  final DateTime _since = clock.now();
  late final Timer _beat;

  @override
  void initState() {
    super.initState();
    _beat = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _beat.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Four seconds are over already when this is shown.
    final seconds = clock.now().difference(_since).inSeconds + 4;
    return _Reason(
      sign: PromiseGauge(
        minutes: 0,
        risk: PromiseLook.ok,
        figure: context.format.number(seconds),
        share: (seconds / _longest).clamp(.03, 1),
      ),
      text: context.words.serverWaking,
    );
  }
}

class _Reason extends StatelessWidget {
  const new({required this.sign, required this.text});

  final Widget sign;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Doors._edge, Space.x1, Doors._edge, Space.x2),
    child: Row(
      children: [
        SizedBox(width: 52, child: Center(child: sign)),
        const SizedBox(width: 13),
        Expanded(
          child: Semantics(liveRegion: true, child: Text(text, style: context.type.body)),
        ),
      ],
    ),
  );
}

/// The server does not answer at all.
class _Silent extends ConsumerWidget {
  const new(this.failure);

  final Failure failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(liveRegion: true, child: Text(context.explain(failure), style: context.type.heading)),
        const SizedBox(height: Space.x4),
        NButton(
          context.words.tryAgain,
          icon: NIcons.refresh,
          busy: ref.watch(configProvider).isLoading,
          onPressed: ref.read(configProvider.notifier).askAgain,
        ),
      ],
    ),
  );
}

/// How busy it is at this moment. Nothing while the server has no numbers.
class _Now extends StatelessWidget {
  const new(this.live);

  final LiveNumbers live;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final units = live.unitsOnDuty;
    final talks = live.conversationsOpen;
    final parts = [
      if (units != null && units > 0) words.unitsNow(units, context.format.number(units)),
      if (talks != null && talks > 0) words.peopleTalking(talks, context.format.number(talks)),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x2),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: context.colors.sun, shape: BoxShape.circle),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Text(
              parts.join(context.isArabic ? '، ' : ', '),
              style: context.type.small.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// The numbers that help when something really happens. They are in the app as well, for the case that the server does not answer.
class _Emergency extends ConsumerWidget {
  const new(this.numbers);

  final List<EmergencyNumber>? numbers;

  static const Map<EmergencyNumberKind, String> _known = {
    EmergencyNumberKind.police: '999',
    EmergencyNumberKind.ambulance: '998',
    EmergencyNumberKind.civilDefence: '997',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final told = {for (final it in numbers ?? const <EmergencyNumber>[]) it.kind: it.number};
    String of(EmergencyNumberKind kind) => told[kind] ?? _known[kind]!;
    final call = ref.read(callProvider);
    return Wrap(
      spacing: Space.x1,
      children: [
        for (final (kind, label) in [
          (EmergencyNumberKind.police, words.callPolice),
          (EmergencyNumberKind.ambulance, words.callAmbulance),
          (EmergencyNumberKind.civilDefence, words.callCivilDefence),
        ])
          Pressable(
            link: true,
            onPressed: () => unawaited(call(of(kind))),
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: Doors._edge),
              child: Text(
                label(of(kind)),
                style: context.type.small.copyWith(
                  fontWeight: FontWeight.w700,
                  decoration: state.hovered ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
