import 'dart:async';

import 'package:flutter/services.dart';

/// One short tone.
void playAlertTone() => unawaited(SystemSound.play(SystemSoundType.alert));
