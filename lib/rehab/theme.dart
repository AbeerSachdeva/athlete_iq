import 'package:flutter/material.dart';

const kBg = Color(0xFF0C1013);
const kCard = Color(0xFF171C21);
const kCard2 = Color(0xFF1E252B);
const kLine = Color(0xFF2B3339);
const kText = Color(0xFFF0F3F0);
const kMuted = Color(0xFF9BA4AA);
const kBlue = Color(0xFF65B7FF);
const kLime = Color(0xFFC9F76B);
const kWarn = Color(0xFFFFB454);
const kBad = Color(0xFFFF6B6B);

ThemeData rehabTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kBg,
  colorScheme: ColorScheme.fromSeed(
    seedColor: kBlue,
    brightness: Brightness.dark,
  ).copyWith(primary: kLime, onPrimary: kBg, secondary: kBlue, surface: kCard),
  cardTheme: CardThemeData(
    color: kCard,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: kLine),
    ),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: kBg,
    foregroundColor: kText,
    elevation: 0,
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: kCard,
    indicatorColor: kLime.withValues(alpha: .18),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: kLime,
      foregroundColor: kBg,
      minimumSize: const Size(48, 52),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: kText,
      minimumSize: const Size(48, 52),
      side: const BorderSide(color: kLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  sliderTheme: const SliderThemeData(activeTrackColor: kLime, thumbColor: kLime),
);

/// Centres content and caps its width so the app also looks right on desktop.
class PageBody extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const PageBody({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32)});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: SingleChildScrollView(padding: padding, child: child),
    ),
  );
}

class Chip2 extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Chip2(this.text, {super.key, this.color = kMuted, this.icon});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
        Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    ),
  );
}

IconData areaIcon(String area) => switch (area) {
  'Knee' => Icons.directions_walk,
  'Hip' => Icons.accessibility_new,
  'Shoulder' => Icons.sports_gymnastics,
  'Ankle & foot' => Icons.snowshoeing,
  'Lower back' => Icons.airline_seat_recline_normal,
  'Neck' => Icons.face_retouching_natural,
  'Core & breathing' => Icons.self_improvement,
  'Balance' => Icons.balance,
  'Wrist & hand' => Icons.back_hand_outlined,
  _ => Icons.fitness_center,
};
