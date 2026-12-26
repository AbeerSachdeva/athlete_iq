import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// A stick-figure pose described by angles, so it can be animated smoothly.
///
/// Side view (person faces right): every angle is a segment direction in
/// degrees measured from "straight down", turning towards the front of the
/// body — 0 = down, 90 = forward, 180 = up, -90 = backward.
/// Front view uses [armL], [armR], [legL], [legR] (degrees outward from the
/// body, negative = across the body), [lift] (knee raised, 0..1), [turn]
/// (head turn, -1..1), [tilt], [shrug], [sway], [twist], [holdArm],
/// [overhead] and [frame].
class Fig {
  final double trunk, thigh, shin, uarm, farm, foot;
  final double? thigh2, shin2, hand;
  final double headX, neck, arch;
  final double armL, armR, legL, legR, lift, turn, tilt;
  final double shrug, sway, twist, holdArm, overhead, frame;
  const Fig({
    this.trunk = 180,
    this.thigh = 0,
    this.shin = 0,
    this.uarm = 0,
    this.farm = 0,
    this.foot = 90,
    this.thigh2,
    this.shin2,
    this.hand,
    this.headX = 0,
    this.neck = 0,
    this.arch = 0,
    this.armL = 10,
    this.armR = 10,
    this.legL = 0,
    this.legR = 0,
    this.lift = 0,
    this.turn = 0,
    this.tilt = 0,
    this.shrug = 0,
    this.sway = 0,
    this.twist = 0,
    this.holdArm = 0,
    this.overhead = 0,
    this.frame = 0,
  });

  static double _l(double a, double b, double t) => a + (b - a) * t;
  static double? _ln(double? a, double? b, double t) =>
      a == null && b == null ? null : _l(a ?? b!, b ?? a!, t);
  static double? _lBoth(double? a, double? b, double t) =>
      a == null || b == null ? a : _l(a, b, t);

  static Fig lerp(Fig a, Fig b, double t) => Fig(
    trunk: _l(a.trunk, b.trunk, t), thigh: _l(a.thigh, b.thigh, t),
    shin: _l(a.shin, b.shin, t), uarm: _l(a.uarm, b.uarm, t),
    farm: _l(a.farm, b.farm, t), foot: _l(a.foot, b.foot, t),
    thigh2: _lBoth(a.thigh2, b.thigh2, t), shin2: _lBoth(a.shin2, b.shin2, t),
    hand: _ln(a.hand, b.hand, t),
    headX: _l(a.headX, b.headX, t), neck: _l(a.neck, b.neck, t),
    arch: _l(a.arch, b.arch, t),
    armL: _l(a.armL, b.armL, t), armR: _l(a.armR, b.armR, t),
    legL: _l(a.legL, b.legL, t), legR: _l(a.legR, b.legR, t),
    lift: _l(a.lift, b.lift, t), turn: _l(a.turn, b.turn, t),
    tilt: _l(a.tilt, b.tilt, t), shrug: _l(a.shrug, b.shrug, t),
    sway: _l(a.sway, b.sway, t), twist: _l(a.twist, b.twist, t),
    holdArm: _l(a.holdArm, b.holdArm, t),
    overhead: _l(a.overhead, b.overhead, t), frame: _l(a.frame, b.frame, t),
  );
}

class Demo {
  final bool front, chair, lockFeet, lockAll, anchorHip, wall;
  final Fig start, end;
  final Set<String> hl; // highlighted body parts
  final double anchorX, floorY, scale, armScale;
  final Offset? hipAt; // fixed hip when [lockFeet] is false
  final String startLabel, endLabel;
  final String? note;
  const Demo(
    this.start,
    this.end, {
    this.front = false,
    this.chair = false,
    this.lockFeet = true,
    this.lockAll = false,
    this.anchorHip = false,
    this.wall = false,
    this.hl = const {},
    this.anchorX = .5,
    this.floorY = .94,
    this.scale = 1,
    this.armScale = 1,
    this.hipAt,
    this.startLabel = 'Start',
    this.endLabel = 'Finish',
    this.note,
  });
}

