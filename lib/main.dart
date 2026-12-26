import 'dart:async';

import 'rehab/rehab_app.dart';

import 'package:flutter/material.dart';

import 'onboarding.dart';
import 'training.dart';
import 'brand_logo.dart';
import 'training_camera.dart';
import 'performance_ui.dart';

void main() => runApp(const RehabApp());
const navy = Color(0xFFF0F3F0);
const blue = Color(0xFF65B7FF);
const cyan = Color(0xFFC9F76B);
const muted = Color(0xFF9BA4AA);
const ivory = Color(0xFF0C1013);
const paper = Color(0xFF171C21);
const sand = Color(0xFF101519);
const warmBorder = Color(0xFF2B3339);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ATHLETEIQ',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ivory,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: blue,
            brightness: Brightness.dark,
          ).copyWith(
            primary: blue,
            onPrimary: ivory,
            secondary: cyan,
            surface: paper,
            onSurface: navy,
            outline: warmBorder,
          ),
      dividerColor: warmBorder,
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: paper,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: paper,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: warmBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: blue, width: 1.5),
        ),
      ),
      fontFamily: 'Helvetica',
      textTheme: const TextTheme(bodyMedium: TextStyle(color: navy)),
      appBarTheme: const AppBarTheme(
        backgroundColor: ivory,
        foregroundColor: navy,
        elevation: 0,
      ),
    ),
    home: const WelcomePage(),
  );
}

const sports = ['Basketball', 'Football', 'Running', 'Tennis', 'Swimming'];
const sportIcons = [
  Icons.sports_basketball,
  Icons.sports_soccer,
  Icons.directions_run,
  Icons.sports_tennis,
  Icons.pool,
];

class AthleteHome extends StatefulWidget {
  const AthleteHome({super.key, this.profile});
  final AthleteProfile? profile;
  @override
  State<AthleteHome> createState() => _AthleteHomeState();
}

class _AthleteHomeState extends State<AthleteHome> {
  int page = 0, sport = 0, completed = 0, sessionGoal = 3;
  int? energy;
  final List<String> sessionLog = [];
  final Set<String> finishedRoutines = {};

