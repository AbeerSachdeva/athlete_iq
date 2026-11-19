import 'package:flutter/material.dart';

class Movement {
  final String name, cue;
  final int seconds;
  const Movement(this.name, this.cue, this.seconds);
}

class SportPlan {
  final IconData icon;
  final String focus;
  final List<Movement> warmup, cooldown;
  final bool general;
  const SportPlan(
    this.icon,
    this.focus,
    this.warmup,
    this.cooldown, {
    this.general = false,
  });
  List<Movement> routine(String type) => type == 'Warm-up' ? warmup : cooldown;
  String duration(String type) =>
      '${routine(type).fold<int>(0, (sum, m) => sum + m.seconds) ~/ 60} min';
}

const plans = <String, SportPlan>{
  'Basketball': SportPlan(
    Icons.sports_basketball,
    'Court movement • ankles & shoulders',
    [
      Movement(
        'Easy court walk',
        'Walk comfortably, gradually picking up your pace.',
        120,
      ),
      Movement(
        'Controlled lateral steps',
        'Step side to side with soft knees; avoid sharp cuts.',
        120,
      ),
      Movement(
        'Ankle rocks',
        'With support nearby, gently shift weight from heel to forefoot.',
        60,
      ),
      Movement(
        'Arm circles & reach',
        'Make small comfortable circles, then reach gently overhead.',
        60,
      ),
    ],
    [
      Movement(
        'Slow court walk',
        'Gradually slow your pace and let your breathing settle.',
        120,
      ),
      Movement(
        'Gentle calf stretch',
        'Use a wall for support; switch sides halfway. Do not bounce.',
        60,
      ),
      Movement(
        'Relaxed shoulder rolls',
        'Keep your shoulders loose and use a comfortable range.',
        60,
      ),
    ],
  ),
  'Football': SportPlan(
    Icons.sports_soccer,
    'Pitch movement • hips & ankles',
    [
      Movement(
        'Easy pitch walk',
        'Begin slowly and gradually lengthen your stride.',
        120,
      ),
      Movement(
        'March with knee lifts',
        'Alternate gentle knee lifts while staying tall.',
        120,
      ),
      Movement(
        'Controlled hip circles',
        'Keep the circles small and use support if needed.',
        60,
      ),
      Movement(
        'Gentle side steps',
        'Step laterally at walking pace; keep feet facing forward.',
        120,
      ),
    ],
    [
      Movement('Slow touchline walk', 'Ease down gradually after play.', 120),
      Movement(
        'Supported thigh stretch',
        'Use support and switch sides halfway; avoid pulling hard.',
        60,
      ),
      Movement(
        'Gentle calf stretch',
        'Keep your heel down and switch sides halfway.',
        60,
      ),
      Movement(
        'Relaxed standing reset',
        'Stand comfortably and let your breathing return to normal.',
        60,
      ),
    ],
  ),
  'Running': SportPlan(
    Icons.directions_run,
    'Stride preparation • calves & hips',
    [
      Movement(
        'Progressive walking',
        'Start easy and gradually build to a comfortable brisk walk.',
        180,
      ),
      Movement(
        'Alternating heel digs',
        'Place one heel forward at a time, keeping a soft supporting knee.',
        60,
      ),
      Movement(
        'Gentle marching',
        'Lift alternate knees without leaning back.',
        60,
      ),
      Movement(
        'Ankle mobility',
        'With support, gently move each ankle through a comfortable range.',
        60,
      ),
    ],
    [
      Movement(
        'Walk down your pace',
        'Gradually reduce your walking speed after your run.',
        180,
      ),
      Movement(
        'Supported calf stretch',
        'Keep your back heel down; switch legs halfway.',
        60,
      ),
      Movement(
        'Gentle hamstring stretch',
        'Rest one heel forward and hinge slightly at the hips; switch sides.',
        60,
      ),
    ],
  ),
  'Tennis': SportPlan(
    Icons.sports_tennis,
    'Court preparation • shoulders & wrists',
    [
      Movement(
        'Easy court laps',
        'Walk the court at a comfortable, gradually increasing pace.',
        120,
      ),
      Movement(
        'Shoulder circles',
        'Move both shoulders gently, keeping your neck relaxed.',
        60,
      ),
      Movement(
        'Wrist circles',
        'Circle your wrists slowly without forcing the range.',
        60,
      ),
      Movement(
        'Controlled court side steps',
        'Move side to side at walking pace, without sudden changes.',
        120,
      ),
      Movement(
        'Easy shadow swings',
        'Rehearse relaxed swings without a racket or force.',
        60,
      ),
    ],
    [
      Movement(
        'Slow court laps',
        'Gradually reduce your pace after play.',
        120,
      ),
      Movement(
        'Gentle forearm stretch',
        'Keep the elbow soft; use light pressure and switch arms halfway.',
        60,
      ),
      Movement(
        'Relaxed shoulder reset',
        'Gently roll your shoulders and release tension.',
        60,
      ),
    ],
  ),
  'Swimming': SportPlan(
    Icons.pool,
    'Dry-land preparation • shoulders & trunk',
    [
      Movement(
        'Easy poolside march',
        'Use a dry, non-slip area away from the pool edge.',
        120,
      ),
      Movement(
        'Small arm circles',
        'Move slowly through a comfortable shoulder range.',
        60,
      ),
      Movement(
        'Gentle trunk turns',
        'Keep your hips steady and rotate your upper body gently.',
        60,
      ),
      Movement(
        'Relaxed stroke rehearsal',
        'On dry land, rehearse slow comfortable arm movements.',
        120,
      ),
    ],
    [
      Movement(
        'Easy dry-land walk',
        'After leaving the water safely, walk slowly on a dry surface.',
        120,
      ),
      Movement(
        'Gentle chest opening',
        'Open your arms comfortably without arching your back.',
        60,
      ),
      Movement(
        'Shoulder relaxation',
        'Let your arms hang and gently roll your shoulders.',
        60,
      ),
      Movement(
        'Breathing reset',
        'Breathe naturally and let your breathing settle; do not hold your breath.',
        60,
      ),
    ],
  ),
};
const generalPlan = SportPlan(
  Icons.sports,
  'General movement • custom sport',
  [
    Movement(
      'Comfortable walking',
      'Start slowly and gradually increase your pace.',
      180,
    ),
    Movement(
      'Gentle marching',
      'Alternate relaxed knee lifts in a comfortable range.',
      60,
    ),
    Movement(
      'Easy shoulder rolls',
      'Keep your neck relaxed and circle gently.',
      60,
    ),
    Movement(
      'Controlled side steps',
      'Step side to side at a comfortable walking pace.',
      60,
    ),
  ],
  [
    Movement('Gradual walking reset', 'Slow your pace gradually.', 180),
    Movement(
      'Relaxed standing reset',
      'Release shoulder tension and breathe naturally.',
      60,
    ),
  ],
  general: true,
);
SportPlan planFor(String sport) => plans[sport] ?? generalPlan;

List<String> normalizeSports(Iterable<String> values) {
  final result = <String>[];
  for (final raw in values) {
    for (final part in raw.split(',')) {
      final value = part.trim();
      if (value.isEmpty || value.toLowerCase() == 'other') continue;
      final canonical =
          plans.keys
              .where((s) => s.toLowerCase() == value.toLowerCase())
              .firstOrNull ??
          value;
      if (!result.any((s) => s.toLowerCase() == canonical.toLowerCase())) {
        result.add(canonical);
      }
    }
  }
  return result;
}
