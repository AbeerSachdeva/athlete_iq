import 'package:flutter/material.dart';

/// Scalable recreation of the supplied ATHLETEIQ brand reference.
/// Kept as vector drawing so it remains sharp at mobile and desktop sizes.
class AthleteLogo extends StatelessWidget {
  final double width;
  final bool compact;
  final bool onDark;
  const AthleteLogo({
    super.key,
    this.width = 230,
    this.compact = false,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'ATHLETEIQ. Smart training. Injury-free.',
    image: true,
    child: ExcludeSemantics(
      child: Container(
        width: width,
        padding: EdgeInsets.all(width * .065),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(width * .09),
        ),
        child: compact
            ? AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _BrainRunnerPainter(onDark: onDark),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: width * .58,
                    height: width * .53,
                    child: CustomPaint(
                      painter: _BrainRunnerPainter(onDark: onDark),
                    ),
                  ),
                  SizedBox(height: width * .045),
                  FittedBox(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: onDark
                              ? const Color(0xFFF5F8FF)
                              : const Color(0xFF282828),
                          fontFamily: 'Helvetica',
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.8,
                        ),
                        children: [
                          TextSpan(text: 'ATHLETE'),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.top,
                            child: Text(
                              'IQ',
                              style: TextStyle(
                                color: onDark
                                    ? const Color(0xFFF5F8FF)
                                    : const Color(0xFF282828),
                                fontFamily: 'Helvetica',
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: width * .015),
                  FittedBox(
                    child: Text(
                      'Smart training. Injury-free.',
                      style: TextStyle(
                        color: onDark
                            ? const Color(0xFFB9CBE1)
                            : const Color(0xFF333333),
                        fontFamily: 'Helvetica',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    ),
  );
}

class _BrainRunnerPainter extends CustomPainter {
  final bool onDark;
  const _BrainRunnerPainter({this.onDark = false});
  Color get brainBlue => onDark ? const Color(0xFF5794FF) : royal;
  static const royal = Color(0xFF0646C9);
  static const aqua = Color(0xFF15C5DF);
  static const runnerRed = Color(0xFFE53935);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final scale = size.width / 232 < size.height / 212
        ? size.width / 232
        : size.height / 212;
    canvas.translate(
      (size.width - 232 * scale) / 2,
      (size.height - 212 * scale) / 2,
    );
    canvas.scale(scale);
    canvas.translate(6, 6);
    final stroke = Paint()
      ..color = brainBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.square;
    void line(List<Offset> points, {Color color = royal, double weight = 6}) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        stroke
          ..color = (color == royal ? brainBlue : color)
          ..strokeWidth = weight,
      );
    }

    // Angular brain silhouette and circuit branches.
    line(const [
      Offset(61, 147),
      Offset(48, 129),
      Offset(23, 129),
      Offset(8, 113),
      Offset(8, 80),
      Offset(29, 45),
      Offset(73, 20),
      Offset(126, 13),
      Offset(105, 38),
    ]);
    line(const [Offset(140, 16), Offset(176, 28), Offset(197, 47)]);
    line(const [
      Offset(207, 61),
      Offset(220, 95),
      Offset(220, 124),
      Offset(200, 143),
      Offset(200, 159),
      Offset(179, 178),
      Offset(151, 178),
      Offset(159, 199),
      Offset(147, 199),
      Offset(116, 162),
    ]);
    line(const [Offset(9, 82), Offset(38, 111)]);
    line(const [Offset(77, 21), Offset(65, 56), Offset(39, 84)]);
    line(const [Offset(55, 146), Offset(73, 120), Offset(108, 111)]);
    line(const [
      Offset(81, 157),
      Offset(90, 162),
      Offset(115, 162),
      Offset(158, 145),
      Offset(199, 145),
    ]);
    line(const [Offset(174, 94), Offset(184, 122), Offset(184, 145)]);
    // Runner: head, shoulders, arms, torso, and long diagonal stride.
    canvas.drawCircle(
      const Offset(162, 48),
      9,
      Paint()
        ..color = runnerRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    line(const [
      Offset(102, 61),
      Offset(124, 48),
      Offset(150, 61),
      Offset(176, 87),
      Offset(204, 55),
    ], color: runnerRed);
    line(const [
      Offset(150, 62),
      Offset(122, 96),
      Offset(101, 123),
      Offset(65, 172),
    ], color: runnerRed);
    line(const [
      Offset(128, 90),
      Offset(154, 115),
      Offset(118, 129),
      Offset(108, 144),
    ], color: runnerRed);
    line(const [
      Offset(119, 99),
      Offset(83, 142),
      Offset(48, 177),
    ], color: runnerRed);
    // Cyan motion arrows and circuit nodes.
    final motion = Paint()
      ..color = aqua
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(42, 110)
        ..cubicTo(62, 74, 83, 65, 121, 72),
      motion,
    );
    canvas.drawPath(
      Path()
        ..moveTo(119, 69)
        ..lineTo(127, 73)
        ..lineTo(117, 80)
        ..close(),
      Paint()..color = aqua,
    );
    canvas.drawPath(
      Path()
        ..moveTo(120, 145)
        ..cubicTo(148, 145, 171, 129, 179, 111),
      motion,
    );
    canvas.drawPath(
      Path()
        ..moveTo(172, 113)
        ..lineTo(183, 106)
        ..lineTo(183, 119)
        ..close(),
      Paint()..color = aqua,
    );
    for (final point in [
      const Offset(42, 110),
      const Offset(120, 145),
      const Offset(174, 94),
    ]) {
      canvas.drawCircle(point, 7, Paint()..color = aqua);
    }
    canvas.drawCircle(const Offset(39, 84), 7, Paint()..color = brainBlue);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrainRunnerPainter oldDelegate) =>
      oldDelegate.onDark != onDark;
}
