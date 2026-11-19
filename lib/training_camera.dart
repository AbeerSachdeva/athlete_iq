import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'main.dart';

/// Opt-in, local camera preview. No frames are recorded, uploaded, or analyzed.
class TrainingCamera extends StatefulWidget {
  final bool mirror;
  final IconData fallbackIcon;
  const TrainingCamera({
    super.key,
    this.mirror = false,
    this.fallbackIcon = Icons.accessibility_new,
  });
  @override
  State<TrainingCamera> createState() => _TrainingCameraState();
}

class _TrainingCameraState extends State<TrainingCamera>
    with WidgetsBindingObserver {
  CameraController? controller;
  bool loading = false;
  String? error;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> enable() async {
    final attempt = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    CameraController? pending;
    try {
      final cameras = await availableCameras();
      if (!mounted || attempt != generation) return;
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'No camera found.');
      }
      final camera =
          cameras
              .where((c) => c.lensDirection == CameraLensDirection.front)
              .firstOrNull ??
          cameras.first;
      pending = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await pending.initialize();
      if (!mounted || attempt != generation) {
        await pending.dispose();
        return;
      }
      setState(() {
        controller = pending;
        loading = false;
      });
    } catch (e) {
      await pending?.dispose();
      if (!mounted || attempt != generation) return;
      setState(() {
        loading = false;
        error = e is CameraException && e.code.toLowerCase().contains('denied')
            ? 'Camera permission was denied. Allow camera access in browser or device settings, then try again. You can also continue without a camera.'
            : 'Camera unavailable. Check that a camera is connected and not used by another app, then try again. You can continue without it.';
      });
    }
  }

  void stop({bool notify = true}) {
    generation++;
    final old = controller;
    controller = null;
    loading = false;
    old?.dispose();
    if (notify && mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Keep permission prompts intact while initializing; stop an active feed.
      if (controller != null) stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        height: 240,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF1D2A2D), Color(0xFF161E24)],
          ),
        ),
        child: controller != null
            ? Center(
                child: Transform.flip(
                  flipX: widget.mirror,
                  child: AspectRatio(
                    aspectRatio: controller!.value.aspectRatio,
                    child: CameraPreview(controller!),
                  ),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.fallbackIcon, color: cyan, size: 85),
                  const SizedBox(height: 14),
                  Text(
                    loading ? 'Connecting camera…' : 'See your movement',
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Optional camera mirror',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
      ),
      const SizedBox(height: 12),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            error!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: loading
              ? null
              : controller == null
              ? enable
              : stop,
          icon: Icon(
            controller == null
                ? Icons.videocam_outlined
                : Icons.videocam_off_outlined,
          ),
          label: Text(
            controller == null
                ? (loading ? 'Connecting…' : 'Enable camera')
                : 'Turn off camera',
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Camera preview stays on your device. No recording or microphone. Position your full body in view to check your movement. Automatic form correction is not available yet.',
        style: TextStyle(color: muted, fontSize: 11, height: 1.6),
      ),
    ],
  );
}
