import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/map/coast.dart';

/// Where the voice stands on the first page in a wide window: in the middle of what its panel leaves free.
Offset voiceSpot(BuildContext context, Size size) {
  final free = size.width - Sizes.panel - Space.x8;
  return Offset(context.isArabic ? size.width - free * .5 : free * .5, size.height * .67);
}

/// The whole coast, arranged around that place. The sign-in shows the same picture, so the land stays where it is when somebody goes there.
CoastCamera wideCoast(BuildContext context, Size size) {
  final voice = voiceSpot(context, size);
  return CoastCamera(
    const LatLng(25.075, 55.262),
    zoom: 11.45,
    focus: Offset(voice.dx / size.width, voice.dy / size.height),
  );
}
