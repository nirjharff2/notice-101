import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/core/theme/app_theme.dart';

class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = NoticeTokens.of(context);
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        decoration: BoxDecoration(
          color: tokens.hero,
          borderRadius: BorderRadius.circular(tokens.heroRadius),
        ),
        padding: EdgeInsets.all(tokens.xl),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'hero_eyebrow'.tr(),
                    style: text.labelSmall?.copyWith(
                      color: tokens.heroDecoration,
                    ),
                  ),
                  SizedBox(height: tokens.md),
                  Text(
                    'hero_title'.tr(),
                    style: text.headlineSmall?.copyWith(color: tokens.heroInk),
                  ),
                  SizedBox(height: tokens.sm),
                  Text(
                    'hero_description'.tr(),
                    style: text.bodySmall?.copyWith(color: tokens.heroMuted),
                  ),
                ],
              ),
            ),
            if (!largeText && constraints.maxWidth >= 320) ...[
              SizedBox(width: tokens.sm),
              ExcludeSemantics(
                child: SizedBox(
                  width: tokens.xxxl * 2,
                  height: tokens.xxxl * 2.5,
                  child: CustomPaint(painter: _BulletinIllustration(tokens)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Original decorative artwork drawn locally, with no network image dependency.
class _BulletinIllustration extends CustomPainter {
  const _BulletinIllustration(this.tokens);

  final NoticeTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 96, size.height / 120);
    final line = Paint()
      ..color = tokens.heroDecoration.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(const Offset(57, 59), 42, line);
    canvas.drawCircle(const Offset(57, 59), 52, line);
    canvas.save();
    canvas.translate(46, 61);
    canvas.rotate(-0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-30, -38, 66, 81),
        const Radius.circular(12),
      ),
      Paint()..color = tokens.heroDecoration.withValues(alpha: 0.27),
    );
    canvas.restore();
    canvas.save();
    canvas.translate(51, 59);
    canvas.rotate(0.08);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-30, -39, 65, 80),
        const Radius.circular(12),
      ),
      Paint()..color = tokens.heroInk,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-20, -27, 23, 6),
        const Radius.circular(3),
      ),
      Paint()..color = tokens.hero,
    );
    final body = Paint()..color = tokens.hero.withValues(alpha: 0.15);
    for (final (y, width) in [(-10.0, 43.0), (0.0, 35.0), (10.0, 40.0)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-20, y, width, 4),
          const Radius.circular(2),
        ),
        body,
      );
    }
    canvas.drawCircle(const Offset(-16, 27), 4, Paint()..color = tokens.accent);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, 25, 26, 4),
        const Radius.circular(2),
      ),
      body,
    );
    canvas.restore();
    canvas.drawCircle(
      const Offset(82, 30),
      14,
      Paint()..color = tokens.heroDecoration,
    );
    canvas.drawPath(
      Path()
        ..moveTo(76, 30)
        ..lineTo(80, 34)
        ..lineTo(88, 26),
      Paint()
        ..color = tokens.hero
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      const Offset(9, 22),
      3,
      Paint()..color = tokens.heroDecoration.withValues(alpha: 0.65),
    );
    canvas.drawCircle(
      const Offset(88, 99),
      2,
      Paint()..color = tokens.heroDecoration.withValues(alpha: 0.7),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BulletinIllustration oldDelegate) =>
      oldDelegate.tokens != tokens;
}
