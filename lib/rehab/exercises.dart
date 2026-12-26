import 'dart:math' as math;

import 'pose.dart';

enum BodyArea { knee, hip, shoulder, elbow, ankle, back, neck, core, balance, wrist }

extension BodyAreaX on BodyArea {
  String get label => switch (this) {
    BodyArea.knee => 'Knee',
    BodyArea.hip => 'Hip',
    BodyArea.shoulder => 'Shoulder',
    BodyArea.elbow => 'Elbow',
    BodyArea.ankle => 'Ankle & foot',
    BodyArea.back => 'Lower back',
    BodyArea.neck => 'Neck',
    BodyArea.core => 'Core & breathing',
    BodyArea.balance => 'Balance',
    BodyArea.wrist => 'Wrist & hand',
  };
}

/// A posture check. [violated] returns true when the form is wrong on the
/// current frame; [cue] is what the coach tells the user.
class FormRule {
  final String id, cue;
  final bool Function(Pose p, Joints j) violated;
  const FormRule(this.id, this.cue, this.violated);
}

/// A rehab exercise the camera coach can follow.
///
/// [measure] returns the primary joint angle. The rep counter converts it to
/// progress 0 (at [startAngle]) → 1 (at [targetAngle]).
class Exercise {
  final String id, name, summary;
  final BodyArea area;
  final String view; // camera placement: 'Side' or 'Front'
  final String setup;
  final List<String> steps;
  final List<String> goodFor;
  final int sets, reps;
  final double startAngle, targetAngle;
  final double Function(Pose p, Joints j) measure;
  final List<int> Function(Joints j) required;
  final List<FormRule> rules;
  final String bodyHint; // what must be in frame

  /// For timed holds (balance, plank, bridge): seconds to hold the target
  /// position for a rep to count. 0 means an ordinary moving rep.
  final int holdSeconds;

  /// When true, [startAngle]/[targetAngle] are offsets from the person's own
  /// neutral reading, taken while they get into position.
  final bool relative;

  /// Optional posture gate: the coach will not start until this is true,
  /// and says [readyCue] until then (e.g. "lie down on your back").
  final bool Function(Pose p, Joints j)? ready;
  final String readyCue;

  /// When true the working side is whichever limb the rule/measure picks
  /// itself, so the coach does not lock to the most visible side.
  final bool bothSides;

  const Exercise({
    required this.id,
    required this.name,
    required this.summary,
    required this.area,
    required this.view,
    required this.setup,
    required this.steps,
    required this.goodFor,
    required this.sets,
    required this.reps,
    required this.startAngle,
    required this.targetAngle,
    required this.measure,
    required this.required,
    required this.rules,
    required this.bodyHint,
    this.bothSides = false,
    this.holdSeconds = 0,
    this.relative = false,
    this.ready,
    this.readyCue = '',
  });

  double progress(double angle) =>
      ((angle - startAngle) / (targetAngle - startAngle)).clamp(0.0, 1.2);
}

Joints _workingLeg(Pose p) =>
    p.fromDown(Idx.lHip, Idx.lAnkle) >= p.fromDown(Idx.rHip, Idx.rAnkle)
    ? const Joints(0)
    : const Joints(1);

