import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/session.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';

/// The way through the button of a card: one attempt at a time, and none while the server wants to be left alone.
mixin EntryAttempt<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _isBusy = false;
  Failure? _failure;
  DateTime? _until;
  Timer? _beat;

  /// Why the last attempt did not work, until somebody writes something else.
  Failure? get failure => _failure;

  bool get canTry => !_isBusy && _pause == Duration.zero;

  /// In whole seconds, and never too few of them.
  Duration get _pause {
    final left = _until?.difference(clock.now()) ?? Duration.zero;
    return left > Duration.zero ? Duration(seconds: (left.inMilliseconds / 1000).ceil()) : Duration.zero;
  }

  /// Something was written: what was said about the attempt before is over. A pause is not.
  void written([String _ = '']) => setState(() {
    if (_until == null) _failure = null;
  });

  Future<void> attempt(
    Future<void> Function(AccessState access) enter, {
    required void Function(Failure failure) onFailure,
  }) async {
    if (!canTry) return;
    setState(() {
      _isBusy = true;
      _failure = null;
    });
    var isInside = false;
    try {
      await enter(ref.read(accessProvider.notifier));
      isInside = true;
      // Now the browser may offer to remember the password. The button stays as it is: this page is already on its way out.
      TextInput.finishAutofillContext();
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _failure = failure;
      });
      if (failure case Refused(code: ProblemCode.tooManyRequests)) _wait(failure);
      onFailure(failure);
    } finally {
      // Whatever else goes wrong: nobody is left with a button that turns for ever.
      if (!isInside && _isBusy && mounted) setState(() => _isBusy = false);
    }
  }

  void _wait(Refused refused) {
    _until = clock.now().add(refused.retryAfter ?? const Duration(seconds: 30));
    // Said once: the seconds on the screen would interrupt a screen reader every time.
    SemanticsService.sendAnnouncement(
      View.of(context),
      context.words.tooManyAttempts(context.format.wait(_pause)),
      Directionality.of(context),
    ).ignore();
    _beat?.cancel();
    _beat = Timer.periodic(const Duration(seconds: 1), (beat) {
      setState(() {
        if (_pause > Duration.zero) return;
        beat.cancel();
        _until = null;
        _failure = null;
      });
    });
  }

  @override
  void dispose() {
    _beat?.cancel();
    super.dispose();
  }

  /// The button that ends the card, and above it in one line why it did not work. [isSaid]: that stands at one of the fields already.
  Widget entryButton(String label, {required VoidCallback onPressed, bool isSaid = false}) {
    final (words, format) = (context.words, context.format);
    final small = context.type.small;
    final bad = context.type.strong.copyWith(color: context.colors.bad);
    final reach = ref.watch(reachProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_pause > Duration.zero)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: Text(words.tooManyAttempts(format.wait(_pause)), style: bad.tabular),
          )
        else if (_failure case final failure? when !isSaid)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.x3),
            child: Semantics(liveRegion: true, child: Text(context.explain(failure), style: bad)),
          ),
        NButton.sun(label, size: ButtonSize.large, expand: true, busy: _isBusy, onPressed: canTry ? onPressed : null),
        if (_isBusy)
          ListenableBuilder(
            listenable: reach,
            builder: (context, _) => !reach.isWaking
                ? const SizedBox()
                : Padding(
                    padding: const EdgeInsets.only(top: Space.x2),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(words.serverWaking, style: small.copyWith(color: context.colors.inkSoft)),
                    ),
                  ),
          ),
      ],
    );
  }
}
