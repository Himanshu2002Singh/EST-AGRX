import 'package:flutter/material.dart';
import '../../core/services/language_service.dart';
import '../../core/theme/app_colors.dart';
import '../field_mapping/field_mapping_screen.dart';
import '../home/home_screen.dart';
import '../monitoring/monitoring_detail_screens.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';

/// Main authenticated shell featuring the Page 8 (Plant Health) bottom
/// navigation bar: 4 tabs (Home, Field, Reports, Profile) + a prominent center
/// circular camera action button.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
  }

  void _openQuickCameraScan() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.accentMint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 36,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'AI Crop & Field Scanner',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Capture a leaf photo for instant AI disease detection, growth tracking, or field boundary verification.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(this.context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PlantHealthScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.center_focus_strong_rounded),
              label: const Text('Start Scan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onNavigateToField: () => _onTabSelected(1),
        onNavigateToReports: () => _onTabSelected(2),
      ),
      const FieldMappingScreen(),
      const ReportsScreen(),
      ProfileScreen(onSignOut: widget.onSignOut),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: _Page8BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        onCameraTap: _openQuickCameraScan,
      ),
    );
  }
}

class _Page8BottomNavBar extends StatelessWidget {
  const _Page8BottomNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.onCameraTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCameraTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(
                    icon: Icons.home_rounded,
                    label: LanguageService.instance.tr('nav_home'),
                    isSelected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                  _NavItem(
                    icon: Icons.location_on_outlined,
                    selectedIcon: Icons.location_on_rounded,
                    label: LanguageService.instance.tr('nav_field'),
                    isSelected: currentIndex == 1,
                    onTap: () => onTap(1),
                  ),
                  // Spacer for the raised center camera button
                  const SizedBox(width: 64),
                  _NavItem(
                    icon: Icons.bar_chart_rounded,
                    label: LanguageService.instance.tr('nav_reports'),
                    isSelected: currentIndex == 2,
                    onTap: () => onTap(2),
                  ),
                  _NavItem(
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    label: LanguageService.instance.tr('nav_profile'),
                    isSelected: currentIndex == 3,
                    onTap: () => onTap(3),
                  ),
                ],
              ),

              // Center prominent circular green camera button (Page 8 style)
              Positioned(
                top: -14,
                child: Material(
                  color: AppColors.primaryDarkGreen,
                  shape: const CircleBorder(),
                  elevation: 5,
                  shadowColor: AppColors.primaryDarkGreen.withValues(alpha: 0.4),
                  child: InkWell(
                    onTap: onCameraTap,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surfaceWhite,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primaryGreen : AppColors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 64,
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? (selectedIcon ?? icon) : icon,
              color: color,
              size: 23,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
