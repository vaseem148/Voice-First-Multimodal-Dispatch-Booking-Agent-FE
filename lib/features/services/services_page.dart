import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/pages/failure_view.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/features/parts/service_icon.dart';
import 'package:nida_app/features/services/price_rules.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/coast.dart';
import 'package:nida_app/state/catalog.dart';
import 'package:nida_app/state/opening.dart';

/// What the company does and what it costs, for somebody who wants to know that before speaking.
class ServicesPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final services = ref.watch(servicesProvider);
    return Title(
      title: '${words.servicesTitle} · ${words.appName}',
      color: context.colors.land,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          Space.phone,
          Space.x2,
          Space.phone,
          120 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const _Head(),
          const SizedBox(height: Space.x6),
          switch (services) {
            AsyncValue(:final value?) => _Catalog(value),
            AsyncValue(:final Failure error?) => Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x10),
              child: FailureView(error, onTryAgain: () => ref.invalidate(servicesProvider)),
            ),
            _ => const _Loading(),
          },
        ],
      ),
    );
  }
}

/// A strip of the map with the name of the page on it: this is where we drive.
class _Head extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: context.isWide ? 188 : 148,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Radii.card),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ExcludeSemantics(
            child: Coast(camera: CoastCamera(LatLng(25.13, 55.21), zoom: 11.2, focus: Offset(.62, .5))),
          ),
          PositionedDirectional(
            start: Space.x5,
            end: Space.x5,
            bottom: Space.x4,
            child: Semantics(
              header: true,
              child: Text(
                context.words.servicesTitle,
                style: context.type.hero.copyWith(shadows: [Shadow(color: context.colors.mapLand, blurRadius: 14)]),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Catalog extends StatelessWidget {
  const new(this.services);

  final List<Service> services;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final home = [
      for (final service in services)
        if (service.category != Category.roadside) service,
    ];
    final road = [
      for (final service in services)
        if (service.category == Category.roadside) service,
    ];
    final groups = [
      if (home.isNotEmpty) _Group(words.servicesHome, home),
      if (road.isNotEmpty) _Group(words.servicesRoad, road),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.x10,
            children: [for (final group in groups) Expanded(child: group)],
          )
        else
          ...groups,
        const SizedBox(height: Space.x4),
        _Rules(
          callOut: (home: _way(home) ?? PriceRules.callOutHomeFils, road: _way(road) ?? PriceRules.callOutRoadFils),
        ),
      ],
    );
  }

  /// What the way costs is the part of the lowest price that is not work.
  static int? _way(List<Service> group) => group.map((it) => it.fromFils - it.priceFils).firstOrNull;
}

class _Group extends StatelessWidget {
  const new(this.title, this.services);

  final String title;
  final List<Service> services;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: context.type.title)),
        const SizedBox(height: Space.x2),
        for (final (i, service) in services.indexed) ...[if (i > 0) const NLine(indent: 62), _Row(service)],
      ],
    ),
  );
}

class _Row extends ConsumerWidget {
  const new(this.service);

  final Service service;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.type;
    final name = context.local(service.name);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x3),
      child: Row(
        children: [
          NPic(service.icon, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: type.strong),
                  Text(
                    context.local(service.description),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: type.small.copyWith(color: context.colors.inkSoft),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.words.priceFrom(context.format.money(service.fromFils)),
                    style: type.small.copyWith(fontWeight: FontWeight.w700).tabular,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: Space.x3),
          NButton.mist(
            context.words.book,
            size: ButtonSize.small,
            tooltip: context.words.two(context.words.book, name),
            onPressed: () {
              ref.read(openingProvider.notifier).leave(Says(name));
              context.open(Paths.talk);
            },
          ),
        ],
      ),
    );
  }
}

/// How a price comes about, one short line for each part.
class _Rules extends StatelessWidget {
  const new({required this.callOut});

  final ({int home, int road}) callOut;

  @override
  Widget build(BuildContext context) {
    final words = context.words;
    final format = context.format;
    final rules = [
      (NIcons.wrench, words.priceWork),
      (NIcons.van, words.priceCallOut(format.money(callOut.home), format.money(callOut.road))),
      (NIcons.route, words.priceDistance(format.money(PriceRules.perKilometreFils))),
      (NIcons.moon, words.priceAfterHours(format.money(PriceRules.afterHoursFils))),
      (NIcons.hurry, words.priceUrgency(format.percent(PriceRules.urgencyPercent))),
      (NIcons.receipt, words.priceVat(format.percent(PriceRules.vatPercent))),
    ];
    Widget line((NIconData, String) rule) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NIcon(rule.$1, size: 22),
          const SizedBox(width: Space.x3),
          Expanded(child: Text(rule.$2, style: context.type.body)),
        ],
      ),
    );
    return NCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(words.priceTitle, style: context.type.heading)),
          const SizedBox(height: Space.x2),
          if (context.isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.x8,
              children: [
                Expanded(child: Column(children: [for (final rule in rules.take(3)) line(rule)])),
                Expanded(child: Column(children: [for (final rule in rules.skip(3)) line(rule)])),
              ],
            )
          else
            for (final rule in rules) line(rule),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => NLate(
    child: NBones(
      label: context.words.loading,
      child: Column(
        spacing: Space.x5,
        children: [
          for (var i = 0; i < 6; i++)
            const Row(
              spacing: 14,
              children: [
                NBone(width: 48, height: 48, radius: Radii.pic),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Space.x2,
                    children: [NBone(width: 150, height: 16), NBone(width: 230)],
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}
