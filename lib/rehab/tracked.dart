import 'dart:math' as math;

import 'exercises.dart';
import 'pose.dart';
import 'programs.dart';

/// Camera tracking for every guided exercise (warm-ups, stretches, mobility).
///
/// Each guided exercise has a tracked twin with the same id. Moving exercises
/// count reps from a joint angle; stretches count a timed hold once you reach
/// the stretch position. Where a camera cannot see the thing itself (breath,
/// pelvic floor, fingers) it checks position and stillness instead, and the
/// setup text says so.
Exercise? trackedFor(String id) => _tracked[id];

/// Bend at the wrist (180 = straight). Uses the hand centre; if the model
/// cannot see the hand at all it reports "straight" so nothing is counted.
double _wristBend(Pose p, Joints j) {
  final h = p.hand(j.side);
  return h == null ? 180 : p.angleAt(j.elbow, j.wrist, h);
}

bool _handLost(Pose p, Joints j) => p.hand(j.side) == null;
const _handCue =
    'I cannot see your hand — hold it open, side-on to the camera, in good light.';

double _torso(Pose p, int shoulder, int hip) =>
    math.max(p.dist(shoulder, hip), 1e-6);

double _tiltAvg(Pose p) =>
    (p.tiltFromVertical(Idx.lHip, Idx.lShoulder) +
        p.tiltFromVertical(Idx.rHip, Idx.rShoulder)) /
    2;

double _headTilt(Pose p) =>
    math.atan2(
      (p[Idx.lEar].y - p[Idx.rEar].y).abs() * p.h,
      (p[Idx.lEar].x - p[Idx.rEar].x).abs() * p.w,
    ) *
    180 /
    math.pi;

bool _uneven(Pose p) =>
    (p[Idx.lShoulder].y - p[Idx.rShoulder].y).abs() * p.h / p.shoulderWidth() > 0.14;

double _knee(Pose p, int side) => side == 0
    ? p.angle(Idx.lHip, Idx.lKnee, Idx.lAnkle)
    : p.angle(Idx.rHip, Idx.rKnee, Idx.rAnkle);

double _kneeMin(Pose p) => math.min(_knee(p, 0), _knee(p, 1));
double _kneeMax(Pose p) => math.max(_knee(p, 0), _knee(p, 1));

/// The leg whose knee is more bent (0 = left, 1 = right).
Joints _bentLeg(Pose p) => Joints(_knee(p, 0) <= _knee(p, 1) ? 0 : 1);

double _hipAngle(Pose p, int side) => side == 0
    ? p.angle(Idx.lShoulder, Idx.lHip, Idx.lKnee)
    : p.angle(Idx.rShoulder, Idx.rHip, Idx.rKnee);

double _armLen(Pose p, Joints j) =>
    math.max(p.dist(j.shoulder, j.elbow) + p.dist(j.elbow, j.wrist), 1e-6);

/// Which arm is doing the work: the one with the higher elbow.
Joints _highArm(Pose p) =>
    p[Idx.lElbow].y <= p[Idx.rElbow].y ? const Joints(0) : const Joints(1);

const _bodyIds = [
  Idx.lShoulder, Idx.rShoulder, Idx.lHip, Idx.rHip,
  Idx.lKnee, Idx.rKnee, Idx.lAnkle, Idx.rAnkle,
];
const _bodyWithFeet = [..._bodyIds, Idx.lHeel, Idx.rHeel, Idx.lFoot, Idx.rFoot];

Exercise _t(
  String id, {
  required String view,
  required String setup,
  required double start,
  required double target,
  required double Function(Pose, Joints) measure,
  required List<int> Function(Joints) required,
  required List<FormRule> rules,
  required String hint,
  int hold = 0,
  int? reps,
  int? sets,
  bool both = false,
  bool relative = false,
  bool Function(Pose, Joints)? ready,
  String readyCue = '',
}) {
  final g = guidedById(id)!;
  return Exercise(
    id: id,
    name: g.name,
    summary: g.summary,
    area: g.area,
    view: view,
    setup: setup,
    steps: g.steps,
    goodFor: [g.kind.label, g.area.label],
    sets: sets ?? g.sets,
    reps: reps ?? g.reps,
    startAngle: start,
    targetAngle: target,
    measure: measure,
    required: required,
    rules: rules,
    bodyHint: hint,
    holdSeconds: hold,
    bothSides: both,
    relative: relative,
    ready: ready,
    readyCue: readyCue,
  );
}

