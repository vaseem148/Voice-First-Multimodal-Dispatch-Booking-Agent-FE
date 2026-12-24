import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/features/media/photo_file.dart';
import 'package:nida_app/features/media/photo_tray.dart';

import '../support/examples.dart';
import '../support/fake_api.dart';
import '../support/fake_media.dart';

void main() {
  late FakePhotos source;
  late List<PhotoFile> sent;
  setUp(() {
    source = FakePhotos();
    sent = [];
  });

  Photo photo(int n) => Photo.fromJson(Examples.of('Photo', {'id': 'photo$n'}));
  PhotoTray tray({int limit = 4, Future<Photo> Function(PhotoFile file)? send}) => PhotoTray(
    source: source,
    limit: limit,
    send:
        send ??
        (file) async {
          sent.add(file);
          return photo(sent.length);
        },
  );

  test('what is chosen is sent at once, one after the other, and comes back in the order of the choice', () async {
    source.album = [FakePhotos.picture, FakePhotos.picture, FakePhotos.picture];
    final chosen = tray();
    await chosen.choose();
    expect(chosen.isBusy, isTrue);
    expect(chosen.isReady, isFalse);
    await pumpEventQueue();
    expect(chosen.isReady, isTrue);
    expect(chosen.photos.map((it) => it.id), ['photo1', 'photo2', 'photo3']);
  });

  test('no more than there is room for: the limit fits, one beyond is left out', () async {
    source.album = List.filled(5, FakePhotos.picture);
    final chosen = tray();
    await chosen.choose();
    await pumpEventQueue();
    expect(chosen.pictures, hasLength(4));
    await chosen.choose();
    expect(source.asked, 1, reason: 'without room nobody is asked for more');
  });

  test('two taps open one window', () async {
    final chosen = tray();
    await Future.wait([chosen.choose(), chosen.choose()]);
    expect(source.asked, 1);
  });

  test('a file that is no picture does not hold up the others, and is not sent', () async {
    source.album = [FakePhotos.broken, FakePhotos.picture];
    final chosen = tray();
    await chosen.choose();
    await pumpEventQueue();
    expect(chosen.pictures.map((it) => it.state), [PictureState.failed, PictureState.ready]);
    expect(chosen.pictures.first.isReadable, isFalse);
    expect(sent, hasLength(1));
    expect(chosen.isReady, isFalse);
    chosen.remove(chosen.pictures.first);
    expect(chosen.isReady, isTrue);
  });

  test('after a break it tries twice more by itself, then it waits for a tap', () {
    fakeAsync((time) {
      var tries = 0;
      final chosen = tray(
        send: (_) async {
          tries++;
          if (tries < 5) throw const NoAnswer();
          return photo(1);
        },
      )..add([FakePhotos.picture]);
      time.elapse(const Duration(seconds: 1));
      expect(tries, 1);
      time.elapse(const Duration(seconds: 2));
      expect(tries, 2);
      time.elapse(const Duration(seconds: 6));
      expect(tries, 3);
      expect(chosen.pictures.single.state, PictureState.failed);
      time.elapse(const Duration(minutes: 1));
      expect(tries, 3);
      chosen.again(chosen.pictures.single);
      time.elapse(const Duration(seconds: 3));
      expect(chosen.isReady, isTrue);
    });
  });

  test('what the server refuses is not tried again by itself', () async {
    var tries = 0;
    final chosen = tray(
      send: (_) async {
        tries++;
        throw FakeApi.refusal(ProblemCode.photoUnreadable);
      },
    )..add([FakePhotos.picture]);
    await pumpEventQueue();
    expect(tries, 1);
    expect(chosen.pictures.single.failure, isA<Refused>());
  });

  test('a picture that was taken back is not sent, and a closed sheet hears nothing more', () async {
    final chosen = tray()..add([FakePhotos.picture, FakePhotos.picture]);
    chosen.remove(chosen.pictures.last);
    await pumpEventQueue();
    expect(sent, hasLength(1));
    chosen
      ..add([FakePhotos.picture])
      ..dispose();
    await pumpEventQueue();
    expect(sent, hasLength(1));
  });

  test('a file is what its first bytes say', () {
    expect(PhotoFile.typeOf(FakePhotos.picture), 'image/png');
    expect(PhotoFile.typeOf(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(PhotoFile.typeOf(Uint8List.fromList([...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WEBP'.codeUnits])), 'image/webp');
    expect(PhotoFile.typeOf(Uint8List.fromList([...'RIFF'.codeUnits, 1, 2, 3, 4, ...'WAVE'.codeUnits])), isNull);
    expect(PhotoFile.typeOf(FakePhotos.broken), isNull);
    expect(PhotoFile.typeOf(Uint8List(0)), isNull);
  });
}