final _cameraDemos = <String, Demo>{
  'mini_squat': Demo(
    const Fig(),
    const Fig(trunk: 158, thigh: 55, shin: -8, uarm: 80, farm: 85),
    hl: {'leg', 'trunk'},
  ),
  'heel_curl': Demo(
    const Fig(thigh2: 0, shin2: 0),
    const Fig(thigh2: 0, shin2: -90),
    hl: {'leg2'},
  ),
  'seated_knee_ext': Demo(
    const Fig(thigh: 90, shin: 3),
    const Fig(thigh: 90, shin: 82),
    chair: true,
    lockFeet: false,
    hipAt: const Offset(.32, .5),
    floorY: .78,
    hl: {'leg'},
  ),
  'side_leg_raise': Demo(
    const Fig(),
    const Fig(legR: 32),
    front: true,
    hl: {'legR'},
  ),
  'lateral_raise': Demo(
    const Fig(armR: 12),
    const Fig(armR: 88),
    front: true,
    hl: {'armR'},
  ),
  'front_raise': Demo(
    const Fig(uarm: 5, farm: 5),
    const Fig(uarm: 90, farm: 90),
    hl: {'arm'},
  ),
  'elbow_curl': Demo(
    const Fig(),
    const Fig(farm: 150),
    hl: {'arm'},
  ),
  'calf_raise': Demo(
    const Fig(),
    const Fig(foot: 38),
    hl: {'leg'},
  ),
  'single_leg_balance': Demo(
    const Fig(),
    const Fig(lift: 1),
    front: true,
    hl: {'legR'},
    endLabel: 'Hold',
  ),
  'march': Demo(
    const Fig(thigh2: 0, shin2: 0),
    const Fig(thigh2: 88, shin2: 0),
    hl: {'leg2'},
  ),
  'sit_to_stand': Demo(
    const Fig(trunk: 160, thigh: 90, shin: 0, uarm: 70, farm: 70),
    const Fig(),
    chair: true,
    hl: {'leg', 'trunk'},
    startLabel: 'Seated',
    endLabel: 'Standing',
  ),
  'hip_hinge': Demo(
    const Fig(),
    const Fig(trunk: 128, shin: -3, thigh: -3, uarm: 20, farm: 20),
    hl: {'trunk'},
  ),
  'glute_bridge': Demo(
    const Fig(trunk: -88, thigh: 138, shin: 14, uarm: 90, farm: 90),
    const Fig(trunk: -62, thigh: 118, shin: 14, uarm: 90, farm: 90),
    anchorX: .7,
    hl: {'trunk', 'leg'},
    endLabel: 'Hold 2s',
  ),
  'plank': Demo(
    const Fig(trunk: -108, thigh: 74, shin: 82, uarm: 0, farm: -90),
    const Fig(trunk: -98, thigh: 82, shin: 82, uarm: 0, farm: -90),
    anchorX: .88,
    scale: .74,
    hl: {'trunk', 'leg'},
    startLabel: 'Sagging ✗',
    endLabel: 'Straight ✓',
  ),
  'neck_rotation': Demo(
    const Fig(turn: -1),
    const Fig(turn: 1),
    front: true,
    hl: {'head'},
    startLabel: 'Turn left',
    endLabel: 'Turn right',
  ),
  'neck_tilt': Demo(
    const Fig(tilt: -22),
    const Fig(tilt: 22),
    front: true,
    hl: {'head'},
    startLabel: 'Tilt left',
    endLabel: 'Tilt right',
  ),
};


// Lying on the back, knees bent, head to the left.
const _lying = Fig(trunk: -90, thigh: 125, shin: 15, uarm: 90, farm: 90);