bool _lying(Pose p, Joints j) => p.tiltFromVertical(j.hip, j.shoulder) > 60;
const _lieCue =
    'Lie down on your back, knees bent, with the phone on the floor beside you.';
const _lieSetup =
    'Lie on your back with your knees bent and feet flat. Put the phone on the floor about 2 m to your side so your shoulders, hips, knees and feet are in view. The coach starts once it sees you lying down.';

final _tracked = <String, Exercise>{
  // ---------------------------------------------------------- mobility
  'g_breathing': _t(
    'g_breathing',
    view: 'Side',
    setup: '$_lieSetup The camera checks that you stay lying still — it cannot see your breathing itself, so follow the in and out voice cues.',
    start: 50, target: 20, hold: 10,
    measure: (p, j) => 90 - p.tiltFromVertical(j.hip, j.shoulder),
    required: (j) => [j.shoulder, j.hip, j.knee],
    hint: 'shoulders to knees',
    ready: _lying,
    readyCue: _lieCue,
    rules: [
      FormRule('sit_up', 'Stay lying down — relax your head and shoulders.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) < 50),
    ],
  ),
  'g_pelvic_floor': _t(
    'g_pelvic_floor',
    view: 'Side',
    setup: '$_lieSetup The pelvic floor is an internal muscle the camera cannot see, so it checks that you stay lying still while you squeeze.',
    start: 50, target: 20, hold: 5,
    measure: (p, j) => 90 - p.tiltFromVertical(j.hip, j.shoulder),
    required: (j) => [j.shoulder, j.hip, j.knee],
    hint: 'shoulders to knees',
    ready: _lying,
    readyCue: _lieCue,
    rules: [
      FormRule('sit_up', 'Stay lying down and relaxed.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) < 50),
      FormRule('knees', 'Keep your thighs and buttocks relaxed — squeeze only the pelvic floor.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 60),
    ],
  ),
  'g_chin_tuck': _t(
    'g_chin_tuck',
    view: 'Side',
    setup: 'Sit or stand side-on to the camera about 1.5 m away so your ear, shoulder and hip are in view.',
    start: 26, target: 9, hold: 5,
    measure: (p, j) => (p[j.ear].x - p[j.shoulder].x).abs() * p.w / _torso(p, j.shoulder, j.hip) * 100,
    required: (j) => [j.ear, j.shoulder, j.hip, Idx.nose],
    hint: 'head, shoulder and hip',
    rules: [
      FormRule('dip', 'Keep your eyes level — do not tilt your head down.', (p, j) => (p[Idx.nose].y - p[j.ear].y) * p.h / _torso(p, j.shoulder, j.hip) > .3),
    ],
  ),
  'g_cat_cow': _t(
    'g_cat_cow',
    view: 'Side',
    setup: 'On hands and knees, side-on to the camera on the floor 2 m away, with head, shoulders, hips and knees in view.',
    start: 0, target: 20, reps: 8, relative: true,
    measure: (p, j) => (p[j.shoulder].y - p[Idx.nose].y) * p.h / _torso(p, j.shoulder, j.hip) * 100,
    required: (j) => [Idx.nose, j.shoulder, j.hip, j.knee],
    hint: 'head to knees',
    rules: [
      FormRule('hips', 'Keep your hips over your knees.', (p, j) => (p[j.hip].x - p[j.knee].x).abs() * p.w / _torso(p, j.shoulder, j.hip) > .7),
    ],
  ),
  'g_pelvic_tilt': _t(
    'g_pelvic_tilt',
    view: 'Side',
    setup: 'Lie on your back with the phone on the floor 2 m to your side. The camera checks your lying position (knees bent, body flat); the small pelvic tilt itself is too subtle to see, so follow the cues.',
    start: 170, target: 115, hold: 5,
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    hint: 'shoulders to feet',
    ready: _lying,
    readyCue: _lieCue,
    rules: [
      FormRule('flat', 'Lie flat on your back.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) < 55),
    ],
  ),
  'g_ankle_alphabet': _t(
    'g_ankle_alphabet',
    view: 'Side',
    setup: 'Sit side-on to the camera with your leg supported and your foot, heel and knee in view. The camera counts ankle movements — point and flex through your full range.',
    start: 4, target: 26, reps: 10, sets: 2,
    measure: (p, j) => p.riseAngle(j.heel, j.foot).abs(),
    required: (j) => [j.hip, j.knee, j.ankle, j.heel, j.foot],
    hint: 'hip to toes',
    rules: [
      FormRule('leg', 'Keep your leg supported — move only your ankle.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 60),
    ],
  ),
  'g_pendulum': _t(
    'g_pendulum',
    view: 'Front',
    setup: 'Lean forward, supported by your other hand on a table, facing the camera about 2 m away so your shoulder, elbow and hand are in view.',
    start: 4, target: 22, reps: 12, sets: 2,
    measure: (p, j) => p.fromDown(j.shoulder, j.wrist),
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    hint: 'shoulder to hand',
    rules: [
      FormRule('loose', 'Let your arm hang loose and straight.', (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 140),
    ],
  ),
  'g_wrist_stretch': _t(
    'g_wrist_stretch',
    view: 'Side',
    setup: 'Hold your arm straight out in front, side-on to the camera, so your shoulder, elbow, wrist and fingers are in view.',
    start: 176, target: 156, hold: 20,
    measure: _wristBend,
    required: (j) => [j.shoulder, j.elbow, j.wrist],
    hint: 'shoulder to fingers',
    rules: [
      FormRule('hand', _handCue, _handLost),
      FormRule('straight', 'Keep your arm straight.', (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 150),
    ],
  ),
  'g_tendon_glide': _t(
    'g_tendon_glide',
    view: 'Front',
    setup: 'Face the camera about 1.5 m away and hold one forearm up in front of you, hand open, with your elbow and wrist in view. The camera checks that your forearm stays raised and steady; your fingers are too small to track, so follow the steps for the finger positions.',
    start: 5, target: 30, hold: 6, both: true,
    measure: (p, j) {
      final a = _highArm(p);
      return p.riseAngle(a.elbow, a.wrist);
    },
    required: (j) => [Idx.lElbow, Idx.rElbow, Idx.lWrist, Idx.rWrist],
    hint: 'elbow and hand',
    rules: [
      FormRule('drop', 'Keep your forearm raised so I can see your hand.', (p, j) {
        final a = _highArm(p);
        return p.riseAngle(a.elbow, a.wrist) < 12;
      }),
    ],
  ),
  // ----------------------------------------------------------- warm-ups
  'w_walk': _t(
    'w_walk',
    view: 'Front',
    setup: 'Face the camera about 2 m away with your whole body in view. March on the spot near a support.',
    start: 176, target: 125, reps: 24, both: true,
    measure: (p, j) => math.min(_hipAngle(p, 0), _hipAngle(p, 1)),
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('lean', 'Stay tall — do not lean back.', (p, j) => _tiltAvg(p) > 18),
    ],
  ),
  'w_arm_circles': _t(
    'w_arm_circles',
    view: 'Front',
    setup: 'Face the camera about 2 m away with your arms out to the sides, shoulders to hands in view.',
    start: 0, target: 22, reps: 16, relative: true,
    measure: (p, j) => (p[j.shoulder].y - p[j.wrist].y) * p.h / _armLen(p, j) * 100,
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    hint: 'shoulders to hands',
    rules: [
      FormRule('straight', 'Keep your arms straight.', (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 140),
    ],
  ),
  'w_shoulder_rolls': _t(
    'w_shoulder_rolls',
    view: 'Front',
    setup: 'Face the camera about 1.5 m away so both ears and shoulders are in view.',
    start: 0, target: -14, reps: 10, both: true, relative: true,
    measure: (p, j) => ((p[Idx.lShoulder].y - p[Idx.lEar].y) + (p[Idx.rShoulder].y - p[Idx.rEar].y)) / 2 * p.h / p.shoulderWidth() * 100,
    required: (j) => [Idx.lEar, Idx.rEar, Idx.lShoulder, Idx.rShoulder],
    hint: 'head and both shoulders',
    rules: [
      FormRule('level', 'Lift both shoulders together.', (p, j) => _uneven(p)),
    ],
  ),
  'w_neck_rolls': _t(
    'w_neck_rolls',
    view: 'Front',
    setup: 'Face the camera about 1.5 m away so your head and both shoulders are in view.',
    start: 2, target: 18, reps: 8, both: true,
    measure: (p, j) => _headTilt(p),
    required: (j) => [Idx.lEar, Idx.rEar, Idx.lShoulder, Idx.rShoulder],
    hint: 'head and both shoulders',
    rules: [
      FormRule('shrug', 'Keep your shoulders level and relaxed.', (p, j) => _uneven(p)),
    ],
  ),
  'w_ankle_circles': _t(
    'w_ankle_circles',
    view: 'Side',
    setup: 'Sit side-on to the camera with one foot lifted and your knee, ankle, heel and toes in view. The camera counts ankle movements through your full range.',
    start: 4, target: 26, reps: 12, sets: 1,
    measure: (p, j) => p.riseAngle(j.heel, j.foot).abs(),
    required: (j) => [j.hip, j.knee, j.ankle, j.heel, j.foot],
    hint: 'hip to toes',
    rules: [
      FormRule('leg', 'Keep your leg still — move only your ankle.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 60),
    ],
  ),
  'w_hip_circles': _t(
    'w_hip_circles',
    view: 'Front',
    setup: 'Face the camera about 2 m away with your whole body in view and your hands on your hips.',
    start: 3, target: 13, reps: 12, both: true,
    measure: (p, j) => ((p.mid(Idx.lHip, Idx.rHip).x - p.mid(Idx.lShoulder, Idx.rShoulder).x).abs() * p.w) / p.shoulderWidth() * 100,
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('knees', 'Keep your knees soft but not bent.', (p, j) => _kneeMin(p) < 150),
    ],
  ),
  'w_leg_swings': _t(
    'w_leg_swings',
    view: 'Side',
    setup: 'Stand side-on to the camera about 2 m away, holding a wall or chair, with your whole body in view.',
    start: 5, target: 32, reps: 16, both: true,
    measure: (p, j) => math.max(p.fromDown(Idx.lHip, Idx.lAnkle), p.fromDown(Idx.rHip, Idx.rAnkle)),
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('lean', 'Stay upright as you swing.', (p, j) => _tiltAvg(p) > 18),
    ],
  ),
  'w_knee_bends': _t(
    'w_knee_bends',
    view: 'Side',
    setup: 'Stand side-on to the camera about 2 m away, holding a support, with your whole body in view.',
    start: 172, target: 142, reps: 12,
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    hint: 'head to feet',
    rules: [
      FormRule('deep', 'Only a small bend — do not go deeper.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 115),
      FormRule('lean', 'Keep your chest up.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 40),
    ],
  ),
  'w_wrist_circles': _t(
    'w_wrist_circles',
    view: 'Side',
    setup: 'Hold your arm forward, side-on to the camera, so your elbow, wrist and fingers are in view.',
    start: 174, target: 140, reps: 14,
    measure: _wristBend,
    required: (j) => [j.shoulder, j.elbow, j.wrist],
    hint: 'elbow to fingers',
    rules: [
      FormRule('hand', _handCue, _handLost),
      FormRule('still', 'Keep your forearm still — move only the wrist.', (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 120),
    ],
  ),
  'w_trunk_rotation': _t(
    'w_trunk_rotation',
    view: 'Front',
    setup: 'Face the camera about 2 m away with your shoulders, hips and arms in view.',
    start: 0, target: -28, reps: 12, both: true, relative: true,
    measure: (p, j) => p.shoulderWidth() / math.max((p[Idx.lHip].x - p[Idx.rHip].x).abs() * p.w, 1e-6) * 100,
    required: (j) => _bodyIds,
    hint: 'shoulders and hips',
    rules: [
      FormRule('level', 'Keep your shoulders level as you turn.', (p, j) => _uneven(p)),
    ],
  ),
  // ----------------------------------------------------- gentle options
  'g_heel_slides': _t(
    'g_heel_slides',
    view: 'Side',
    setup: 'Lie on your back with the phone on the floor 2 m to your side so your shoulder, hip, knee and foot are in view.',
    start: 172, target: 100, reps: 10,
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    hint: 'shoulders to feet',
    ready: _lying,
    readyCue: _lieCue,
    rules: [
      FormRule('flat', 'Lie flat on your back.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) < 55),
    ],
  ),
  'g_elbow_rom': _t(
    'g_elbow_rom',
    view: 'Side',
    setup: 'Stand or sit side-on to the camera about 2 m away so your shoulder, elbow and wrist are clearly in view. No weights.',
    start: 165, target: 75, reps: 8,
    measure: (p, j) => p.angle(j.shoulder, j.elbow, j.wrist),
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    hint: 'shoulder to hand',
    rules: [
      FormRule('still', 'Keep your upper arm still by your side.', (p, j) => p.fromDown(j.shoulder, j.elbow) > 30),
      FormRule('slow', 'Relax your shoulder — do not hunch.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 16),
    ],
  ),
  'g_weight_shift': _t(
    'g_weight_shift',
    view: 'Front',
    setup: 'Face the camera about 2 m away with your whole body in view, one hand on a support.',
    start: 2, target: 10, reps: 10, both: true,
    measure: (p, j) => ((p.mid(Idx.lHip, Idx.rHip).x - p.mid(Idx.lShoulder, Idx.rShoulder).x).abs() * p.w) / p.shoulderWidth() * 100,
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('knees', 'Keep your knees soft, not deeply bent.', (p, j) => _kneeMin(p) < 150),
    ],
  ),
  // ---------------------------------------------------------- stretches
  'c_hamstring': _t(
    'c_hamstring',
    view: 'Side',
    setup: 'Sit on the edge of a chair side-on to the camera, one leg straight out, so your whole body is in view. Hinge forward from the hips.',
    start: 6, target: 32, hold: 30, both: true,
    measure: (p, j) => _tiltAvg(p),
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('knee', 'Keep your stretching leg straight.', (p, j) => _kneeMax(p) < 150),
    ],
  ),
  'c_quad': _t(
    'c_quad',
    view: 'Side',
    setup: 'Stand side-on to the camera about 2 m away, holding a wall for balance, with your whole body in view.',
    start: 172, target: 58, hold: 30, both: true,
    measure: (p, j) => _kneeMin(p),
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('thigh', 'Keep your thigh pointing straight down, knees together.', (p, j) {
        final w = _bentLeg(p);
        return p.tiltFromVertical(w.hip, w.knee) > 30;
      }),
      FormRule('tall', 'Stand tall — do not lean forward.', (p, j) => _tiltAvg(p) > 20),
    ],
  ),
  'c_calf': _t(
    'c_calf',
    view: 'Side',
    setup: 'Stand side-on to the camera about 2 m away, hands on a wall, one leg stepped back, with your whole body and feet in view.',
    start: 4, target: 20, hold: 30, both: true,
    measure: (p, j) => _tiltAvg(p),
    required: (j) => _bodyWithFeet,
    hint: 'head to feet',
    rules: [
      FormRule('back_knee', 'Keep your back leg straight.', (p, j) => _kneeMax(p) < 160),
      FormRule('heel', 'Keep your back heel on the floor.', (p, j) {
        final back = _knee(p, 0) >= _knee(p, 1) ? const Joints(0) : const Joints(1);
        return p.riseAngle(back.foot, back.heel) > 14;
      }),
    ],
  ),
  'c_hip_flexor': _t(
    'c_hip_flexor',
    view: 'Side',
    setup: 'Kneel in a lunge side-on to the camera about 2 m away, with your whole body in view.',
    start: 150, target: 172, hold: 30, both: true,
    measure: (p, j) => math.max(_hipAngle(p, 0), _hipAngle(p, 1)),
    required: (j) => _bodyIds,
    hint: 'head to feet',
    rules: [
      FormRule('tall', 'Stay tall — do not lean forward.', (p, j) => _tiltAvg(p) > 18),
    ],
  ),
  'c_glute': _t(
    'c_glute',
    view: 'Front',
    setup: 'Lie on your back with the phone on the floor beyond your feet so your whole body is in view. Cross one ankle over the opposite knee.',
    start: 130, target: 32, hold: 30, both: true,
    measure: (p, j) {
      final shin = math.max(p.dist(Idx.lKnee, Idx.lAnkle), 1e-6);
      return math.min(
        p.dist(Idx.lAnkle, Idx.rKnee) / shin,
        p.dist(Idx.rAnkle, Idx.lKnee) / shin,
      ) * 100;
    },
    required: (j) => _bodyIds,
    hint: 'shoulders to feet',
    rules: [
      FormRule('flat', 'Lie flat on your back.', (p, j) => _tiltAvg(p) < 50),
    ],
  ),
  'c_childs_pose': _t(
    'c_childs_pose',
    view: 'Side',
    setup: 'Kneel side-on to the camera on the floor 2 m away, with your shoulders, hips, ankles and hands in view. Sit back towards your heels.',
    start: 70, target: 15, hold: 30,
    measure: (p, j) => (p[j.hip].x - p[j.ankle].x).abs() * p.w / _torso(p, j.shoulder, j.hip) * 100,
    required: (j) => [j.shoulder, j.hip, j.ankle, j.wrist],
    hint: 'shoulders to heels',
    rules: [
      FormRule('reach', 'Reach your arms forward along the floor.', (p, j) => (p[j.wrist].x - p[j.shoulder].x).abs() * p.w < .35 * _torso(p, j.shoulder, j.hip)),
    ],
  ),
  'c_cross_body': _t(
    'c_cross_body',
    view: 'Front',
    setup: 'Face the camera about 2 m away so both shoulders and arms are in view. Bring one arm across your chest.',
    start: 0, target: 100, hold: 30, both: true,
    measure: (p, j) {
      double reach(int own, int other, int wrist) {
        final dir = (p[other].x - p[own].x).sign;
        return (p[wrist].x - p[own].x) * dir * p.w / p.shoulderWidth() * 100;
      }
      return math.max(
        reach(Idx.lShoulder, Idx.rShoulder, Idx.lWrist),
        reach(Idx.rShoulder, Idx.lShoulder, Idx.rWrist),
      );
    },
    required: (j) => [Idx.lShoulder, Idx.rShoulder, Idx.lElbow, Idx.rElbow, Idx.lWrist, Idx.rWrist],
    hint: 'both shoulders and arms',
    rules: [
      FormRule('level', 'Keep your shoulders level — do not hunch.', (p, j) => _uneven(p)),
    ],
  ),
  'c_triceps': _t(
    'c_triceps',
    view: 'Front',
    setup: 'Face the camera about 2 m away so both shoulders, elbows and hands are in view. Raise one arm overhead and drop the hand behind your head.',
    start: 0, target: 80, hold: 30, both: true,
    measure: (p, j) {
      final a = _highArm(p);
      return (p[a.shoulder].y - p[a.elbow].y) * p.h / math.max(p.dist(a.shoulder, a.elbow), 1e-6) * 100;
    },
    required: (j) => [Idx.lShoulder, Idx.rShoulder, Idx.lElbow, Idx.rElbow, Idx.lWrist, Idx.rWrist],
    hint: 'both shoulders and arms',
    rules: [
      FormRule('bend', 'Bend your elbow — drop your hand behind your head.', (p, j) {
        final a = _highArm(p);
        return p.angle(a.shoulder, a.elbow, a.wrist) > 125 &&
            (p[a.shoulder].y - p[a.elbow].y) > 0;
      }),
    ],
  ),
  'c_chest': _t(
    'c_chest',
    view: 'Front',
    setup: 'Stand in a doorway facing the camera about 2 m away so both shoulders and arms are in view. Rest one forearm on the frame, elbow at shoulder height.',
    start: 25, target: 82, hold: 30, both: true,
    measure: (p, j) => math.max(
      p.angle(Idx.lHip, Idx.lShoulder, Idx.lElbow),
      p.angle(Idx.rHip, Idx.rShoulder, Idx.rElbow),
    ),
    required: (j) => [Idx.lShoulder, Idx.rShoulder, Idx.lElbow, Idx.rElbow, Idx.lWrist, Idx.rWrist, Idx.lHip, Idx.rHip],
    hint: 'shoulders to hips, both arms',
    rules: [
      FormRule('elbow', 'Bend your elbow to about 90°, forearm on the frame.', (p, j) {
        final left = p.angle(Idx.lHip, Idx.lShoulder, Idx.lElbow) >= p.angle(Idx.rHip, Idx.rShoulder, Idx.rElbow);
        final a = left ? const Joints(0) : const Joints(1);
        final e = p.angle(a.shoulder, a.elbow, a.wrist);
        return p.angle(a.hip, a.shoulder, a.elbow) > 60 && (e < 60 || e > 130);
      }),
    ],
  ),
  'c_neck_stretch': _t(
    'c_neck_stretch',
    view: 'Front',
    setup: 'Sit tall facing the camera about 1.5 m away so your head and both shoulders are in view.',
    start: 2, target: 17, hold: 20, both: true,
    measure: (p, j) => _headTilt(p),
    required: (j) => [Idx.lEar, Idx.rEar, Idx.lShoulder, Idx.rShoulder],
    hint: 'head and both shoulders',
    rules: [
      FormRule('shrug', 'Keep the opposite shoulder relaxed and down.', (p, j) => _uneven(p)),
    ],
  ),
  'c_forearm_ext': _t(
    'c_forearm_ext',
    view: 'Side',
    setup: 'Hold your arm straight out in front, palm down, side-on to the camera, so your shoulder, elbow, wrist and fingers are in view.',
    start: 176, target: 156, hold: 20,
    measure: _wristBend,
    required: (j) => [j.shoulder, j.elbow, j.wrist],
    hint: 'shoulder to fingers',
    rules: [
      FormRule('hand', _handCue, _handLost),
      FormRule('straight', 'Keep your arm straight.', (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 150),
    ],
  ),
};
