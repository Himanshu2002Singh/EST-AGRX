import 'package:flutter/material.dart';
import '../../core/data/countries.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/category_onboarding_screens.dart';
import '../ecosystem/lending_screen.dart';

/// User Profile tab showing real signed-in account info, editable
/// Farmer/Merchant categories (from the 30.12 meeting), language picker, and sign out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onSignOut});

  final VoidCallback onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _openLanguagePicker(BuildContext context) {
    final allLanguages = <String, LanguageOption>{
      'en': englishLanguage,
      for (final country in globalCountries)
        for (final lang in country.languages) lang.code: lang,
    }.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Select App Language',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 320,
              child: ListView.builder(
                itemCount: allLanguages.length,
                itemBuilder: (context, index) {
                  final lang = allLanguages[index];
                  final selected =
                      LanguageService.instance.languageCode == lang.code;
                  return ListTile(
                    title: Text(
                      lang.name,
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: selected
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.primaryGreen)
                        : null,
                    onTap: () {
                      LanguageService.instance.setLanguage(lang.code);
                      Navigator.of(context).pop();
                      setState(() {});
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _farmerCategorySummary(AuthUser user) {
    final parts = <String>[];
    if (user.farmerScale != null) {
      parts.add(
        CategoryLabels.farmerScales[user.farmerScale!] ?? user.farmerScale!,
      );
    }
    if (user.landOwnership != null) {
      parts.add(
        CategoryLabels.landOwnerships[user.landOwnership!] ??
            user.landOwnership!,
      );
    }
    for (final t in user.farmingTypes) {
      if (t == 'other' && user.farmingTypeOther.isNotEmpty) {
        parts.add(user.farmingTypeOther);
      } else {
        parts.add(CategoryLabels.farmingTypes[t] ?? t);
      }
    }
    return parts.isEmpty ? 'Tap to set farm scale, land & farming type' : parts.join(' • ');
  }

  String _merchantCategorySummary(AuthUser user) {
    if (user.merchantTypes.isEmpty) {
      return 'Tap to select Buyer, Seller, Service or Tech Partner';
    }
    final labels = user.merchantTypes
        .map((t) => CategoryLabels.merchantTypes[t] ?? t)
        .toList();
    if (user.businessName.isNotEmpty) {
      labels.add(user.businessName);
    }
    return labels.join(' • ');
  }

  Future<void> _openCategoryEditor(AuthUser? user) async {
    final role = user?.role ?? 'farmer';
    final screen = role == 'merchant'
        ? const MerchantCategoryScreen(isOnboarding: false)
        : const FarmerCategoryFlowScreen(isOnboarding: false);

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService.instance;
    final user = AuthService.instance.currentUser;
    final displayName = (user?.fullName.isNotEmpty ?? false)
        ? user!.fullName
        : 'Global ${user?.role == 'merchant' ? 'Merchant' : 'Farmer'} Account';
    final roleLabel = switch (user?.role) {
      'merchant' => 'Merchant',
      'other' => 'Other Partner',
      _ => 'Farmer',
    };
    final countryLabel = (user?.countryName.isNotEmpty ?? false)
        ? user!.countryName
        : 'Multi-Region';
    final authLabel =
        user?.authProvider == 'phone_otp' ? 'Phone OTP' : 'Google Sign-In';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(lang.tr('profile_title')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.accentMint,
                    child: Icon(
                      user?.role == 'merchant'
                          ? Icons.storefront_rounded
                          : Icons.person_rounded,
                      size: 32,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$roleLabel • $countryLabel • $authLabel',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Editable Farmer / Merchant Categories (30.12 meeting)
            if (user?.role != 'other') ...[
              _ProfileTile(
                icon: user?.role == 'merchant'
                    ? Icons.business_center_rounded
                    : Icons.agriculture_rounded,
                title: user?.role == 'merchant'
                    ? 'Merchant Category & Business'
                    : 'Farm Profile & Categories',
                subtitle: user == null
                    ? 'Set your farming categories'
                    : (user.role == 'merchant'
                        ? _merchantCategorySummary(user)
                        : _farmerCategorySummary(user)),
                onTap: () => _openCategoryEditor(user),
              ),
              const SizedBox(height: 10),
            ],

            _ProfileTile(
              icon: Icons.public_rounded,
              title: lang.tr('country_language'),
              subtitle: 'Current: ${lang.languageCode.toUpperCase()}',
              onTap: () => _openLanguagePicker(context),
            ),
            const SizedBox(height: 10),
            _ProfileTile(
              icon: Icons.account_balance_rounded,
              title: 'Financial & Lending Status',
              subtitle: 'Direct Lending Enabled',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LendingHubScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              label: const Text(
                'Sign Out',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppColors.subtleGreenTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primaryGreen, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