final _guidedDemos = <String, Demo>{
  'g_breathing': Demo(
    _lying,
    const Fig(trunk: -90, thigh: 125, shin: 15, uarm: 90, farm: 90, arch: .04),
    anchorX: .72,
    lockAll: true,
    hl: {'trunk'},
    startLabel: 'Breathe out',
    endLabel: 'Breathe in',
    note: 'Let your belly rise as you breathe in and fall as you breathe out.',
  ),
  'g_pelvic_floor': Demo(
    _lying,
    _lying,
    anchorX: .72,
    lockAll: true,
    hl: {'trunk'},
    startLabel: 'Squeeze & lift',
    endLabel: 'Release',
    note: 'This is an internal muscle, so there is very little to see. Keep the rest of your body still.',
  ),
  'g_chin_tuck': Demo(
    const Fig(headX: .10),
    const Fig(headX: -.01),
    hl: {'head'},
    startLabel: 'Head forward',
    endLabel: 'Chin tucked',
    note: 'Glide your head straight back — do not tilt it down.',
  ),
  'g_cat_cow': Demo(
    const Fig(trunk: 90, thigh: 0, shin: -90, foot: -90, arch: .08, neck: -40),
    const Fig(trunk: 90, thigh: 0, shin: -90, foot: -90, arch: -.06, neck: 35),
    anchorX: .3,
    lockAll: true,
    armScale: .77,
    hl: {'trunk', 'head'},
    startLabel: 'Cat — round up',
    endLabel: 'Cow — dip down',
  ),
  'g_pelvic_tilt': Demo(
    const Fig(trunk: -90, thigh: 125, shin: 15, uarm: 90, farm: 90, arch: .035),
    const Fig(trunk: -90, thigh: 125, shin: 15, uarm: 90, farm: 90, arch: 0),
    anchorX: .72,
    lockAll: true,
    hl: {'trunk'},
    startLabel: 'Natural curve',
    endLabel: 'Back flat',
  ),
  'g_ankle_alphabet': Demo(
    const Fig(thigh: 90, shin: 55, foot: 120, thigh2: 90, shin2: 0),
    const Fig(thigh: 90, shin: 55, foot: 55, thigh2: 90, shin2: 0),
    chair: true,
    anchorHip: true,
    anchorX: .3,
    hl: {'leg'},
    startLabel: 'Toes up',
    endLabel: 'Toes down',
    note: 'Use your big toe to draw each letter in the air.',
  ),
  'g_pendulum': Demo(
    const Fig(trunk: 120, uarm: -25, farm: -25),
    const Fig(trunk: 120, uarm: 25, farm: 25),
    hl: {'arm'},
    startLabel: 'Swing back',
    endLabel: 'Swing forward',
    note: 'Rest your other hand on a table. Let your body sway the arm — keep the shoulder relaxed.',
  ),
  'g_wrist_stretch': Demo(
    const Fig(uarm: 90, farm: 90, hand: 90),
    const Fig(uarm: 90, farm: 90, hand: 15),
    hl: {'arm'},
    startLabel: 'Arm out, palm up',
    endLabel: 'Fingers pulled down',
    note: 'Use your other hand to gently pull the fingers — a mild stretch only.',
  ),
  'g_tendon_glide': Demo(
    const Fig(farm: 170, uarm: 5, hand: 178),
    const Fig(farm: 170, uarm: 5, hand: 105),
    hl: {'arm'},
    startLabel: 'Fingers straight',
    endLabel: 'Hook fist',
    note: 'Move through: straight → hook fist → full fist → straight fist.',
  ),
  'g_heel_slides': Demo(
    const Fig(trunk: -90, thigh: 90, shin: 90, thigh2: 90, shin2: 90, uarm: 90, farm: 90),
    const Fig(trunk: -90, thigh: 125, shin: 15, thigh2: 90, shin2: 90, uarm: 90, farm: 90),
    anchorHip: true,
    anchorX: .22,
    lockAll: true,
    hl: {'leg'},
    startLabel: 'Legs straight',
    endLabel: 'Heel slid towards you',
    note: 'Keep your foot on the floor and slide it slowly.',
  ),
  'g_elbow_rom': Demo(
    const Fig(),
    const Fig(farm: 140),
    hl: {'arm'},
    startLabel: 'Arm straight',
    endLabel: 'Elbow bent',
    note: 'No weight — slow and comfortable only.',
  ),
  'g_weight_shift': Demo(
    const Fig(sway: -.05, uarm: 5),
    const Fig(sway: .05, uarm: 5),
    front: true,
    hl: {'trunk'},
    startLabel: 'Weight left',
    endLabel: 'Weight right',
    note: 'Hold a support and keep your body tall.',
  ),
  'w_walk': Demo(
    const Fig(thigh2: 0, shin2: 0, uarm: 30, farm: 30),
    const Fig(thigh2: 88, shin2: 0, uarm: -30, farm: -30),
    hl: {'leg2', 'arm'},
    startLabel: 'Foot down',
    endLabel: 'Knee up',
    note: 'Swing your arms as you march.',
  ),
  'w_arm_circles': Demo(
    const Fig(armL: 75, armR: 75),
    const Fig(armL: 105, armR: 105),
    front: true,
    hl: {'armR'},
    startLabel: 'Arms low',
    endLabel: 'Arms high',
    note: 'Make small circles — forward first, then backward.',
  ),
  'w_shoulder_rolls': Demo(
    const Fig(),
    const Fig(shrug: 1),
    front: true,
    hl: {'shoulders'},
    startLabel: 'Shoulders down',
    endLabel: 'Shoulders up',
    note: 'Lift, roll back and down in one smooth circle.',
  ),
  'w_neck_rolls': Demo(
    const Fig(tilt: -25),
    const Fig(tilt: 25),
    front: true,
    hl: {'head'},
    startLabel: 'Ear to left shoulder',
    endLabel: 'Ear to right shoulder',
    note: 'Roll through the front in a half-circle. Never roll your head backward.',
  ),
  'w_ankle_circles': Demo(
    const Fig(thigh: 90, shin: 55, foot: 60, thigh2: 90, shin2: 0),
    const Fig(thigh: 90, shin: 55, foot: 125, thigh2: 90, shin2: 0),
    chair: true,
    anchorHip: true,
    anchorX: .3,
    hl: {'leg'},
    startLabel: 'Toes down',
    endLabel: 'Toes up',
    note: 'Draw big circles with your toes, then reverse direction.',
  ),
  'w_hip_circles': Demo(
    const Fig(sway: -.05),
    const Fig(sway: .05),
    front: true,
    hl: {'trunk'},
    startLabel: 'Hips left',
    endLabel: 'Hips right',
    note: 'Circle your hips as if drawing a big circle with your belt buckle.',
  ),
  'w_leg_swings': Demo(
    const Fig(thigh2: -35, shin2: -35, uarm: 80, farm: 80),
    const Fig(thigh2: 40, shin2: 40, uarm: 80, farm: 80),
    wall: true,
    hl: {'leg2'},
    startLabel: 'Leg back',
    endLabel: 'Leg forward',
    note: 'Hold a wall or chair for balance.',
  ),
  'w_knee_bends': Demo(
    const Fig(uarm: 80, farm: 80),
    const Fig(trunk: 168, thigh: 35, shin: -12, uarm: 80, farm: 80),
    wall: true,
    hl: {'leg'},
    startLabel: 'Standing',
    endLabel: 'Small bend',
    note: 'Hold a support and only bend a short way.',
  ),
  'w_wrist_circles': Demo(
    const Fig(uarm: 90, farm: 90, hand: 50),
    const Fig(uarm: 90, farm: 90, hand: 130),
    hl: {'arm'},
    startLabel: 'Hand down',
    endLabel: 'Hand up',
    note: 'Circle the wrists slowly in both directions.',
  ),
  'w_trunk_rotation': Demo(
    const Fig(twist: -1, armL: 14, armR: 14),
    const Fig(twist: 1, armL: 14, armR: 14),
    front: true,
    hl: {'trunk', 'shoulders'},
    startLabel: 'Turn left',
    endLabel: 'Turn right',
    note: 'Keep your hips facing forward and turn from the middle of your back.',
  ),
  'c_hamstring': Demo(
    const Fig(thigh: 90, shin: 0, thigh2: 61, shin2: 61),
    const Fig(trunk: 142, thigh: 90, shin: 0, thigh2: 61, shin2: 61, uarm: 105, farm: 105),
    chair: true,
    hl: {'leg2', 'trunk'},
    startLabel: 'Sit tall',
    endLabel: 'Lean from the hips',
    note: 'Keep your back long and the straight leg’s heel on the floor.',
  ),
  'c_quad': Demo(
    const Fig(thigh2: 0, shin2: 0, uarm: -10, farm: -10),
    const Fig(thigh2: 5, shin2: -165, uarm: -10, farm: -10),
    hl: {'leg2'},
    startLabel: 'Stand tall',
    endLabel: 'Heel to buttock',
    note: 'Hold a wall for balance and keep your knees close together.',
  ),
  'c_calf': Demo(
    const Fig(thigh2: 0, shin2: 0, uarm: 95, farm: 95),
    const Fig(trunk: 152, thigh: 40, shin: -8, thigh2: -30, shin2: -30, uarm: 105, farm: 105),
    wall: true,
    hl: {'leg2'},
    startLabel: 'Face the wall',
    endLabel: 'Back leg straight',
    note: 'Keep the back heel flat on the floor.',
  ),
  'c_hip_flexor': Demo(
    const Fig(thigh: 70, shin: -10, thigh2: -8, shin2: -90),
    const Fig(thigh: 85, shin: 0, thigh2: -8, shin2: -90),
    hl: {'leg2', 'trunk'},
    startLabel: 'Kneel tall',
    endLabel: 'Hips forward',
    note: 'Tuck your tailbone under and keep your chest tall.',
  ),
  'c_glute': Demo(
    const Fig(trunk: -90, thigh: 125, shin: 15, thigh2: 135, shin2: 20, uarm: 90, farm: 90),
    const Fig(trunk: -90, thigh: 125, shin: 15, thigh2: 150, shin2: 75, uarm: 90, farm: 90),
    anchorX: .7,
    lockAll: true,
    hl: {'leg2'},
    startLabel: 'Knees bent',
    endLabel: 'Ankle over knee',
    note: 'Gently draw the bottom thigh towards your chest.',
  ),
  'c_childs_pose': Demo(
    const Fig(trunk: 90, thigh: 0, shin: -90, foot: -90, uarm: 0, farm: 0),
    const Fig(trunk: 72, thigh: 80, shin: -90, foot: -90, uarm: 90, farm: 90, neck: -40),
    anchorX: .2,
    lockAll: true,
    armScale: .77,
    hl: {'trunk'},
    startLabel: 'On hands and knees',
    endLabel: 'Sit back, arms forward',
  ),
  'c_cross_body': Demo(
    const Fig(),
    const Fig(armR: -82, holdArm: 1),
    front: true,
    hl: {'armR'},
    startLabel: 'Arms relaxed',
    endLabel: 'Arm across chest',
    note: 'Hold the arm above the elbow, never on the joint.',
  ),
  'c_triceps': Demo(
    const Fig(),
    const Fig(overhead: 1, holdArm: 1),
    front: true,
    hl: {'armR'},
    startLabel: 'Arms relaxed',
    endLabel: 'Hand behind head',
    note: 'Gently press the elbow back with your other hand.',
  ),
  'c_chest': Demo(
    const Fig(),
    const Fig(frame: 1, twist: .7),
    front: true,
    hl: {'armR'},
    startLabel: 'Stand in the doorway',
    endLabel: 'Turn away gently',
    note: 'Forearm on the frame, elbow about shoulder height.',
  ),
  'c_neck_stretch': Demo(
    const Fig(),
    const Fig(tilt: -26),
    front: true,
    hl: {'head'},
    startLabel: 'Sit tall',
    endLabel: 'Ear towards shoulder',
    note: 'Keep the opposite shoulder relaxed and down.',
  ),
  'c_forearm_ext': Demo(
    const Fig(uarm: 90, farm: 90, hand: 90),
    const Fig(uarm: 90, farm: 90, hand: 15),
    hl: {'arm'},
    startLabel: 'Arm out, palm down',
    endLabel: 'Fingers pulled down',
    note: 'Use your other hand to press the back of the hand gently towards you.',
  ),
};


