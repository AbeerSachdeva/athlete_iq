import 'package:flutter/material.dart';

import 'pose.dart';
import 'theme.dart';

/// Landmarks kept in a replay: everything the skeleton draws.
const replayPoints = <int>[11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32];

/// A few seconds of one rep stored as stick-figure points only (no video, so
/// nothing about the user's face or room is kept).
class ReplayClip {
  final int rep, score;
  final List<String> notes;
  final double aspect;

  /// One entry per frame: x,y per kept landmark in thousandths, or -1,-1 when
  /// the landmark was not visible.
  final List<List<int>> frames;

  const ReplayClip({required this.rep, required this.score, required this.notes, required this.aspect, required this.frames});

  static List<int> encode(Pose p) {
    final out = <int>[];
    for (final i in replayPoints) {
      final l = p[i];
      if (l.v < .5) {
        out
          ..add(-1)
          ..add(-1);
      } else {
        out
          ..add((l.x.clamp(0.0, 1.0) * 1000).round())
          ..add((l.y.clamp(0.0, 1.0) * 1000).round());
      }
    }
    return out;
  }

  Map<String, dynamic> toJson() => {'rep': rep, 'sc': score, 'n': notes, 'a': aspect, 'f': frames};

  factory ReplayClip.fromJson(Map<String, dynamic> j) => ReplayClip(
    rep: j['rep'] as int,
    score: j['sc'] as int,
    notes: ((j['n'] as List?) ?? const []).cast<String>(),
    aspect: (j['a'] as num).toDouble(),
    frames: ((j['f'] as List?) ?? const []).map((e) => (e as List).cast<int>()).toList(),
  );
}

/// Plays a [ReplayClip] on a loop, with pause and scrub.
class ReplayView extends StatefulWidget {
  final ReplayClip clip;
  const ReplayView({super.key, required this.clip});
  @override
  State<ReplayView> createState() => _ReplayViewState();
}

class _ReplayViewState extends State<ReplayView> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.clip.frames.length * 110).clamp(800, 20000)),
  )..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final bad = clip.score < 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: clip.aspect.clamp(.5, 2.0),
            child: AnimatedBuilder(
              animation: c,
              builder: (_, _) => CustomPaint(
                painter: _ReplayPainter(clip.frames[(c.value * clip.frames.length).floor().clamp(0, clip.frames.length - 1)], bad ? kWarn : kLime),
              ),
            ),
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: c.isAnimating ? 'Pause replay' : 'Play replay',
              onPressed: () => setState(() => c.isAnimating ? c.stop() : c.repeat()),
              icon: Icon(c.isAnimating ? Icons.pause : Icons.play_arrow),
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: c,
                builder: (_, _) => Slider(
                  value: c.value.clamp(0.0, 1.0),
                  onChanged: (v) => setState(() {
                    c.stop();
                    c.value = v;
                  }),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReplayPainter extends CustomPainter {
  final List<int> f;
  final Color color;
  _ReplayPainter(this.f, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF11161A));
    Offset? at(int lmIndex) {
      final k = replayPoints.indexOf(lmIndex);
      if (k < 0 || f[k * 2] < 0) return null;
      // Mirrored, like the live preview the user saw.
      return Offset((1 - f[k * 2] / 1000) * size.width, f[k * 2 + 1] / 1000 * size.height);
    }

    final line = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in skeleton) {
      final pa = at(a), pb = at(b);
      if (pa != null && pb != null) canvas.drawLine(pa, pb, line);
    }
    for (final i in replayPoints) {
      final p = at(i);
      if (p != null) canvas.drawCircle(p, 5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_ReplayPainter old) => old.f != f;
}