  Future<void> checkIn() async {
    final value = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('How’s your energy?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your own check-in, not a medical or recovery score.'),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                5,
                (i) => ActionChip(
                  label: Text('${i + 1}'),
                  onPressed: () => Navigator.pop(c, i + 1),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '1 = Low energy · 5 = High energy',
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
    if (value != null && mounted) setState(() => energy = value);
  }

  Future<void> editGoal() async {
    final value = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: const Text('Session goal for this visit'),
        children: List.generate(
          5,
          (i) => SimpleDialogOption(
            onPressed: () => Navigator.pop(c, i + 1),
            child: Text('${i + 1} ${i == 0 ? 'session' : 'sessions'}'),
          ),
        ),
      ),
    );
    if (value != null && mounted) setState(() => sessionGoal = value);
  }

  List<String> get mySports {
    final selected = normalizeSports(widget.profile?.sports ?? sports);
    return selected.isEmpty ? sports : selected;
  }

  String get activeSport => mySports[sport];
  SportPlan get plan => planFor(activeSport);
  final Set<int> checks = {};
  final List<String> auditHistory = [];
  final venue = TextEditingController();
  @override
  void dispose() {
    venue.dispose();
    super.dispose();
  }

  void session(String title, String type) async {
    final selectedSport = activeSport;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SessionPage(title: title, type: type, sport: activeSport),
      ),
    );
    if (result == true && mounted) {
      setState(() {
        completed++;
        sessionLog.insert(0, '$selectedSport · $type');
        finishedRoutines.add('$selectedSport/$type');
      });
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth > 850;
      final content = SafeArea(
        child: SingleChildScrollView(
          key: ValueKey(page),
          padding: EdgeInsets.all(wide ? 36 : 22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!wide) ...[
                    const Row(
                      children: [
                        AthleteLogo(width: 46, compact: true, onDark: true),
                        SizedBox(width: 8),
                        Text(
                          'ATHLETEIQ',
                          style: TextStyle(
                            color: navy,
                            letterSpacing: 2.8,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Spacer(),
                        Icon(Icons.bolt, color: cyan, size: 18),
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],
                  header(),
                  const SizedBox(height: 30),
                  if (page == 0)
                    ...dashboard(wide)
                  else if (page == 1)
                    ...protocols()
                  else if (page == 2)
                    ...recovery()
                  else
                    ...audit(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      );
      return Scaffold(
        body: Row(
          children: [
            if (wide) sidebar(),
            Expanded(child: content),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: page,
                onDestinationSelected: (v) => setState(() => page = v),
                indicatorColor: blue.withValues(alpha: .12),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_rounded),
                    label: 'Overview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.fitness_center),
                    label: 'Protocols',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_border),
                    label: 'Recovery',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.verified_user_outlined),
                    label: 'Venue audit',
                  ),
                ],
              ),
      );
    },
  );
  Widget sidebar() => Material(
    color: sand,
    child: Container(
      width: 230,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: brand(light: true)),
          const SizedBox(height: 55),
          const Text(
            'YOUR WORKSPACE',
            style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2),
          ),
          const SizedBox(height: 20),
          ...List.generate(
            4,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                selected: page == i,
                selectedTileColor: blue,
                textColor: muted,
                iconColor: muted,
                selectedColor: ivory,
                leading: Icon(
                  [
                    Icons.grid_view_rounded,
                    Icons.fitness_center,
                    Icons.favorite_border,
                    Icons.verified_user_outlined,
                  ][i],
                  size: 20,
                ),
                title: Text(
                  ['Overview', 'Protocols', 'Recovery', 'Venue audit'][i],
                  style: const TextStyle(fontSize: 13),
                ),
                onTap: () => setState(() => page = i),
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.bolt, color: cyan),
                SizedBox(height: 12),
                Text(
                  'A little better.\nEvery single day.',
                  style: TextStyle(
                    color: navy,
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Built for your long game.',
                  style: TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'ATHLETEIQ  /  CAPSTONE EDITION',
            style: TextStyle(color: muted, fontSize: 8, letterSpacing: 1),
          ),
        ],
      ),
    ),
  );
  Widget brand({bool light = false}) => AthleteLogo(width: 186, onDark: light);
  Widget header() => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.profile == null
                  ? 'ATHLETE INTELLIGENCE / TODAY'
                  : 'WELCOME, ${widget.profile!.name.toUpperCase()}',
              style: TextStyle(
                color: muted,
                letterSpacing: 1.6,
                fontSize: MediaQuery.sizeOf(context).width < 450 ? 9 : 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              [
                'Your daily overview.',
                'Move with purpose.',
                'Recover. Rebuild. Return.',
                'A safer place to play.',
              ][page],
              style: const TextStyle(
                fontSize: 27,
                letterSpacing: -1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      const Row(
        children: [
          CircleAvatar(
            backgroundColor: Color(0xFF25343F),
            child: Icon(Icons.person_outline, color: blue),
          ),
          SizedBox(width: 8),
          Text(
            'Athlete',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ],
  );
  List<Widget> dashboard(bool wide) => [
    PerformanceOverview(
      completed: completed,
      goal: sessionGoal,
      minutes: plan.warmup.fold<int>(0, (n, m) => n + m.seconds) ~/ 60,
      energy: energy,
      onCheckIn: checkIn,
      onGoal: editGoal,
    ),
    const SizedBox(height: 22),
    LayoutBuilder(
      builder: (_, c) {
        final hero = TrainingHero(
          sport: activeSport,
          duration: plan.duration('Warm-up'),
          focus: plan.focus,
          icon: plan.icon,
          onStart: () => session('$activeSport warm-up', 'Warm-up'),
        );
        return c.maxWidth > 720
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: hero),
                  const SizedBox(width: 20),
                  Expanded(flex: 5, child: dailyPlan()),
                ],
              )
            : Column(children: [hero, const SizedBox(height: 18), dailyPlan()]);
      },
    ),
    const SizedBox(height: 30),
    section('Find your sport', 'BUILT AROUND YOU'),
    const SizedBox(height: 16),
    sportPicker(),
    const SizedBox(height: 28),
    Row(
      children: [
        Expanded(
          child: section('Your training essentials', 'THE COMPLETE ROUTINE'),
        ),
        TextButton(
          onPressed: () => setState(() => page = 1),
          child: const Text('View all →', style: TextStyle(fontSize: 12)),
        ),
      ],
    ),
    const SizedBox(height: 15),
    LayoutBuilder(
      builder: (_, c) {
        final cards = [
          protocolCard(
            '01',
            'Prepare to perform',
            '$activeSport warm-up',
            plan.duration('Warm-up'),
            Icons.wb_sunny_outlined,
            blue,
            'Warm-up',
          ),
          protocolCard(
            '02',
            'Finish feeling better',
            '$activeSport cool-down',
            plan.duration('Cool-down'),
            Icons.air,
            const Color(0xFFC9F76B),
            'Cool-down',
          ),
          protocolCard(
            '03',
            'Come back stronger',
            'Recovery library',
            'Explore',
            Icons.favorite_outline,
            const Color(0xFFAA9BFF),
            'Recovery',
          ),
        ];
        return c.maxWidth > 650
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: cards
                    .map(
                      (c) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: c,
                        ),
                      ),
                    )
                    .toList(),
              )
            : Column(
                children: cards
                    .map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: c,
                      ),
                    )
                    .toList(),
              );
      },
    ),
    const SizedBox(height: 24),
    reviewNotice(),
  ];
  Widget dailyPlan() => box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'YOUR GAME PLAN',
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            Icon(plan.icon, color: cyan, size: 19),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          activeSport,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: 17),
        ...['Warm-up', 'Cool-down'].map((type) {
          final done = finishedRoutines.contains('$activeSport/$type');
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: (type == 'Warm-up' ? blue : violet).withValues(
                  alpha: .12,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                done
                    ? Icons.check
                    : type == 'Warm-up'
                    ? Icons.bolt
                    : Icons.air,
                color: type == 'Warm-up' ? blue : violet,
                size: 20,
              ),
            ),
            title: Text(
              type,
              style: const TextStyle(
                color: navy,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${plan.duration(type)} · ${done ? 'Completed this visit' : 'Ready when you are'}',
              style: const TextStyle(color: muted, fontSize: 11),
            ),
            trailing: const Icon(Icons.arrow_forward, size: 18, color: muted),
            onTap: () => session('$activeSport $type', type),
          );
        }),
        const SizedBox(height: 14),
        const Divider(height: 1),
        const SizedBox(height: 15),
        Row(
          children: [
            const Icon(Icons.history, size: 15, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sessionLog.isEmpty
                    ? 'Your first session starts a new baseline.'
                    : 'Latest: ${sessionLog.first}',
                style: const TextStyle(color: muted, fontSize: 11, height: 1.5),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  Widget section(String title, String eyebrow) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: const TextStyle(
          color: muted,
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.6,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          letterSpacing: -.6,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
  Widget sportPicker() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: List.generate(
        mySports.length,
        (i) => Padding(
          padding: const EdgeInsets.only(right: 10),
          child: ChoiceChip(
            showCheckmark: false,
            avatar: Icon(
              planFor(mySports[i]).icon,
              size: 18,
              color: sport == i ? ivory : muted,
            ),
            label: Text(mySports[i]),
            selected: sport == i,
            selectedColor: cyan,
            backgroundColor: paper,
            side: BorderSide(color: sport == i ? cyan : warmBorder),
            labelStyle: TextStyle(
              color: sport == i ? ivory : navy,
              fontSize: 12,
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (_) => setState(() => sport = i),
          ),
        ),
      ),
    ),
  );
  Widget box(Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: paper,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF2B3339)),
    ),
    child: Material(color: Colors.transparent, child: child),
  );
  Widget protocolCard(
    String n,
    String title,
    String subtitle,
    String time,
    IconData icon,
    Color color,
    String type,
  ) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () {
      if (type == 'Recovery') {
        setState(() => page = 2);
      } else {
        session(subtitle, type);
      }
    },
    child: box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 25),
              ),
              const Spacer(),
              Text(
                n,
                style: const TextStyle(
                  color: Color(0xFF434D55),
                  fontSize: 26,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ],
          ),
          const SizedBox(height: 23),
          Text(
            subtitle.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 9,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(Icons.schedule, size: 13, color: muted),
              const SizedBox(width: 5),
              Text(time, style: const TextStyle(color: muted, fontSize: 11)),
              const Spacer(),
              Icon(Icons.arrow_forward, size: 18, color: color),
            ],
          ),
        ],
      ),
    ),
  );
  List<Widget> protocols() => [
    section('Choose your discipline', 'PROTOCOL LIBRARY'),
    const SizedBox(height: 18),
    sportPicker(),
    const SizedBox(height: 25),
    Text(
      '$activeSport • session plan',
      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 10),
    Text(
      '${plan.focus}${plan.general ? ' • General routine; sport-specific plan not yet available.' : ''}',
      style: TextStyle(color: muted),
    ),
    const SizedBox(height: 24),
    protocolCard(
      '01',
      'Prepare to perform',
      '$activeSport warm-up',
      plan.duration('Warm-up'),
      plan.icon,
      blue,
      'Warm-up',
    ),
    const SizedBox(height: 14),
    protocolCard(
      '02',
      'Reset after practice',
      '$activeSport cool-down',
      plan.duration('Cool-down'),
      Icons.air,
      const Color(0xFFC9F76B),
      'Cool-down',
    ),
    const SizedBox(height: 20),
    section('Inside your routine', 'SELECTED SPORT • $activeSport'),
    const SizedBox(height: 12),
    box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Warm-up', style: TextStyle(fontWeight: FontWeight.bold)),
          ...plan.warmup.map(
            (m) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.name, style: const TextStyle(fontSize: 13)),
              subtitle: Text(
                m.cue,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              trailing: Text('${m.seconds ~/ 60} min'),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Cool-down',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...plan.cooldown.map(
            (m) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(m.name, style: const TextStyle(fontSize: 13)),
              subtitle: Text(
                m.cue,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              trailing: Text('${m.seconds ~/ 60} min'),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 24),
    reviewNotice(),
  ];
  List<Widget> recovery() => [
    section('Recovery for $activeSport', 'RECOVERY LIBRARY'),
    const SizedBox(height: 16),
    sportPicker(),
    const SizedBox(height: 16),
    Text(
      plan.focus,
      style: const TextStyle(color: blue, fontWeight: FontWeight.w600),
    ),
    const SizedBox(height: 16),
    const Text(
      'Educational movement previews. A physiotherapist should select and adapt exercises for your injury.',
      style: TextStyle(color: muted, height: 1.6),
    ),
    const SizedBox(height: 22),
    ...[
      ('Ankle & foot', 'Ankle mobility', Icons.directions_walk),
      ('Knee', 'Supported knee mobility', Icons.accessibility_new),
      ('Shoulder', 'Gentle shoulder mobility', Icons.sports_tennis),
      ('Lower back', 'Breathing & body awareness', Icons.self_improvement),
    ].map(
      (r) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: box(
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: blue.withValues(alpha: .08),
              child: Icon(r.$3, color: blue),
            ),
            title: Text(
              r.$1,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              r.$2,
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            trailing: const Icon(Icons.arrow_forward, size: 20),
            onTap: () => showDialog<void>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(r.$1),
                content: Text(
                  '${r.$2} is a placeholder for a clinician-authored rehabilitation plan. No injury treatment is prescribed in this prototype. Consult your physiotherapist before starting rehabilitation.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Understood'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 10),
    reviewNotice(),
  ];
  List<Widget> audit() => [
    section('Sports location checklist', 'VENUE SAFETY'),
    const SizedBox(height: 14),
    const Text(
      'Record a preliminary inspection. This checklist is not a safety certification.',
      style: TextStyle(color: muted, height: 1.6),
    ),
    const SizedBox(height: 20),
    box(
      Column(
        children: [
          TextField(
            controller: venue,
            decoration: const InputDecoration(
              labelText: 'Venue name',
              hintText: 'e.g. School basketball court',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          ...List.generate(
            6,
            (i) => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                [
                  'Playing surface is clear and dry',
                  'Equipment is secure and maintained',
                  'Lighting and ventilation are adequate',
                  'First-aid kit and emergency contacts available',
                  'Safe access and clear emergency exits',
                  'Drinking water and rest area available',
                ][i],
                style: const TextStyle(fontSize: 13),
              ),
              value: checks.contains(i),
              onChanged: (v) => setState(() {
                if (v == true) {
                  checks.add(i);
                } else {
                  checks.remove(i);
                }
              }),
            ),
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: checks.length / 6,
            color: blue,
            backgroundColor: const Color(0xFF2B3339),
          ),
          const SizedBox(height: 15),
          Text(
            '${checks.length} of 6 items checked',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              if (venue.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Enter a venue name to save your inspection.',
                    ),
                  ),
                );
                return;
              }
              setState(() {
                auditHistory.insert(
                  0,
                  '${venue.text.trim()} • ${checks.length}/6 checked',
                );
                checks.clear();
                venue.clear();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Inspection saved for this session.'),
                ),
              );
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save inspection'),
          ),
        ],
      ),
    ),
    const SizedBox(height: 25),
    if (auditHistory.isNotEmpty) ...[
      section('Recent inspections', 'THIS SESSION'),
      const SizedBox(height: 12),
      ...auditHistory.map(
        (e) => ListTile(
          leading: const Icon(Icons.fact_check_outlined, color: blue),
          title: Text(e),
          subtitle: const Text('Preliminary • requires professional review'),
        ),
      ),
    ],
    const SizedBox(height: 20),
    reviewNotice(),
  ];
  Widget reviewNotice() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFF1B2821),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.verified_user_outlined, color: blue, size: 22),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Built with care. Ready for review.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 5),
              Text(
                'Capstone prototype • Clinical review pending. Approval from three Philippine physicians and research references will be added after verification.',
                style: TextStyle(color: muted, fontSize: 11, height: 1.6),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SessionPage extends StatefulWidget {
  final String title, type, sport;
  const SessionPage({
    super.key,
    required this.title,
    required this.type,
    this.sport = 'Basketball',
  });
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  Timer? timer;
  late int remaining;
  int step = 0;
  bool running = false, mirror = false;
  SportPlan get plan => planFor(widget.sport);
  List<Movement> get moves => plan.routine(widget.type);
  @override
  void initState() {
    super.initState();
    remaining = moves.first.seconds;
  }

  void toggle() {
    if (running) {
      timer?.cancel();
      setState(() => running = false);
    } else {
      setState(() => running = true);
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (remaining > 1) {
          setState(() => remaining--);
        } else if (step < moves.length - 1) {
          setState(() {
            step++;
            remaining = moves[step].seconds;
          });
        } else {
          timer?.cancel();
          setState(() {
            running = false;
            remaining = 0;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ivory,
    appBar: AppBar(
      backgroundColor: ivory,
      foregroundColor: navy,
      title: Text(widget.type, style: const TextStyle(fontSize: 16)),
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              children: [
                const Text(
                  'GUIDED MOVEMENT • PREVIEW',
                  style: TextStyle(color: cyan, fontSize: 10, letterSpacing: 2),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: List.generate(
                    moves.length,
                    (i) => Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: i <= step ? cyan : warmBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TrainingCamera(mirror: mirror, fallbackIcon: plan.icon),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Mirror display',
                    style: TextStyle(color: navy, fontSize: 13),
                  ),
                  subtitle: const Text(
                    'Flip your camera preview',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                  value: mirror,
                  onChanged: (v) => setState(() => mirror = v),
                ),
                const SizedBox(height: 15),
                Text(
                  'STEP ${step + 1} / ${moves.length}',
                  style: const TextStyle(
                    color: cyan,
                    fontSize: 11,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  moves[step].name,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 23,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  moves[step].cue,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: muted, height: 1.6),
                ),
                const SizedBox(height: 15),
                MetricRing(
                  progress: remaining / moves[step].seconds,
                  color: cyan,
                  value:
                      '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                  unit: 'REMAINING',
                  size: 180,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: remaining == 0 && step == moves.length - 1
                          ? null
                          : toggle,
                      icon: Icon(running ? Icons.pause : Icons.play_arrow),
                      label: Text(running ? 'Pause' : 'Start'),
                      style: FilledButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: ivory,
                      ),
                    ),
                    const SizedBox(width: 14),
                    OutlinedButton(
                      onPressed: step < moves.length - 1
                          ? () => setState(() {
                              step++;
                              remaining = moves[step].seconds;
                            })
                          : null,
                      child: const Text('Next', style: TextStyle(color: cyan)),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                if (step == moves.length - 1 && remaining == 0)
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Complete session'),
                  ),
                const SizedBox(height: 15),
                Text(
                  'Educational ${plan.general ? 'general movement routine for custom sports' : 'sport-focused routine'} • Clinical review pending. Not injury rehabilitation. Move comfortably and stop if you feel pain or dizziness.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 11, height: 1.7),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
