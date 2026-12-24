import 'package:nida_app/speech/ear.dart';
import 'package:nida_app/speech/recorder.dart';

/// Phones bring a recognition of speech with them and need no recording.
class DeviceRecorder implements Recorder {
  const new();

  @override
  bool get isThere => false;

  @override
  Future<Tape> start({required void Function(double level) onLevel}) => Future.error(const CannotRecord(Deaf.device));
}
