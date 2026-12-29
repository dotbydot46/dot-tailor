import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'localisation.dart';

class LoginLanguageMenu extends StatelessWidget {
  const LoginLanguageMenu({super.key});
  @override
  Widget build(BuildContext context) {
    final lang = LanguageScope.of(context);
    final colors = Theme.of(context).colorScheme;
    return PopupMenuButton<String>(
        key: const ValueKey('login-language-menu'),
        tooltip: tr(context, 'Language'),
        position: PopupMenuPosition.under,
        onSelected: setLanguage,
        itemBuilder: (_) => [
              for (final entry
                  in const {'ps': 'پښتو', 'fa': 'دری', 'en': 'English'}.entries)
                CheckedPopupMenuItem<String>(
                    key: ValueKey('login-language-${entry.key}'),
                    value: entry.key,
                    checked: lang == entry.key,
                    child: Text(entry.value,
                        textDirection: entry.key == 'en'
                            ? TextDirection.ltr
                            : TextDirection.rtl)),
            ],
        child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
                color: colors.primaryContainer.withAlpha(100),
                borderRadius: BorderRadius.circular(18)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.language_rounded, color: colors.primary, size: 20),
              const SizedBox(width: 5),
              Text(lang.toUpperCase(),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.primary, fontWeight: FontWeight.bold)),
              Icon(Icons.keyboard_arrow_down_rounded,
                  color: colors.primary, size: 18)
            ])));
  }
}

class LoginVisual extends StatelessWidget {
  final double height;
  const LoginVisual({super.key, required this.height});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          height: height,
          child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 820),
                  curve: Curves.easeOutCubic,
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (_, v, __) => CustomPaint(painter: _Atelier(v))))));
}

// The folded garment and the cotton reel use separate planes and cast shadows.
class _Atelier extends CustomPainter {
  final double t;
  _Atelier(this.t);
  @override
  void paint(Canvas c, Size size) {
    final scale = math.min(size.width / 320, size.height / 172);
    c.translate(
        (size.width - 320 * scale) / 2, (size.height - 172 * scale) / 2);
    c.scale(scale);
    Paint tone(int color) => Paint()..color = Color(color);
    Paint satin(Rect rect, List<int> colors, {bool across = false}) => Paint()
      ..shader = LinearGradient(
              begin: across ? Alignment.centerLeft : Alignment.topLeft,
              end: across ? Alignment.centerRight : Alignment.bottomRight,
              colors: colors.map(Color.new).toList())
          .createShader(rect);
    Path poly(List<Offset> points) => Path()..addPolygon(points, true);
    void shadow(Rect r) => c.drawOval(
        r,
        tone(0x42052c31)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    const glow = Rect.fromLTWH(4, 0, 312, 172);
    c.drawOval(
        glow,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0x5028b99e), Color(0x0028b99e)])
              .createShader(glow));
    shadow(const Rect.fromLTWH(75, 121, 172, 29));
    c.save();
    c.translate(155, 89 - 14 * (1 - t));
    c.rotate(-.21 - .10 * (1 - t));
    c.scale(1, .84);
    const body = Rect.fromLTWH(-65, -73, 130, 146);
    for (int i = 11; i >= 0; i--) {
      c.drawRRect(
          RRect.fromRectAndRadius(body.shift(Offset(-i * .4, i.toDouble())),
              const Radius.circular(14)),
          i == 0
              ? satin(body, [0xff46c4ad, 0xff128b82, 0xff075059])
              : tone(i == 6 ? 0xff022b36 : 0xff05464b));
    }
    final seams = tone(0x6093f2d9)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (final x in [-53.0, 53.0]) {
      c.drawLine(Offset(x, -61), Offset(x, 61), seams);
    }
    c.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-9, -54, 18, 126), const Radius.circular(2)),
        satin(body, [0xff31ac9e, 0xff005059]));
    for (final y in [-17.0, 11.0, 39.0, 65.0]) {
      c.drawCircle(Offset(1, y + 2), 4, tone(0x69052c31));
      c.drawCircle(
          Offset(0, y),
          3.6,
          satin(Rect.fromCircle(center: Offset(0, y), radius: 4),
              [0xffffffff, 0xffffd08a, 0xffc37b2b]));
    }
    final pocket = poly(const [
      Offset(21, -14),
      Offset(48, -14),
      Offset(48, 15),
      Offset(35, 21),
      Offset(21, 15)
    ]);
    c.drawPath(pocket, tone(0x40083943));
    c.drawPath(pocket, seams);
    c.drawLine(const Offset(21, -9), const Offset(48, -9), seams);
    c.drawOval(const Rect.fromLTWH(-36, -85, 72, 44), tone(0xff07454d));
    c.drawOval(const Rect.fromLTWH(-31, -79, 62, 36), tone(0xff032e39));
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.scale(sign, 1);
      final collar = Path()
        ..moveTo(0, -44)
        ..quadraticBezierTo(32, -52, 34, -75)
        ..lineTo(46, -51)
        ..lineTo(26, -20)
        ..close();
      c.drawShadow(collar, const Color(0xff002f33), 6, false);
      c.drawPath(collar,
          satin(collar.getBounds(), [0xff89edce, 0xff35ae9e, 0xff0a6767]));
      c.drawPath(collar, seams);
      c.restore();
    }
    c.restore();
    // Gold thread winds around a dark wooden spool.
    shadow(const Rect.fromLTWH(211, 134, 57, 14));
    c.save();
    c.translate(239, 135 - 8 * (1 - t));
    c.rotate(.14);
    const roll = Rect.fromLTWH(-19, -54, 38, 53);
    c.drawOval(const Rect.fromLTWH(-23, -9, 46, 18), tone(0xff754019));
    c.drawOval(const Rect.fromLTWH(-23, -13, 46, 18), tone(0xffd98e42));
    c.drawRRect(
        RRect.fromRectAndRadius(roll, const Radius.circular(5)),
        satin(
            roll, [0xffa85515, 0xffffba46, 0xffffea9b, 0xffffba46, 0xffb66512],
            across: true));
    for (int j = 0; j < 22; j++) {
      c.drawArc(
          Rect.fromLTWH(-19, -60 + j * 2.2, 38, 14),
          0,
          math.pi,
          false,
          tone(0x55a75b14)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .85);
    }
    c.drawOval(const Rect.fromLTWH(-23, -64, 46, 18), tone(0xffac632b));
    c.drawOval(const Rect.fromLTWH(-23, -67, 46, 18), tone(0xffffdf9a));
    c.drawOval(const Rect.fromLTWH(-8, -61, 16, 7), tone(0xff713b18));
    c.restore();
    final thread = Path()
      ..moveTo(253, 129)
      ..cubicTo(289, 156, 308, 99, 277, 120)
      ..cubicTo(249, 139, 273, 163, 192, 152);
    final metric = thread.computeMetrics().first;
    c.drawPath(
        metric.extractPath(0, metric.length * t),
        tone(0xffe49d37)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Atelier old) => old.t != t;
}