final _core = <Exercise>[
  Exercise(
    id: 'mini_squat',
    name: 'Mini squat',
    summary: 'Controlled partial squat to rebuild knee and thigh strength.',
    area: BodyArea.knee,
    view: 'Side',
    setup:
        'Stand side-on to the camera, about 2 m away, so your whole body from head to feet is in view.',
    steps: [
      'Stand tall with feet shoulder-width apart.',
      'Push your hips back and bend your knees as if sitting on a chair.',
      'Lower until your knees reach about 60° of bend — no deeper.',
      'Press through your heels to stand back up. Keep your chest lifted.',
    ],
    goodFor: ['Knee strengthening', 'Post-injury return', 'General leg control'],
    sets: 3,
    reps: 10,
    startAngle: 170,
    targetAngle: 120, // ~60° of knee flexion, the usual rehab mini-squat range
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    bodyHint: 'head to feet',
    rules: [
      FormRule(
        'lean',
        'Keep your chest up — you are leaning too far forward.',
        (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 55,
      ),
      FormRule(
        'deep',
        'Too deep for rehab — stop at a comfortable mini squat.',
        // Protocols hold squats past ~90° of flexion back for many weeks.
        (p, j) => p.angle(j.hip, j.knee, j.ankle) < 90,
      ),
      FormRule(
        'knee_fwd',
        'Sit your hips back — keep weight in your heels.',
        (p, j) {
          final shin = (p[j.knee].y - p[j.ankle].y).abs() * p.h;
          final fwd = (p[j.knee].x - p[j.ankle].x).abs() * p.w;
          return shin > 0 && fwd > shin * 0.7;
        },
      ),
    ],
  ),
  Exercise(
    id: 'heel_curl',
    name: 'Standing heel curl',
    summary: 'Bend the knee to lift your heel towards your buttock — hamstring and knee mobility.',
    area: BodyArea.knee,
    view: 'Side',
    setup:
        'Stand side-on to the camera with a wall or chair for balance. Keep your whole body in view.',
    steps: [
      'Stand tall holding a support. Keep your thighs side by side.',
      'Slowly bend one knee, lifting your heel towards your buttock.',
      'Bend to about 90° and pause for a second.',
      'Lower slowly. Keep your thigh still — only the lower leg moves.',
    ],
    goodFor: ['Hamstring activation', 'Knee bending range', 'Post-surgery mobility'],
    sets: 3,
    reps: 10,
    startAngle: 172,
    targetAngle: 95,
    bothSides: true,
    measure: (p, j) {
      final l = p.angle(Idx.lHip, Idx.lKnee, Idx.lAnkle);
      final r = p.angle(Idx.rHip, Idx.rKnee, Idx.rAnkle);
      return l < r ? l : r;
    },
    required: (j) => [Idx.lShoulder, Idx.rShoulder, Idx.lHip, Idx.rHip, Idx.lKnee, Idx.rKnee, Idx.lAnkle, Idx.rAnkle],
    bodyHint: 'head to feet',
    rules: [
      FormRule(
        'thigh',
        'Keep your thigh still — only your lower leg should move.',
        (p, j) {
          final w = p.angle(Idx.lHip, Idx.lKnee, Idx.lAnkle) <
                  p.angle(Idx.rHip, Idx.rKnee, Idx.rAnkle)
              ? const Joints(0)
              : const Joints(1);
          return p.angle(w.hip, w.knee, w.ankle) < 150 &&
              p.tiltFromVertical(w.hip, w.knee) > 28;
        },
      ),
      FormRule(
        'tall',
        'Stand tall — do not lean forward.',
        (p, j) =>
            p.tiltFromVertical(Idx.lHip, Idx.lShoulder) > 20 &&
            p.tiltFromVertical(Idx.rHip, Idx.rShoulder) > 20,
      ),
    ],
  ),
  Exercise(
    id: 'seated_knee_ext',
    name: 'Seated knee extension',
    summary: 'Straighten the knee from a chair — quadriceps strength with low joint load.',
    area: BodyArea.knee,
    view: 'Side',
    setup:
        'Sit on a sturdy chair side-on to the camera, 2 m away, with your hip, knee and foot all in view.',
    steps: [
      'Sit tall with your back supported and knees bent at about 90°.',
      'Slowly straighten one knee until your leg is almost level.',
      'Squeeze your thigh for a second at the top.',
      'Lower with control. Do not swing the leg.',
    ],
    goodFor: ['Quadriceps strength', 'Knee extension range', 'Early-stage rehab'],
    sets: 3,
    reps: 12,
    startAngle: 95,
    targetAngle: 165,
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    bodyHint: 'shoulder to foot',
    rules: [
      FormRule(
        'sit_tall',
        'Sit tall — do not lean back to lift the leg.',
        (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 25,
      ),
    ],
  ),
  Exercise(
    id: 'side_leg_raise',
    name: 'Standing side leg raise',
    summary: 'Lift the leg out to the side to strengthen the hip abductors.',
    area: BodyArea.hip,
    view: 'Front',
    setup:
        'Face the camera about 2 m away with your whole body in view. Hold a support if you need it.',
    steps: [
      'Stand tall facing the camera, feet together.',
      'Keeping the leg straight, lift one leg out to the side.',
      'Raise about 30° — you do not need to go higher.',
      'Lower slowly. Do not lean your body away.',
    ],
    goodFor: ['Hip stability', 'Glute medius strength', 'Knee alignment'],
    sets: 3,
    reps: 10,
    startAngle: 5,
    targetAngle: 30,
    bothSides: true,
    measure: (p, j) {
      final w = _workingLeg(p);
      return p.fromDown(w.hip, w.ankle);
    },
    required: (j) => [Idx.lShoulder, Idx.rShoulder, Idx.lHip, Idx.rHip, Idx.lKnee, Idx.rKnee, Idx.lAnkle, Idx.rAnkle],
    bodyHint: 'head to feet',
    rules: [
      FormRule(
        'lean',
        'Stay tall — do not lean your body away from the leg.',
        (p, j) {
          final hips = p.mid(Idx.lHip, Idx.rHip);
          final sh = p.mid(Idx.lShoulder, Idx.rShoulder);
          final dx = (sh.x - hips.x).abs() * p.w;
          final dy = (sh.y - hips.y).abs() * p.h;
          return dy > 0 && dx / dy > 0.25;
        },
      ),
      FormRule(
        'knee',
        'Keep the raised leg straight.',
        (p, j) {
          final w = _workingLeg(p);
          return p.fromDown(w.hip, w.ankle) > 12 &&
              p.angle(w.hip, w.knee, w.ankle) < 158;
        },
      ),
      FormRule(
        'high',
        'That is high enough — lower slightly.',
        (p, j) {
          final w = _workingLeg(p);
          return p.fromDown(w.hip, w.ankle) > 50;
        },
      ),
    ],
  ),
  Exercise(
    id: 'lateral_raise',
    name: 'Lateral arm raise',
    summary: 'Raise the arm out to the side to shoulder height — shoulder strength and range.',
    area: BodyArea.shoulder,
    view: 'Front',
    setup:
        'Face the camera about 2 m away so both shoulders, hips and hands are in view.',
    steps: [
      'Stand tall with arms by your sides.',
      'Keeping the elbow straight, raise one arm out to the side.',
      'Stop when your hand reaches shoulder height.',
      'Lower slowly. Keep your shoulder relaxed — do not shrug.',
    ],
    goodFor: ['Rotator cuff rehab', 'Shoulder mobility', 'Posture'],
    sets: 3,
    reps: 10,
    startAngle: 20,
    targetAngle: 85,
    measure: (p, j) => p.angle(j.hip, j.shoulder, j.wrist),
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    bodyHint: 'shoulders to hips, both arms',
    rules: [
      FormRule(
        'straight',
        'Keep your arm straight — do not bend the elbow.',
        (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 145,
      ),
      FormRule(
        'high',
        'Stop at shoulder height — do not lift higher.',
        (p, j) => p.angle(j.hip, j.shoulder, j.wrist) > 110,
      ),
      FormRule(
        'lean',
        'Stay upright — do not lean to lift the arm.',
        (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 14,
      ),
    ],
  ),
  Exercise(
    id: 'front_raise',
    name: 'Forward arm raise',
    summary: 'Lift the arm in front of you to shoulder height — gentle shoulder flexion.',
    area: BodyArea.shoulder,
    view: 'Side',
    setup:
        'Stand side-on to the camera about 2 m away so your shoulder, hip and hand are in view.',
    steps: [
      'Stand tall with arms by your sides, palms facing in.',
      'Raise one arm straight forward to shoulder height.',
      'Pause briefly, then lower slowly.',
      'Do not arch your back to gain height.',
    ],
    goodFor: ['Shoulder flexion range', 'Post-immobilisation', 'Upper-body control'],
    sets: 3,
    reps: 10,
    startAngle: 20,
    targetAngle: 85,
    measure: (p, j) => p.angle(j.hip, j.shoulder, j.wrist),
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    bodyHint: 'shoulder, hip and hand',
    rules: [
      FormRule(
        'straight',
        'Keep your arm straight.',
        (p, j) => p.angle(j.shoulder, j.elbow, j.wrist) < 145,
      ),
      FormRule(
        'high',
        'Stop at shoulder height.',
        (p, j) => p.angle(j.hip, j.shoulder, j.wrist) > 110,
      ),
      FormRule(
        'arch',
        'Do not arch your back — keep your ribs down.',
        (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 14,
      ),
    ],
  ),
  Exercise(
    id: 'elbow_curl',
    name: 'Elbow curl',
    summary: 'Slow, controlled elbow bend to rebuild arm strength and elbow range.',
    area: BodyArea.elbow,
    view: 'Side',
    setup:
        'Stand side-on to the camera about 2 m away so your shoulder, elbow and wrist are clearly in view.',
    steps: [
      'Stand tall with your arm by your side, elbow straight.',
      'Bend your elbow, bringing your hand towards your shoulder.',
      'Pause for a second at the top.',
      'Lower slowly until your arm is straight again.',
    ],
    goodFor: ['Elbow mobility', 'Tendon loading', 'Arm strength'],
    sets: 3,
    reps: 12,
    startAngle: 160,
    targetAngle: 55,
    measure: (p, j) => p.angle(j.shoulder, j.elbow, j.wrist),
    required: (j) => [j.shoulder, j.elbow, j.wrist, j.hip],
    bodyHint: 'shoulder, elbow, wrist and hip',
    rules: [
      FormRule(
        'elbow_still',
        'Keep your elbow tucked by your side.',
        (p, j) => p.fromDown(j.shoulder, j.elbow) > 30,
      ),
      FormRule(
        'swing',
        'Do not swing your body — stay still.',
        (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 14,
      ),
    ],
  ),
];


double _headTilt(Pose p) => math.atan2(
  (p[Idx.lEar].y - p[Idx.rEar].y).abs() * p.h,
  (p[Idx.lEar].x - p[Idx.rEar].x).abs() * p.w,
) * 180 / math.pi;

bool _shouldersUneven(Pose p) =>
    (p[Idx.lShoulder].y - p[Idx.rShoulder].y).abs() * p.h / p.shoulderWidth() > 0.14;

Joints _liftedLeg(Pose p) =>
    p.angle(Idx.lShoulder, Idx.lHip, Idx.lKnee) <=
        p.angle(Idx.rShoulder, Idx.rHip, Idx.rKnee)
    ? const Joints(0)
    : const Joints(1);

final _bodyIds = [Idx.lShoulder, Idx.rShoulder, Idx.lHip, Idx.rHip, Idx.lKnee, Idx.rKnee, Idx.lAnkle, Idx.rAnkle];

final exercises2 = <Exercise>[
  Exercise(
    id: 'calf_raise',
    name: 'Calf raise',
    summary: 'Rise onto your toes to strengthen the calf and Achilles tendon.',
    area: BodyArea.ankle,
    view: 'Side',
    setup: 'Stand side-on to the camera, 2 m away, with your feet and whole body in view. Hold a wall for balance.',
    steps: [
      'Stand tall holding a support, feet hip-width apart.',
      'Slowly rise onto the balls of your feet.',
      'Pause for a second at the top.',
      'Lower slowly — take about 3 seconds to come down.',
    ],
    goodFor: ['Achilles tendinopathy', 'Ankle sprain recovery', 'Calf strength'],
    sets: 3,
    reps: 12,
    startAngle: 4,
    targetAngle: 22,
    measure: (p, j) => p.riseAngle(j.foot, j.heel),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle, j.heel, j.foot],
    bodyHint: 'head to feet',
    rules: [
      FormRule('knees', 'Keep your knees straight — do not bend them.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 160),
      FormRule('tall', 'Stand tall — do not lean forward.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 12),
    ],
  ),
  Exercise(
    id: 'single_leg_balance',
    name: 'Single-leg balance',
    summary: 'Stand on one leg to train ankle, knee and hip stability and prevent falls.',
    area: BodyArea.balance,
    view: 'Front',
    setup: 'Face the camera 2 m away with your whole body in view. Stand next to a wall or counter for safety.',
    steps: [
      'Stand tall near a support, feet together.',
      'Lift one knee slightly and balance on the other leg.',
      'Hold still, keeping your hips level and body upright.',
      'Lower the foot and switch legs between holds.',
    ],
    goodFor: ['Fall prevention', 'Ankle stability', 'Post-injury balance'],
    sets: 2,
    reps: 4,
    holdSeconds: 15,
    startAngle: 176,
    targetAngle: 150,
    bothSides: true,
    measure: (p, j) {
      final w = _liftedLeg(p);
      return p.angle(w.shoulder, w.hip, w.knee);
    },
    required: (j) => _bodyIds,
    bodyHint: 'head to feet',
    rules: [
      FormRule('lean', 'Stay upright — do not lean sideways.', (p, j) {
        final h = p.mid(Idx.lHip, Idx.rHip), s = p.mid(Idx.lShoulder, Idx.rShoulder);
        final dy = (s.y - h.y).abs() * p.h;
        return dy > 0 && (s.x - h.x).abs() * p.w / dy > 0.2;
      }),
      FormRule('hips', 'Keep your hips level.', (p, j) =>
          (p[Idx.lHip].y - p[Idx.rHip].y).abs() * p.h / p.shoulderWidth() > 0.2),
    ],
  ),
  Exercise(
    id: 'march',
    name: 'Standing march',
    summary: 'Lift each knee in turn to train hip flexion, balance and gait.',
    area: BodyArea.hip,
    view: 'Side',
    setup: 'Stand side-on to the camera 2 m away with your whole body in view. Hold a support if needed.',
    steps: [
      'Stand tall, core gently braced.',
      'Lift one knee towards hip height.',
      'Lower with control and repeat on the other side.',
      'Keep your body upright — do not lean back.',
    ],
    goodFor: ['Hip flexor strength', 'Walking recovery', 'Balance'],
    sets: 3,
    reps: 10,
    startAngle: 176,
    targetAngle: 115,
    bothSides: true,
    measure: (p, j) {
      final w = _liftedLeg(p);
      return p.angle(w.shoulder, w.hip, w.knee);
    },
    required: (j) => _bodyIds,
    bodyHint: 'head to feet',
    rules: [
      FormRule('lean', 'Stay tall — do not lean back as you lift.', (p, j) =>
          p.tiltFromVertical(Idx.lHip, Idx.lShoulder) > 18 && p.tiltFromVertical(Idx.rHip, Idx.rShoulder) > 18),
    ],
  ),
  Exercise(
    id: 'sit_to_stand',
    name: 'Sit to stand',
    summary: 'Stand up from a chair and sit back down — the key everyday leg strength movement.',
    area: BodyArea.balance,
    view: 'Side',
    setup: 'Place a sturdy chair side-on to the camera, 2 m away, so your whole body is in view.',
    steps: [
      'Sit near the front of the chair, feet flat, arms crossed.',
      'Lean slightly forward and stand up fully.',
      'Pause standing tall for a moment.',
      'Sit back slowly — do not drop into the chair.',
    ],
    goodFor: ['Leg strength', 'Independence', 'Knee and hip replacement recovery'],
    sets: 3,
    reps: 8,
    startAngle: 100,
    targetAngle: 168,
    measure: (p, j) => p.angle(j.hip, j.knee, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    bodyHint: 'head to feet',
    rules: [
      FormRule('lean', 'Do not lean too far forward — push through your legs.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 65),
    ],
  ),
  Exercise(
    id: 'hip_hinge',
    name: 'Hip hinge',
    summary: 'Fold forward from the hips with a flat back — the foundation of safe lifting.',
    area: BodyArea.back,
    view: 'Side',
    setup: 'Stand side-on to the camera 2 m away so your head, hips and feet are all visible.',
    steps: [
      'Stand tall, feet hip-width apart, knees soft.',
      'Push your hips back and fold forward, chest proud.',
      'Go to about 45–60° of forward lean — no further.',
      'Squeeze your glutes to stand back up tall.',
    ],
    goodFor: ['Lower back pain', 'Safe lifting technique', 'Hamstring control'],
    sets: 3,
    reps: 10,
    startAngle: 6,
    targetAngle: 50,
    measure: (p, j) => p.tiltFromVertical(j.hip, j.shoulder),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    bodyHint: 'head to feet',
    rules: [
      FormRule('knees', 'Keep your knees soft, not deeply bent — hinge at the hips.', (p, j) => p.angle(j.hip, j.knee, j.ankle) < 135),
      FormRule('deep', 'Come up a little — that is far enough forward.', (p, j) => p.tiltFromVertical(j.hip, j.shoulder) > 80),
    ],
  ),
  Exercise(
    id: 'glute_bridge',
    name: 'Glute bridge',
    summary: 'Lift your hips from the floor to strengthen glutes and support the lower back.',
    area: BodyArea.back,
    view: 'Side',
    setup: 'Lie on your back side-on to the phone (propped on the floor, 2 m away) with shoulders, hips, knees and feet in view.',
    steps: [
      'Lie on your back, knees bent, feet flat hip-width apart.',
      'Squeeze your glutes and lift your hips until shoulders, hips and knees form a line.',
      'Hold for 2 seconds without arching your back.',
      'Lower slowly, one vertebra at a time.',
    ],
    goodFor: ['Lower back pain', 'Glute activation', 'Hip and knee rehab'],
    sets: 3,
    reps: 10,
    holdSeconds: 2,
    startAngle: 120,
    targetAngle: 168,
    measure: (p, j) => p.angle(j.shoulder, j.hip, j.knee),
    required: (j) => [j.shoulder, j.hip, j.knee, j.ankle],
    bodyHint: 'shoulders to feet',
    rules: [
      FormRule('knees', 'Keep your knees bent at about 90°.', (p, j) {
        final k = p.angle(j.hip, j.knee, j.ankle);
        return k < 55 || k > 135;
      }),
    ],
  ),
  Exercise(
    id: 'plank',
    name: 'Forearm plank',
    summary: 'Hold a straight line from head to heels to build core stability.',
    area: BodyArea.core,
    view: 'Side',
    setup: 'Place the phone on the floor 2 m to your side so your whole body, head to feet, is in view.',
    steps: [
      'Rest on your forearms and toes (or knees to make it easier).',
      'Lift until shoulders, hips and ankles form one straight line.',
      'Brace your core and breathe steadily.',
      'Hold, then lower with control.',
    ],
    goodFor: ['Core stability', 'Back support', 'Posture'],
    sets: 3,
    reps: 3,
    holdSeconds: 20,
    startAngle: 140,
    targetAngle: 172,
    measure: (p, j) => p.angle(j.shoulder, j.hip, j.ankle),
    required: (j) => [j.shoulder, j.hip, j.ankle],
    bodyHint: 'head to feet',
    rules: [
      FormRule('sag', 'Hips are sagging or piking — keep one straight line.', (p, j) {
        final a = p.angle(j.shoulder, j.hip, j.ankle);
        return a > 140 && a < 160;
      }),
    ],
  ),
  Exercise(
    id: 'neck_rotation',
    name: 'Neck rotation',
    summary: 'Turn your head gently side to side to restore neck mobility.',
    area: BodyArea.neck,
    view: 'Front',
    setup: 'Sit or stand facing the camera 1.5 m away so your head and both shoulders are in view.',
    steps: [
      'Sit tall with relaxed shoulders, looking straight ahead.',
      'Slowly turn your head to one side as far as is comfortable.',
      'Return to the centre, then turn the other way.',
      'Move smoothly — never force the stretch.',
    ],
    goodFor: ['Stiff neck', 'Desk posture', 'Whiplash recovery'],
    sets: 2,
    reps: 10,
    startAngle: 0,
    targetAngle: 22,
    bothSides: true,
    measure: (p, j) {
      final mid = (p[Idx.lShoulder].x + p[Idx.rShoulder].x) / 2;
      return (p[Idx.nose].x - mid).abs() * p.w / p.shoulderWidth() * 100;
    },
    required: (j) => [Idx.nose, Idx.lShoulder, Idx.rShoulder],
    bodyHint: 'head and both shoulders',
    rules: [
      FormRule('shoulders', 'Keep your shoulders level and relaxed.', (p, j) => _shouldersUneven(p)),
    ],
  ),
  Exercise(
    id: 'neck_tilt',
    name: 'Neck side tilt',
    summary: 'Tilt your ear towards your shoulder to ease neck and upper-trap tension.',
    area: BodyArea.neck,
    view: 'Front',
    setup: 'Sit or stand facing the camera 1.5 m away so both ears and shoulders are in view.',
    steps: [
      'Sit tall with relaxed shoulders.',
      'Slowly tilt one ear towards the same shoulder.',
      'Pause for a breath, then return to centre.',
      'Repeat on the other side without lifting your shoulder.',
    ],
    goodFor: ['Neck tension', 'Desk workers', 'Headache relief'],
    sets: 2,
    reps: 8,
    startAngle: 2,
    targetAngle: 22,
    bothSides: true,
    measure: (p, j) => _headTilt(p),
    required: (j) => [Idx.lEar, Idx.rEar, Idx.lShoulder, Idx.rShoulder],
    bodyHint: 'head and both shoulders',
    rules: [
      FormRule('shrug', 'Keep your shoulders down — do not lift them to meet your ear.', (p, j) => _shouldersUneven(p)),
    ],
  ),
];

/// Every camera-coached exercise.
final exercises = [..._core, ...exercises2];

Exercise? exerciseById(String id) {
  for (final e in exercises) {
    if (e.id == id) return e;
  }
  return null;
}
