import 'package:flutter/material.dart';

import 'engage_pages.dart';
import 'exercises.dart';
import 'store.dart';
import 'tabs.dart';
import 'theme.dart';

class RehabApp extends StatefulWidget {
  const RehabApp({super.key});
  @override
  State<RehabApp> createState() => _RehabAppState();
}

class _RehabAppState extends State<RehabApp> {
  final store = RehabStore();

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RehabScope(
    store: store,
    child: MaterialApp(
      title: 'AthleteIQ — AI Rehab Coach',
      debugShowCheckedModeBanner: false,
      theme: rehabTheme(),
      home: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!store.loaded) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: kLime)));
          }
          return store.onboarded ? const Shell() : const Onboarding();
        },
      ),
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  RehabStore? _store;
  bool _showingBadges = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = RehabScope.of(context);
    if (!identical(s, _store)) {
      _store?.removeListener(_celebrate);
      _store = s..addListener(_celebrate);
    }
  }

  @override
  void dispose() {
    _store?.removeListener(_celebrate);
    super.dispose();
  }

  /// Pops up a message when a session unlocks a badge.
  void _celebrate() {
    final s = _store;
    if (s == null || s.pendingBadges.isEmpty || _showingBadges) return;
    final ids = List<String>.of(s.pendingBadges);
    s.pendingBadges = [];
    _showingBadges = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await showNewBadges(context, ids);
      _showingBadges = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(onGoTab: (i) => setState(() => tab = i)),
      const SessionTab(),
      const LibraryTab(),
      const ProgressTab(),
      const ProfileTab(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.playlist_add_check_outlined), selectedIcon: Icon(Icons.playlist_add_check), label: 'Session'),
          NavigationDestination(icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'Exercises'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ onboarding

/// First-run sign-up, and (with [edit]) the page where saved choices can be
/// changed later. In edit mode it is pre-filled and keeps history and plan.
class Onboarding extends StatefulWidget {
  final bool edit;
  const Onboarding({super.key, this.edit = false});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final name = TextEditingController();
  BodyArea area = BodyArea.knee;
  int pain = 2;
  bool agreed = false;
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.edit && !_filled) {
      _filled = true;
      final st = RehabScope.of(context);
      name.text = st.name;
      area = st.area ?? BodyArea.knee;
      pain = st.painLevel;
    }
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.edit ? AppBar(title: const Text('Edit my setup')) : null,
    body: SafeArea(
      child: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            if (!widget.edit) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: kLime, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.accessibility_new, color: kBg),
                ),
                const SizedBox(width: 12),
                const Text('AthleteIQ', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 26),
            const Text(
              'Your AI rehab coach.',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1.1),
            ),
            const SizedBox(height: 10),
            const Text(
              'Prop your phone up and exercise. Machine learning tracks your body in real time and tells you when your angles and posture are right — or wrong.',
              style: TextStyle(color: kMuted, height: 1.5, fontSize: 15),
            ),
            const SizedBox(height: 22),
            const Row(
              children: [
                Expanded(child: _Pill(Icons.track_changes, 'Live joint tracking')),
                SizedBox(width: 8),
                Expanded(child: _Pill(Icons.repeat, 'Auto rep counting')),
                SizedBox(width: 8),
                Expanded(child: _Pill(Icons.lock_outline, 'Private, on-device')),
              ],
            ),
            const SizedBox(height: 28),
            ],
            Text(
              widget.edit ? 'Change your details' : 'First, tell us about you',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            if (widget.edit) ...[
              const SizedBox(height: 6),
              const Text(
                'Your history and progress are kept. Changing your rehab area rebuilds your exercise plan.',
                style: TextStyle(color: kMuted, fontSize: 13, height: 1.4),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Your first name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Area you are rehabilitating', style: TextStyle(color: kMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in BodyArea.values)
                  ChoiceChip(
                    label: Text(a.label),
                    avatar: Icon(areaIcon(a.label), size: 18),
                    selected: area == a,
                    onSelected: (_) => setState(() => area = a),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Current pain: $pain / 10', style: const TextStyle(color: kMuted)),
            Slider(
              value: pain.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              onChanged: (v) => setState(() => pain = v.round()),
            ),
            if (!widget.edit)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: agreed,
                onChanged: (v) => setState(() => agreed = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'I understand AthleteIQ is a training aid, not medical advice, and I will follow my clinician’s guidance.',
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: widget.edit
                  ? () {
                      RehabScope.of(context).updateSetup(
                        name: name.text,
                        area: area,
                        pain: pain,
                      );
                      Navigator.pop(context);
                    }
                  : agreed
                  ? () => RehabScope.of(context).completeOnboarding(
                      name.text.isEmpty ? 'Athlete' : name.text,
                      area,
                      pain,
                    )
                  : null,
              child: Text(widget.edit ? 'Save changes' : 'Build my plan'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: kCard,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: kLine),
    ),
    child: Column(
      children: [
        Icon(icon, color: kLime),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, height: 1.3)),
      ],
    ),
  );
}
