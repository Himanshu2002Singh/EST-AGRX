import 'package:flutter/material.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_colors.dart';

/// Shared labels for displaying Farmer/Merchant categories cleanly in Profile & Onboarding.
class CategoryLabels {
  CategoryLabels._();

  static const Map<String, String> farmerScales = {
    'small': 'Small Farmer',
    'big': 'Big Farmer',
  };

  static const Map<String, String> landOwnerships = {
    'own': 'Own Land',
    'leased': 'Leased Land',
  };

  static const Map<String, String> farmingTypes = {
    'poultry': 'Poultry',
    'horticulture': 'Horticulture',
    'beekeeping': 'Bee-keeping',
    'commodity': 'Commodity / Crops',
    'other': 'Other',
  };

  static const Map<String, String> merchantTypes = {
    'buyer': 'Buyer',
    'seller': 'Seller',
    'service_provider': 'Service Provider',
    'technology_partner': 'Technology Partner',
  };
}

/// 2-Screen (tabbed) Farmer Category Flow from the 30.12 meeting:
/// - Tab 1: Farm Size (Small / Big) & Land Ownership (Own / Leased)
/// - Tab 2: Farming Type (Poultry, Horticulture, Bee-keeping, Commodity, Other + custom input)
/// Optional during onboarding (can skip & edit anytime later from Profile).
class FarmerCategoryFlowScreen extends StatefulWidget {
  const FarmerCategoryFlowScreen({
    super.key,
    this.isOnboarding = false,
    this.onDone,
  });

  final bool isOnboarding;
  final VoidCallback? onDone;

  @override
  State<FarmerCategoryFlowScreen> createState() =>
      _FarmerCategoryFlowScreenState();
}

