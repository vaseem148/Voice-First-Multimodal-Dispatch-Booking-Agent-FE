import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/failure_words.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/state/booking.dart';

/// Asks before a visit is cancelled, says first what it costs, and does it. True when it is cancelled.
Future<bool> askToCancel(BuildContext context, String id) async =>
    await showNSheet<bool>(
      context,
      title: context.words.cancelAsk,
      closable: false,
      width: 420,
      builder: (_) => _CancelSheet(id),
    ) ??
    false;

class _CancelSheet extends ConsumerStatefulWidget {
  const new(this.id);

  final String id;

  @override
  ConsumerState<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<_CancelSheet> {
  static const List<EndReason> _reasons = [
    EndReason.customerChangedMind,
    EndReason.customerFoundOther,
    EndReason.duplicate,
    EndReason.other,
  ];

  EndReason? _reason;
  Failure? _failure;
  bool _busy = false;

  /// What the server said when the fee was another one than the person had read.
  int? _newFee;

  Future<void> _cancel(int fee) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref.read(bookingProvider(widget.id).notifier).cancel(reason: _reason ?? EndReason.other, feeFils: fee);
      if (mounted) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = failure;
        if (failure case Refused(code: ProblemCode.feeChanged)) _newFee = failure.detail<int>('fee_fils');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final booking = ref.watch(bookingProvider(widget.id)).value?.booking;
    if (booking == null) return const SizedBox();
    final fee = _newFee ?? booking.can.cancelFeeFils;
    final amount = context.format.moneyInSentence(fee);
    final unit = booking.unit;
    final costs = fee == 0
        ? words.cancelFree
        : booking.state.isUnderWay && unit != null
        ? words.cancelFee(context.firstName(unit.name), amount)
        : words.cancelLate(amount);
    final failure = _failure;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(costs, style: context.type.body),
        const SizedBox(height: Space.x5),
        Text(words.cancelWhy, style: context.type.strong),
        const SizedBox(height: Space.x2),
        NChips(
          children: [
            for (final reason in _reasons)
              NChip(
                context.reasonOf(reason)!,
                flat: true,
                selected: _reason == reason,
                onPressed: () => setState(() => _reason = reason),
              ),
          ],
        ),
        if (failure != null) ...[
          const SizedBox(height: Space.x4),
          Semantics(
            liveRegion: true,
            child: Text(context.explain(failure), style: context.type.body.copyWith(color: context.colors.bad)),
          ),
        ],
        const SizedBox(height: Space.x6),
        NButton(
          words.cancelVisit,
          look: ButtonLook.line,
          danger: true,
          expand: true,
          busy: _busy,
          onPressed: () => _cancel(fee),
        ),
        const SizedBox(height: Space.x2),
        NButton.mist(words.cancelKeep, expand: true, onPressed: _busy ? null : () => Navigator.of(context).pop(false)),
      ],
    );
  }
}
