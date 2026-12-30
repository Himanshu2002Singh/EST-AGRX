import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Vector-illustrated farm landscape hero banner matching the Page 1 & Page 2
/// visual style (sunny sky, rolling green fields, red barn & silo, and farmer).
class FarmHeroBanner extends StatelessWidget {
  const FarmHeroBanner({
    super.key,
    this.subtitle,
    this.height = 148,
  });

  final String? subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceWhite,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (subtitle != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: const Color(0xFFF3F6F2),
              child: Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          SizedBox(
            height: height,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _FarmLandscapePainter()),
                // Friendly farmer avatar badge on the left
                Positioned(
                  left: 20,
                  bottom: 0,
                  child: _FarmerIllustration(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FarmerIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 112,
      child: CustomPaint(painter: _FarmerPainter()),
    );
  }
}

class _FarmLandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCDE9F9), Color(0xFFEBF7FD)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Soft clouds
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawOval(Rect.fromLTWH(w * 0.14, h * 0.14, 58, 20), cloudPaint);
    canvas.drawOval(Rect.fromLTWH(w * 0.20, h * 0.08, 36, 18), cloudPaint);
    canvas.drawOval(Rect.fromLTWH(w * 0.65, h * 0.12, 64, 22), cloudPaint);
    canvas.drawOval(Rect.fromLTWH(w * 0.72, h * 0.06, 40, 18), cloudPaint);

    // Distant hill
    final backHillPaint = Paint()..color = const Color(0xFFA5D67B);
    final backHill = Path()
      ..moveTo(0, h * 0.65)
      ..quadraticBezierTo(w * 0.25, h * 0.44, w * 0.55, h * 0.58)
      ..quadraticBezierTo(w * 0.80, h * 0.68, w, h * 0.52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backHill, backHillPaint);

    // Mid rolling field
    final midHillPaint = Paint()..color = const Color(0xFF7BC143);
    final midHill = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.38, h * 0.54, w * 0.70, h * 0.68)
      ..quadraticBezierTo(w * 0.88, h * 0.76, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHill, midHillPaint);

    // Foreground lush crop rows
    final foreFieldPaint = Paint()..color = const Color(0xFF559E31);
    final foreField = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.5, h * 0.68, w, h * 0.80)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(foreField, foreFieldPaint);

    // Subtle crop row stripes
    final stripePaint = Paint()
      ..color = const Color(0xFF3E7F22).withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < 4; i++) {
      final yOffset = h * (0.85 + i * 0.04);
      final rowPath = Path()
        ..moveTo(0, yOffset)
        ..quadraticBezierTo(w * 0.5, yOffset - 10, w, yOffset - 2);
      canvas.drawPath(rowPath, stripePaint);
    }

    // Silo on the right
    final barnX = w * 0.70;
    final barnY = h * 0.42;
    final siloPaint = Paint()..color = const Color(0xFFD94B38);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barnX + 46, barnY - 6, 18, 42),
        const Radius.circular(6),
      ),
      siloPaint,
    );
    final siloRoof = Paint()..color = const Color(0xFFB73524);
    canvas.drawArc(
      Rect.fromLTWH(barnX + 46, barnY - 12, 18, 16),
      3.14,
      3.14,
      true,
      siloRoof,
    );

    // Red Barn
    final barnBody = Paint()..color = const Color(0xFFC93B2B);
    canvas.drawRect(Rect.fromLTWH(barnX, barnY + 10, 48, 28), barnBody);

    // Barn roof
    final roofPaint = Paint()..color = const Color(0xFF8C251A);
    final roofPath = Path()
      ..moveTo(barnX - 5, barnY + 12)
      ..lineTo(barnX + 24, barnY - 4)
      ..lineTo(barnX + 53, barnY + 12)
      ..close();
    canvas.drawPath(roofPath, roofPaint);

    // Barn white cross door
    final doorPaint = Paint()..color = const Color(0xFFFDF8F2);
    canvas.drawRect(Rect.fromLTWH(barnX + 16, barnY + 20, 16, 18), doorPaint);
    final crossPaint = Paint()
      ..color = const Color(0xFFC93B2B)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(barnX + 16, barnY + 20),
      Offset(barnX + 32, barnY + 38),
      crossPaint,
    );
    canvas.drawLine(
      Offset(barnX + 32, barnY + 20),
      Offset(barnX + 16, barnY + 38),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FarmerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Shoulders / Red plaid shirt
    final shirtPaint = Paint()..color = const Color(0xFFC83E32);
    final torsoPath = Path()
      ..moveTo(w * 0.14, h)
      ..quadraticBezierTo(w * 0.16, h * 0.62, w * 0.50, h * 0.62)
      ..quadraticBezierTo(w * 0.84, h * 0.62, w * 0.86, h)
      ..close();
    canvas.drawPath(torsoPath, shirtPaint);

    // Denim overalls straps
    final overallPaint = Paint()..color = const Color(0xFF28588E);
    canvas.drawRect(Rect.fromLTWH(w * 0.29, h * 0.64, w * 0.11, h * 0.36), overallPaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.60, h * 0.64, w * 0.11, h * 0.36), overallPaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.29, h * 0.78, w * 0.42, h * 0.22), overallPaint);

    // Neck
    final skinPaint = Paint()..color = const Color(0xFFD99B72);
    canvas.drawRect(Rect.fromLTWH(w * 0.43, h * 0.50, w * 0.14, h * 0.16), skinPaint);

    // Head
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.38), width: w * 0.34, height: h * 0.30),
      skinPaint,
    );

    // Beard / Smile
    final beardPaint = Paint()..color = const Color(0xFF3E2723);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.41), width: w * 0.31, height: h * 0.22),
      0.15,
      2.84,
      true,
      beardPaint,
    );
    final smilePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.43), width: w * 0.14, height: h * 0.08),
      0.2,
      2.7,
      false,
      smilePaint,
    );

    // Eyes
    final eyePaint = Paint()..color = const Color(0xFF221612);
    canvas.drawCircle(Offset(w * 0.43, h * 0.36), 2.2, eyePaint);
    canvas.drawCircle(Offset(w * 0.57, h * 0.36), 2.2, eyePaint);

    // Straw Hat
    final hatCrownPaint = Paint()..color = const Color(0xFFE6BE6A);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.31, h * 0.10, w * 0.38, h * 0.18),
        topLeft: const Radius.circular(12),
        topRight: const Radius.circular(12),
      ),
      hatCrownPaint,
    );
    final hatBandPaint = Paint()..color = const Color(0xFF8D5B32);
    canvas.drawRect(Rect.fromLTWH(w * 0.31, h * 0.23, w * 0.38, h * 0.04), hatBandPaint);

    // Hat brim
    final hatBrimPaint = Paint()..color = const Color(0xFFF2CD7A);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.27), width: w * 0.64, height: h * 0.09),
      hatBrimPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