class _FarmerCategoryFlowScreenState extends State<FarmerCategoryFlowScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _otherController = TextEditingController();

  int _currentTab = 0;
  String? _farmerScale;
  String? _landOwnership;
  final Set<String> _farmingTypes = {};
  bool _isSaving = false;

  static const _typeOptions = [
    (
      key: 'commodity',
      title: 'Commodity / Crops',
      subtitle: 'Grains, pulses, cotton, wheat, rice, maize',
      icon: Icons.grass_rounded,
    ),
    (
      key: 'horticulture',
      title: 'Horticulture',
      subtitle: 'Fruits, vegetables, flowers, nursery crops',
      icon: Icons.local_florist_rounded,
    ),
    (
      key: 'poultry',
      title: 'Poultry',
      subtitle: 'Layers, broilers, hatchery & egg farming',
      icon: Icons.egg_rounded,
    ),
    (
      key: 'beekeeping',
      title: 'Bee-keeping',
      subtitle: 'Honey production, pollination & apiary',
      icon: Icons.hive_rounded,
    ),
    (
      key: 'other',
      title: 'Other',
      subtitle: 'Dairy, fisheries, spices or specify your own',
      icon: Icons.add_circle_outline_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = AuthService.instance.currentUser;
    if (user != null) {
      _farmerScale = user.farmerScale;
      _landOwnership = user.landOwnership;
      _farmingTypes.addAll(user.farmingTypes);
      _otherController.text = user.farmingTypeOther;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _otherController.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    setState(() => _currentTab = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _finish() {
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _saveAndFinish() async {
    if (_farmingTypes.contains('other') &&
        _otherController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please specify your "Other" farming type.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await AuthService.instance.updateCategories(
        farmerScale: _farmerScale,
        landOwnership: _landOwnership,
        farmingTypes: _farmingTypes.toList(),
        farmingTypeOther:
            _farmingTypes.contains('other') ? _otherController.text.trim() : '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Farm profile preferences saved!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      _finish();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Farmer Profile Setup'),
        actions: [
          if (widget.isOnboarding)
            TextButton(
              onPressed: _isSaving ? null : _finish,
              child: const Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Sleek 2-tab pill header
            Container(
              color: AppColors.surfaceWhite,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StepTabPill(
                          stepNumber: '1',
                          label: 'Farm Size & Land',
                          active: _currentTab == 0,
                          completed:
                              _farmerScale != null || _landOwnership != null,
                          onTap: () => _goToTab(0),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StepTabPill(
                          stepNumber: '2',
                          label: 'Farming Type',
                          active: _currentTab == 1,
                          completed: _farmingTypes.isNotEmpty,
                          onTap: () => _goToTab(1),
                        ),
                      ),
                    ],
                  ),
                  if (widget.isOnboarding) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Optional — you can fill this now or update anytime later in Profile.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),

            // 2 tabbed screens
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentTab = i),
                children: [
                  _buildSizeAndLandTab(),
                  _buildFarmingTypeTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSizeAndLandTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        const Text(
          'What is your farm scale?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'This helps tailor input plans, market buyers, and support options.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SelectableOptionCard(
                title: 'Small Farmer',
                subtitle: 'Smallholder / family farm',
                icon: Icons.eco_rounded,
                selected: _farmerScale == 'small',
                onTap: () => setState(() => _farmerScale = 'small'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SelectableOptionCard(
                title: 'Big Farmer',
                subtitle: 'Large / commercial scale',
                icon: Icons.agriculture_rounded,
                selected: _farmerScale == 'big',
                onTap: () => setState(() => _farmerScale = 'big'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Land ownership status',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select whether you farm on your own land or leased land.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SelectableOptionCard(
                title: 'Own Land',
                subtitle: 'Owned farmland title',
                icon: Icons.verified_user_rounded,
                selected: _landOwnership == 'own',
                onTap: () => setState(() => _landOwnership = 'own'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SelectableOptionCard(
                title: 'Leased Land',
                subtitle: 'Rented / contract plot',
                icon: Icons.description_rounded,
                selected: _landOwnership == 'leased',
                onTap: () => setState(() => _landOwnership = 'leased'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        ElevatedButton.icon(
          onPressed: () => _goToTab(1),
          icon: const Icon(Icons.arrow_forward_rounded),
          label: const Text('Next: Farming Type'),
        ),
      ],
    );
  }

  Widget _buildFarmingTypeTab() {
    final otherSelected = _farmingTypes.contains('other');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
      children: [
        const Text(
          'What type of farming do you do?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select one or more categories that describe your farm.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        ..._typeOptions.map((opt) {
          final selected = _farmingTypes.contains(opt.key);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SelectableListCard(
              title: opt.title,
              subtitle: opt.subtitle,
              icon: opt.icon,
              selected: selected,
              multiSelect: true,
              onTap: () {
                setState(() {
                  if (selected) {
                    _farmingTypes.remove(opt.key);
                  } else {
                    _farmingTypes.add(opt.key);
                  }
                });
              },
            ),
          );
        }),
        if (otherSelected) ...[
          const SizedBox(height: 4),
          TextField(
            controller: _otherController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Specify Other Farming Type*',
              hintText: 'e.g., Dairy, Aquaculture, Mushrooms',
              prefixIcon: Icon(
                Icons.edit_rounded,
                color: AppColors.primaryGreen,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: _isSaving ? null : () => _goToTab(0),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                ),
                onPressed: _isSaving ? null : _saveAndFinish,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_rounded),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : (widget.isOnboarding
                          ? 'Save & Map Field'
                          : 'Save Changes'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Merchant Category Screen (4 types per 30.12 meeting):
/// Buyer | Seller | Service Provider | Technology Partner
/// plus optional Business Name & Address.
class MerchantCategoryScreen extends StatefulWidget {
  const MerchantCategoryScreen({
    super.key,
    this.isOnboarding = false,
    this.onDone,
  });

  final bool isOnboarding;
  final VoidCallback? onDone;

  @override
  State<MerchantCategoryScreen> createState() => _MerchantCategoryScreenState();
}

class _MerchantCategoryScreenState extends State<MerchantCategoryScreen> {
  final Set<String> _merchantTypes = {};
  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _businessAddressController =
      TextEditingController();
  bool _isSaving = false;

  static const _options = [
    (
      key: 'buyer',
      title: 'Buyer',
      subtitle: 'Purchase verified crops & produce directly from farmers',
      icon: Icons.shopping_bag_rounded,
    ),
    (
      key: 'seller',
      title: 'Seller',
      subtitle: 'Sell seeds, fertilisers, agri-inputs or produce',
      icon: Icons.storefront_rounded,
    ),
    (
      key: 'service_provider',
      title: 'Service Provider',
      subtitle: 'Transport, cold storage, soil testing, drones or labour',
      icon: Icons.local_shipping_rounded,
    ),
    (
      key: 'technology_partner',
      title: 'Technology Partner',
      subtitle: 'IoT sensors, weather devices, farm automation or software',
      icon: Icons.memory_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = AuthService.instance.currentUser;
    if (user != null) {
      _merchantTypes.addAll(user.merchantTypes);
      _businessNameController.text = user.businessName;
      _businessAddressController.text = user.businessAddress;
    }
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessAddressController.dispose();
    super.dispose();
  }

  void _finish() {
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _save() async {
    if (_merchantTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one merchant type.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await AuthService.instance.updateCategories(
        merchantTypes: _merchantTypes.toList(),
        businessName: _businessNameController.text.trim(),
        businessAddress: _businessAddressController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Merchant profile saved!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      _finish();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Merchant Type'),
        actions: [
          if (widget.isOnboarding)
            TextButton(
              onPressed: _isSaving ? null : _finish,
              child: const Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentMint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.business_center_rounded,
                    color: AppColors.primaryDarkGreen,
                    size: 22,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Select your merchant role(s) so EST Agrx can match you with verified farmers and services.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDarkGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose Merchant Category',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'You can select more than one option if applicable.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ..._options.map((opt) {
              final selected = _merchantTypes.contains(opt.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SelectableListCard(
                  title: opt.title,
                  subtitle: opt.subtitle,
                  icon: opt.icon,
                  selected: selected,
                  multiSelect: true,
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _merchantTypes.remove(opt.key);
                      } else {
                        _merchantTypes.add(opt.key);
                      }
                    });
                  },
                ),
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'Business Details (Optional)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _businessNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Business / Company Name',
                prefixIcon: Icon(
                  Icons.business_rounded,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _businessAddressController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Business Address / City',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primaryGreen,
                ),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_rounded),
              label: Text(
                _isSaving
                    ? 'Saving...'
                    : (widget.isOnboarding
                        ? 'Save & Continue'
                        : 'Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTabPill extends StatelessWidget {
  const _StepTabPill({
    required this.stepNumber,
    required this.label,
    required this.active,
    required this.completed,
    required this.onTap,
  });

  final String stepNumber;
  final String label;
  final bool active;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = active
        ? AppColors.primaryDarkGreen
        : (completed ? AppColors.accentMint : AppColors.scaffoldBackground);
    final fg = active
        ? Colors.white
        : (completed ? AppColors.primaryDarkGreen : AppColors.textSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? AppColors.primaryDarkGreen
                : (completed
                    ? AppColors.primaryLightGreen
                    : AppColors.borderLight),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? Colors.white.withValues(alpha: 0.22)
                    : (completed
                        ? AppColors.primaryGreen
                        : AppColors.borderLight),
              ),
              child: completed && !active
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: Colors.white)
                  : Text(
                      stepNumber,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryDarkGreen : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(16),
      elevation: selected ? 3 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  selected ? AppColors.primaryDarkGreen : AppColors.divider,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.18)
                      : AppColors.accentMint,
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: selected ? Colors.white : AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.85)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableListCard extends StatelessWidget {
  const _SelectableListCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.multiSelect = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool multiSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryDarkGreen : AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      elevation: selected ? 2.5 : 0.8,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  selected ? AppColors.primaryDarkGreen : AppColors.divider,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.18)
                      : AppColors.accentMint,
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: selected ? Colors.white : AppColors.primaryGreen,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected
                            ? Colors.white.withValues(alpha: 0.85)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? (multiSelect
                        ? Icons.check_box_rounded
                        : Icons.radio_button_checked_rounded)
                    : (multiSelect
                        ? Icons.check_box_outline_blank_rounded
                        : Icons.radio_button_off_rounded),
                color: selected ? Colors.white : AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
