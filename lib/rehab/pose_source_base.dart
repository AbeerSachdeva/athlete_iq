import 'package:flutter/widgets.dart';

import 'pose.dart';

/// Supplies live body poses from the device camera.
abstract class PoseSource {
  /// Width / height of the camera frame, once known.
  final ValueNotifier<double> aspect = ValueNotifier(4 / 3);

  /// Whether this platform can run live pose tracking.
  bool get supported;

  /// One event per processed camera frame; `null` when nobody is detected.
  Stream<Pose?> get frames;

  /// Requests the camera and loads the pose model. Throws a [String] message
  /// that is safe to show the user when it fails.
  Future<void> start();

  void stop();

  /// The mirrored camera preview. The skeleton overlay is drawn on top.
  Widget preview();
}
