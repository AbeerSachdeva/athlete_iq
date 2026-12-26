import 'exercises.dart';
import 'pain.dart';

enum GuidedKind { exercise, warmup, stretch }

extension GuidedKindX on GuidedKind {
  String get label => switch (this) {
    GuidedKind.exercise => 'Guided',
    GuidedKind.warmup => 'Warm-up',
    GuidedKind.stretch => 'Stretch',
  };
}

/// A warm-up, stretch or mobility exercise: step-by-step instructions plus a
/// timer. Each one also has a camera-tracked twin (see `tracked.dart`) that
/// follows your body; the timer is the fallback when you prefer no camera.
class GuidedExercise {
  final String id, name, summary;
  final BodyArea area;
  final List<String> steps;
  final int sets, reps, holdSeconds;
  final String caution;
  final GuidedKind kind;

  /// Word shown and spoken during the timed phase (HOLD, MOVE, STRETCH).
  final String verb;

  /// Repeats alternate sides, so the player says "switch sides" between reps.
  final bool perSide;
  const GuidedExercise({
    required this.id,
    required this.name,
    required this.summary,
    required this.area,
    required this.steps,
    required this.sets,
    required this.reps,
    required this.holdSeconds,
    this.caution = 'Move gently. Stop if you feel sharp pain.',
    this.kind = GuidedKind.exercise,
    this.verb = 'HOLD',
    this.perSide = false,
  });
}

