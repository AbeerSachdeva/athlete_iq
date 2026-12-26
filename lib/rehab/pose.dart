import 'dart:math' as math;

/// One body landmark in normalised image coordinates (0..1) plus the
/// model's confidence that the point is visible in frame.
class Lm {
  final double x, y, v;
  const Lm(this.x, this.y, this.v);
}

/// MediaPipe BlazePose landmark indices used by the coach.
class Idx {
  static const nose = 0;
  static const lEar = 7, rEar = 8;
  static const lIndex = 19, rIndex = 20;
  static const lShoulder = 11, rShoulder = 12;
  static const lElbow = 13, rElbow = 14;
  static const lWrist = 15, rWrist = 16;
  static const lHip = 23, rHip = 24;
  static const lKnee = 25, rKnee = 26;
  static const lAnkle = 27, rAnkle = 28;
  static const lHeel = 29, rHeel = 30;
  static const lFoot = 31, rFoot = 32;
}

/// Skeleton segments drawn over the camera preview.
const skeleton = <(int, int)>[
  (11, 12), (11, 13), (13, 15), (12, 14), (14, 16), // arms + shoulders
  (11, 23), (12, 24), (23, 24), // torso
  (23, 25), (25, 27), (24, 26), (26, 28), // legs
  (27, 29), (29, 31), (28, 30), (30, 32), // feet
];

/// Joints for one side of the body (0 = left, 1 = right).
class Joints {
  final int side;
  const Joints(this.side);
  int get shoulder => side == 0 ? Idx.lShoulder : Idx.rShoulder;
  int get elbow => side == 0 ? Idx.lElbow : Idx.rElbow;
  int get wrist => side == 0 ? Idx.lWrist : Idx.rWrist;
  int get hip => side == 0 ? Idx.lHip : Idx.rHip;
  int get knee => side == 0 ? Idx.lKnee : Idx.rKnee;
  int get ankle => side == 0 ? Idx.lAnkle : Idx.rAnkle;
  int get heel => side == 0 ? Idx.lHeel : Idx.rHeel;
  int get foot => side == 0 ? Idx.lFoot : Idx.rFoot;
  int get otherHip => side == 0 ? Idx.rHip : Idx.lHip;
  int get otherShoulder => side == 0 ? Idx.rShoulder : Idx.lShoulder;
  int get otherKnee => side == 0 ? Idx.rKnee : Idx.lKnee;
  int get otherAnkle => side == 0 ? Idx.rAnkle : Idx.lAnkle;
  int get ear => side == 0 ? Idx.lEar : Idx.rEar;
  int get index => side == 0 ? Idx.lIndex : Idx.rIndex;
}

/// A single detected pose. Angles are computed in pixel space so a
/// non-square camera frame does not distort them.
class Pose {
  final List<Lm> pts;
  final double w, h;
  const Pose(this.pts, {this.w = 1, this.h = 1});

  Lm operator [](int i) => pts[i];

  bool visible(Iterable<int> ids, [double min = 0.5]) =>
      ids.every((i) => i < pts.length && pts[i].v >= min);

  double meanVisibility(Iterable<int> ids) {
    var s = 0.0, n = 0;
    for (final i in ids) {
      s += pts[i].v;
      n++;
    }
    return n == 0 ? 0 : s / n;
  }

  /// Interior angle in degrees at [b] formed by a-b-c (0..180).
  double angle(int a, int b, int c) {
    final ax = (pts[a].x - pts[b].x) * w, ay = (pts[a].y - pts[b].y) * h;
    final cx = (pts[c].x - pts[b].x) * w, cy = (pts[c].y - pts[b].y) * h;
    final dot = ax * cx + ay * cy;
    final m = math.sqrt(ax * ax + ay * ay) * math.sqrt(cx * cx + cy * cy);
    if (m == 0) return 0;
    return math.acos((dot / m).clamp(-1.0, 1.0)) * 180 / math.pi;
  }

  /// Angle (0..180) between the segment [from]→[to] and straight down.
  /// 0° = hanging straight down, 90° = horizontal, 180° = straight up.
  double fromDown(int from, int to) {
    final dx = (pts[to].x - pts[from].x) * w;
    final dy = (pts[to].y - pts[from].y) * h;
    return math.atan2(dx.abs(), dy) * 180 / math.pi;
  }

  /// Angle (0..90) between the segment [a]–[b] and the vertical axis,
  /// ignoring direction. 0° = perfectly upright.
  double tiltFromVertical(int a, int b) {
    final dx = (pts[b].x - pts[a].x) * w;
    final dy = (pts[b].y - pts[a].y) * h;
    return math.atan2(dx.abs(), dy.abs()) * 180 / math.pi;
  }

  /// Centre of the hand (thumb, index and pinky tips), using whichever of
  /// them the model is at least a little sure about. Null if none are.
  /// Hand points are the least reliable landmarks, so the bar is low.
  Lm? hand(int side) {
    final ids = side == 0 ? const [17, 19, 21] : const [18, 20, 22];
    var x = 0.0, y = 0.0, v = 0.0, n = 0;
    for (final i in ids) {
      if (i < pts.length && pts[i].v >= 0.25) {
        x += pts[i].x;
        y += pts[i].y;
        v += pts[i].v;
        n++;
      }
    }
    return n == 0 ? null : Lm(x / n, y / n, v / n);
  }

  /// Interior angle at [b] between a→b and b→[c] where [c] is a free point.
  double angleAt(int a, int b, Lm c) {
    final ax = (pts[a].x - pts[b].x) * w, ay = (pts[a].y - pts[b].y) * h;
    final cx = (c.x - pts[b].x) * w, cy = (c.y - pts[b].y) * h;
    final m = math.sqrt(ax * ax + ay * ay) * math.sqrt(cx * cx + cy * cy);
    if (m == 0) return 0;
    return math.acos(((ax * cx + ay * cy) / m).clamp(-1.0, 1.0)) * 180 / math.pi;
  }

  /// Distance between two landmarks in pixels.
  double dist(int a, int b) {
    final dx = (pts[a].x - pts[b].x) * w, dy = (pts[a].y - pts[b].y) * h;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Angle (degrees, may be negative) the segment [from]→[to] makes with the
  /// horizontal; positive when [to] is above [from] on screen.
  double riseAngle(int from, int to) {
    final dx = (pts[to].x - pts[from].x).abs() * w;
    final dy = (pts[from].y - pts[to].y) * h;
    return math.atan2(dy, dx) * 180 / math.pi;
  }

  /// Horizontal distance between two points as a fraction of shoulder width.
  double shoulderWidth() =>
      ((pts[Idx.lShoulder].x - pts[Idx.rShoulder].x).abs() * w)
          .clamp(1e-6, double.infinity);

  Lm mid(int a, int b) => Lm(
    (pts[a].x + pts[b].x) / 2,
    (pts[a].y + pts[b].y) / 2,
    math.min(pts[a].v, pts[b].v),
  );
}
