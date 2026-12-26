import 'package:flutter/widgets.dart';

import 'exercises.dart';
import 'pain.dart';
import 'achievements.dart';
import 'challenges.dart';
import 'programs.dart';
import 'replay.dart';
import 'storage.dart';
import 'threads.dart';

class SessionRecord {
  final String exerciseId;
  final DateTime at;
  final int reps, sets, score, seconds;
  final int? painBefore, painAfter;
  final String topIssue;
  final bool stoppedForPain;

  /// The weakest rep as a stick-figure clip, when one was captured.
  final ReplayClip? replay;

  const SessionRecord({
    required this.exerciseId,
    required this.at,
    required this.reps,
    required this.sets,
    required this.score,
    required this.seconds,
    this.painBefore,
    this.painAfter,
    this.topIssue = '',
    this.stoppedForPain = false,
    this.replay,
  });

  Map<String, dynamic> toJson({bool withReplay = true}) => {
    'e': exerciseId,
    'at': at.toIso8601String(),
    'r': reps,
    's': sets,
    'sc': score,
    'd': seconds,
    'pb': painBefore,
    'pa': painAfter,
    'i': topIssue,
    'sp': stoppedForPain,
    if (withReplay && replay != null) 'rp': replay!.toJson(),
  };

  factory SessionRecord.fromJson(Map<String, dynamic> j) => SessionRecord(
    exerciseId: j['e'] as String,
    at: DateTime.parse(j['at'] as String),
    reps: j['r'] as int,
    sets: j['s'] as int,
    score: j['sc'] as int,
    seconds: j['d'] as int,
    painBefore: j['pb'] as int?,
    painAfter: j['pa'] as int?,
    topIssue: (j['i'] as String?) ?? '',
    stoppedForPain: (j['sp'] as bool?) ?? false,
    replay: j['rp'] is Map<String, dynamic> ? ReplayClip.fromJson(j['rp'] as Map<String, dynamic>) : null,
  );
}

class PainEntry {
  final DateTime at;
  final int level;
  const PainEntry(this.at, this.level);
}

/// App state saved on the device (no account or server needed).
class RehabStore extends ChangeNotifier {
  final RehabStorage storage;
  bool loaded = false;

  /// Sport discussion threads. Kept apart from the personal document so a
  /// shared/cloud backend can be plugged in for threads alone.
  final ThreadsStore threads;

  RehabStore({RehabStorage? storage, RehabStorage? threadsStorage})
    : storage = storage ?? const LocalRehabStorage(),
      threads = ThreadsStore(
        threadsStorage ??
            (storage == null
                ? const LocalRehabStorage(key: 'athleteiq_threads_v1')
                : MemoryRehabStorage()),
      );

  String name = '';
  BodyArea? area;
  int basePain = 0;

  /// Latest known pain (0–10), from onboarding, a daily check-in or the end
  /// of a session. Drives how hard today's plan is.
  int painLevel = 0;
  DateTime? painAt;
  bool onboarded = false;
  bool voice = true;
  bool sounds = true;
  int weeklyGoal = 4;
  List<PainEntry> painLog = [];
  Set<String> joinedChallenges = {};
  Map<String, String> badgesEarned = {};

  /// Achievements unlocked since the user last saw them (not saved).
  List<String> pendingBadges = [];
  List<String> plan = [];
  List<SessionRecord> sessions = [];
  String? programId;
  DateTime? programStart;

