import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:nida_app/api/api.dart';

/// The bytes of a photo. Only somebody who is signed in may see it, so its address alone is not enough for a picture.
final FutureProviderFamily<Uint8List, String> photoBytesProvider = FutureProvider.autoDispose.family((ref, id) async {
  final keep = ref.keepAlive();
  final kept = ref.read(_keptProvider)..add(keep);
  ref.onDispose(() => kept.remove(keep));
  // A photo never changes; the last ones stay, because lists that scroll ask for them again and again.
  if (kept.length > 24) kept.removeAt(0).close();
  try {
    return await ref.watch(apiProvider).getPhoto(id: id);
  } on Failure {
    keep.close();
    rethrow;
  }
});

final Provider<List<KeepAliveLink>> _keptProvider = Provider((ref) => []);
