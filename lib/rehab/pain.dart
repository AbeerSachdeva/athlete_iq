import 'dart:math' as math;

import 'exercises.dart';
import 'programs.dart';

/// How much load an exercise puts through the area.
enum Intensity { gentle, moderate, strong }

enum PainBand { low, medium, high }

PainBand bandFor(int pain) => pain >= 7
    ? PainBand.high
    : pain >= 4
    ? PainBand.medium
    : PainBand.low;

const _strong = {
  'mini_squat', 'side_leg_raise', 'lateral_raise', 'front_raise', 'elbow_curl',
  'calf_raise', 'hip_hinge', 'glute_bridge', 'plank', 'sit_to_stand',
  'single_leg_balance',
};

const _gentle = {
  'neck_rotation', 'neck_tilt',
  'g_breathing', 'g_pelvic_floor', 'g_chin_tuck', 'g_pelvic_tilt',
  'g_ankle_alphabet', 'g_pendulum', 'g_tendon_glide', 'g_cat_cow',
  'g_heel_slides', 'g_elbow_rom', 'g_weight_shift', 'g_wrist_stretch',
  'w_neck_rolls', 'w_shoulder_rolls', 'w_ankle_circles', 'w_wrist_circles',
  'w_arm_circles', 'w_hip_circles', 'c_neck_stretch',
};

Intensity intensityOf(String id) => _strong.contains(id)
    ? Intensity.strong
    : _gentle.contains(id)
    ? Intensity.gentle
    : Intensity.moderate;

BodyArea? _areaOf(String id) =>
    exerciseById(id)?.area ?? guidedById(id)?.area;

Rx _defaults(String id) {
  final e = exerciseById(id);
  if (e != null) return Rx(id, e.sets, e.reps);
  final g = guidedById(id)!;
  return Rx(id, g.sets, g.reps);
}

/// Fewer sets and reps. Holds stay as written.
Rx _scaled(Rx r, double f) => Rx(
  r.id,
  r.sets > 2 ? r.sets - 1 : r.sets,
  (r.reps * f).round().clamp(math.min(3, r.reps), r.reps),
);

/// Every exercise in [area] that is not a strengthening exercise.
List<String> _lighterOptions(BodyArea area, {bool gentleOnly = false}) => [
  for (final e in exercises)
    if (e.area == area && _ok(e.id, gentleOnly)) e.id,
  for (final g in guidedExercises)
    if (g.area == area && _ok(g.id, gentleOnly)) g.id,
];

bool _ok(String id, bool gentleOnly) {
  final i = intensityOf(id);
  return gentleOnly ? i == Intensity.gentle : i != Intensity.strong;
}

/// Changes today's plan to suit current pain.
///
/// * low (0–3): unchanged.
/// * medium (4–6): less volume; strengthening exercises are swapped for a
///   lighter exercise for the same area where one exists.
/// * high (7–10): gentle movement only, one short set, plus relaxed breathing.
List<Rx> adaptPlan(List<Rx> base, BodyArea? area, PainBand band) {
  if (band == PainBand.low) return base;
  final present = base.map((r) => r.id).toSet();

  if (band == PainBand.medium) {
    final out = <Rx>[];
    for (final r in base) {
      if (intensityOf(r.id) != Intensity.strong) {
        out.add(_scaled(r, .7));
        continue;
      }
      final a = _areaOf(r.id) ?? area;
      final lighter = a == null ? <String>[] : _lighterOptions(a);
      final alt = lighter
          .where((id) => !present.contains(id) && !out.any((o) => o.id == id))
          .firstOrNull;
      if (alt != null) {
        out.add(_scaled(_defaults(alt), .7));
      } else if (lighter.any(present.contains)) {
        continue; // a lighter exercise for this area is already in the plan
      } else {
        out.add(_scaled(r, .7));
      }
    }
    return out;
  }

  // High pain: gentle only.
  final ids = <String>[
    for (final r in base)
      if (intensityOf(r.id) == Intensity.gentle) r.id,
  ];
  if (area != null) {
    for (final id in _lighterOptions(area, gentleOnly: true)) {
      if (!ids.contains(id)) ids.add(id);
    }
  }
  ids.remove('g_breathing');
  final chosen = ids.take(3).toList()..add('g_breathing');
  return [
    for (final id in chosen)
      Rx(id, 1, _defaults(id).reps.clamp(math.min(3, _defaults(id).reps), 6)),
  ];
}

class PainAdvice {
  final String title, body;
  const PainAdvice(this.title, this.body);
}

PainAdvice adviceFor(PainBand band, int pain) => switch (band) {
  PainBand.low => PainAdvice(
    'Pain $pain/10 — good to go',
    'Your full plan is ready. A little muscle effort is normal; stop if pain climbs above 4.',
  ),
  PainBand.medium => PainAdvice(
    'Pain $pain/10 — lighter plan today',
    'I have cut the sets and reps and swapped strengthening exercises for gentler ones where possible. Stay in a comfortable range and stop if pain rises.',
  ),
  PainBand.high => PainAdvice(
    'Pain $pain/10 — take it easy today',
    'Resting is fine. Only short, gentle movements are suggested and there is no strengthening or deep stretching. If the pain is severe or sudden, or comes with swelling, numbness, fever or a joint that locks, contact your physiotherapist or doctor.',
  ),
};