  Future<void> load() async {
    final m = await storage.read() ?? {};
    name = (m['name'] as String?) ?? '';
    area = BodyArea.values.where((e) => e.name == m['area']).firstOrNull;
    basePain = (m['basePain'] as int?) ?? 0;
    painLevel = (m['painLevel'] as int?) ?? basePain;
    painAt = DateTime.tryParse((m['painAt'] as String?) ?? '');
    onboarded = (m['onboarded'] as bool?) ?? false;
    voice = (m['voice'] as bool?) ?? true;
    sounds = (m['sounds'] as bool?) ?? true;
    weeklyGoal = ((m['weeklyGoal'] as int?) ?? 4).clamp(1, 7);
    painLog = [
      for (final e in (m['painLog'] as List?) ?? const [])
        if (e is Map && DateTime.tryParse('${e['at']}') != null && e['l'] is int)
          PainEntry(DateTime.parse('${e['at']}'), e['l'] as int),
    ];
    joinedChallenges = ((m['joined'] as List?) ?? const []).cast<String>().toSet();
    badgesEarned = ((m['badges'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v'));
    plan = ((m['plan'] as List?) ?? const []).cast<String>().toList();
    programId = m['programId'] as String?;
    programStart = DateTime.tryParse((m['programStart'] as String?) ?? '');
    if (programById(programId) == null) {
      programId = null;
      programStart = null;
    }
    try {
      sessions = ((m['sessions'] as List?) ?? const [])
          .map((e) => SessionRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      sessions = [];
    }
    // Backfill achievements for existing history without celebrating them.
    _checkBadges(silent: true);
    loaded = true;
    notifyListeners();
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'area': area?.name,
    'basePain': basePain,
    'painLevel': painLevel,
    'painAt': painAt?.toIso8601String(),
    'onboarded': onboarded,
    'voice': voice,
    'sounds': sounds,
    'weeklyGoal': weeklyGoal,
    'painLog': [for (final e in painLog) {'at': e.at.toIso8601String(), 'l': e.level}],
    'joined': joinedChallenges.toList(),
    'badges': badgesEarned,
    'plan': plan,
    'programId': programId,
    'programStart': programStart?.toIso8601String(),
    // Only the newest sessions keep their replay clip, to bound storage.
    'sessions': [
      for (var i = 0; i < sessions.length; i++)
        sessions[i].toJson(withReplay: i >= sessions.length - 12),
    ],
  };

  Future<void> _save() => storage.write(toMap());

  void completeOnboarding(String name, BodyArea area, int pain) {
    this.name = name.trim();
    this.area = area;
    basePain = pain;
    painLevel = pain;
    painAt = DateTime.now();
    _logPain(pain);
    onboarded = true;
    plan = _defaultPlan(area);
    _commit();
  }

  /// Edit the choices made at sign-up without losing history or programme.
  /// The plan is rebuilt only when the rehab area changes.
  void updateSetup({required String name, required BodyArea area, required int pain}) {
    this.name = name.trim().isEmpty ? this.name : name.trim();
    if (area != this.area) {
      this.area = area;
      plan = _defaultPlan(area);
    }
    painLevel = pain.clamp(0, 10);
    painAt = DateTime.now();
    _logPain(painLevel);
    _commit();
  }

  static List<String> _defaultPlan(BodyArea a) => [
    ...exercises.where((e) => e.area == a).map((e) => e.id),
    ...guidedExercises.where((e) => e.area == a).map((e) => e.id),
  ];

  void updateProfile({String? name, BodyArea? area, bool? voice, bool? sounds, int? weeklyGoal}) {
    if (name != null) this.name = name.trim();
    if (voice != null) this.voice = voice;
    if (sounds != null) this.sounds = sounds;
    if (weeklyGoal != null) this.weeklyGoal = weeklyGoal.clamp(1, 7);
    if (area != null && area != this.area) {
      this.area = area;
      plan = _defaultPlan(area);
    }
    _commit();
  }

  Program? get program => programById(programId);

  int get programWeek => programStart == null
      ? 1
      : _day(DateTime.now()).difference(_day(programStart!)).inDays ~/ 7 + 1;

  Stage? get programStage => program?.stageForWeek(programWeek);

  void startProgram(String id) {
    programId = id;
    programStart = DateTime.now();
    _commit();
  }

  void stopProgram() {
    programId = null;
    programStart = null;
    _commit();
  }

  /// What to do today: the current programme stage, or the user's own plan.
  List<Rx> get todayPlan {
    final base = _basePlan;
    return adaptPlan(base, program?.area ?? area, painBand);
  }

  /// The plan before pain is taken into account.
  List<Rx> get _basePlan {
    final stage = programStage;
    if (stage != null) return stage.items;
    return [
      for (final id in plan)
        if (exerciseById(id) case final e?)
          Rx(id, e.sets, e.reps)
        else if (guidedById(id) case final g?)
          Rx(id, g.sets, g.reps),
    ];
  }

  bool inPlan(String id) => plan.contains(id);

  void togglePlan(String id) {
    inPlan(id) ? plan.remove(id) : plan.add(id);
    _commit();
  }

  PainBand get painBand => bandFor(painLevel);

  /// True when the user has not said how they feel today.
  bool get painStale => painAt == null || _day(painAt!) != _day(DateTime.now());

  void setPain(int pain) {
    painLevel = pain.clamp(0, 10);
    painAt = DateTime.now();
    _logPain(painLevel);
    _commit();
  }

  /// Warm-up or cool-down for [area]; gentle movements only when pain is high.
  Routine routine(RoutineKind kind, BodyArea area) =>
      routineFor(kind, area, gentleOnly: painBand == PainBand.high);

  void addSession(SessionRecord s) {
    sessions.add(s);
    if (s.painAfter != null) {
      painLevel = s.painAfter!;
      painAt = s.at;
      _logPain(s.painAfter!, at: s.at);
    }
    _checkBadges();
    _commit();
  }

  void _logPain(int level, {DateTime? at}) {
    painLog.add(PainEntry(at ?? DateTime.now(), level.clamp(0, 10)));
    if (painLog.length > 120) painLog = painLog.sublist(painLog.length - 120);
  }

  /// Days this week (Mon–Sun) with at least one session.
  int get activeDaysThisWeek {
    final from = weekStart(DateTime.now());
    return sessions
        .where((s) => !s.at.isBefore(from))
        .map((s) => _day(s.at))
        .toSet()
        .length;
  }

  void _checkBadges({bool silent = false}) {
    final now = DateTime.now();
    for (final id in qualifying(this, now)) {
      if (badgesEarned.containsKey(id)) continue;
      badgesEarned[id] = now.toIso8601String();
      if (!silent) pendingBadges.add(id);
    }
  }

  void ackBadges() {
    if (pendingBadges.isEmpty) return;
    pendingBadges = [];
    notifyListeners();
  }

  void joinChallenge(String id) {
    if (challengeById(id) == null) return;
    joinedChallenges.add(id);
    _checkBadges();
    _commit();
  }

  void leaveChallenge(String id) {
    joinedChallenges.remove(id);
    _commit();
  }

  int challengeValue(ChallengeDef d) => challengeProgress(d, sessions, DateTime.now());

  /// A one-line reading of the pain log, or null with too little data.
  String? get painInsight {
    if (painLog.length < 3) return null;
    final recent = painLog.length > 3 ? painLog.sublist(painLog.length - 3) : painLog;
    final earlier = painLog.length > 6 ? painLog.sublist(painLog.length - 6, painLog.length - 3) : painLog.sublist(0, 1);
    double avg(List<PainEntry> l) => l.fold<int>(0, (a, e) => a + e.level) / l.length;
    final diff = avg(earlier) - avg(recent);
    if (diff >= 1) return 'Pain is trending down, about ${diff.toStringAsFixed(1)} points lower than before. Keep going.';
    if (diff <= -1) return 'Pain is trending up, about ${(-diff).toStringAsFixed(1)} points higher. Ease off, and talk to your physio if it continues.';
    return 'Pain is steady. Small changes take a few weeks to show.';
  }

  Future<void> reset() async {
    name = '';
    area = null;
    basePain = 0;
    onboarded = false;
    plan = [];
    sessions = [];
    programId = null;
    programStart = null;
    painLevel = 0;
    painAt = null;
    painLog = [];
    joinedChallenges = {};
    badgesEarned = {};
    pendingBadges = [];
    await storage.clear();
    notifyListeners();
  }

  void _commit() {
    notifyListeners();
    _save();
  }

  // ---- derived stats ----

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  bool doneToday(String exerciseId) {
    final t = _day(DateTime.now());
    return sessions.any((s) => s.exerciseId == exerciseId && _day(s.at) == t);
  }

  int get streak {
    final days = sessions.map((s) => _day(s.at)).toSet();
    var d = _day(DateTime.now());
    if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  int get totalReps => sessions.fold(0, (s, e) => s + e.reps);

  /// Average form score over camera-coached sessions (guided ones have none).
  int get averageScore {
    final scored = sessions.where((s) => s.score >= 0 && s.reps > 0).toList();
    return scored.isEmpty
        ? 0
        : (scored.fold<int>(0, (s, e) => s + e.score) / scored.length).round();
  }

  bool get hasScore => sessions.any((s) => s.score >= 0 && s.reps > 0);

  /// Reps per day for the last 7 days, oldest first.
  List<(DateTime, int)> get lastWeek {
    final today = _day(DateTime.now());
    return List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      final reps = sessions
          .where((s) => _day(s.at) == d)
          .fold<int>(0, (a, s) => a + s.reps);
      return (d, reps);
    });
  }
}

class RehabScope extends InheritedNotifier<RehabStore> {
  const RehabScope({super.key, required RehabStore store, required super.child})
    : super(notifier: store);

  static RehabStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RehabScope>()!.notifier!;
}
