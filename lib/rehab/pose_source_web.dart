import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'pose.dart';
import 'pose_source_base.dart';

@JS('poseBridge')
external _Bridge get _bridge;

extension type _Bridge._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> start(web.HTMLVideoElement video, JSFunction onFrame);
  external void stop();
}

int _viewCounter = 0;

/// Camera + MediaPipe BlazePose running in the browser, on-device.
class _WebPoseSource extends PoseSource {
  final _controller = StreamController<Pose?>.broadcast();
  late final String _viewType = 'rehab-video-${_viewCounter++}';
  late final web.HTMLVideoElement _video;
  bool _registered = false;

  _WebPoseSource() {
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'fill'
      ..style.transform = 'scaleX(-1)'
      ..style.pointerEvents = 'none';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => _video);
    _registered = true;
  }

  @override
  bool get supported => true;

  @override
  Stream<Pose?> get frames => _controller.stream;

  @override
  Future<void> start() async {
    void onFrame(JSFloat32Array data, JSNumber w, JSNumber h) {
      final width = w.toDartDouble, height = h.toDartDouble;
      if (width > 0 && height > 0 && (aspect.value - width / height).abs() > .01) {
        aspect.value = width / height;
      }
      final list = data.toDart;
      if (list.length < 33 * 3) {
        _controller.add(null);
        return;
      }
      final pts = List<Lm>.generate(
        33,
        (i) => Lm(list[i * 3], list[i * 3 + 1], list[i * 3 + 2]),
      );
      _controller.add(Pose(pts, w: width, h: height));
    }

    try {
      await _bridge.start(_video, onFrame.toJS).toDart;
    } catch (e) {
      final text = e.toString();
      if (text.contains('NotAllowed') || text.contains('Permission')) {
        throw 'Camera permission was denied. Allow camera access for this site in your browser settings, then try again.';
      }
      if (text.contains('NotFound') || text.contains('Overconstrained')) {
        throw 'No camera was found on this device.';
      }
      if (text.contains('NotReadable')) {
        throw 'The camera is being used by another app. Close it and try again.';
      }
      if (text.contains('SecureContext') || text.contains('mediaDevices')) {
        throw 'The camera needs a secure (https) connection. Open the app over https or on localhost.';
      }
      throw 'Could not start pose tracking. Check your internet connection (the model loads once) and try again.';
    }
  }

  @override
  void stop() {
    try {
      _bridge.stop();
    } catch (_) {}
    _video.srcObject = null;
  }

  @override
  Widget preview() => _registered
      ? HtmlElementView(viewType: _viewType)
      : const SizedBox.shrink();
}

PoseSource createPoseSource() => _WebPoseSource();

/// Spoken coaching using the browser's built-in speech synthesis.
void speak(String text) {
  try {
    final synth = web.window.speechSynthesis;
    synth.cancel();
    final u = web.SpeechSynthesisUtterance(text)
      ..rate = 1.0
      ..volume = 1.0;
    synth.speak(u);
  } catch (_) {}
}

void stopSpeaking() {
  try {
    web.window.speechSynthesis.cancel();
  } catch (_) {}
}

web.AudioContext? _audio;

/// Short tones and a vibration for rep feedback. [kind] is one of
/// good, flawed, fault, set, done.
void playCue(String kind) {
  const tones = <String, List<(double, double, double)>>{
    'good': [(660, 0, .1), (880, .1, .16)],
    'flawed': [(440, 0, .12), (392, .12, .16)],
    'fault': [(200, 0, .22)],
    'set': [(660, 0, .1), (784, .12, .1), (988, .24, .2)],
    'done': [(523, 0, .12), (659, .14, .12), (784, .28, .12), (1046, .42, .3)],
  };
  try {
    final ctx = _audio ??= web.AudioContext();
    ctx.resume();
    final seq = tones[kind] ?? const <(double, double, double)>[];
    for (final (freq, start, dur) in seq) {
      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = kind == 'fault' ? 'square' : 'sine';
      osc.frequency.value = freq;
      gain.gain.value = kind == 'fault' ? .06 : .14;
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(ctx.currentTime + start);
      osc.stop(ctx.currentTime + start + dur);
    }
  } catch (_) {}
  try {
    final ms = switch (kind) { 'good' => 40, 'fault' => 120, _ => 70 };
    web.window.navigator.vibrate(ms.toJS);
  } catch (_) {}
}
