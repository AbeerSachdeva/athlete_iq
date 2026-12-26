import 'package:flutter/widgets.dart';

import 'pose.dart';
import 'pose_source_base.dart';

/// Used on platforms without a pose-tracking backend yet.
class _UnsupportedSource extends PoseSource {
  @override
  bool get supported => false;
  @override
  Stream<Pose?> get frames => const Stream.empty();
  @override
  Future<void> start() async => throw 'Live coaching currently runs in the '
      'browser (Chrome, Safari or Edge). Open this app there to use it.';
  @override
  void stop() {}
  @override
  Widget preview() => const SizedBox.shrink();
}

PoseSource createPoseSource() => _UnsupportedSource();

void speak(String text) {}
void stopSpeaking() {}

void playCue(String kind) {}
