import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/choices.dart';
import 'package:nida_app/app/store.dart';
import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/mouth.dart';
import 'package:nida_app/state/talk.dart';
import 'package:nida_app/state/voice.dart';

import '../support/fake_api.dart';
import '../support/fake_live.dart';
import '../support/fake_speech.dart';
import '../support/fake_talk.dart';
import '../support/states.dart';

/// A conversation that is spoken, in a time that the test moves.
class _World {
  new(this.time, {FakeEar? ear, FakeMouth? mouth, void Function(FakeTalk talk)? before})
    : ear = ear ?? FakeEar(),
      mouth = mouth ?? FakeMouth() {
    before?.call(talk);
    talk.behind(server);
    app = states(
      server: server,
      live: live,
      store: store,
      overrides: [earProvider.overrideWith((_) => this.ear), mouthProvider.overrideWithValue(this.mouth)],
    )..listen(talkProvider, (_, _) {});
    unawaited(app.read(talkProvider.notifier).open(Language.en));
    run();
    page = app.listen(voiceProvider, (_, _) {});
  }

  final FakeAsync time;
  FakeEar ear;
  final FakeMouth mouth;
  final server = FakeApi();
  final live = FakeLive();
  final store = MemoryStore();
  final talk = FakeTalk();
  late final ProviderContainer app;
  late ProviderSubscription<Voice> page;

  VoiceState get it => app.read(voiceProvider.notifier);
  Voice get now => app.read(voiceProvider);

  /// What the server has received, and how it was said.
  List<(String, String)> get sent => [
    for (final call in server.sent('sendMessage')) (call.body!['text']! as String, call.body!['input']! as String),
  ];

  void run([Duration duration = Duration.zero]) => time
    ..elapse(duration)
    ..flushMicrotasks();

  void listen({String? about}) {
    it.listen(Language.en, about: about);
    run();
  }

  void hear(String words) {
    ear.hear(words);
    run();
  }

  /// Only now it is known how somebody can be heard here.
  void learn(FakeEar other) {
    ear = other;
    app.invalidate(earProvider);
    run();
  }

  /// The customer says something and waits for the answer.
  void speak(String words) {
    listen();
    hear(words);
    run(const Duration(milliseconds: 2200));
  }

  void nida(String text, {Json changes = const {}}) {
    talk.nida(text, live: live, changes: changes);
    run();
  }

  void write(String text) {
    live.tell(talk.topic, 'writing', {'seq': talk.last + 1, 'language': 'en', 'text': text});
    run();
  }

  /// The present sentence is over.
  void end() {
    mouth.end();
    run();
  }
}

void _test(
  String name,
  void Function(_World world) body, {
  FakeEar Function()? ear,
  FakeMouth Function()? mouth,
  void Function(FakeTalk talk)? before,
}) => test(
  name,
  () => fakeAsync(
    (time) => withClock(
      time.getClock(DateTime.utc(2026, 12, 22, 14)),
      () => body(_World(time, ear: ear?.call(), mouth: mouth?.call(), before: before)),
    ),
  ),
);

