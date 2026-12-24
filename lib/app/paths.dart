import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every address of the app, without the language. English has no prefix, Arabic has `/ar`: the address decides the language and nothing else.
abstract final class Paths {
  static const welcome = '/';
  static const signIn = '/sign-in';
  static const register = '/register';

  static const talk = '/talk';
  static const bookings = '/bookings';
  static String booking(String id) => '/bookings/$id';
  static const services = '/services';
  static const conversations = '/conversations';
  static String conversation(String id) => '/conversations/$id';

  static const jobs = '/jobs';
  static String job(String id) => '/jobs/$id';

  static const desk = '/desk';
  static const deskPlan = '/desk/plan';
  static const deskConversations = '/desk/conversations';
  static const deskBookings = '/desk/bookings';
  static const deskUnits = '/desk/units';
  static const deskFigures = '/desk/figures';
  static const deskSimulator = '/desk/simulator';
  static const deskServices = '/desk/services';
  static const deskPeople = '/desk/people';
  static const deskActivity = '/desk/activity';

  static const settings = '/settings';
  static const gallery = '/gallery';
}

const _arabic = '/ar';

bool isArabicPath(String path) => path == _arabic || path.startsWith('$_arabic/');

/// `/ar/talk` → `/talk`.
String plainPath(String path) {
  if (!isArabicPath(path)) return path;
  final rest = path.substring(_arabic.length);
  return rest.isEmpty ? '/' : rest;
}

/// `/talk` → `/ar/talk`, for a page in Arabic. Keeps what stands behind the question mark.
String localPath(String location, {required bool arabic}) {
  final uri = Uri.parse(location);
  final plain = plainPath(uri.path);
  final path = !arabic
      ? plain
      : plain == '/'
      ? _arabic
      : '$_arabic$plain';
  return uri.replace(path: path).toString();
}

extension NidaNavigation on BuildContext {
  /// The address of this page as the browser shows it.
  Uri get location => GoRouter.of(this).routeInformationProvider.value.uri;

  /// Goes to one of the [Paths] and stays in the language of the page.
  void open(String location) => go(localPath(location, arabic: isArabicPath(this.location.path)));

  /// The same page in the other language.
  void switchLanguage() {
    final here = location;
    go(localPath(here.toString(), arabic: !isArabicPath(here.path)));
  }
}
