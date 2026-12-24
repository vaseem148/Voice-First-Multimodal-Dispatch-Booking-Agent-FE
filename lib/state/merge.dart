import 'package:nida_app/api/api.dart';

/// Of two copies of the same thing the newer one. With the same version it is the one that came later: some things in it change without a new
/// version, for example whether the agent is just thinking.
T newer<T extends Versioned>(T? known, T fresh) => known != null && known.version > fresh.version ? known : fresh;

extension Merging<T extends Listed> on List<T> {
  T? withId(String id) {
    for (final item in this) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// This list with [fresh] in the place of its older copy, or at the end when it is new.
  List<T> merged(T fresh) => [
    for (final item in this)
      if (item.id == fresh.id) newer(item, fresh) else item,
    if (withId(fresh.id) == null) fresh,
  ];

  /// This list without the item that has gone.
  List<T> without(String id) => [
    for (final item in this)
      if (item.id != id) item,
  ];

  /// This list, just loaded. What came over the live connection while it was on its way is newer and stays.
  List<T> over(List<T> known) => [for (final item in this) newer(known.withId(item.id), item)];
}
