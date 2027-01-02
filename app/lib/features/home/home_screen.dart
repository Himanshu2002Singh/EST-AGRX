import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../ecosystem/lending_screen.dart';
import '../ecosystem/supply_chain_screen.dart';
import '../monitoring/input_utilisation_screen.dart';
import '../monitoring/monitoring_detail_screens.dart'
    hide InputUtilisationScreen, SmartIrrigationScreen;
import '../monitoring/smart_irrigation_screen.dart';

/// Home Screen combining the Farm & Crop Monitoring modules in the 2-column
/// grid card layout with Page 10 style illustrated hero banner & circular icons.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateToField,
    required this.onNavigateToReports,
  });

  final VoidCallback onNavigateToField;
  final VoidCallback onNavigateToReports;

  static const List<_FarmModuleItem> _modules = [
    _FarmModuleItem(
      title: 'Agriculture Input Utilisation',
      imageAsset: 'assets/images/icon_inputs.jpg',
      circleColor: Color(0xFFFDF3E1),
    ),
    _FarmModuleItem(
      title: 'Smart Irrigation Monitoring',
      imageAsset: 'assets/images/icon_irrigation.jpg',
      circleColor: Color(0xFFE3F2FD),
    ),
    _FarmModuleItem(
      title: 'Plant Growth – Daily & Weekly Tracking',
      imageAsset: 'assets/images/icon_growth.jpg',
      circleColor: Color(0xFFE8F5E9),
    ),
    _FarmModuleItem(
      title: 'Plant Health Monitoring',
      imageAsset: 'assets/images/icon_health.jpg',
      circleColor: Color(0xFFE0F2F1),
    ),
    _FarmModuleItem(
      title: 'Harvest Readiness Assessment',
      imageAsset: 'assets/images/icon_readiness.jpg',
      circleColor: Color(0xFFEDE7F6),
    ),
    _FarmModuleItem(
      title: 'Harvested Quantity & Grade Recording',
      imageAsset: 'assets/images/icon_harvest.jpg',
      circleColor: Color(0xFFE3F2FD),
    ),
  ];

  void _openModule(BuildContext context, int index) {
    final Widget screen = switch (index) {
      0 => const InputUtilisationScreen(),
      1 => const SmartIrrigationScreen(),
      2 => const PlantGrowthScreen(),
      3 => const PlantHealthScreen(),
      4 => const HarvestReadinessScreen(),
      _ => const HarvestGradingScreen(),
    };

    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Quick menu coming soon (Frontend Demo)'),
                backgroundColor: AppColors.primaryGreen,
              ),
            );
          },
        ),
        title: const Text('Farm & Crop Monitoring'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No new field alerts right now'),
                        backgroundColor: AppColors.primaryGreen,
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 11,
                  right: 11,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Page 10 style Hero Banner
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: _HomeHeroBanner(onMapFieldTap: onNavigateToField),
              ),
            ),

            // 2-Column Grid of the 6 Core Modules (Page 10 visual style)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final item = _modules[index];
                    return _ModuleGridCard(
                      item: item,
                      onTap: () => _openModule(context, index),
                    );
                  },
                  childCount: _modules.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.96,
                ),
              ),
            ),

            // Ecosystem & Operations Quick Access (Pages 17–23)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Supply Chain & Agri-Finance',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _EcosystemCard(
                            icon: Icons.local_shipping_rounded,
                            title: 'Supply Chain',
                            subtitle: 'Transport & Storage',
                            color: AppColors.primaryGreen,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SupplyChainScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _EcosystemCard(
                            icon: Icons.account_balance_rounded,
                            title: 'Agri-Lending',
                            subtitle: 'Credit & Loans',
                            color: AppColors.financeBrightBlue,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const LendingHubScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeroBanner extends StatelessWidget {
  const _HomeHeroBanner({required this.onMapFieldTap});

  final VoidCallback onMapFieldTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 158,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDarkGreen.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 6),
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
            // Soft gradient overlay on left so title text stays crisp
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.86),
                    Colors.white.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 0.80],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Farm & Crop\nMonitoring',
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDarkGreen,
                        ),
                      ),
                      SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.eco_rounded,
                            size: 16,
                            color: AppColors.primaryLightGreen,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Smart Agriculture Hub',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDarkGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: onMapFieldTap,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.map_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Field Mapping',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleGridCard extends StatelessWidget {
  const _ModuleGridCard({
    required this.item,
    required this.onTap,
  });

  final _FarmModuleItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(18),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider, width: 0.9),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: item.circleColor,
                  shape: BoxShape.circle,
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  item.imageAsset,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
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
  }
}

class _EcosystemCard extends StatelessWidget {
  const _EcosystemCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FarmModuleItem {
  const _FarmModuleItem({
    required this.title,
    required this.imageAsset,
    required this.circleColor,
  });

  final String title;
  final String imageAsset;
  final Color circleColor;
}
