import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'main.dart';
import 'brand_logo.dart';

const lime = Color(0xFFC9F76B);
const violet = Color(0xFFAA9BFF);
const electric = Color(0xFF65B7FF);

class MetricRing extends StatelessWidget {
  final double progress, size;
  final Color color;
  final String value, unit;
  const MetricRing({
    super.key,
    required this.progress,
    required this.color,
    required this.value,
    this.unit = '',
    this.size = 108,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: const Duration(milliseconds: 700),
      builder: (_, v, child) =>
          CustomPaint(painter: _RingPainter(v, color), child: child),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: navy,
                fontSize: size * .29,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                unit,
                style: const TextStyle(
                  color: muted,
                  fontSize: 9,
                  letterSpacing: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter(this.progress, this.color);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(6, 6, s.width - 12, s.height - 12);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    c.drawArc(
      r,
      -math.pi / 2,
      2 * math.pi,
      false,
      p..color = const Color(0xFF30353B),
    );
    if (progress > 0) {
      c.drawArc(
        r,
        -math.pi / 2,
        progress * 2 * math.pi,
        false,
        p..color = color,
      );
    }
    for (var i = 0; i < 48; i++) {
      final a = i * math.pi / 24;
      final middle = Offset(s.width / 2, s.height / 2);
      final distance = s.width / 2 - 17;
      c.drawLine(
        middle + Offset(math.cos(a), math.sin(a)) * distance,
        middle + Offset(math.cos(a), math.sin(a)) * (distance - 2),
        Paint()
          ..color = const Color(0xFF4A5157)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}

class PerformanceOverview extends StatelessWidget {
  final int completed, goal, minutes;
  final int? energy;
  final VoidCallback onCheckIn, onGoal;
  const PerformanceOverview({
    super.key,
    required this.completed,
    required this.goal,
    required this.minutes,
    required this.energy,
    required this.onCheckIn,
    required this.onGoal,
  });
  Widget metric(
    String title,
    String note,
    Color color,
    String value,
    String unit,
    double progress, {
    VoidCallback? onTap,
  }) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 5),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (_, c) => MetricRing(
                progress: progress,
                color: color,
                value: value,
                unit: unit,
                size: math.min(116, c.maxWidth),
              ),
            ),
            const SizedBox(height: 13),
            Text(
              note,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: paper,
      border: Border.all(color: warmBorder),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
          child: Row(
            children: [
              const Icon(Icons.insights_outlined, color: muted, size: 17),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'YOUR PERFORMANCE',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: lime.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'THIS VISIT',
                  style: TextStyle(
                    color: lime,
                    fontSize: 8,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            metric(
              'MOVEMENT',
              'Tap to set your goal',
              electric,
              '$completed',
              'OF $goal SESSIONS',
              completed / goal,
              onTap: onGoal,
            ),
            metric(
              'ENERGY',
              energy == null
                  ? 'Tap to check in'
                  : 'Self-reported · tap to edit',
              lime,
              energy == null ? '—' : '$energy',
              'OUT OF 5',
              (energy ?? 0) / 5,
              onTap: onCheckIn,
            ),
            metric(
              'PREPARATION',
              'Your selected warm-up',
              violet,
              '$minutes',
              'PLANNED MIN',
              1,
            ),
          ],
        ),
        const Divider(height: 1),
        const Padding(
          padding: EdgeInsets.all(15),
          child: Row(
            children: [
              Icon(Icons.sensors_off, size: 13, color: muted),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your activity, not wearable data. Build your baseline one session at a time.',
                  style: TextStyle(color: muted, fontSize: 10, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class TrainingHero extends StatelessWidget {
  final String sport, duration, focus;
  final IconData icon;
  final VoidCallback onStart;
  const TrainingHero({
    super.key,
    required this.sport,
    required this.duration,
    required this.focus,
    required this.icon,
    required this.onStart,
  });
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        colors: [Color(0xFF20332D), Color(0xFF171F24)],
      ),
      border: Border.all(color: const Color(0xFF34483F)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -28,
          top: -40,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size(330, 330),
              painter: _OrbitPainter(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(27),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: lime,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'YOUR NEXT MOVE',
                    style: TextStyle(
                      color: lime,
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Train smarter.\nPlay stronger.',
                style: TextStyle(
                  color: navy,
                  fontSize: 39,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.8,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(icon, size: 18, color: lime),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$sport  /  $duration',
                      style: const TextStyle(
                        color: navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                focus,
                style: const TextStyle(
                  color: Color(0xFFAFBDB5),
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: lime,
                    foregroundColor: const Color(0xFF142017),
                    padding: const EdgeInsets.symmetric(vertical: 19),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 20),
                      SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Start today’s session',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(width: 10),
                      Icon(Icons.arrow_forward, size: 17),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = lime.withValues(alpha: .08);
    for (var i = 0; i < 9; i++) {
      canvas.drawCircle(Offset(s.width * .7, s.height * .45), 45 + i * 18, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PerformanceWelcome extends StatelessWidget {
  final VoidCallback onSignup, onSignIn;
  const PerformanceWelcome({
    super.key,
    required this.onSignup,
    required this.onSignIn,
  });
  Widget visual() => Container(
    height: 300,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const RadialGradient(
        colors: [Color(0xFF25372D), Color(0xFF12191C)],
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: warmBorder),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: CustomPaint(painter: _OrbitPainter())),
        const AthleteLogo(width: 190, onDark: true),
        const Positioned(
          top: 18,
          left: 18,
          child: Text(
            'ATHLETE INTELLIGENCE',
            style: TextStyle(color: muted, fontSize: 9, letterSpacing: 2),
          ),
        ),
        Positioned(
          bottom: 18,
          right: 18,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'BUILT FOR YOUR LONG GAME',
                style: TextStyle(color: lime, fontSize: 8, letterSpacing: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget copy() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'LESS GUESSWORK. MORE GAME.',
        style: TextStyle(
          color: lime,
          letterSpacing: 2,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 19),
      const Text(
        'Your potential.\nIn motion.',
        style: TextStyle(
          color: navy,
          fontSize: 56,
          fontWeight: FontWeight.w800,
          height: 1.02,
          letterSpacing: -2.8,
        ),
      ),
      const SizedBox(height: 20),
      const Text(
        'The preparation behind every performance. Training, recovery, and smarter movement. All built around your sport.',
        style: TextStyle(color: muted, fontSize: 14, height: 1.8),
      ),
      const SizedBox(height: 26),
      const Wrap(
        spacing: 18,
        runSpacing: 12,
        children: [
          _Feature('SPORT-SPECIFIC', Icons.sports),
          _Feature('CAMERA MIRROR', Icons.videocam_outlined),
          _Feature('GUIDED ROUTINES', Icons.bolt),
        ],
      ),
      const SizedBox(height: 34),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onSignup,
          style: FilledButton.styleFrom(
            backgroundColor: lime,
            foregroundColor: const Color(0xFF142017),
            padding: const EdgeInsets.all(21),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Create account  →',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: onSignIn,
          style: OutlinedButton.styleFrom(
            foregroundColor: navy,
            side: const BorderSide(color: warmBorder),
            padding: const EdgeInsets.all(20),
          ),
          child: const Text('Sign in'),
        ),
      ),
      const SizedBox(height: 18),
      const Text(
        'CAPSTONE PREVIEW  /  SESSION-ONLY ACCOUNTS',
        style: TextStyle(color: muted, fontSize: 9, letterSpacing: 1.2),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bolt, color: lime, size: 20),
                    SizedBox(width: 6),
                    Text(
                      'ATHLETEIQ',
                      style: TextStyle(
                        color: navy,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        fontSize: 14,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'PREPARE. PERFORM. REPEAT.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 8,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 44),
                LayoutBuilder(
                  builder: (_, c) => c.maxWidth > 740
                      ? Row(
                          children: [
                            Expanded(child: copy()),
                            const SizedBox(width: 70),
                            Expanded(child: visual()),
                          ],
                        )
                      : Column(
                          children: [
                            visual(),
                            const SizedBox(height: 32),
                            copy(),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Feature extends StatelessWidget {
  final String label;
  final IconData icon;
  const _Feature(this.label, this.icon);
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: lime, size: 13),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(color: muted, fontSize: 8, letterSpacing: .7),
      ),
    ],
  );
}
