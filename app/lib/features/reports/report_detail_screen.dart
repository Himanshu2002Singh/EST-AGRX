import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Data model for a single report entry inside a category (Pages 11–16).
class ReportItemData {
  const ReportItemData({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.circleColor,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final Color circleColor;
}

/// Data-driven detail screen for all 6 report categories (Pages 11–16).
class ReportCategoryDetailScreen extends StatelessWidget {
  const ReportCategoryDetailScreen({
    super.key,
    required this.categoryTitle,
    required this.bannerTitle,
    required this.items,
  });

  final String categoryTitle;
  final String bannerTitle;
  final List<ReportItemData> items;

  factory ReportCategoryDetailScreen.byIndex(int index) {
    switch (index) {
      case 0:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Input Utilisation Reports',
          bannerTitle: 'Report – Input Utilisation',
          items: [
            ReportItemData(
              title: 'Seed lot inventory and usage report',
              icon: Icons.spa_rounded,
              iconColor: Color(0xFF2E7D32),
              circleColor: Color(0xFFE4F4E5),
            ),
            ReportItemData(
              title: 'Fertiliser application log and consumption summary',
              icon: Icons.eco_rounded,
              iconColor: Color(0xFF558B2F),
              circleColor: Color(0xFFF1F8E9),
            ),
            ReportItemData(
              title: 'Pesticide/Bio-input usage and compliance report',
              icon: Icons.verified_user_rounded,
              iconColor: Color(0xFF00796B),
              circleColor: Color(0xFFE0F2F1),
            ),
            ReportItemData(
              title: 'Input cost ledger with expense breakdown',
              icon: Icons.attach_money_rounded,
              iconColor: Color(0xFF1565C0),
              circleColor: Color(0xFFE3F0FC),
            ),
          ],
        );
      case 1:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Smart Irrigation Reports',
          bannerTitle: 'Report – Smart Irrigation',
          items: [
            ReportItemData(
              title: 'Daily irrigation schedule report',
              icon: Icons.event_available_rounded,
              iconColor: Color(0xFF0288D1),
              circleColor: Color(0xFFE1F3FC),
            ),
            ReportItemData(
              title: 'Weekly water usage and savings report',
              icon: Icons.bar_chart_rounded,
              iconColor: Color(0xFF00897B),
              circleColor: Color(0xFFE0F2F1),
            ),
            ReportItemData(
              title: 'Pump automation activity log',
              icon: Icons.settings_power_rounded,
              iconColor: Color(0xFF558B2F),
              circleColor: Color(0xFFF1F8E9),
            ),
            ReportItemData(
              title: 'Soil sensor and weather efficiency report',
              icon: Icons.cloud_sync_rounded,
              iconColor: Color(0xFF5E35B1),
              circleColor: Color(0xFFEDE7F6),
            ),
            ReportItemData(
              title: 'Water usage to carbon credit conversion',
              icon: Icons.co2_rounded,
              iconColor: Color(0xFFF9A825),
              circleColor: Color(0xFFFFF8E1),
            ),
            ReportItemData(
              title: 'Waterlogging alerts and incident summary',
              icon: Icons.warning_amber_rounded,
              iconColor: Color(0xFFC62828),
              circleColor: Color(0xFFFDEAEA),
            ),
          ],
        );
      case 2:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Plant Growth Reports',
          bannerTitle: 'Report – Daily & Weekly Growth',
          items: [
            ReportItemData(
              title: 'Daily photo AI growth tracking report',
              icon: Icons.photo_camera_rounded,
              iconColor: Color(0xFF2E7D32),
              circleColor: Color(0xFFE4F4E5),
            ),
            ReportItemData(
              title: 'Weekly satellite NDVI vegetation index report',
              icon: Icons.satellite_alt_rounded,
              iconColor: Color(0xFF00796B),
              circleColor: Color(0xFFE0F2F1),
            ),
            ReportItemData(
              title: 'Growth stage progress (germination to harvest)',
              icon: Icons.trending_up_rounded,
              iconColor: Color(0xFF558B2F),
              circleColor: Color(0xFFF1F8E9),
            ),
            ReportItemData(
              title: 'Visual insights & analytics',
              icon: Icons.insights_rounded,
              iconColor: Color(0xFF1565C0),
              circleColor: Color(0xFFE3F0FC),
            ),
          ],
        );
      case 3:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Plant Health Reports',
          bannerTitle: 'Report – Plant Health Monitoring',
          items: [
            ReportItemData(
              title: 'Disease detection and health alerts report',
              icon: Icons.search_rounded,
              iconColor: Color(0xFF2E7D32),
              circleColor: Color(0xFFE4F4E5),
            ),
            ReportItemData(
              title: 'Nutrient deficiency and stress analysis report',
              icon: Icons.biotech_rounded,
              iconColor: Color(0xFF8D6E1B),
              circleColor: Color(0xFFF9F1D8),
            ),
            ReportItemData(
              title: 'Preventive treatment and corrective action log',
              icon: Icons.medical_services_rounded,
              iconColor: Color(0xFF00796B),
              circleColor: Color(0xFFE0F2F1),
            ),
          ],
        );
      case 4:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Harvest Readiness Reports',
          bannerTitle: 'Report – Harvest Readiness',
          items: [
            ReportItemData(
              title: 'Crop maturity readiness report',
              icon: Icons.agriculture_rounded,
              iconColor: Color(0xFF2E7D32),
              circleColor: Color(0xFFE4F4E5),
            ),
            ReportItemData(
              title: 'Yield prediction and harvest scheduling report',
              icon: Icons.event_note_rounded,
              iconColor: Color(0xFF1565C0),
              circleColor: Color(0xFFE3F0FC),
            ),
            ReportItemData(
              title: 'Pre-harvest readiness checklist report',
              icon: Icons.fact_check_rounded,
              iconColor: Color(0xFF5E35B1),
              circleColor: Color(0xFFEDE7F6),
            ),
            ReportItemData(
              title: 'Weather impact on harvest report',
              icon: Icons.thunderstorm_rounded,
              iconColor: Color(0xFF0288D1),
              circleColor: Color(0xFFE1F3FC),
            ),
          ],
        );
      default:
        return const ReportCategoryDetailScreen(
          categoryTitle: 'Harvest Quantity & Grade',
          bannerTitle: 'Report – Quantity & Grading',
          items: [
            ReportItemData(
              title: 'Harvested quantity by crop type report',
              icon: Icons.scale_rounded,
              iconColor: Color(0xFF2E7D32),
              circleColor: Color(0xFFE4F4E5),
            ),
            ReportItemData(
              title: 'Quality grading and classification report',
              icon: Icons.workspace_premium_rounded,
              iconColor: Color(0xFF1565C0),
              circleColor: Color(0xFFE3F0FC),
            ),
            ReportItemData(
              title: 'Post-harvest storage and procurement summary',
              icon: Icons.warehouse_rounded,
              iconColor: Color(0xFFED6C02),
              circleColor: Color(0xFFFFF3E0),
            ),
            ReportItemData(
              title: 'Download and export reports',
              icon: Icons.download_rounded,
              iconColor: Color(0xFFC62828),
              circleColor: Color(0xFFFDEAEA),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(categoryTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Export PDF',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report exported (Frontend Demo)'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryDarkGreen, AppColors.primaryGreen],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.assessment_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          bannerTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 28),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = items[index];
                    return Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 1.5,
                      shadowColor: Colors.black.withValues(alpha: 0.06),
                      child: InkWell(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${item.title} (Demo)'),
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
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: item.circleColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  item.icon,
                                  size: 28,
                                  color: item.iconColor,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Icon(
                                Icons.arrow_circle_right_rounded,
                                size: 20,
                                color: item.iconColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: items.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.88,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
