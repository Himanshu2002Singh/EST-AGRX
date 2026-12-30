import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'report_detail_screen.dart';

/// Reports Screen modeled on Page 10 of the design reference using the
/// generated farm hero banner and 6 circular pastel illustrations.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  static const List<_ReportCategory> _categories = [
    _ReportCategory(
      title: 'Agriculture Input Utilisation',
      imageAsset: 'assets/images/icon_inputs.jpg',
      circleColor: Color(0xFFFDF3E1),
    ),
    _ReportCategory(
      title: 'Smart Irrigation Monitoring',
      imageAsset: 'assets/images/icon_irrigation.jpg',
      circleColor: Color(0xFFE3F2FD),
    ),
    _ReportCategory(
      title: 'Plant Growth – Daily & Weekly Tracking',
      imageAsset: 'assets/images/icon_growth.jpg',
      circleColor: Color(0xFFE8F5E9),
    ),
    _ReportCategory(
      title: 'Plant Health Monitoring',
      imageAsset: 'assets/images/icon_health.jpg',
      circleColor: Color(0xFFE0F2F1),
    ),
    _ReportCategory(
      title: 'Harvest Readiness Assessment',
      imageAsset: 'assets/images/icon_readiness.jpg',
      circleColor: Color(0xFFEDE7F6),
    ),
    _ReportCategory(
      title: 'Harvested Quantity & Grade Recording',
      imageAsset: 'assets/images/icon_harvest.jpg',
      circleColor: Color(0xFFE3F2FD),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: const Icon(Icons.menu_rounded),
        title: const Text('Reports'),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Page 10 Hero Banner
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Container(
                  height: 142,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDarkGreen.withValues(alpha: 0.14),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/home_banner.jpg',
                          fit: BoxFit.cover,
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Colors.white.withValues(alpha: 0.88),
                                Colors.white.withValues(alpha: 0.35),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.45, 0.80],
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Reports in\nAgriculture',
                                style: TextStyle(
                                  fontSize: 22,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDarkGreen,
                                ),
                              ),
                              SizedBox(height: 6),
                              Icon(
                                Icons.eco_rounded,
                                size: 18,
                                color: AppColors.primaryLightGreen,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 2-Column Grid matching Page 10
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final cat = _categories[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(18),
                      elevation: 1.5,
                      shadowColor: Colors.black.withValues(alpha: 0.06),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ReportCategoryDetailScreen.byIndex(index),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.divider,
                              width: 0.9,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  color: cat.circleColor,
                                  shape: BoxShape.circle,
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.asset(
                                  cat.imageAsset,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                cat.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: _categories.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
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

class _ReportCategory {
  const _ReportCategory({
    required this.title,
    required this.imageAsset,
    required this.circleColor,
  });

  final String title;
  final String imageAsset;
  final Color circleColor;
}
