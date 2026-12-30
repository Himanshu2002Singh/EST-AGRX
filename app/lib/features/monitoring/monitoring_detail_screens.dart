import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Shared data model for a monitoring feature card.
class MonitoringTileItem {
  const MonitoringTileItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.circleColor,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color circleColor;
  final String? badge;
}

/// Reusable scaffold for Farm & Crop Monitoring sub-screens (Pages 5–9).
class _MonitoringGridScaffold extends StatelessWidget {
  const _MonitoringGridScaffold({
    required this.title,
    required this.bannerTitle,
    required this.bannerSubtitle,
    required this.bannerIcon,
    required this.bannerGradient,
    required this.items,
  });

  final String title;
  final String bannerTitle;
  final String bannerSubtitle;
  final IconData bannerIcon;
  final List<Color> bannerGradient;
  final List<MonitoringTileItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: bannerGradient,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDarkGreen.withValues(alpha: 0.14),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bannerTitle,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              bannerSubtitle,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(bannerIcon, size: 34, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    return _MonitoringCard(
                      item: item,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${item.title} opened (Frontend Demo)'),
                            backgroundColor: AppColors.primaryGreen,
                          ),
                        );
                      },
                    );
                  },
                  childCount: items.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.98,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonitoringCard extends StatelessWidget {
  const _MonitoringCard({required this.item, required this.onTap});

  final MonitoringTileItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: item.circleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(item.icon, size: 30, color: item.iconColor),
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              if (item.badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentMint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.badge!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDarkGreen,
                    ),
                  ),
                )
              else
                Text(
                  item.subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Page 5: Agriculture Input Utilisation — styled with the golden wheat field
/// banner and colorful 3D-flat illustrated icons on crisp white cards.
class InputUtilisationScreen extends StatelessWidget {
  const InputUtilisationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        title: 'Seed Passport',
        child: Image.asset('assets/images/input_seed.jpg', fit: BoxFit.contain),
      ),
      (
        title: 'Fertiliser Log',
        child: Image.asset('assets/images/input_fertiliser.jpg', fit: BoxFit.contain),
      ),
      (
        title: 'Pesticide Tracker',
        child: const _PesticideTrackerIcon(),
      ),
      (
        title: 'Bio-Input Register',
        child: Image.asset('assets/images/input_bio.jpg', fit: BoxFit.contain),
      ),
      (
        title: 'Input Cost Ledger',
        child: Image.asset('assets/images/input_cost.jpg', fit: BoxFit.contain),
      ),
      (
        title: 'Procurement Link',
        child: Image.asset('assets/images/input_procurement.jpg', fit: BoxFit.contain),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.accentMint,
      appBar: AppBar(title: const Text('Input Utilisation')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Golden Wheat Field Sunrise Banner with subtle curved bottom edge
            SliverToBoxAdapter(
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(painter: _WheatFieldBannerPainter()),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = cards[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                      elevation: 1.5,
                      shadowColor: Colors.black.withValues(alpha: 0.07),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${item.title} opened (Frontend Demo)'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.divider,
                              width: 0.9,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: item.child,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: cards.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheatFieldBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final clipPath = Path()
      ..lineTo(0, h - 18)
      ..quadraticBezierTo(w * 0.5, h + 10, w, h - 18)
      ..lineTo(w, 0)
      ..close();
    canvas.save();
    canvas.clipPath(clipPath);

    // Warm sunrise sky
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCDE9F8), Color(0xFFFFF3CC), Color(0xFFFFE599)],
        stops: [0.0, 0.58, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), sky);

    // Distant hills
    final hillPaint = Paint()..color = const Color(0xFFD6CE8A);
    final hillPath = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.28, h * 0.44, w * 0.58, h * 0.56)
      ..quadraticBezierTo(w * 0.84, h * 0.64, w, h * 0.48)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, hillPaint);

    // Tiny distant barn
    final barnPaint = Paint()..color = const Color(0xFFBC7B4F);
    canvas.drawRect(Rect.fromLTWH(w * 0.72, h * 0.48, 22, 12), barnPaint);
    final roofPaint = Paint()..color = const Color(0xFF8C4E2C);
    final roofPath = Path()
      ..moveTo(w * 0.72 - 3, h * 0.49)
      ..lineTo(w * 0.72 + 11, h * 0.42)
      ..lineTo(w * 0.72 + 25, h * 0.49)
      ..close();
    canvas.drawPath(roofPath, roofPaint);

    // Golden wheat field base
    final fieldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF2C94C), Color(0xFFE0A82E)],
      ).createShader(Rect.fromLTWH(0, h * 0.55, w, h * 0.45));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.55, w, h * 0.45), fieldPaint);

    // Foreground golden wheat stalks
    final stalkPaint = Paint()
      ..color = const Color(0xFFB7791F)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final grainPaint = Paint()..color = const Color(0xFFFFD54F);
    for (int i = 0; i < 28; i++) {
      final x = (i / 27) * w;
      final lean = (i.isEven ? 6.0 : -5.0);
      final topY = h * (0.36 + (i % 4) * 0.08);
      canvas.drawLine(Offset(x, h), Offset(x + lean, topY), stalkPaint);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + lean, topY + 6),
          width: 7,
          height: 18,
        ),
        grainPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PesticideTrackerIcon extends StatelessWidget {
  const _PesticideTrackerIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(88, 88),
      painter: _PesticideIconPainter(),
    );
  }
}