final demos = <String, Demo>{..._cameraDemos, ..._guidedDemos};

Offset _d(double deg) {
  final r = deg * math.pi / 180;
  return Offset(math.sin(r), math.cos(r));
}

/// Joint positions for a side-view figure, already placed on the floor.
class _Side {
  Offset hip = Offset.zero, knee = Offset.zero, ankle = Offset.zero;
  Offset toe = Offset.zero, sh = Offset.zero, mid = Offset.zero;
  Offset hc = Offset.zero, el = Offset.zero, wr = Offset.zero;
  Offset? hand, k2, a2, toe2;
}

_Side _solveSide(Demo d, Fig f) {
  final m = d.scale, am = d.armScale * m;
  final o = _Side();
  final hip = d.hipAt ?? Offset.zero;
  final tdir = _d(f.trunk);
  o.hip = hip;
  o.knee = hip + _d(f.thigh) * .24 * m;
  o.ankle = o.knee + _d(f.shin) * .22 * m;
  o.toe = o.ankle + _d(f.foot) * .11 * m;
  o.sh = hip + tdir * .30 * m;
  final up = Offset(tdir.dy, -tdir.dx); // perpendicular, "up" when lying prone
  o.mid = (hip + o.sh) / 2 + up * f.arch;
  o.hc = o.sh + _d(f.trunk + f.neck) * .10 * m + Offset(f.headX * m, 0);
  o.el = o.sh + _d(f.uarm) * .16 * am;
  o.wr = o.el + _d(f.farm) * .15 * am;
  if (f.hand != null) o.hand = o.wr + _d(f.hand!) * .07 * m;
  if (f.thigh2 != null) {
    o.k2 = hip + _d(f.thigh2!) * .24 * m;
    o.a2 = o.k2! + _d(f.shin2 ?? 0) * .22 * m;
    o.toe2 = o.a2! + _d(90) * .11 * m;
  }
  if (!d.lockFeet) return o;

  final all = [o.hip, o.knee, o.ankle, o.toe, o.sh, o.mid, o.el, o.wr, o.hc + const Offset(0, .055)];
  final feet = [o.toe, o.ankle, if (o.toe2 != null) o.toe2!, if (o.a2 != null) o.a2!];
  final bottom = (d.lockAll ? all : feet).map((e) => e.dy).reduce(math.max);
  final dx = d.anchorHip ? d.anchorX - o.hip.dx : d.anchorX - o.ankle.dx;
  final shift = Offset(dx, d.floorY - bottom);
  Offset p(Offset v) => v + shift;
  o
    ..hip = p(o.hip)
    ..knee = p(o.knee)
    ..ankle = p(o.ankle)
    ..toe = p(o.toe)
    ..sh = p(o.sh)
    ..mid = p(o.mid)
    ..hc = p(o.hc)
    ..el = p(o.el)
    ..wr = p(o.wr)
    ..hand = o.hand == null ? null : p(o.hand!)
    ..k2 = o.k2 == null ? null : p(o.k2!)
    ..a2 = o.a2 == null ? null : p(o.a2!)
    ..toe2 = o.toe2 == null ? null : p(o.toe2!);
  return o;
}