const guidedExercises = <GuidedExercise>[
  GuidedExercise(
    id: 'g_breathing',
    name: 'Diaphragmatic breathing',
    summary: 'Slow belly breathing to calm the nervous system, ease pain and support the core.',
    area: BodyArea.core,
    steps: [
      'Lie on your back with your knees bent and feet flat. Rest one hand on your belly.',
      'Breathe in through your nose for 4 seconds, letting your belly rise.',
      'Breathe out slowly through pursed lips for 6 seconds.',
      'Keep your shoulders and chest relaxed.',
    ],
    sets: 2,
    reps: 6,
    holdSeconds: 10,
    caution: 'Stop if you feel light-headed and breathe normally.',
  ),
  GuidedExercise(
    id: 'g_pelvic_floor',
    name: 'Pelvic floor activation',
    summary: 'Gentle pelvic floor squeezes for core support and post-natal or post-surgery recovery.',
    area: BodyArea.core,
    steps: [
      'Lie on your back with your knees bent and feet flat.',
      'Gently draw up the muscles you would use to stop passing wind.',
      'Hold without tightening your buttocks, thighs or holding your breath.',
      'Release fully and rest between squeezes.',
    ],
    sets: 2,
    reps: 8,
    holdSeconds: 5,
    caution: 'If you have pelvic pain or are post-natal, follow your physiotherapist’s advice.',
  ),
  GuidedExercise(
    id: 'g_chin_tuck',
    name: 'Chin tuck',
    summary: 'Retract your head over your shoulders to relieve neck strain and forward-head posture.',
    area: BodyArea.neck,
    steps: [
      'Sit or stand tall, looking straight ahead.',
      'Gently glide your chin straight back, making a “double chin”.',
      'Hold, keeping your eyes level — do not tilt your head down.',
      'Release slowly.',
    ],
    sets: 2,
    reps: 8,
    holdSeconds: 5,
  ),
  GuidedExercise(
    id: 'g_cat_cow',
    name: 'Cat–cow',
    summary: 'Gentle spinal mobility on hands and knees for a stiff or sore lower back.',
    area: BodyArea.back,
    steps: [
      'Start on hands and knees, hands under shoulders, knees under hips.',
      'Breathe in: let your belly drop and lift your chest and tailbone gently.',
      'Breathe out: round your back towards the ceiling and tuck your chin.',
      'Move slowly within a comfortable range.',
    ],
    sets: 2,
    reps: 8,
    holdSeconds: 4,
  ),
  GuidedExercise(
    id: 'g_pelvic_tilt',
    name: 'Pelvic tilt',
    summary: 'Small, controlled pelvic rocking to wake up the deep core and ease back stiffness.',
    area: BodyArea.back,
    steps: [
      'Lie on your back, knees bent, feet flat.',
      'Gently flatten your lower back into the floor by tilting your pelvis.',
      'Hold, breathing normally.',
      'Release back to a neutral spine.',
    ],
    sets: 2,
    reps: 10,
    holdSeconds: 5,
  ),
  GuidedExercise(
    id: 'g_ankle_alphabet',
    name: 'Ankle alphabet',
    summary: 'Trace the alphabet with your foot to restore ankle movement after a sprain.',
    area: BodyArea.ankle,
    steps: [
      'Sit with your leg supported and foot off the floor.',
      'Use your big toe to “write” each letter of the alphabet in the air.',
      'Move from the ankle, not the knee.',
      'Keep the movements slow and pain-free.',
    ],
    sets: 2,
    reps: 3,
    holdSeconds: 30,
  ),
  GuidedExercise(
    id: 'g_pendulum',
    name: 'Pendulum swings',
    summary: 'Passive shoulder swings, often the first movement allowed after shoulder surgery or injury.',
    area: BodyArea.shoulder,
    steps: [
      'Lean forward, supporting yourself with your good arm on a table.',
      'Let the sore arm hang loose and relaxed.',
      'Gently shift your body weight to swing the arm in small circles.',
      'Let your body move the arm — do not use the shoulder muscles.',
    ],
    sets: 2,
    reps: 4,
    holdSeconds: 20,
    caution: 'Only do this if your clinician has cleared it, and follow their instructions on range.',
  ),
  GuidedExercise(
    id: 'g_wrist_stretch',
    name: 'Wrist flexor stretch',
    summary: 'Stretch the forearm and wrist for desk strain, tennis elbow and wrist stiffness.',
    area: BodyArea.wrist,
    steps: [
      'Extend one arm in front, palm facing up.',
      'With the other hand, gently pull your fingers down and back.',
      'Feel a stretch along the underside of the forearm — never pain.',
      'Hold, then switch arms.',
    ],
    sets: 2,
    reps: 4,
    holdSeconds: 20,
  ),
  GuidedExercise(
    id: 'g_tendon_glide',
    name: 'Tendon glides',
    summary: 'A sequence of hand positions that keeps finger tendons moving freely.',
    area: BodyArea.wrist,
    steps: [
      'Start with fingers straight and together.',
      'Make a hook fist, then a full fist, then a straight fist.',
      'Return to open fingers between positions.',
      'Move smoothly and pause briefly in each position.',
    ],
    sets: 2,
    reps: 8,
    holdSeconds: 6,
  ),
  GuidedExercise(
    id: 'w_walk',
    name: 'March on the spot',
    summary: 'Easy marching to raise your heart rate and warm your muscles.',
    area: BodyArea.balance,
    steps: [
      'Stand tall near a wall or chair if you need support.',
      'March on the spot, lifting your knees to a comfortable height.',
      'Swing your arms gently and breathe steadily.',
      'Start slow and pick up the pace a little over the minute.',
    ],
    sets: 1,
    reps: 1,
    holdSeconds: 60,
    caution: 'Skip or slow down if you feel breathless or unsteady.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_arm_circles',
    name: 'Arm circles',
    summary: 'Loosen the shoulders with small, controlled circles.',
    area: BodyArea.shoulder,
    steps: [
      'Stand tall with your arms out to your sides at a comfortable height.',
      'Make small circles forward for the whole time.',
      'Switch direction halfway through.',
      'Keep your shoulders relaxed — do not shrug.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'Keep the circles small and pain-free.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_shoulder_rolls',
    name: 'Shoulder rolls',
    summary: 'Release tension in the shoulders and upper back.',
    area: BodyArea.shoulder,
    steps: [
      'Stand or sit tall with your arms relaxed.',
      'Lift your shoulders up towards your ears, then roll them back and down in a smooth circle.',
      'Do half the time rolling backward, then half rolling forward.',
      'Breathe slowly throughout.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 15,
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_neck_rolls',
    name: 'Gentle neck half-circles',
    summary: 'Ease stiffness in the neck before exercise.',
    area: BodyArea.neck,
    steps: [
      'Sit or stand tall with your shoulders relaxed.',
      'Drop your chin towards your chest.',
      'Slowly roll your ear towards one shoulder, then back to the centre, then to the other shoulder.',
      'Never roll your head backward or force the movement.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'Skip this if you have neck injury or dizziness; ask your clinician first.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_ankle_circles',
    name: 'Ankle circles',
    summary: 'Warm up the ankle joint and calf.',
    area: BodyArea.ankle,
    steps: [
      'Sit or stand holding a support, with one foot lifted slightly off the floor.',
      'Slowly draw big circles with your toes, moving only from the ankle.',
      'Do half the time clockwise, then half anticlockwise.',
      'Repeat on the other foot.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: true,
  ),
  GuidedExercise(
    id: 'w_hip_circles',
    name: 'Hip circles',
    summary: 'Mobilise the hips and lower back.',
    area: BodyArea.hip,
    steps: [
      'Stand tall with your hands on your hips and feet shoulder-width apart.',
      'Slowly circle your hips as if drawing a big circle with your belt buckle.',
      'Do half the time in each direction.',
      'Keep your knees soft and your upper body relaxed.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_leg_swings',
    name: 'Leg swings',
    summary: 'Loosen the hip and hamstring with gentle swings.',
    area: BodyArea.hip,
    steps: [
      'Stand side-on to a wall or chair and hold it for balance.',
      'Swing the outside leg forward and back in a smooth, controlled arc.',
      'Keep your standing knee soft and your body upright.',
      'Turn around and repeat on the other leg.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'Keep the swing small if your balance or hips feel unsteady.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: true,
  ),
  GuidedExercise(
    id: 'w_knee_bends',
    name: 'Gentle knee bends',
    summary: 'Warm up the knees and thighs with small bends.',
    area: BodyArea.knee,
    steps: [
      'Stand holding a counter or chair with feet hip-width apart.',
      'Bend both knees a short way, as if starting to sit down.',
      'Straighten back up smoothly.',
      'Keep your knees in line with your toes and stay pain-free.',
    ],
    sets: 1,
    reps: 1,
    holdSeconds: 30,
    caution: 'Only bend as far as is comfortable.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_wrist_circles',
    name: 'Wrist circles',
    summary: 'Warm up the wrists and forearms.',
    area: BodyArea.wrist,
    steps: [
      'Hold your arms out in front with your hands relaxed.',
      'Make slow circles with your wrists, keeping your forearms still.',
      'Do half the time in each direction.',
      'Make a loose fist and open the hand a few times to finish.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 15,
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'w_trunk_rotation',
    name: 'Standing trunk rotations',
    summary: 'Warm up the spine and core with gentle twists.',
    area: BodyArea.back,
    steps: [
      'Stand tall with feet hip-width apart and arms relaxed or crossed over your chest.',
      'Slowly rotate your upper body to one side, then the other.',
      'Keep your hips facing forward and move from the middle of your back.',
      'Breathe out as you turn.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'Reduce the turn if you feel back pain.',
    kind: GuidedKind.warmup,
    verb: 'MOVE',
    perSide: false,
  ),
  GuidedExercise(
    id: 'c_hamstring',
    name: 'Hamstring stretch',
    summary: 'Lengthen the back of the thigh.',
    area: BodyArea.hip,
    steps: [
      'Sit on the edge of a chair or lie on your back.',
      'Straighten one leg out in front, heel on the floor and toes up.',
      'Hinge forward from the hips (or gently pull the leg up) until you feel a stretch behind the thigh.',
      'Keep your back long. Hold, then switch legs.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'You should feel a mild stretch, never pain. Do not bounce.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_quad',
    name: 'Standing quad stretch',
    summary: 'Stretch the front of the thigh.',
    area: BodyArea.knee,
    steps: [
      'Stand holding a wall or chair for balance.',
      'Bend one knee and hold your foot or ankle behind you.',
      'Keep your knees close together and your hips pushed gently forward.',
      'Hold, then switch legs.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'If your knee feels pinched, hold your ankle with a towel or skip this stretch.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_calf',
    name: 'Wall calf stretch',
    summary: 'Stretch the calf and Achilles tendon.',
    area: BodyArea.ankle,
    steps: [
      'Stand facing a wall, hands on it at chest height.',
      'Step one foot back, keeping that leg straight and the heel on the floor.',
      'Bend the front knee and lean forward until you feel a stretch in the back calf.',
      'Hold, then switch legs.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_hip_flexor',
    name: 'Hip flexor stretch',
    summary: 'Open the front of the hip.',
    area: BodyArea.hip,
    steps: [
      'Kneel on one knee with a cushion under it, the other foot flat in front.',
      'Tuck your tailbone under and gently shift your hips forward.',
      'Feel the stretch at the front of the back-leg hip. Keep your chest tall.',
      'Hold, then switch legs.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'Skip kneeling if it hurts your knee; do it standing with the back foot on a low step.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_glute',
    name: 'Figure-4 glute stretch',
    summary: 'Release the buttock and outer hip.',
    area: BodyArea.hip,
    steps: [
      'Lie on your back with your knees bent and feet flat.',
      'Cross one ankle over the opposite knee.',
      'Gently pull the bottom thigh towards your chest until you feel a stretch in the buttock.',
      'Hold, then switch sides.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'Stop if you feel any pinching in the hip or knee.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_childs_pose',
    name: 'Child’s pose',
    summary: 'A gentle stretch for the back, hips and shoulders.',
    area: BodyArea.back,
    steps: [
      'Kneel on the floor with your big toes touching and knees apart.',
      'Sit your hips back towards your heels.',
      'Reach your arms forward and rest your forehead on the floor or a cushion.',
      'Breathe slowly into your back.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'Place a cushion between your thighs and calves if your knees are sensitive.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: false,
  ),
  GuidedExercise(
    id: 'c_cross_body',
    name: 'Cross-body shoulder stretch',
    summary: 'Stretch the back of the shoulder.',
    area: BodyArea.shoulder,
    steps: [
      'Stand or sit tall.',
      'Bring one arm straight across your chest.',
      'Use your other hand to hold it gently just above the elbow.',
      'Hold without lifting your shoulder, then switch arms.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'Do not pull on the elbow joint itself.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_triceps',
    name: 'Overhead triceps stretch',
    summary: 'Stretch the back of the upper arm and shoulder.',
    area: BodyArea.elbow,
    steps: [
      'Stand or sit tall and raise one arm overhead.',
      'Bend the elbow so your hand drops behind your head.',
      'Use your other hand to gently press the elbow back.',
      'Hold, then switch arms.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_chest',
    name: 'Doorway chest stretch',
    summary: 'Open the chest and front of the shoulders.',
    area: BodyArea.shoulder,
    steps: [
      'Stand in a doorway with your forearm on the frame, elbow at about shoulder height.',
      'Step one foot forward and gently turn your body away.',
      'Feel the stretch across the chest. Keep your ribs down.',
      'Hold, then switch sides.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 30,
    caution: 'Lower the elbow if you feel pinching at the front of the shoulder.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_neck_stretch',
    name: 'Side neck stretch',
    summary: 'Release tension in the side of the neck.',
    area: BodyArea.neck,
    steps: [
      'Sit tall and rest one hand on the seat or behind your back.',
      'Tilt your ear gently towards the opposite shoulder.',
      'For a deeper stretch, rest your other hand lightly on your head — do not pull.',
      'Hold, then switch sides.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'Stop if you feel tingling or pain down the arm.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'c_forearm_ext',
    name: 'Wrist extensor stretch',
    summary: 'Stretch the top of the forearm.',
    area: BodyArea.wrist,
    steps: [
      'Extend one arm in front with the palm facing down.',
      'Bend your wrist so your fingers point to the floor.',
      'Use your other hand to gently press the back of the hand towards you.',
      'Hold, then switch arms.',
    ],
    sets: 1,
    reps: 2,
    holdSeconds: 20,
    caution: 'You should feel a mild stretch along the forearm, never pain.',
    kind: GuidedKind.stretch,
    verb: 'STRETCH',
    perSide: true,
  ),
  GuidedExercise(
    id: 'g_heel_slides',
    name: 'Heel slides',
    summary: 'Slide the heel towards you to bend the knee gently — the softest way to regain knee movement.',
    area: BodyArea.knee,
    steps: [
      'Lie on your back with both legs straight.',
      'Slowly slide one heel towards your buttock, letting the knee bend.',
      'Go only as far as is comfortable, pause for a second, then slide back.',
      'Keep your foot on the floor and breathe normally.',
    ],
    sets: 2,
    reps: 10,
    holdSeconds: 3,
    caution: 'Stop at the first sign of sharp pain. Never force the knee to bend further.',
  ),
  GuidedExercise(
    id: 'g_elbow_rom',
    name: 'Gentle elbow bend and straighten',
    summary: 'Slow, unloaded elbow movement to keep the joint moving when it is sore.',
    area: BodyArea.elbow,
    steps: [
      'Sit or stand with your arm relaxed by your side, no weight in your hand.',
      'Slowly bend your elbow, bringing your hand towards your shoulder.',
      'Stop before any pain, pause, then slowly straighten the arm again.',
      'Keep your upper arm still and your shoulder relaxed.',
    ],
    sets: 2,
    reps: 8,
    holdSeconds: 3,
    caution: 'Use only the range that feels comfortable. Skip it if the elbow is hot, swollen or locked.',
  ),
  GuidedExercise(
    id: 'g_weight_shift',
    name: 'Supported weight shifts',
    summary: 'Gently shift your weight from one leg to the other to restore balance confidence.',
    area: BodyArea.balance,
    steps: [
      'Stand next to a counter or sturdy chair and hold it.',
      'Feet hip-width apart, knees soft.',
      'Slowly shift your weight onto one leg, then the other, like a slow sway.',
      'Keep your upper body tall and move only as far as feels steady.',
    ],
    sets: 2,
    reps: 10,
    holdSeconds: 3,
    caution: 'Always keep a hand on the support. Stop if you feel dizzy.',
  ),
];

GuidedExercise? guidedById(String id) {
  for (final g in guidedExercises) {
    if (g.id == id) return g;
  }
  return null;
}

/// One line of a prescription: an exercise (camera or guided) with sets × reps.
class Rx {
  final String id;
  final int sets, reps;
  const Rx(this.id, this.sets, this.reps);
}

class Stage {
  final String label, weeks, note;
  final int fromWeek; // 1-based first week of this stage
  final List<Rx> items;
  const Stage(this.label, this.weeks, this.fromWeek, this.note, this.items);
}

/// A week-by-week recovery programme. These are general progressions for
/// education and motivation — a surgeon or physiotherapist's protocol always
/// takes priority.
class Program {
  final String id, name, summary;
  final BodyArea area;
  final List<Stage> stages;
  const Program(this.id, this.name, this.summary, this.area, this.stages);

  Stage stageForWeek(int week) {
    var current = stages.first;
    for (final s in stages) {
      if (week >= s.fromWeek) current = s;
    }
    return current;
  }
}

const programs = <Program>[
  Program(
    'knee_replacement',
    'Knee replacement recovery',
    'Rebuild bend, straightening and strength over 12 weeks.',
    BodyArea.knee,
    [
      Stage('Early mobility', 'Weeks 1–2', 1, 'Focus on bending and straightening. Swelling control matters as much as exercise.', [
        Rx('seated_knee_ext', 2, 10), Rx('heel_curl', 2, 8),
      ]),
      Stage('Building strength', 'Weeks 3–6', 3, 'Add standing and sit-to-stand work. Keep movements slow.', [
        Rx('seated_knee_ext', 3, 10), Rx('sit_to_stand', 2, 6), Rx('mini_squat', 2, 8), Rx('march', 2, 8),
      ]),
      Stage('Function and balance', 'Weeks 7+', 7, 'Work towards stairs, walking and balance confidence.', [
        Rx('sit_to_stand', 3, 10), Rx('mini_squat', 3, 10), Rx('calf_raise', 3, 10), Rx('single_leg_balance', 2, 3),
      ]),
    ],
  ),
  Program(
    'acl',
    'ACL reconstruction recovery',
    'Progress from range of motion to stability and control.',
    BodyArea.knee,
    [
      Stage('Range and activation', 'Weeks 1–2', 1, 'Regain full straightening and wake up the quads.', [
        Rx('seated_knee_ext', 2, 10), Rx('heel_curl', 2, 10),
      ]),
      Stage('Strength', 'Weeks 3–6', 3, 'Build strength in controlled, shallow ranges.', [
        Rx('mini_squat', 3, 10), Rx('calf_raise', 3, 12), Rx('sit_to_stand', 3, 8), Rx('side_leg_raise', 2, 10),
      ]),
      Stage('Stability', 'Weeks 7–12', 7, 'Train balance and hip control to protect the new ligament.', [
        Rx('single_leg_balance', 3, 4), Rx('mini_squat', 3, 12), Rx('side_leg_raise', 3, 12), Rx('march', 3, 10),
      ]),
    ],
  ),
  Program(
    'rotator_cuff',
    'Rotator cuff / shoulder recovery',
    'From passive movement to active strength.',
    BodyArea.shoulder,
    [
      Stage('Protect and move gently', 'Weeks 1–6', 1, 'Active lifting is usually not allowed yet. Only do what your surgeon or physio has cleared.', [
        Rx('g_pendulum', 2, 4), Rx('g_chin_tuck', 2, 8),
      ]),
      Stage('Active range', 'Weeks 7–12', 7, 'Start lifting the arm without weight, only if cleared.', [
        Rx('front_raise', 2, 8), Rx('lateral_raise', 2, 8), Rx('g_pendulum', 1, 4),
      ]),
      Stage('Strengthening', 'Weeks 13+', 13, 'Increase repetitions gradually and add the elbow.', [
        Rx('front_raise', 3, 10), Rx('lateral_raise', 3, 10), Rx('elbow_curl', 3, 10),
      ]),
    ],
  ),
  Program(
    'ankle_sprain',
    'Ankle sprain recovery',
    'Get moving, then rebuild strength and balance.',
    BodyArea.ankle,
    [
      Stage('Restore movement', 'Week 1', 1, 'Move within comfort. Walking as pain allows is helpful.', [
        Rx('g_ankle_alphabet', 2, 3),
      ]),
      Stage('Strength and balance', 'Weeks 2–3', 2, 'Add calf work and simple balance.', [
        Rx('calf_raise', 2, 10), Rx('single_leg_balance', 2, 3), Rx('g_ankle_alphabet', 1, 3),
      ]),
      Stage('Return to activity', 'Week 4+', 4, 'Build endurance and control before sport.', [
        Rx('calf_raise', 3, 15), Rx('single_leg_balance', 3, 4), Rx('march', 3, 10),
      ]),
    ],
  ),
  Program(
    'low_back',
    'Lower back pain programme',
    'Gentle movement first, then core and hinge strength.',
    BodyArea.back,
    [
      Stage('Calm and move', 'Weeks 1–2', 1, 'Gentle mobility and breathing. Stay active — rest is not the cure.', [
        Rx('g_breathing', 2, 6), Rx('g_pelvic_tilt', 2, 10), Rx('g_cat_cow', 2, 8), Rx('glute_bridge', 2, 8),
      ]),
      Stage('Build support', 'Weeks 3–6', 3, 'Strengthen glutes and core, learn to hinge safely.', [
        Rx('glute_bridge', 3, 10), Rx('hip_hinge', 3, 10), Rx('plank', 2, 3), Rx('g_cat_cow', 1, 8),
      ]),
    ],
  ),
  Program(
    'neck_posture',
    'Neck & desk posture',
    'Ease stiffness and tension from long hours sitting.',
    BodyArea.neck,
    [
      Stage('Daily reset', 'Ongoing', 1, 'Short sessions several times a week work best.', [
        Rx('neck_rotation', 2, 10), Rx('neck_tilt', 2, 8), Rx('g_chin_tuck', 2, 8), Rx('g_wrist_stretch', 2, 4),
      ]),
    ],
  ),
];

Program? programById(String? id) {
  for (final p in programs) {
    if (p.id == id) return p;
  }
  return null;
}


// ------------------------------------------------------------- routines

enum RoutineKind { warmup, cooldown }

/// A short sequence of guided exercises to do before or after a workout.
class Routine {
  final RoutineKind kind;
  final BodyArea area;
  final List<String> ids; // guided exercise ids

  /// When true (high pain) only gentle movements are kept.
  final bool gentleOnly;
  const Routine(this.kind, this.area, this.ids, {this.gentleOnly = false});

  String get id => 'r_${kind == RoutineKind.warmup ? 'warm' : 'cool'}_${area.name}';
  String get name =>
      '${kind == RoutineKind.warmup ? 'Warm-up' : 'Cool-down'} · ${area.label}';

  List<GuidedExercise> get items {
    final all = ids.map(guidedById).whereType<GuidedExercise>().toList();
    if (!gentleOnly) return all;
    final soft = all.where((g) => intensityOf(g.id) == Intensity.gentle).toList();
    return soft.isEmpty ? [guidedById('g_breathing')!] : soft;
  }

  /// Approximate length in minutes, including short pauses between holds.
  int get minutes {
    var secs = 0;
    for (final g in items) {
      secs += 8 + g.reps * (g.holdSeconds + 3);
    }
    return (secs / 60).ceil();
  }
}

const _warm = <BodyArea, List<String>>{
  BodyArea.knee: ['w_walk', 'w_leg_swings', 'w_hip_circles', 'w_knee_bends'],
  BodyArea.hip: ['w_walk', 'w_hip_circles', 'w_leg_swings', 'w_trunk_rotation'],
  BodyArea.shoulder: ['w_walk', 'w_arm_circles', 'w_shoulder_rolls', 'w_neck_rolls'],
  BodyArea.elbow: ['w_wrist_circles', 'w_arm_circles', 'w_shoulder_rolls'],
  BodyArea.ankle: ['w_walk', 'w_ankle_circles', 'w_knee_bends'],
  BodyArea.back: ['w_walk', 'g_cat_cow', 'w_trunk_rotation', 'g_pelvic_tilt'],
  BodyArea.neck: ['w_shoulder_rolls', 'w_neck_rolls', 'w_arm_circles'],
  BodyArea.core: ['w_walk', 'w_trunk_rotation', 'g_breathing'],
  BodyArea.balance: ['w_walk', 'w_ankle_circles', 'w_leg_swings'],
  BodyArea.wrist: ['w_wrist_circles', 'w_shoulder_rolls'],
};

const _cool = <BodyArea, List<String>>{
  BodyArea.knee: ['c_quad', 'c_hamstring', 'c_calf', 'g_breathing'],
  BodyArea.hip: ['c_hip_flexor', 'c_glute', 'c_hamstring', 'g_breathing'],
  BodyArea.shoulder: ['c_cross_body', 'c_triceps', 'c_chest', 'g_breathing'],
  BodyArea.elbow: ['c_triceps', 'c_forearm_ext', 'g_wrist_stretch'],
  BodyArea.ankle: ['c_calf', 'g_ankle_alphabet', 'c_hamstring'],
  BodyArea.back: ['c_childs_pose', 'c_glute', 'c_hamstring', 'g_breathing'],
  BodyArea.neck: ['c_neck_stretch', 'c_chest', 'g_breathing'],
  BodyArea.core: ['c_childs_pose', 'c_hip_flexor', 'g_breathing'],
  BodyArea.balance: ['c_calf', 'c_quad', 'g_breathing'],
  BodyArea.wrist: ['g_wrist_stretch', 'c_forearm_ext', 'g_breathing'],
};

Routine routineFor(RoutineKind kind, BodyArea area, {bool gentleOnly = false}) =>
    Routine(
      kind,
      area,
      (kind == RoutineKind.warmup ? _warm : _cool)[area]!,
      gentleOnly: gentleOnly,
    );

Routine? routineById(String id) {
  for (final k in RoutineKind.values) {
    for (final a in BodyArea.values) {
      final r = routineFor(k, a);
      if (r.id == id) return r;
    }
  }
  return null;
}

/// Display name for any session id: camera exercise, guided exercise or routine.
String nameForId(String id) =>
    exerciseById(id)?.name ?? guidedById(id)?.name ?? routineById(id)?.name ?? id;