void main() {
  group('listening', () {
    _test('shows the words while they are spoken and sends them after a pause', (world) {
      expect(world.now.microphone, Microphone.closed);
      world.listen();
      expect(world.now.isListening, isTrue);
      expect(world.ear.languages, [Language.en]);
      world.hear('my AC is');
      expect(world.now.heard, 'my AC is');
      world
        ..run(const Duration(seconds: 2))
        ..hear('my AC is leaking')
        ..run(const Duration(seconds: 2));
      expect(world.sent, isEmpty, reason: 'every new word begins the pause again');
      world.run(const Duration(milliseconds: 200));
      expect(world.sent, [('My AC is leaking', 'voice')]);
      expect(world.now, const Voice());
      expect(world.ear.isOpen, isFalse);
    });

    _test('a tap sends at once, with the last words when they come soon', (world) {
      world
        ..listen()
        ..hear('my AC is')
        ..it.finish()
        ..run(const Duration(milliseconds: 300));
      expect(world.ear.isFinished, isTrue);
      expect(world.now.isListening, isTrue);
      expect(world.sent, isEmpty);
      world.hear('my AC is leaking');
      world.ear.end();
      world.run();
      expect(world.sent, [('My AC is leaking', 'voice')]);
    });

    _test('a device that says nothing more after the tap holds nobody up', (world) {
      world
        ..listen()
        ..hear('yes')
        ..it.finish()
        ..run(const Duration(milliseconds: 600));
      expect(world.sent, [('Yes', 'voice')]);
    });

    _test('a second tap does not wait for the last words', (world) {
      world
        ..listen()
        ..hear('yes')
        ..it.finish()
        ..it.finish()
        ..run();
      expect(world.sent, [('Yes', 'voice')]);
    });

    _test('begins once, however often somebody taps', (world) {
      world
        ..listen()
        ..listen();
      expect(world.ear.languages, hasLength(1));
    });

    _test('what was thrown away is not sent', (world) {
      world
        ..listen()
        ..hear('my AC is leaking')
        ..it.cancel()
        ..run(const Duration(seconds: 90));
      expect(world.sent, isEmpty);
      expect(world.now, const Voice());
      expect(world.ear.isOpen, isFalse);
    });

    _test('says that it has heard nothing, and sends nothing', (world) {
      world
        ..listen()
        ..run(const Duration(seconds: 8));
      expect(world.now.heardNothing, isTrue);
      expect(world.ear.isOpen, isFalse);
      expect(world.sent, isEmpty);
      world.listen();
      expect(world.now.heardNothing, isFalse);
      world.ear.end();
      world.run();
      expect(world.now.heardNothing, isTrue);
    });

    _test('counts the last ten seconds of a minute and sends what it has', (world) {
      world.listen();
      for (var i = 1; i <= 50; i++) {
        world
          ..hear('word $i')
          ..run(const Duration(seconds: 1));
      }
      expect(world.now.secondsLeft, 10);
      for (var i = 51; i <= 59; i++) {
        world
          ..hear('word $i')
          ..run(const Duration(seconds: 1));
        expect(world.now.secondsLeft, 60 - i);
      }
      expect(world.sent, isEmpty);
      world.run(const Duration(seconds: 1));
      expect(world.sent, [('Word 59', 'voice')]);
    });

    _test('waits for the answer to the question of the device', (world) {
      world.listen();
      expect(world.now.microphone, Microphone.opening);
      expect(world.now.isListening, isFalse);
      world.run(const Duration(seconds: 12));
      world.ear.allow();
      world.run();
      expect(world.now.isListening, isTrue);
      world.run(const Duration(seconds: 7));
      expect(world.now.isListening, isTrue, reason: 'the time to think begins with the open microphone');
    }, ear: () => FakeEar(asks: true));

    for (final why in Deaf.values) {
      _test('tells why it cannot: ${why.name}', (world) {
        world.listen();
        world.ear.end(why);
        world.run();
        expect(world.now, Voice(deaf: why));
        expect(world.sent, isEmpty);
      }, ear: () => FakeEar(asks: true));
    }

    _test('may be tried again after a no', (world) {
      world.listen();
      world.ear.end(Deaf.refused);
      world
        ..run()
        ..listen();
      expect(world.now.deaf, isNull);
      world.ear.allow();
      world.run();
      expect(world.now.isListening, isTrue);
    }, ear: () => FakeEar(asks: true));

    _test('a browser that never answers cannot listen', (world) {
      world
        ..listen()
        ..run(const Duration(seconds: 15));
      expect(world.now.deaf, isNotNull);
      expect(world.ear.isOpen, isFalse);
    }, ear: () => FakeEar(asks: true));

    _test('is not even tried where it is known to be impossible', (world) {
      expect(world.now.deaf, Deaf.browser);
      world.listen();
      expect(world.ear.languages, isEmpty);
      expect(world.now.deaf, Deaf.browser);
    }, ear: () => FakeEar(isDeaf: Deaf.browser));

    _test('a service from a button stands in front of the words', (world) {
      world.listen(about: 'AC not cooling');
      expect(world.now.about, 'AC not cooling');
      world
        ..hear('in the bedroom')
        ..run(const Duration(milliseconds: 2200));
      expect(world.sent, [('AC not cooling: in the bedroom', 'voice')]);
    });

    _test('ends when somebody writes or taps instead', (world) {
      world
        ..listen()
        ..hear('my AC')
        ..app.read(talkProvider.notifier).say('My AC is leaking')
        ..run(const Duration(seconds: 5));
      expect(world.ear.isOpen, isFalse);
      expect(world.sent, [('My AC is leaking', 'typed')]);
    });

    _test('ends with the conversation', (world) {
      world.listen();
      world.talk.change({'status': 'closed', 'closed_at': '2026-12-22T14:30:00.000000Z'}, live: world.live);
      world.run();
      expect(world.ear.isOpen, isFalse);
      world.listen();
      expect(world.ear.isOpen, isFalse);
    });

    _test('tells how loud it is, when the device does', (world) {
      world.listen();
      expect(world.now.tellsLevel, isFalse);
      world.ear.measure(.6);
      world.run();
      expect(world.now.tellsLevel, isTrue);
      expect(world.it.level.value, .6);
    });
  });

  group('recording, where nobody knows the words before the end', () {
    void recorded(String name, void Function(_World world) body) =>
        _test(name, body, ear: () => FakeEar(records: true));

    recorded('ends with a tap, and the words are read before they are sent', (world) {
      world.listen();
      expect(world.now, const Voice(microphone: Microphone.open, isRecording: true));
      world.run(const Duration(seconds: 30));
      expect(world.now.isListening, isTrue, reason: 'silence says nothing here');
      world.it.finish();
      expect(world.now, const Voice(microphone: Microphone.reading));
      expect(world.ear.isFinished, isTrue);
      world
        ..run(const Duration(seconds: 3))
        ..hear('my AC is leaking')
        ..ear.end()
        ..run();
      expect(world.now, const Voice(noted: 'My AC is leaking'));
      expect(world.sent, isEmpty);
    });

    recorded('has what a button has said in front of the words', (world) {
      world
        ..listen(about: 'AC not cooling')
        ..it.finish()
        ..hear('in the bedroom')
        ..ear.end()
        ..run();
      expect(world.now.noted, 'AC not cooling: in the bedroom');
    });

    recorded('ends by itself after a minute', (world) {
      world
        ..listen()
        ..run(const Duration(seconds: 55));
      expect(world.now.secondsLeft, 5);
      world.run(const Duration(seconds: 5));
      expect(world.now.microphone, Microphone.reading);
      expect(world.ear.isFinished, isTrue);
    });

    recorded('is not waited for longer than half a minute', (world) {
      world
        ..listen()
        ..it.finish()
        ..run(const Duration(seconds: 30));
      expect(world.now, const Voice(deaf: Deaf.writing));
      expect(world.ear.isOpen, isFalse);
    });

    recorded('was only silence', (world) {
      world
        ..listen()
        ..it.finish()
        ..ear.end()
        ..run();
      expect(world.now, const Voice(heardNothing: true));
    });

    recorded('is not lost when something else is sent or another window comes in front while it is written down', (
      world,
    ) {
      world
        ..listen()
        ..it.finish()
        ..app.read(talkProvider.notifier).say('My AC is leaking')
        ..run()
        ..it.rest()
        ..run();
      expect(world.now.microphone, Microphone.reading);
      world
        ..hear('in the bedroom')
        ..ear.end()
        ..run();
      expect(world.now.noted, 'In the bedroom');
    });

    recorded('is thrown away while it is written down, by the customer or with the conversation', (world) {
      world
        ..listen()
        ..it.finish()
        ..it.cancel()
        ..run();
      expect(world.now, const Voice());
      expect(world.ear.isOpen, isFalse);
      world
        ..listen()
        ..it.finish()
        ..talk.change({'status': 'closed', 'closed_at': '2026-12-22T14:30:00.000000Z'}, live: world.live)
        ..run();
      expect(world.ear.isOpen, isFalse);
      expect(world.now.microphone, Microphone.closed);
    });

    recorded('is answered aloud, and the microphone stays closed after a question', (world) {
      world.app.read(handsFreeProvider.notifier).toggle();
      world
        ..listen()
        ..it.finish()
        ..hear('my AC is leaking')
        ..ear.end()
        ..run()
        ..app.read(talkProvider.notifier).say(world.now.noted!, input: InputMode.voiceNote)
        ..run()
        ..nida('Where is it?', changes: {'awaiting': 'answer'});
      expect(world.mouth.said, ['Where is it?']);
      world
        ..end()
        ..run(const Duration(seconds: 1));
      expect(world.ear.languages, hasLength(1), reason: 'it would not close by itself');
    });

    _test('begins again as a recording when the browser finds nobody who listens', (world) {
      world
        ..listen()
        ..run(const Duration(seconds: 5));
      world.ear
        ..records = true
        ..allow();
      world
        ..run()
        ..run(const Duration(seconds: 20));
      expect(world.now, const Voice(microphone: Microphone.open, isRecording: true));
    });

    _test(
      'is possible as soon as the server says so, also when nobody could be heard before',
      ear: () => FakeEar(isDeaf: Deaf.browser),
      (world) {
        expect(world.now.deaf, Deaf.browser);
        world.learn(FakeEar(records: true));
        expect(world.now, const Voice());
        world.listen();
        expect(world.now, const Voice(microphone: Microphone.open, isRecording: true));
      },
    );

    _test('is learned while somebody speaks: the words go on, and the next time counts', (world) {
      final first = world.ear;
      world
        ..listen()
        ..hear('my AC is')
        ..learn(FakeEar(records: true));
      expect(world.now.heard, 'my AC is');
      first.hear('my AC is leaking');
      world.run(const Duration(milliseconds: 2200));
      expect(world.sent, [('My AC is leaking', 'voice')]);
      world.listen();
      expect(world.now.isRecording, isTrue);
    });
  });

  group('speaking', () {
    _test('answers aloud only somebody who has spoken', (world) {
      world.app.read(talkProvider.notifier).say('My AC is leaking');
      world
        ..run()
        ..nida('Where is it?');
      expect(world.mouth.said, isEmpty);
      world
        ..speak('in JVC')
        ..nida('I can send somebody today.');
      expect(world.mouth.said, ['I can send somebody today.']);
      expect(world.now.saying, (seq: world.talk.last, said: 0));
      world.mouth.tell(5);
      world.run();
      expect(world.now.saying, (seq: world.talk.last, said: 5));
      world.end();
      expect(world.now.isSpeaking, isFalse);
    });

    _test('begins with the first whole sentence and goes on while the rest is written', (world) {
      world
        ..speak('my AC is leaking')
        ..write('I can send');
      expect(world.mouth.said, isEmpty);
      world.write('I can send Omar today. The price');
      expect(world.mouth.said, ['I can send Omar today.']);
      world
        ..write('I can send Omar today. The price is 228 dirhams. Shall')
        ..end();
      expect(world.mouth.said.last, 'The price is 228 dirhams.');
      expect(world.now.saying?.said, 'I can send Omar today. '.length);
      world.end();
      expect(world.now.isSpeaking, isTrue, reason: 'there is more to come');
      world.nida('I can send Omar today. The price is 228 dirhams. Shall I book it?');
      expect(world.mouth.said.last, 'Shall I book it?');
      world.end();
      expect(world.mouth.said, hasLength(3));
      expect(world.now.isSpeaking, isFalse);
    });

    _test('nothing is said twice when the message only confirms what was written', (world) {
      world
        ..speak('my AC is leaking')
        ..write('Omar comes today. ')
        ..end()
        ..nida('Omar comes today.');
      expect(world.mouth.said, ['Omar comes today.']);
      expect(world.now.isSpeaking, isFalse);
    });

    _test('when other words arrive than were written, the sentence ends and the message is said as a whole', (world) {
      world
        ..speak('my AC is leaking')
        ..write('I can send Omar. And')
        ..nida('Where is it? Tell me the place.');
      expect(world.mouth.said, ['I can send Omar.']);
      world.end();
      expect(world.mouth.said.last, 'Where is it?');
      world.end();
      expect(world.mouth.said.last, 'Tell me the place.');
    });

    _test('reads one message after the other, a colleague as well', (world) {
      world
        ..speak('I need a person')
        ..nida('One moment.');
      world.talk.person('Hello, this is Mariam.', live: world.live);
      world.run();
      expect(world.mouth.said, ['One moment.']);
      world.end();
      expect(world.mouth.said.last, 'Hello, this is Mariam.');
    });

    _test('listening makes Nida quiet, and she does not come back to what she was saying', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today. The price is 228 dirhams. Shall I book it?')
        ..listen();
      expect(world.mouth.now, isNull);
      expect(world.now.isSpeaking, isFalse);
      expect(world.now.isListening, isTrue);
      world
        ..it.cancel()
        ..run(const Duration(seconds: 5));
      expect(world.mouth.said, hasLength(1));
    });

    _test('a tap on a button makes her quiet, and the next answer is spoken again', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today. Shall I book it?');
      world.app.read(talkProvider.notifier).say('Another time', input: InputMode.button);
      world.run();
      expect(world.mouth.now, isNull);
      world.nida('When suits you?');
      expect(world.mouth.said.last, 'When suits you?');
    });

    _test('without the sound she only writes', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today. Shall I book it?')
        ..app.read(soundProvider.notifier).toggle()
        ..run();
      expect(world.mouth.now, isNull);
      expect(world.now.isSpeaking, isFalse);
      world
        ..speak('yes')
        ..nida('Booked.')
        ..app.read(soundProvider.notifier).toggle()
        ..run();
      expect(world.mouth.said, hasLength(1), reason: 'what was only written before is not read later');
      world.nida('Omar is on his way.');
      expect(world.mouth.said.last, 'Omar is on his way.');
    });

    _test(
      'what stands there when the page opens is not read',
      (world) {
        world.run(const Duration(seconds: 1));
        expect(world.mouth.said, isEmpty);
      },
      before: (talk) => talk
        ..customer('my AC is leaking', input: 'voice')
        ..nida('Where is it?'),
    );

    _test('a device that does not tell its words shows everything at once', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today.');
      expect(world.now.saying, (seq: world.talk.last, said: null));
      world.end();
      expect(world.now.isSpeaking, isFalse);
    }, mouth: () => FakeMouth(tells: false));

    _test('a voice that promises its words and is silent about them is not believed twice', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today. Shall I book it?');
      expect(world.now.saying?.said, 0);
      world.run(const Duration(milliseconds: 1500));
      expect(world.now.saying, (seq: world.talk.last, said: null));
      world.end();
      expect(world.now.saying, (seq: world.talk.last, said: null));
    });

    _test('without a voice for the language there is only the text', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today. Shall I book it?');
      expect(world.now, const Voice());
    }, mouth: () => FakeMouth(hasVoice: false));

    _test('a voice that breaks is told to us, and holds nobody up', (world) {
      final told = <Object>[];
      final before = FlutterError.onError;
      FlutterError.onError = (details) => told.add(details.exception);
      addTearDown(() => FlutterError.onError = before);
      world
        ..speak('my AC is leaking')
        ..nida('Where is it? In which room?')
        ..mouth.fail('no sound')
        ..run();
      expect(told, ['no sound']);
      expect(world.mouth.said, ['Where is it?', 'In which room?'], reason: 'the next sentence may work');
      world.mouth.broken = const FormatException('no voice at all');
      world
        ..end()
        ..nida('Or tell me the building.');
      expect(told, ['no sound', isFormatException]);
      expect(world.now.isSpeaking, isFalse);
      world.listen();
      expect(world.now.isListening, isTrue);
    });

    _test('speaks as fast as somebody likes', (world) {
      world.app.read(paceProvider.notifier).choose(Pace.slow);
      world
        ..speak('my AC is leaking')
        ..nida('Where is it?');
      expect(world.mouth.speeds, [.85]);
    });

    _test('everything is quiet when the page is left', (world) {
      world
        ..speak('my AC is leaking')
        ..nida('I can send Omar today.')
        ..page.close()
        ..run();
      expect(world.mouth.now, isNull);
    });
  });

  group('hands free', () {
    void question(_World world) => world
      ..speak('my AC is leaking')
      ..nida('Where is it?')
      ..end();

    _test('is only for those who want it', (world) {
      question(world);
      world.run(const Duration(seconds: 2));
      expect(world.ear.isOpen, isFalse);
    });

    _test('listens a moment after a question', (world) {
      world.app.read(handsFreeProvider.notifier).toggle();
      question(world);
      world.run(const Duration(milliseconds: 399));
      expect(world.ear.isOpen, isFalse);
      world.run(const Duration(milliseconds: 1));
      expect(world.now.isListening, isTrue);
    });

    _test('does not listen after something that is no question', (world) {
      world.app.read(handsFreeProvider.notifier).toggle();
      world
        ..speak('yes')
        ..nida('Booked.')
        ..end()
        ..run(const Duration(seconds: 2));
      expect(world.ear.isOpen, isFalse);
    });

    _test('does not listen after a question that nobody has heard', (world) {
      world.app.read(handsFreeProvider.notifier).toggle();
      world
        ..speak('my AC is leaking')
        ..nida('Where is it?')
        ..run(const Duration(seconds: 2));
      expect(world.ear.isOpen, isFalse);
    }, mouth: () => FakeMouth(hasVoice: false));

    _test('ends for this conversation after two silences', (world) {
      world.app.read(handsFreeProvider.notifier).toggle();
      question(world);
      world.run(const Duration(milliseconds: 8400));
      expect(world.now.heardNothing, isTrue);
      world
        ..nida('Are you still there?')
        ..end()
        ..run(const Duration(milliseconds: 8400));
      expect(world.ear.languages, hasLength(3));
      world
        ..nida('Hello?')
        ..end()
        ..run(const Duration(seconds: 2));
      expect(world.ear.languages, hasLength(3));
    });
  });
}