class _PesticideIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft leaf mound behind
    final leafPaint = Paint()..color = const Color(0xFF43A047);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.52, h * 0.56), width: w * 0.44, height: h * 0.34),
      leafPaint,
    );

    // Orange spray bottle on the left
    final bottlePaint = Paint()..color = const Color(0xFFF57C00);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.40, w * 0.24, h * 0.40),
        const Radius.circular(6),
      ),
      bottlePaint,
    );
    final labelPaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(w * 0.17, h * 0.54, w * 0.18, h * 0.14), labelPaint);
    final nozzlePaint = Paint()..color = const Color(0xFF546E7A);
    canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.28, w * 0.12, h * 0.12), nozzlePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.25, w * 0.22, h * 0.06), nozzlePaint);

    // Red prohibit circle over center-top
    final ringPaint = Paint()
      ..color = const Color(0xFFD32F2F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final center = Offset(w * 0.56, h * 0.42);
    canvas.drawCircle(center, w * 0.17, ringPaint);
    canvas.drawLine(
      Offset(center.dx - w * 0.12, center.dy - w * 0.12),
      Offset(center.dx + w * 0.12, center.dy + w * 0.12),
      ringPaint,
    );

    // Cute red ladybug on the right
    final bugBody = Paint()..color = const Color(0xFFE53935);
    final bugCenter = Offset(w * 0.72, h * 0.66);
    canvas.drawOval(
      Rect.fromCenter(center: bugCenter, width: w * 0.24, height: h * 0.26),
      bugBody,
    );
    final bugHead = Paint()..color = const Color(0xFF212121);
    canvas.drawCircle(Offset(w * 0.72, h * 0.53), w * 0.07, bugHead);
    canvas.drawLine(
      Offset(w * 0.72, h * 0.55),
      Offset(w * 0.72, h * 0.78),
      Paint()
        ..color = const Color(0xFF212121)
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(Offset(w * 0.66, h * 0.64), 2.5, bugHead);
    canvas.drawCircle(Offset(w * 0.78, h * 0.64), 2.5, bugHead);
    canvas.drawCircle(Offset(w * 0.68, h * 0.72), 2.2, bugHead);
    canvas.drawCircle(Offset(w * 0.76, h * 0.72), 2.2, bugHead);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Page 6: Smart Irrigation — styled with subtitle bar, curved irrigation
/// landscape banner, and 6 custom-illustrated cards matching the reference.
class SmartIrrigationScreen extends StatelessWidget {
  const SmartIrrigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        title: 'SoilSens Network',
        child: Image.asset(
          'assets/images/irrigation_soilsens.jpg',
          fit: BoxFit.contain,
        ),
      ),
      (
        title: 'Weather Integration',
        child: const _SleekIconBadge(
          icon: Icons.wb_cloudy_rounded,
          startColor: Color(0xFF0277BD),
          endColor: Color(0xFF29B6F6),
        ),
      ),
      (
        title: 'Pump Automation',
        child: const _SleekIconBadge(
          icon: Icons.settings_power_rounded,
          startColor: Color(0xFF00695C),
          endColor: Color(0xFF26A69A),
        ),
      ),
      (
        title: 'Daily Usage Log',
        child: const _SleekIconBadge(
          icon: Icons.water_drop_rounded,
          startColor: Color(0xFF1565C0),
          endColor: Color(0xFF42A5F5),
        ),
      ),
      (
        title: 'Water → Carbon Credit',
        child: const _SleekIconBadge(
          icon: Icons.co2_rounded,
          startColor: Color(0xFF2E7D32),
          endColor: Color(0xFF66BB6A),
        ),
      ),
      (
        title: 'Waterlogging Alert',
        child: const _SleekIconBadge(
          icon: Icons.warning_amber_rounded,
          startColor: Color(0xFFE65100),
          endColor: Color(0xFFFB8C00),
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.accentMint,
      appBar: AppBar(title: const Text('Smart Irrigation')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Subtitle strip matching Page 6
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Daily Schedule, Weekly Savings Report',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDarkGreen,
                  ),
                ),
              ),
            ),

            // Curved irrigation paddy field banner
            SliverToBoxAdapter(
              child: SizedBox(
                height: 148,
                width: double.infinity,
                child: CustomPaint(painter: _IrrigationFieldBannerPainter()),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = cards[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                      elevation: 1.5,
                      shadowColor: Colors.black.withValues(alpha: 0.07),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${item.title} opened (Frontend Demo)'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.divider,
                              width: 0.9,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Center(child: item.child),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: cards.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleekIconBadge extends StatelessWidget {
  const _SleekIconBadge({
    required this.icon,
    required this.startColor,
    required this.endColor,
  });

  final IconData icon;
  final Color startColor;
  final Color endColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
        boxShadow: [
          BoxShadow(
            color: startColor.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 32),
    );
  }
}

class _IrrigationFieldBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final clipPath = Path()
      ..lineTo(0, h - 18)
      ..quadraticBezierTo(w * 0.5, h + 10, w, h - 18)
      ..lineTo(w, 0)
      ..close();
    canvas.save();
    canvas.clipPath(clipPath);

    // Bright sky
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF9AD5F5), Color(0xFFE0F4FD)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.52));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.52), sky);

    // Distant green hills
    final hillPaint = Paint()..color = const Color(0xFF81C784);
    final hillPath = Path()
      ..moveTo(0, h * 0.50)
      ..quadraticBezierTo(w * 0.28, h * 0.26, w * 0.60, h * 0.44)
      ..quadraticBezierTo(w * 0.85, h * 0.24, w, h * 0.42)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, hillPaint);

    // Sunlit rice/paddy field
    final field = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFAED581), Color(0xFF558B2F)],
      ).createShader(Rect.fromLTWH(0, h * 0.44, w, h * 0.56));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.44, w, h * 0.56), field);

    // Blue water irrigation channel flowing diagonally
    final waterPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF4FC3F7), Color(0xFF0288D1)],
      ).createShader(Rect.fromLTWH(0, h * 0.52, w, h * 0.48));
    final channel = Path()
      ..moveTo(w * 0.08, h * 0.54)
      ..quadraticBezierTo(w * 0.34, h * 0.62, w * 0.52, h)
      ..lineTo(w * 0.14, h)
      ..quadraticBezierTo(w * 0.12, h * 0.72, w * 0.02, h * 0.56)
      ..close();
    canvas.drawPath(channel, waterPaint);

    // Small pump house on left bank
    canvas.drawRect(
      Rect.fromLTWH(w * 0.06, h * 0.36, 28, 22),
      Paint()..color = const Color(0xFFD7CCC8),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.04, h * 0.32, 32, 7),
      Paint()..color = const Color(0xFF8D6E63),
    );

    // Lush foreground paddy tufts
    final tuftPaint = Paint()
      ..color = const Color(0xFF33691E)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 18; i++) {
      final bx = w * 0.05 + (i / 17) * w * 0.90;
      final by = h * (0.72 + (i % 3) * 0.08);
      canvas.drawLine(Offset(bx, by + 16), Offset(bx - 5, by), tuftPaint);
      canvas.drawLine(Offset(bx, by + 16), Offset(bx, by - 4), tuftPaint);
      canvas.drawLine(Offset(bx, by + 16), Offset(bx + 5, by), tuftPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Page 7: Plant Growth — light mint header, cornfield hero banner, and
/// 3-column growth stage grid matching the PDF reference.
class PlantGrowthScreen extends StatelessWidget {
  const PlantGrowthScreen({super.key});

  static const _stages = [
    (
      title: 'Germination',
      badge: 'Day 1–7',
      icon: Icons.grain_rounded,
      color: Color(0xFF6D4C41),
      bg: Color(0xFFEAF4DE),
    ),
    (
      title: 'Seedling',
      badge: 'Wk 1–3',
      icon: Icons.spa_rounded,
      color: Color(0xFF43A047),
      bg: Color(0xFFE8F5E9),
    ),
    (
      title: 'Vegetative',
      badge: 'Wk 3–8',
      icon: Icons.grass_rounded,
      color: Color(0xFF2E7D32),
      bg: Color(0xFFE4F4E5),
    ),
    (
      title: 'Flowering',
      badge: 'Wk 8–12',
      icon: Icons.local_florist_rounded,
      color: Color(0xFFD81B60),
      bg: Color(0xFFF1F7E7),
    ),
    (
      title: 'Fruiting',
      badge: 'Wk 12–16',
      icon: Icons.eco_rounded,
      color: Color(0xFFF9A825),
      bg: Color(0xFFFFF8E1),
    ),
    (
      title: 'Harvest Ready',
      badge: 'Wk 16+',
      icon: Icons.shopping_basket_rounded,
      color: Color(0xFFEF6C00),
      bg: Color(0xFFFFF3E0),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBF5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFDDF0C7),
        foregroundColor: const Color(0xFF1A3A16),
        elevation: 0,
        title: const Text(
          'Plant Growth',
          style: TextStyle(
            color: Color(0xFF1A3A16),
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Subtitle strip matching Page 7
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                color: const Color(0xFFDDF0C7),
                padding: const EdgeInsets.only(bottom: 12),
                child: const Text(
                  'Daily Photo AI + Weekly Satellite NDVI',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D4D26),
                  ),
                ),
              ),
            ),

            // Cornfield hero card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 175,
                    child: CustomPaint(painter: _CornFieldBannerPainter()),
                  ),
                ),
              ),
            ),

            // 3-column Growth Stages Grid (Page 7 layout)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final s = _stages[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1,
                      shadowColor: Colors.black.withValues(alpha: 0.05),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${s.title} (${s.badge}) stage (Demo)'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE7EFE0)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: s.bg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(s.icon, color: s.color, size: 28),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE9F3DD),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  s.badge,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2D4D26),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: _stages.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.72,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CornFieldBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5FAEF0), Color(0xFFBEE3FB)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.56));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.56), sky);

    // Distant green hill
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.56)
        ..quadraticBezierTo(w * 0.35, h * 0.36, w * 0.72, h * 0.54)
        ..lineTo(w, h * 0.46)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF4F9D45),
    );

    // Lush corn rows base
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.52, w, h * 0.48),
      Paint()..color = const Color(0xFF2E6F2B),
    );

    // Tall corn stalks on right & left
    final stalkPaint = Paint()
      ..color = const Color(0xFF66BB6A)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final leafPaint = Paint()
      ..color = const Color(0xFF43A047)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 14; i++) {
      final x = w * (0.04 + i * 0.072);
      final topY = h * (0.14 + (i % 3) * 0.12);
      canvas.drawLine(Offset(x, h), Offset(x + (i.isEven ? 4 : -4), topY), stalkPaint);
      canvas.drawLine(Offset(x, topY + 26), Offset(x - 16, topY + 14), leafPaint);
      canvas.drawLine(Offset(x, topY + 42), Offset(x + 18, topY + 28), leafPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Page 8: Plant Health — dark forest green AppBar, AI leaf scan hero card,
/// and 3-column grid matching the PDF reference.
class PlantHealthScreen extends StatelessWidget {
  const PlantHealthScreen({super.key});

  static const _cards = [
    (
      title: 'Disease ID',
      icon: Icons.search_rounded,
      color: Color(0xFF1B5E20),
      bg: Color(0xFFE8F5E9),
    ),
    (
      title: 'Pest Pressure\nIndex',
      icon: Icons.speed_rounded,
      color: Color(0xFFEF6C00),
      bg: Color(0xFFFFF3E0),
    ),
    (
      title: 'Prescription\nEngine',
      icon: Icons.medical_services_rounded,
      color: Color(0xFF2E7D32),
      bg: Color(0xFFE8F5E9),
    ),
    (
      title: 'Health Score\nTrend',
      icon: Icons.show_chart_rounded,
      color: Color(0xFF1B5E20),
      bg: Color(0xFFE8F5E9),
    ),
    (
      title: 'Nutrient\nDeficiency',
      icon: Icons.biotech_rounded,
      color: Color(0xFF558B2F),
      bg: Color(0xFFF1F8E9),
    ),
    (
      title: 'Outbreak\nAlert Net',
      icon: Icons.public_rounded,
      color: Color(0xFFC62828),
      bg: Color(0xFFFDEAEA),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDarkGreen,
        title: const Column(
          children: [
            Text(
              'Plant Health',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'Continuous AI Monitoring & Outbreak Network',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Dark green AI Scanning Hero Card (Page 8 style)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Container(
                  height: 175,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF164718), Color(0xFF2E7D32)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDarkGreen.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Check the\nplant health',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Scanning... 78% Healthy',
                              style: TextStyle(
                                color: Color(0xFFC8E6C9),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.all(Radius.circular(6)),
                              child: LinearProgressIndicator(
                                value: 0.78,
                                minHeight: 7,
                                color: Color(0xFF69F0AE),
                                backgroundColor: Colors.white24,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF69F0AE),
                              width: 1.8,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.eco_rounded,
                              size: 56,
                              color: Color(0xFFA5D6A7),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3-column Grid matching Page 8
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = _cards[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1.2,
                      shadowColor: Colors.black.withValues(alpha: 0.06),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${item.title.replaceAll('\n', ' ')} (Demo)',
                              ),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: item.bg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  item.icon,
                                  color: item.color,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: _cards.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.78,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Harvest Readiness Assessment Screen
class HarvestReadinessScreen extends StatelessWidget {
  const HarvestReadinessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _MonitoringGridScaffold(
      title: 'Harvest Readiness',
      bannerTitle: 'Harvest Readiness',
      bannerSubtitle: 'Maturity score, yield forecast & weather check',
      bannerIcon: Icons.fact_check_rounded,
      bannerGradient: [Color(0xFF4527A0), Color(0xFF5E35B1)],
      items: [
        MonitoringTileItem(
          title: 'Crop Maturity Score',
          subtitle: '92% Ready',
          icon: Icons.verified_rounded,
          iconColor: Color(0xFF2E7D32),
          circleColor: Color(0xFFE4F4E5),
        ),
        MonitoringTileItem(
          title: 'Yield Prediction',
          subtitle: 'Estimated tons/ha',
          icon: Icons.trending_up_rounded,
          iconColor: Color(0xFF1565C0),
          circleColor: Color(0xFFE3F0FC),
        ),
        MonitoringTileItem(
          title: 'Pre-Harvest Checklist',
          subtitle: 'Equipment & labor',
          icon: Icons.checklist_rounded,
          iconColor: Color(0xFF5E35B1),
          circleColor: Color(0xFFEDE7F6),
        ),
        MonitoringTileItem(
          title: 'Weather Window',
          subtitle: 'Optimal dry days',
          icon: Icons.cloud_done_rounded,
          iconColor: Color(0xFF0288D1),
          circleColor: Color(0xFFE1F3FC),
        ),
      ],
    );
  }
}

/// Page 9: Harvested Quantity, Grading & Batch Creation — dark green AppBar,
/// sunlit harvest banner, and crisp 2x2 grid matching the PDF reference.
class HarvestGradingScreen extends StatelessWidget {
  const HarvestGradingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        title: 'Weigh-In Log',
        icon: Icons.scale_rounded,
        badgeText: '25.50 kg',
      ),
      (
        title: 'Grade Certificate',
        icon: Icons.workspace_premium_rounded,
        badgeText: null,
      ),
      (
        title: 'Organic Certificate',
        icon: Icons.verified_user_rounded,
        badgeText: 'ORGANIC',
      ),
      (
        title: 'Batch + QR',
        icon: Icons.qr_code_2_rounded,
        badgeText: null,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF4),
      appBar: AppBar(
        backgroundColor: AppColors.primaryDarkGreen,
        title: const Text(
          'Harvested Quantity,\nGrading & Batch Creation',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                height: 165,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3E7C2B), Color(0xFF6BA644)],
                  ),
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      right: -12,
                      bottom: -14,
                      child: Icon(
                        Icons.shopping_basket_rounded,
                        size: 130,
                        color: Colors.white24,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.agriculture_rounded,
                            size: 62,
                            color: Colors.white,
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Fresh Harvest\nTraceability',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Weigh • Grade • Certify • Generate QR',
                                  style: TextStyle(
                                    color: Color(0xFFE8F5E9),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = cards[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1.5,
                      shadowColor: Colors.black.withValues(alpha: 0.06),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${item.title} opened (Demo)'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEAF4DE),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 38,
                                  color: AppColors.primaryDarkGreen,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if (item.badgeText != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  item.badgeText!,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: cards.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.96,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
