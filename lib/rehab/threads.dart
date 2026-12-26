import 'package:flutter/material.dart';

import 'storage.dart';

/// A sport (or topic) people can discuss.
class Sport {
  final String name;
  final IconData icon;
  final Color color;
  const Sport(this.name, this.icon, this.color);
}

const sports = <Sport>[
  Sport('Running', Icons.directions_run, Color(0xFFC9F76B)),
  Sport('Football', Icons.sports_soccer, Color(0xFF65B7FF)),
  Sport('Cricket', Icons.sports_cricket, Color(0xFFFFB454)),
  Sport('Basketball', Icons.sports_basketball, Color(0xFFFF9A62)),
  Sport('Tennis', Icons.sports_tennis, Color(0xFFE2F25C)),
  Sport('Badminton', Icons.sports_handball, Color(0xFF7FE0C3)),
  Sport('Swimming', Icons.pool, Color(0xFF65B7FF)),
  Sport('Cycling', Icons.directions_bike, Color(0xFFB69CFF)),
  Sport('Gym & strength', Icons.fitness_center, Color(0xFFFF8A8A)),
  Sport('Yoga & mobility', Icons.self_improvement, Color(0xFF7FE0C3)),
  Sport('Rehab & recovery', Icons.healing_outlined, Color(0xFFC9F76B)),
  Sport('General', Icons.forum_outlined, Color(0xFF9BA4AA)),
];

Sport sportNamed(String name) =>
    sports.firstWhere((s) => s.name == name, orElse: () => sports.last);

class Reply {
  final String id, author, text;
  final int at; // ms since epoch
  final bool mine;
  const Reply({required this.id, required this.author, required this.text, required this.at, this.mine = false});

  Map<String, dynamic> toJson() => {'id': id, 'a': author, 't': text, 'at': at, 'm': mine};
  factory Reply.fromJson(Map<String, dynamic> j) => Reply(
    id: j['id'] as String,
    author: j['a'] as String,
    text: j['t'] as String,
    at: j['at'] as int,
    mine: (j['m'] as bool?) ?? false,
  );
}

class Thread {
  final String id, sport, title, body, author;
  final int at;
  final bool mine;
  int likes;
  bool likedByMe;
  final List<Reply> replies;

  Thread({
    required this.id,
    required this.sport,
    required this.title,
    required this.body,
    required this.author,
    required this.at,
    this.mine = false,
    this.likes = 0,
    this.likedByMe = false,
    List<Reply>? replies,
  }) : replies = replies ?? [];

  /// Time of the latest activity (the thread itself or its newest reply).
  int get lastActive => replies.isEmpty ? at : replies.map((r) => r.at).fold(at, (a, b) => b > a ? b : a);

  Map<String, dynamic> toJson() => {
    'id': id, 's': sport, 'ti': title, 'b': body, 'a': author, 'at': at,
    'm': mine, 'l': likes, 'lm': likedByMe,
    'r': replies.map((r) => r.toJson()).toList(),
  };

