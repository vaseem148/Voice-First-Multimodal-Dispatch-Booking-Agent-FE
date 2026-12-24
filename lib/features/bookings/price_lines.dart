import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/bookings/visit_words.dart';
import 'package:nida_app/l10n/words.dart';

/// What a price is made of, line by line, with the VAT that is inside.
class PriceLines extends StatelessWidget {
  const new({required this.lines, required this.totalFils, required this.vatFils, super.key});

  final List<PriceLine> lines;
  final int totalFils;
  final int vatFils;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    Widget row(String label, int fils, TextStyle style) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: Space.x4),
            Text(context.format.money(fils), style: style.tabular),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines) row(context.lineOf(line), line.amountFils, type.body),
        const Padding(padding: EdgeInsets.symmetric(vertical: 5), child: NLine()),
        row(context.words.lineTotal, totalFils, type.strong),
        Text(context.words.vatInside(context.format.money(vatFils)), style: type.small.copyWith(color: colors.inkSoft)),
      ],
    );
  }
}

/// A price that opens its lines when somebody taps it.
class PriceFold extends StatefulWidget {
  const new({required this.lines, required this.totalFils, required this.vatFils, super.key});

  final List<PriceLine> lines;
  final int totalFils;
  final int vatFils;

  @override
  State<PriceFold> createState() => _PriceFoldState();
}

class _PriceFoldState extends State<PriceFold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final lines = _open
        ? PriceLines(lines: widget.lines, totalFils: widget.totalFils, vatFils: widget.vatFils)
        : const SizedBox(width: double.infinity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: Pressable(
            radius: Radii.field,
            onPressed: () => setState(() => _open = !_open),
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.words.priceDetails,
                      style: context.type.strong.copyWith(color: context.colors.seaDeep),
                    ),
                  ),
                  NIcon(_open ? NIcons.up : NIcons.down, size: 20, color: context.colors.seaDeep),
                ],
              ),
            ),
          ),
        ),
        // Without movement there is no AnimatedSize at all: one with no duration breaks while it lays itself out.
        if (context.isStill)
          lines
        else
          AnimatedSize(duration: Motion.move, curve: Motion.moveCurve, alignment: Alignment.topCenter, child: lines),
      ],
    );
  }
}
