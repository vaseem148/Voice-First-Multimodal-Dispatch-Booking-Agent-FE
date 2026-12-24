import 'package:material_ui/material_ui.dart';
import 'package:nida_app/design/widgets.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:url_launcher/url_launcher.dart';

/// The numbers of everybody who was invented for the demo begin like this. The network belongs to a real provider, so nobody may be called by trying it out.
bool isMadeUp(String phone) => phone.startsWith('+97150000');

/// Opens the phone with the number of somebody, or says that there is no such person.
Future<void> callPerson(BuildContext context, {required String name, required String phone}) async {
  if (isMadeUp(phone)) return showNToast(context, context.words.numberMadeUp(name), icon: NIcons.info);
  await launchUrl(Uri(scheme: 'tel', path: phone));
}

/// The round button that calls somebody.
class CallButton extends StatelessWidget {
  const new({required this.name, required this.phone, this.small = true, this.look = RoundLook.ink, super.key});

  final String name;
  final String phone;
  final bool small;
  final RoundLook look;

  @override
  Widget build(BuildContext context) => NRound(
    NIcons.phone,
    label: context.words.callPerson(name),
    look: look,
    small: small,
    onPressed: () => callPerson(context, name: name, phone: phone),
  );
}