class _FigPainter extends CustomPainter {
  final Demo demo;
  final Fig fig;
  _FigPainter(this.demo, this.fig);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final ox = (size.width - s) / 2, oy = (size.height - s) / 2;
    Offset px(Offset p) => Offset(ox + p.dx * s, oy + p.dy * s);
    final base = Paint()
      ..color = kText
      ..strokeWidth = s * .035
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final lime = Paint()
      ..color = kLime
      ..strokeWidth = s * .042
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final scenery = Paint()
      ..color = kMuted
      ..strokeWidth = s * .022
      ..strokeCap = StrokeCap.round;

    void seg(Offset a, Offset b, [bool hl = false]) =>
        canvas.drawLine(px(a), px(b), hl ? lime : base);
    void head(Offset c, bool hl, {Offset? nose}) {
      canvas.drawCircle(px(c), s * .055, hl ? lime : base);
      if (nose != null) {
        canvas.drawCircle(px(nose), s * .012, Paint()..color = hl ? kLime : kText);
      }
    }

    canvas.drawLine(
      Offset(ox + s * .05, oy + demo.floorY * s),
      Offset(ox + s * .95, oy + demo.floorY * s),
      Paint()
        ..color = kLine
        ..strokeWidth = 2,
    );
    if (demo.front) {
      _front(canvas, seg, head, px, scenery);
    } else {
      _side(canvas, seg, head, px, scenery);
    }
  }

  bool _hl(String k) => demo.hl.contains(k);

  void _front(
    Canvas canvas,
    void Function(Offset, Offset, [bool]) seg,
    void Function(Offset, bool, {Offset? nose}) head,
    Offset Function(Offset) px,
    Paint scenery,
  ) {
    final f = fig;
    double rad(double v) => v * math.pi / 180;
    final hipC = Offset(.5 + f.sway, demo.floorY - .46);
    final shC = Offset(.5, demo.floorY - .76);
    final half = .11 * math.cos(rad(f.twist * 65));
    final lift = f.shrug * .035;
    final sL = shC + Offset(-half, -lift), sR = shC + Offset(half, -lift);
    final hL = hipC + const Offset(-.06, 0), hR = hipC + const Offset(.06, 0);
    seg(sL, sR, _hl('shoulders'));
    seg(hL, hR);
    seg(shC, hipC, _hl('trunk'));

    // Right arm (viewer's right).
    Offset dirR = Offset(math.sin(rad(f.armR)), math.cos(rad(f.armR)));
    var elR = sR + dirR * .16, wrR = sR + dirR * .32;
    if (f.overhead > 0) {
      elR = Offset.lerp(elR, sR + const Offset(.03, -.15), f.overhead)!;
      wrR = Offset.lerp(wrR, shC + const Offset(.0, -.13), f.overhead)!;
    }
    if (f.frame > 0) {
      elR = Offset.lerp(elR, sR + const Offset(.16, 0), f.frame)!;
      wrR = Offset.lerp(wrR, sR + const Offset(.16, -.16), f.frame)!;
      final fx = sR.dx + .17;
      canvas.drawLine(px(Offset(fx, demo.floorY - .72)), px(Offset(fx, demo.floorY)), scenery);
    }
    seg(sR, elR, _hl('armR'));
    seg(elR, wrR, _hl('armR'));

    // Left arm, optionally holding the right arm.
    final dirL = Offset(-math.sin(rad(f.armL)), math.cos(rad(f.armL)));
    final wrL = Offset.lerp(sL + dirL * .32, f.overhead > 0 ? elR : (sR + dirR * .16), f.holdArm)!;
    seg(sL, wrL);

    // Legs.
    final dl = Offset(-math.sin(rad(f.legL)), math.cos(rad(f.legL)));
    final kl = hL + dl * .23;
    seg(hL, kl);
    seg(kl, kl + dl * .23);
    final dr = Offset(math.sin(rad(f.legR)), math.cos(rad(f.legR)));
    final kr = f.lift > 0 ? hR + Offset(.015, .23 * (1 - .8 * f.lift)) : hR + dr * .23;
    final ar = f.lift > 0 ? kr + const Offset(0, .23) : kr + dr * .23;
    seg(hR, kr, _hl('legR'));
    seg(kr, ar, _hl('legR'));

    // Head.
    final t = rad(f.tilt);
    final hd = Offset(math.sin(t), -math.cos(t));
    final hc = shC + Offset(0, -lift) + hd * .12;
    seg(shC + Offset(0, -lift), hc - hd * .055, _hl('head'));
    head(hc, _hl('head'), nose: hc + Offset(f.turn * .035, .012));
  }

  void _side(
    Canvas canvas,
    void Function(Offset, Offset, [bool]) seg,
    void Function(Offset, bool, {Offset? nose}) head,
    Offset Function(Offset) px,
    Paint scenery,
  ) {
    final o = _solveSide(demo, fig);
    final startPts = _solveSide(demo, demo.start);
    if (demo.chair) {
      final h0 = startPts.hip;
      final seatY = h0.dy + .028;
      canvas.drawLine(px(Offset(h0.dx - .13, seatY)), px(Offset(h0.dx + .12, seatY)), scenery);
      canvas.drawLine(px(Offset(h0.dx - .13, seatY)), px(Offset(h0.dx - .13, seatY - .30)), scenery);
      canvas.drawLine(px(Offset(h0.dx - .10, seatY)), px(Offset(h0.dx - .10, demo.floorY)), scenery);
      canvas.drawLine(px(Offset(h0.dx + .10, seatY)), px(Offset(h0.dx + .10, demo.floorY)), scenery);
    }
    if (demo.wall) {
      final wx = _solveSide(demo, demo.end).wr.dx + .025;
      canvas.drawLine(px(Offset(wx, .12)), px(Offset(wx, demo.floorY)), scenery);
    }
    seg(o.hip, o.mid, _hl('trunk'));
    seg(o.mid, o.sh, _hl('trunk'));
    seg(o.hip, o.knee, _hl('leg'));
    seg(o.knee, o.ankle, _hl('leg'));
    seg(o.ankle, o.toe, _hl('leg'));
    if (o.k2 != null && o.a2 != null && o.toe2 != null) {
      seg(o.hip, o.k2!, _hl('leg2'));
      seg(o.k2!, o.a2!, _hl('leg2'));
      seg(o.a2!, o.toe2!, _hl('leg2'));
    }
    seg(o.sh, o.hc, _hl('head'));
    seg(o.sh, o.el, _hl('arm'));
    seg(o.el, o.wr, _hl('arm'));
    if (o.hand != null) seg(o.wr, o.hand!, _hl('arm'));
    head(o.hc, _hl('head'), nose: o.hc + const Offset(.03, .004));
  }

  @override
  bool shouldRepaint(_FigPainter old) => old.fig != fig || old.demo != demo;
}

/// Animated picture of an exercise plus static start/finish frames.
class ExerciseDemo extends StatefulWidget {
  /// Id of a camera-coached or guided exercise.
  final String id;
  const ExerciseDemo(this.id, {super.key});
  @override
  State<ExerciseDemo> createState() => _ExerciseDemoState();
}

class _ExerciseDemoState extends State<ExerciseDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = demos[widget.id];
    if (d == null) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: kCard2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: c,
              builder: (_, _) => CustomPaint(
                painter: _FigPainter(
                  d,
                  Fig.lerp(d.start, d.end, Curves.easeInOut.transform(c.value)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _thumb(d, d.start, '1  ${d.startLabel}'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.arrow_forward, color: kMuted),
              ),
              _thumb(d, d.end, '2  ${d.endLabel}'),
            ],
          ),
          const SizedBox(height: 6),
          if (d.note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                d.note!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
          Text(
            '${d.front ? 'Front' : 'Side'} view · illustration — your own range may differ',
            style: const TextStyle(color: kMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _thumb(Demo d, Fig f, String label) => Expanded(
    child: Column(
      children: [
        Container(
          height: 110,
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomPaint(size: Size.infinite, painter: _FigPainter(d, f)),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