  factory Thread.fromJson(Map<String, dynamic> j) => Thread(
    id: j['id'] as String,
    sport: j['s'] as String,
    title: j['ti'] as String,
    body: (j['b'] as String?) ?? '',
    author: j['a'] as String,
    at: j['at'] as int,
    mine: (j['m'] as bool?) ?? false,
    likes: (j['l'] as int?) ?? 0,
    likedByMe: (j['lm'] as bool?) ?? false,
    replies: ((j['r'] as List?) ?? const []).map((e) => Reply.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

enum ThreadSort { latest, popular, active }

const maxTitle = 100;
const maxBody = 2000;
const maxReply = 1000;

/// Discussion threads, one list per sport. Saved through a [RehabStorage], so
/// pointing it at a shared cloud database is how threads become visible to
/// everyone (today they are saved in this browser only).
class ThreadsStore extends ChangeNotifier {
  final RehabStorage storage;
  final DateTime Function() now;
  bool loaded = false;
  List<Thread> _threads = [];
  final Set<String> _hidden = {};
  int _seq = 0;

  ThreadsStore(this.storage, {DateTime Function()? now}) : now = now ?? DateTime.now;

  List<Thread> get all => List.unmodifiable(_threads);
  Thread? byId(String id) => _threads.where((t) => t.id == id).firstOrNull;

  Future<void> ensureLoaded() async {
    if (loaded) return;
    final m = await storage.read();
    if (m == null) {
      _threads = _seed(now());
    } else {
      try {
        _threads = ((m['threads'] as List?) ?? const []).map((e) => Thread.fromJson(e as Map<String, dynamic>)).toList();
        _hidden
          ..clear()
          ..addAll(((m['hidden'] as List?) ?? const []).cast<String>());
      } catch (_) {
        _threads = _seed(now());
      }
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    await storage.write({
      'threads': _threads.map((t) => t.toJson()).toList(),
      'hidden': _hidden.toList(),
    });
  }

  String _newId() => '${now().microsecondsSinceEpoch}-${_seq++}';

  /// Threads to show: optionally one sport, a search text, and an order.
  List<Thread> visible({String? sport, String query = '', ThreadSort sort = ThreadSort.latest}) {
    final q = query.trim().toLowerCase();
    final list = _threads.where((t) {
      if (_hidden.contains(t.id)) return false;
      if (sport != null && t.sport != sport) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.body.toLowerCase().contains(q) ||
          t.replies.any((r) => r.text.toLowerCase().contains(q));
    }).toList();
    switch (sort) {
      case ThreadSort.latest:
        list.sort((a, b) => b.at.compareTo(a.at));
      case ThreadSort.popular:
        list.sort((a, b) => (b.likes + b.replies.length).compareTo(a.likes + a.replies.length));
      case ThreadSort.active:
        list.sort((a, b) => b.lastActive.compareTo(a.lastActive));
    }
    return list;
  }

  int countFor(String sport) => _threads.where((t) => t.sport == sport && !_hidden.contains(t.id)).length;

  /// Returns null (and adds nothing) if the title is too short.
  Thread? create({required String sport, required String title, required String body, required String author}) {
    final ti = title.trim();
    if (ti.length < 4) return null;
    final t = Thread(
      id: _newId(),
      sport: sport,
      title: ti.length > maxTitle ? ti.substring(0, maxTitle) : ti,
      body: body.trim().length > maxBody ? body.trim().substring(0, maxBody) : body.trim(),
      author: author.trim().isEmpty ? 'Athlete' : author.trim(),
      at: now().millisecondsSinceEpoch,
      mine: true,
      likes: 0,
    );
    _threads.insert(0, t);
    _save();
    notifyListeners();
    return t;
  }

  bool reply(String threadId, String text, String author) {
    final t = byId(threadId);
    final tx = text.trim();
    if (t == null || tx.isEmpty) return false;
    t.replies.add(Reply(
      id: _newId(),
      author: author.trim().isEmpty ? 'Athlete' : author.trim(),
      text: tx.length > maxReply ? tx.substring(0, maxReply) : tx,
      at: now().millisecondsSinceEpoch,
      mine: true,
    ));
    _save();
    notifyListeners();
    return true;
  }

  void toggleLike(String threadId) {
    final t = byId(threadId);
    if (t == null) return;
    t.likedByMe = !t.likedByMe;
    t.likes += t.likedByMe ? 1 : -1;
    _save();
    notifyListeners();
  }

  /// Only your own threads can be deleted.
  void delete(String threadId) {
    final t = byId(threadId);
    if (t == null || !t.mine) return;
    _threads.remove(t);
    _save();
    notifyListeners();
  }

  void deleteReply(String threadId, String replyId) {
    final t = byId(threadId);
    if (t == null) return;
    t.replies.removeWhere((r) => r.id == replyId && r.mine);
    _save();
    notifyListeners();
  }

  /// Hides someone else's thread from this device.
  void report(String threadId) {
    final t = byId(threadId);
    if (t == null || t.mine) return;
    _hidden.add(threadId);
    _save();
    notifyListeners();
  }
}

String timeAgo(int ms, DateTime now) {
  final d = now.difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${d.inDays ~/ 7}w ago';
}

/// Starter conversations so the first visit isn't empty. Authors are made-up.
List<Thread> _seed(DateTime now) {
  final base = now.millisecondsSinceEpoch;
  int ago(int minutes) => base - minutes * 60000;
  var n = 0;
  Reply r(String a, String t, int m) => Reply(id: 'seed-r${n++}', author: a, text: t, at: ago(m));
  Thread t(String sport, String title, String body, String author, int m, int likes, [List<Reply>? rs]) =>
      Thread(id: 'seed-t${n++}', sport: sport, title: title, body: body, author: author, at: ago(m), likes: likes, replies: rs);
  return [
    t('Running', 'Shin splints every time I increase mileage', 'Training for my first 10K. Anytime I go over 15 km a week my shins ache. Any tips beyond "rest"?', 'Maya R.', 95, 12, [
      r('Dev P.', 'Cut the weekly increase to about 10% and mix in calf raises. Worked for me.', 80),
      r('Coach Lena', 'Check your shoes too. Worn cushioning is a common culprit. If it is sharp or in one spot, get it looked at.', 40),
    ]),
    t('Running', 'Best way to build a Sunday long run habit?', 'I keep skipping it. What made yours stick?', 'Tom', 60 * 26, 7, [
      r('Aisha', 'Run with a friend. Cancelling on someone is harder than cancelling on yourself.', 60 * 20),
    ]),
    t('Football', 'Hamstring tightness after matches', 'Playing Sunday league. My hamstrings are tight for two days after each game. Warm-up routines that help?', 'Karan S.', 180, 9, [
      r('Joel', 'Nordic curls twice a week made a big difference for me.', 150),
      r('Priya', 'And do not skip the cool-down stretch. Five minutes is enough.', 120),
    ]),
    t('Cricket', 'Fast bowlers: how do you manage lower back load?', 'Bowling about 12 overs a week and my lower back is starting to complain.', 'Arjun M.', 60 * 9, 15, [
      r('Rohit', 'Core work and keeping an eye on workload spikes. Do not jump from 4 to 12 overs in a week.', 60 * 8),
    ]),
    t('Basketball', 'Ankle sprain, when did you return to play?', 'Grade 1 sprain, 10 days ago. Walking is fine. Is jumping too early?', 'Noah', 60 * 5, 6, [
      r('Sana', 'I waited until I could hop on one leg pain-free and balance for 30 s. Ask your physio, though.', 60 * 4),
    ]),
    t('Tennis', 'Tennis elbow: strap or no strap?', 'Anyone found a counterforce strap actually helps?', 'Elena V.', 60 * 30, 4),
    t('Badminton', 'Footwork drills for beginners', 'I am always a step late. What drills should I start with?', 'Ishaan', 60 * 14, 5, [
      r('Mei', 'Shadow footwork: six corners, 30 s on, 30 s off. Do it slowly and correctly first.', 60 * 13),
    ]),
    t('Swimming', 'Shoulder pain in freestyle', 'Right shoulder clicks on the recovery phase. Technique or strength?', 'Ben', 60 * 50, 8, [
      r('Coach Lena', 'Often both. A video of your stroke from the front helps. Rotator cuff strengthening is worth adding.', 60 * 48),
    ]),
    t('Cycling', 'Numb hands on long rides', 'After about an hour my hands go numb. Bike fit or gloves?', 'Rae', 60 * 40, 3),
    t('Gym & strength', 'Squat depth versus knee comfort', 'Going below parallel makes my knees uncomfortable. Is shallower fine?', 'Vik', 60 * 12, 10, [
      r('Dev P.', 'Work to a depth you can control with no pain. Ankle mobility is often what limits depth.', 60 * 11),
    ]),
    t('Yoga & mobility', 'Ten-minute morning mobility routine', 'Sharing what I do: cat-cow, hip circles, thoracic rotations, deep squat hold. What would you add?', 'Anika', 60 * 7, 11),
    t('Rehab & recovery', 'How do you stay consistent with rehab exercises?', 'I do them for three days, then forget. Anything that helped you build the habit? (Not medical advice, just habits.)', 'Sam', 60 * 3, 14, [
      r('Maya R.', 'Attach it to something you already do, like right after brushing your teeth.', 60 * 2),
    ]),
    t('General', 'Introduce yourself and your sport', 'New here? Say hi, tell us what you play and what you are working towards.', 'AthleteIQ team', 60 * 72, 20),
  ];
}
