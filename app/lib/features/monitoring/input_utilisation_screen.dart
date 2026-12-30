import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/config/api_config.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/field_service.dart';
import '../../core/services/input_service.dart';
import '../../core/theme/app_colors.dart';

/// Picks one or more images from Camera or Gallery (`pickMultiImage`) and
/// uploads them to `POST /api/inputs/upload-multiple` (saved in backend/uploads/).
Future<List<String>> _pickAndUploadMultiplePhotos(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          ListTile(
            leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primaryGreen),
            title: const Text('Take Photo (Camera)'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: AppColors.primaryGreen),
            title: const Text('Select Multiple from Gallery'),
            onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (source == null) return [];
  try {
    final picker = ImagePicker();
    final files = source == ImageSource.camera
        ? [
            ?(await picker.pickImage(
              source: ImageSource.camera,
              maxWidth: 1280,
              imageQuality: 78,
            )),
          ]
        : await picker.pickMultiImage(
            maxWidth: 1280,
            imageQuality: 78,
          );

    if (files.isEmpty) return [];

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Uploading ${files.length} photo(s)...'),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }

    final uploaded = await InputService.instance.uploadPhotos(
      files.map((f) => f.path).toList(),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${uploaded.length} photo(s) uploaded!'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
    return uploaded;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return [];
  }
}

/// Shows a full-screen swipeable gallery when tapping a card thumbnail.
void _openPhotoGallery(BuildContext context, List<String> photos) {
  if (photos.isEmpty) return;
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          SizedBox(
            height: 420,
            child: PageView.builder(
              itemCount: photos.length,
              itemBuilder: (context, i) => InteractiveViewer(
                child: Center(
                  child: _buildRawImage(photos[i], fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
          if (photos.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Text(
                'Swipe to view all ${photos.length} photos',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
        ],
      ),
    ),
  );
}

Widget _buildRawImage(String photoUrl, {BoxFit fit = BoxFit.cover, double? size}) {
  if (photoUrl.startsWith('data:image/')) {
    try {
      final raw = photoUrl.contains(',') ? photoUrl.split(',').last : photoUrl;
      final bytes = base64Decode(raw);
      return Image.memory(bytes, width: size, height: size, fit: fit);
    } catch (_) {
      return _brokenThumb(size ?? 56);
    }
  }
  return Image.network(
    ApiConfig.resolveMediaUrl(photoUrl),
    width: size,
    height: size,
    fit: fit,
    errorBuilder: (context, error, stackTrace) => _brokenThumb(size ?? 56),
  );
}

/// Renders thumbnail with optional `+N` count badge and tap-to-open gallery.
Widget _buildPhotoThumbnail(
  List<String> photoUrls, {
  double size = 56,
  BuildContext? context,
}) {
  if (photoUrls.isEmpty) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.accentMint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.image_outlined, color: AppColors.primaryGreen, size: 24),
    );
  }
  final thumb = Stack(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _buildRawImage(photoUrls.first, size: size, fit: BoxFit.cover),
      ),
      if (photoUrls.length > 1)
        Positioned(
          right: 3,
          bottom: 3,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '+${photoUrls.length - 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
    ],
  );
  if (context == null) return thumb;
  return GestureDetector(
    onTap: () => _openPhotoGallery(context, photoUrls),
    child: thumb,
  );
}

Widget _brokenThumb(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.accentMint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.broken_image_outlined, color: AppColors.textHint),
    );

Future<bool> _confirmDelete(BuildContext context, String title) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete Entry?'),
      content: Text('Are you sure you want to delete "$title"?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return res == true;
}

Future<String> _pickDate(BuildContext context, String current) async {
  final parsed = DateTime.tryParse(current) ?? DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: parsed,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
  );
  if (picked == null) return current;
  return picked.toIso8601String().split('T').first;
}

InputDecoration _compactDropdownDecoration(String label) {
  return InputDecoration(
    labelText: label,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
  );
}

class _DateFieldTile extends StatelessWidget {
  const _DateFieldTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
        ),
        child: Text(value, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}

class _MultiPhotoUploadBox extends StatelessWidget {
  const _MultiPhotoUploadBox({
    required this.label,
    required this.photoUrls,
    required this.requiredBadge,
    required this.onAdd,
    required this.onRemoveAt,
  });

  final String label;
  final List<String> photoUrls;
  final bool requiredBadge;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemoveAt;

  @override
  Widget build(BuildContext context) {
    final hasPhotos = photoUrls.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.subtleGreenTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasPhotos ? AppColors.primaryLightGreen : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label + (requiredBadge ? ' *' : ''),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      hasPhotos
                          ? '${photoUrls.length} photo(s) attached'
                          : 'Upload 1 or more photos',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_a_photo_rounded, size: 17),
                label: Text(hasPhotos ? 'Add More' : 'Upload'),
              ),
            ],
          ),
          if (hasPhotos) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photoUrls.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _buildRawImage(photoUrls[i], size: 60, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: GestureDetector(
                        onTap: () => onRemoveAt(i),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color ?? AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                color: color ?? AppColors.textSecondary,
                fontWeight: color != null ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesBox extends StatelessWidget {
  const _NotesBox({required this.notes});
  final String notes;

  @override
  Widget build(BuildContext context) {
    if (notes.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.subtleGreenTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.notes_rounded, size: 14, color: AppColors.primaryGreen),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              notes,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardActions extends StatelessWidget {
  const _CardActions({required this.onEdit, required this.onDelete});
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: const Text('Edit'),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: AppColors.primaryGreen,
          ),
        ),
        TextButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline_rounded, size: 16),
          label: const Text('Delete'),
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: AppColors.error,
          ),
        ),
      ],
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({
    required this.text,
    this.bg = AppColors.accentMint,
    this.fg = AppColors.primaryDarkGreen,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// High-contrast reusable choice chip (dark green selected background + white text).
class _FilterChoiceChip extends StatelessWidget {
  const _FilterChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedColor = AppColors.primaryGreen,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color selectedColor;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: selectedColor,
      backgroundColor: AppColors.surfaceWhite,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
      side: BorderSide(
        color: selected ? selectedColor : AppColors.borderLight,
      ),
      onSelected: (_) => onSelected(),
    );
  }
}

/// Main Agriculture Input Utilisation Hub (Page 5 layout)
class InputUtilisationScreen extends StatefulWidget {
  const InputUtilisationScreen({super.key});

  @override
  State<InputUtilisationScreen> createState() => _InputUtilisationScreenState();
}

class _InputUtilisationScreenState extends State<InputUtilisationScreen> {
  InputSummary _summary = InputSummary.empty();
  List<InputItem> _allRecords = [];
  MappedField? _myField;
  bool _isLoading = true;

  String get _currencyCode => InputService.currencyForCountry(
        AuthService.instance.currentUser?.countryIsoCode ?? '',
      );
  String get _currencySymbol => InputService.currencySymbol(_currencyCode);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        InputService.instance.fetchInputs(),
        FieldService.instance.fetchMyField(),
      ]);
      if (!mounted) return;
      final inputRes = results[0] as InputListResult;
      final field = results[1] as MappedField?;
      setState(() {
        _summary = inputRes.summary;
        _allRecords = inputRes.records;
        _myField = field;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final counts = _summary.counts;
    final fieldLabel = _myField != null
        ? '${_myField!.fieldName} (${_myField!.areaAcres.toStringAsFixed(2)} acres)'
        : 'My Field';
    final bills = _allRecords.where((r) => r.category == 'procurement').toList();

    final cards = [
      (
        title: 'Seed Passport',
        count: '${counts['seed'] ?? 0} logs',
        image: Image.asset('assets/images/input_seed.jpg', fit: BoxFit.contain),
        onTap: () => _push(_SeedPassportScreen(currencyCode: _currencyCode, fieldLabel: fieldLabel)),
      ),
      (
        title: 'Fertiliser Log',
        count: '${counts['fertiliser'] ?? 0} logs',
        image: Image.asset('assets/images/input_fertiliser.jpg', fit: BoxFit.contain),
        onTap: () => _push(_FertiliserLogScreen(currencyCode: _currencyCode)),
      ),
      (
        title: 'Pesticide Tracker',
        count: '${counts['pesticide'] ?? 0} logs',
        image: const _ProIconBadge(
          icon: Icons.verified_user_rounded,
          secondaryIcon: Icons.sanitizer_rounded,
          startColor: Color(0xFFE65100),
          endColor: Color(0xFFF57C00),
        ),
        onTap: () => _push(_PesticideTrackerScreen(currencyCode: _currencyCode)),
      ),
      (
        title: 'Bio-Input Register',
        count: '${counts['bio_input'] ?? 0} logs',
        image: Image.asset('assets/images/input_bio.jpg', fit: BoxFit.contain),
        onTap: () => _push(_BioInputRegisterScreen(currencyCode: _currencyCode)),
      ),
      (
        title: 'Input Cost Ledger',
        count: '$_currencySymbol${_summary.totalCost.toStringAsFixed(0)}',
        image: Image.asset('assets/images/input_cost.jpg', fit: BoxFit.contain),
        onTap: () => _push(_InputCostLedgerScreen(currencyCode: _currencyCode, existingBills: bills)),
      ),
      (
        title: 'Procurement Link',
        count: '${counts['procurement'] ?? 0} bills',
        image: Image.asset('assets/images/input_procurement.jpg', fit: BoxFit.contain),
        onTap: () => _push(_ProcurementLinkScreen(currencyCode: _currencyCode)),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.accentMint,
      appBar: AppBar(
        title: const Text('Input Utilisation'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadData),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ClipPath(
                clipper: _CurvedBottomClipper(),
                child: SizedBox(
                  height: 168,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/images/aiu_image.jpg', fit: BoxFit.cover),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black.withValues(alpha: 0.62), Colors.transparent],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 24,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total Input Spend',
                                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  '$_currencySymbol${_summary.totalCost.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                '${_summary.totalRecords} Total Logs',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDarkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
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
                        onTap: item.onTap,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.divider, width: 0.9),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(child: Padding(padding: const EdgeInsets.all(4), child: item.image)),
                              const SizedBox(height: 6),
                              Text(
                                item.title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 3),
                              _BadgePill(text: item.count),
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

class _ProIconBadge extends StatelessWidget {
  const _ProIconBadge({
    required this.icon,
    required this.startColor,
    required this.endColor,
    this.secondaryIcon,
  });

  final IconData icon;
  final IconData? secondaryIcon;
  final Color startColor;
  final Color endColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 72,
        height: 72,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 66,
              height: 66,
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
              child: Icon(
                secondaryIcon ?? icon,
                color: Colors.white,
                size: 32,
              ),
            ),
            if (secondaryIcon != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: startColor, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 14, color: startColor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CurvedBottomClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..lineTo(0, size.height - 18)
      ..quadraticBezierTo(size.width * 0.5, size.height + 12, size.width, size.height - 18)
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// =============================================================================
// 1. SEED PASSPORT SCREEN (Consistent FAB + Edit/Delete + Rich Info Tile)
// =============================================================================
class _SeedPassportScreen extends StatefulWidget {
  const _SeedPassportScreen({required this.currencyCode, required this.fieldLabel});
  final String currencyCode;
  final String fieldLabel;

  @override
  State<_SeedPassportScreen> createState() => _SeedPassportScreenState();
}

class _SeedPassportScreenState extends State<_SeedPassportScreen> {
  List<InputItem> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs(category: 'seed');
      if (!mounted) return;
      setState(() {
        _records = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({InputItem? existing}) async {
    final crops = ['Wheat', 'Rice', 'Maize', 'Cotton', 'Soybean', 'Pulses', 'Vegetables', 'Other'];
    String cropType = existing?.cropType.isNotEmpty == true ? existing!.cropType : crops.first;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final brandCtrl = TextEditingController(text: existing?.brandOrSupplier ?? '');
    final batchCtrl = TextEditingController(text: existing?.batchNumber ?? '');
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final costCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String seedType = existing?.subType.isNotEmpty == true ? existing!.subType : 'Organic';
    String unit = existing?.unit.isNotEmpty == true ? existing!.unit : 'kg';
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    List<String> photoUrls = List<String>.from(existing?.photoUrls ?? []);
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Seed Passport' : 'Edit Seed Passport',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: crops.contains(cropType) ? cropType : 'Other',
                  decoration: _compactDropdownDecoration('Crop Type'),
                  items: crops.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => cropType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Seed Variety / Brand Name*')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Organic', 'Non-Organic', 'Hybrid'].map((t) {
                    return _FilterChoiceChip(
                      label: t,
                      selected: seedType == t,
                      onSelected: () => setS(() => seedType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity Used'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ['kg', 'gm', 'packets'].contains(unit) ? unit : 'kg',
                        decoration: _compactDropdownDecoration('Unit'),
                        items: const ['kg', 'gm', 'packets']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _DateFieldTile(
                  label: 'Sowing Date',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Source (Shop / Company)')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Batch / Lot No.'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Cost (${widget.currencyCode})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MultiPhotoUploadBox(
                  label: 'Seed Packet Photos',
                  photoUrls: photoUrls,
                  requiredBadge: false,
                  onAdd: () async {
                    final added = await _pickAndUploadMultiplePhotos(ctx);
                    if (added.isNotEmpty) setS(() => photoUrls.addAll(added));
                  },
                  onRemoveAt: (i) => setS(() => photoUrls.removeAt(i)),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: 'seed',
                              cropType: cropType,
                              subType: seedType,
                              title: titleCtrl.text.trim(),
                              brandOrSupplier: brandCtrl.text.trim(),
                              batchNumber: batchCtrl.text.trim(),
                              quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                              unit: unit,
                              cost: double.tryParse(costCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              applicationDate: date,
                              isOrganic: seedType == 'Organic',
                              photoUrls: photoUrls,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setS(() => saving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
                              );
                            }
                          }
                        },
                  child: Text(existing == null ? 'Save Seed Passport' : 'Update Seed Passport'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final sym = InputService.currencySymbol(widget.currencyCode);
    final allOrganic = _records.isNotEmpty && _records.every((r) => r.isOrganic);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Seed Passport')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Seed'),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.landscape_rounded, color: AppColors.primaryGreen),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(widget.fieldLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                ),
                _BadgePill(
                  text: _records.isEmpty ? 'No Seeds' : (allOrganic ? 'Organic' : 'Mixed / Non-Organic'),
                  bg: allOrganic ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                  fg: allOrganic ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : _records.isEmpty
                    ? _emptyState('No seed passport entries yet', 'Tap + Add Seed to register your seeds.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: _records.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = _records[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoThumbnail(r.photoUrls, size: 58, context: context),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(r.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                                              ),
                                              _BadgePill(
                                                text: r.subType.isNotEmpty ? r.subType : (r.isOrganic ? 'Organic' : 'Non-Organic'),
                                                bg: r.isOrganic ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                                                fg: r.isOrganic ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
                                              ),
                                            ],
                                          ),
                                          if (r.cropType.isNotEmpty)
                                            _InfoRow(icon: Icons.eco_outlined, text: 'Crop: ${r.cropType}'),
                                          _InfoRow(icon: Icons.scale_outlined, text: 'Qty: ${r.quantity} ${r.unit}  •  $sym${r.cost.toStringAsFixed(2)}'),
                                          _InfoRow(icon: Icons.calendar_today_outlined, text: 'Sown: ${r.applicationDate}'),
                                          if (r.brandOrSupplier.isNotEmpty)
                                            _InfoRow(icon: Icons.storefront_outlined, text: 'Source: ${r.brandOrSupplier}'),
                                          if (r.batchNumber.isNotEmpty)
                                            _InfoRow(icon: Icons.confirmation_number_outlined, text: 'Batch/Lot: ${r.batchNumber}'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _NotesBox(notes: r.notes),
                                const Divider(height: 16, color: AppColors.divider),
                                _CardActions(
                                  onEdit: () => _openForm(existing: r),
                                  onDelete: () async {
                                    if (await _confirmDelete(context, r.title)) {
                                      await InputService.instance.deleteInput(r.id);
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 2. FERTILISER LOG SCREEN (Edit + Delete + Consistent FAB + Rich Cards)
// =============================================================================
class _FertiliserLogScreen extends StatefulWidget {
  const _FertiliserLogScreen({required this.currencyCode});
  final String currencyCode;

  @override
  State<_FertiliserLogScreen> createState() => _FertiliserLogScreenState();
}

class _FertiliserLogScreenState extends State<_FertiliserLogScreen> {
  List<InputItem> _records = [];
  String _filter = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs(category: 'fertiliser');
      if (!mounted) return;
      setState(() {
        _records = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<InputItem> get _filtered =>
      _filter == 'All' ? _records : _records.where((r) => r.subType == _filter).toList();

  Future<void> _openForm({InputItem? existing}) async {
    final presets = ['Urea', 'DAP', 'NPK 19-19-19', 'Vermicompost', 'Potash', 'Compost', 'Custom'];
    final methods = ['Broadcasting', 'Drip', 'Foliar Spray', 'Soil Mix'];
    final isPreset = existing != null && presets.contains(existing.title);
    String selectedPreset = existing == null
        ? presets.first
        : (isPreset ? existing.title : 'Custom');
    final customCtrl = TextEditingController(text: isPreset ? '' : (existing?.title ?? ''));
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final costCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String categoryType = existing?.subType.isNotEmpty == true ? existing!.subType : 'Organic';
    String unit = existing?.unit.isNotEmpty == true ? existing!.unit : 'kg';
    String method = existing?.applicationMethod.isNotEmpty == true && methods.contains(existing!.applicationMethod)
        ? existing.applicationMethod
        : methods.first;
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    List<String> photoUrls = List<String>.from(existing?.photoUrls ?? []);
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Log Fertiliser' : 'Edit Fertiliser Log', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _DateFieldTile(
                  label: 'Application Date',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: selectedPreset,
                  decoration: _compactDropdownDecoration('Fertiliser Name'),
                  items: presets.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => selectedPreset = v);
                  },
                ),
                if (selectedPreset == 'Custom') ...[
                  const SizedBox(height: 10),
                  TextField(controller: customCtrl, decoration: const InputDecoration(labelText: 'Custom Fertiliser Name*')),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Organic', 'Chemical'].map((t) {
                    return _FilterChoiceChip(
                      label: t,
                      selected: categoryType == t,
                      selectedColor: t == 'Chemical' ? AppColors.warning : AppColors.primaryGreen,
                      onSelected: () => setS(() => categoryType = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity Applied'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ['kg', 'litres', 'bags'].contains(unit) ? unit : 'kg',
                        decoration: _compactDropdownDecoration('Unit'),
                        items: const ['kg', 'litres', 'bags']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: method,
                  decoration: _compactDropdownDecoration('Application Method'),
                  items: methods.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => method = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'Cost (${widget.currencyCode})'),
                ),
                const SizedBox(height: 10),
                _MultiPhotoUploadBox(
                  label: 'Bag / Application Photos',
                  photoUrls: photoUrls,
                  requiredBadge: false,
                  onAdd: () async {
                    final added = await _pickAndUploadMultiplePhotos(ctx);
                    if (added.isNotEmpty) setS(() => photoUrls.addAll(added));
                  },
                  onRemoveAt: (i) => setS(() => photoUrls.removeAt(i)),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = selectedPreset == 'Custom' ? customCtrl.text.trim() : selectedPreset;
                          if (name.isEmpty) return;
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: 'fertiliser',
                              subType: categoryType,
                              title: name,
                              quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                              unit: unit,
                              applicationMethod: method,
                              cost: double.tryParse(costCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              applicationDate: date,
                              isOrganic: categoryType == 'Organic',
                              photoUrls: photoUrls,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } finally {
                            if (ctx.mounted) setS(() => saving = false);
                          }
                        },
                  child: Text(existing == null ? 'Save Entry' : 'Update Entry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final sym = InputService.currencySymbol(widget.currencyCode);
    final list = _filtered;
    final totalQty = list.fold<double>(0, (sum, e) => sum + e.quantity);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Fertiliser Log'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            onSelected: (v) => setState(() => _filter = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'All', child: Text('All')),
              PopupMenuItem(value: 'Organic', child: Text('Organic')),
              PopupMenuItem(value: 'Chemical', child: Text('Chemical')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log Fertiliser'),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: AppColors.accentMint, borderRadius: BorderRadius.circular(12)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('Total Entries: ${list.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Total Qty: ${totalQty.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : list.isEmpty
                    ? _emptyState('No fertiliser logs yet', 'Tap + Log Fertiliser to record an application.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 88),
                        itemCount: list.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = list[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoThumbnail(r.photoUrls, size: 54, context: context),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                                              _BadgePill(
                                                text: r.subType.isNotEmpty ? r.subType : 'Organic',
                                                bg: r.isOrganic ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                                                fg: r.isOrganic ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
                                              ),
                                            ],
                                          ),
                                          _InfoRow(icon: Icons.calendar_today_outlined, text: 'Date: ${r.applicationDate}'),
                                          _InfoRow(icon: Icons.scale_outlined, text: 'Qty: ${r.quantity} ${r.unit}  •  $sym${r.cost.toStringAsFixed(2)}'),
                                          if (r.applicationMethod.isNotEmpty)
                                            _InfoRow(icon: Icons.water_drop_outlined, text: 'Method: ${r.applicationMethod}'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _NotesBox(notes: r.notes),
                                const Divider(height: 16, color: AppColors.divider),
                                _CardActions(
                                  onEdit: () => _openForm(existing: r),
                                  onDelete: () async {
                                    if (await _confirmDelete(context, r.title)) {
                                      await InputService.instance.deleteInput(r.id);
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 3. PESTICIDE TRACKER SCREEN (Warning Banner + Mandatory Upload + Edit/Delete)
// =============================================================================
class _PesticideTrackerScreen extends StatefulWidget {
  const _PesticideTrackerScreen({required this.currencyCode});
  final String currencyCode;

  @override
  State<_PesticideTrackerScreen> createState() => _PesticideTrackerScreenState();
}

class _PesticideTrackerScreenState extends State<_PesticideTrackerScreen> {
  List<InputItem> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs(category: 'pesticide');
      if (!mounted) return;
      setState(() {
        _records = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({InputItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.title ?? '');
    final pestCtrl = TextEditingController(text: existing?.targetPest ?? '');
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final costCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final safeDaysCtrl = TextEditingController(
      text: existing?.safeHarvestDays != null ? existing!.safeHarvestDays.toString() : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String type = existing?.subType.isNotEmpty == true ? existing!.subType : 'Bio-Pesticide';
    String unit = existing?.unit.isNotEmpty == true ? existing!.unit : 'ml';
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    List<String> photoUrls = List<String>.from(existing?.photoUrls ?? []);
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add Pesticide Log' : 'Edit Pesticide Log', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _DateFieldTile(
                  label: 'Date of Spray',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Pesticide Name*')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Bio-Pesticide', 'Chemical'].map((t) {
                    return _FilterChoiceChip(
                      label: t,
                      selected: type == t,
                      selectedColor: t == 'Chemical' ? AppColors.warning : AppColors.primaryGreen,
                      onSelected: () => setS(() => type = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity / Dosage'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ['ml', 'L', 'gm'].contains(unit) ? unit : 'ml',
                        decoration: _compactDropdownDecoration('Unit'),
                        items: const ['ml', 'L', 'gm']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: pestCtrl, decoration: const InputDecoration(labelText: 'Target Pest / Reason (e.g. Aphids)')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: safeDaysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Safe Harvest Days'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Cost (${widget.currencyCode})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MultiPhotoUploadBox(
                  label: 'Bottle Label / Spray Photos',
                  photoUrls: photoUrls,
                  requiredBadge: true,
                  onAdd: () async {
                    final added = await _pickAndUploadMultiplePhotos(ctx);
                    if (added.isNotEmpty) setS(() => photoUrls.addAll(added));
                  },
                  onRemoveAt: (i) => setS(() => photoUrls.removeAt(i)),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          if (photoUrls.isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Photo upload is mandatory for pesticide traceability.'),
                                backgroundColor: AppColors.warning,
                              ),
                            );
                            return;
                          }
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: 'pesticide',
                              subType: type,
                              title: nameCtrl.text.trim(),
                              targetPest: pestCtrl.text.trim(),
                              quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                              unit: unit,
                              cost: double.tryParse(costCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              applicationDate: date,
                              safeHarvestDays: int.tryParse(safeDaysCtrl.text.trim()),
                              isOrganic: type == 'Bio-Pesticide',
                              photoUrls: photoUrls,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } finally {
                            if (ctx.mounted) setS(() => saving = false);
                          }
                        },
                  child: Text(existing == null ? 'Save Pesticide Log' : 'Update Pesticide Log'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final sym = InputService.currencySymbol(widget.currencyCode);
    final hasChemical = _records.any((r) => r.subType == 'Chemical' || !r.isOrganic);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Pesticide Tracker')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Spray Log'),
      ),
      body: Column(
        children: [
          if (hasChemical)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFCA28)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Color(0xFFEF6C00)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chemical pesticide logs may affect Organic certification eligibility.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF6D4C00)),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : _records.isEmpty
                    ? _emptyState('No pesticide spray logs', 'Tap + Add Spray Log with a bottle/field photo.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                        itemCount: _records.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = _records[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoThumbnail(r.photoUrls, size: 58, context: context),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                                              _BadgePill(
                                                text: r.subType.isNotEmpty ? r.subType : 'Spray',
                                                bg: r.isOrganic ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                                                fg: r.isOrganic ? const Color(0xFF2E7D32) : const Color(0xFFEF6C00),
                                              ),
                                            ],
                                          ),
                                          _InfoRow(icon: Icons.calendar_today_outlined, text: 'Spray Date: ${r.applicationDate}'),
                                          _InfoRow(icon: Icons.science_outlined, text: 'Dosage: ${r.quantity} ${r.unit}  •  $sym${r.cost.toStringAsFixed(2)}'),
                                          if (r.targetPest.isNotEmpty)
                                            _InfoRow(icon: Icons.bug_report_outlined, text: 'Target Pest: ${r.targetPest}'),
                                          if (r.safeHarvestDays != null)
                                            _InfoRow(
                                              icon: Icons.shield_outlined,
                                              text: 'Safe harvest interval: ${r.safeHarvestDays} days',
                                              color: AppColors.warning,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _NotesBox(notes: r.notes),
                                const Divider(height: 16, color: AppColors.divider),
                                _CardActions(
                                  onEdit: () => _openForm(existing: r),
                                  onDelete: () async {
                                    if (await _confirmDelete(context, r.title)) {
                                      await InputService.instance.deleteInput(r.id);
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. BIO-INPUT REGISTER SCREEN (High-contrast Chips + Edit/Delete)
// =============================================================================
class _BioInputRegisterScreen extends StatefulWidget {
  const _BioInputRegisterScreen({required this.currencyCode});
  final String currencyCode;

  @override
  State<_BioInputRegisterScreen> createState() => _BioInputRegisterScreenState();
}

class _BioInputRegisterScreenState extends State<_BioInputRegisterScreen> {
  List<InputItem> _records = [];
  String _chip = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs(category: 'bio_input');
      if (!mounted) return;
      setState(() {
        _records = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<InputItem> get _filtered =>
      _chip == 'All' ? _records : _records.where((r) => r.subType == _chip || r.formType == _chip).toList();

  Future<void> _openForm({InputItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.title ?? '');
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final costCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String source = existing?.subType.isNotEmpty == true ? existing!.subType : 'Self-Made';
    String formType = existing?.formType.isNotEmpty == true ? existing!.formType : 'Liquid Bio';
    String unit = existing?.unit.isNotEmpty == true ? existing!.unit : 'litres';
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    List<String> photoUrls = List<String>.from(existing?.photoUrls ?? []);
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add Bio-Input' : 'Edit Bio-Input', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Input Name (e.g. Neem Oil, Jeevamrut)*')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Self-Made', 'Purchased'].map((s) {
                    return _FilterChoiceChip(
                      label: s,
                      selected: source == s,
                      onSelected: () => setS(() => source = s),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Liquid Bio', 'Solid Compost'].map((f) {
                    return _FilterChoiceChip(
                      label: f,
                      selected: formType == f,
                      onSelected: () => setS(() => formType = f),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                _DateFieldTile(
                  label: 'Date Applied',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ['litres', 'kg'].contains(unit) ? unit : 'litres',
                        decoration: _compactDropdownDecoration('Unit'),
                        items: const ['litres', 'kg']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: costCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'Cost (${widget.currencyCode})'),
                ),
                const SizedBox(height: 10),
                _MultiPhotoUploadBox(
                  label: 'Bio-Input Photos',
                  photoUrls: photoUrls,
                  requiredBadge: false,
                  onAdd: () async {
                    final added = await _pickAndUploadMultiplePhotos(ctx);
                    if (added.isNotEmpty) setS(() => photoUrls.addAll(added));
                  },
                  onRemoveAt: (i) => setS(() => photoUrls.removeAt(i)),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: 'bio_input',
                              subType: source,
                              formType: formType,
                              title: nameCtrl.text.trim(),
                              quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                              unit: unit,
                              cost: double.tryParse(costCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              applicationDate: date,
                              isOrganic: true,
                              photoUrls: photoUrls,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } finally {
                            if (ctx.mounted) setS(() => saving = false);
                          }
                        },
                  child: Text(existing == null ? 'Save Bio-Input' : 'Update Bio-Input'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final sym = InputService.currencySymbol(widget.currencyCode);
    final chips = ['All', 'Liquid Bio', 'Solid Compost', 'Self-Made', 'Purchased'];
    final list = _filtered;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Bio-Input Register')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Bio-Input'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: chips.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _FilterChoiceChip(
                    label: c,
                    selected: _chip == c,
                    onSelected: () => setState(() => _chip = c),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : list.isEmpty
                    ? _emptyState('No bio-inputs recorded', 'Tap + Add Bio-Input to log natural inputs.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: list.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = list[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoThumbnail(r.photoUrls, size: 54, context: context),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                                              _BadgePill(text: r.subType.isNotEmpty ? r.subType : 'Bio'),
                                            ],
                                          ),
                                          if (r.formType.isNotEmpty)
                                            _InfoRow(icon: Icons.category_outlined, text: 'Type: ${r.formType}'),
                                          _InfoRow(icon: Icons.calendar_today_outlined, text: 'Date: ${r.applicationDate}'),
                                          _InfoRow(icon: Icons.scale_outlined, text: 'Qty: ${r.quantity} ${r.unit}  •  $sym${r.cost.toStringAsFixed(2)}'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _NotesBox(notes: r.notes),
                                const Divider(height: 16, color: AppColors.divider),
                                _CardActions(
                                  onEdit: () => _openForm(existing: r),
                                  onDelete: () async {
                                    if (await _confirmDelete(context, r.title)) {
                                      await InputService.instance.deleteInput(r.id);
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 5. INPUT COST LEDGER SCREEN (Manual Expenses + Edit/Delete + Payment Chips)
// =============================================================================
class _InputCostLedgerScreen extends StatefulWidget {
  const _InputCostLedgerScreen({required this.currencyCode, required this.existingBills});
  final String currencyCode;
  final List<InputItem> existingBills;

  @override
  State<_InputCostLedgerScreen> createState() => _InputCostLedgerScreenState();
}

class _InputCostLedgerScreenState extends State<_InputCostLedgerScreen> {
  InputSummary _summary = InputSummary.empty();
  List<InputItem> _records = [];
  bool _loading = true;

  String get _sym => InputService.currencySymbol(widget.currencyCode);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs();
      if (!mounted) return;
      setState(() {
        _summary = res.summary;
        _records = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({InputItem? existing}) async {
    final cats = ['seed', 'fertiliser', 'pesticide', 'bio_input', 'labour', 'other'];
    String cat = existing != null && cats.contains(existing.category) ? existing.category : 'labour';
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String mode = existing?.paymentMode.isNotEmpty == true ? existing!.paymentMode : 'Cash';
    int? linkedBillId = existing?.linkedBillId;
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add Expense' : 'Edit Expense', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: cat,
                  decoration: _compactDropdownDecoration('Category'),
                  items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c.replaceAll('_', ' ').toUpperCase()))).toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => cat = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Item / Description*')),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'Amount ($_sym)*'),
                ),
                const SizedBox(height: 10),
                _DateFieldTile(
                  label: 'Date',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Cash', 'Online / UPI', 'Credit'].map((m) {
                    return _FilterChoiceChip(
                      label: m,
                      selected: mode == m,
                      onSelected: () => setS(() => mode = m),
                    );
                  }).toList(),
                ),
                if (widget.existingBills.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    isExpanded: true,
                    initialValue: widget.existingBills.any((b) => b.id == linkedBillId) ? linkedBillId : null,
                    decoration: _compactDropdownDecoration('Link Procurement Bill (Optional)'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('None')),
                      ...widget.existingBills.map(
                        (b) => DropdownMenuItem<int?>(
                          value: b.id,
                          child: Text('${b.title} (${b.brandOrSupplier})', overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setS(() => linkedBillId = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: cat,
                              title: titleCtrl.text.trim(),
                              cost: double.tryParse(amountCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              paymentMode: mode,
                              linkedBillId: linkedBillId,
                              applicationDate: date,
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } finally {
                            if (ctx.mounted) setS(() => saving = false);
                          }
                        },
                  child: Text(existing == null ? 'Save Expense' : 'Update Expense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = _summary.costByCategory;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: Text('Input Cost Ledger ($_sym)')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Expense'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(colors: [AppColors.primaryDarkGreen, AppColors.primaryGreen]),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Spent', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(
                        '$_sym${_summary.totalCost.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _BadgePill(text: 'Seeds: $_sym${(c['seed'] ?? 0).toStringAsFixed(0)}', bg: Colors.white24, fg: Colors.white),
                          _BadgePill(text: 'Fertiliser: $_sym${(c['fertiliser'] ?? 0).toStringAsFixed(0)}', bg: Colors.white24, fg: Colors.white),
                          _BadgePill(text: 'Pesticide: $_sym${(c['pesticide'] ?? 0).toStringAsFixed(0)}', bg: Colors.white24, fg: Colors.white),
                          _BadgePill(text: 'Bio: $_sym${(c['bio_input'] ?? 0).toStringAsFixed(0)}', bg: Colors.white24, fg: Colors.white),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_summary.totalBilledAmount > 0) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.subtleGreenTint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.primaryGreen),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Procurement Bills ($_sym${_summary.totalBilledAmount.toStringAsFixed(0)}) are stored as invoice proof and excluded from Total Spent to avoid double counting.',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ..._records.where((r) => r.category != 'procurement').map((r) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.receipt_long_rounded, color: AppColors.primaryGreen, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                  Text(
                                    '${r.category.replaceAll('_', ' ').toUpperCase()} • ${r.applicationDate}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$_sym${r.cost.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDarkGreen),
                                ),
                                _BadgePill(text: r.paymentMode),
                              ],
                            ),
                          ],
                        ),
                        _NotesBox(notes: r.notes),
                        const Divider(height: 14, color: AppColors.divider),
                        _CardActions(
                          onEdit: () => _openForm(existing: r),
                          onDelete: () async {
                            if (await _confirmDelete(context, r.title)) {
                              await InputService.instance.deleteInput(r.id);
                              _load();
                            }
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

// =============================================================================
// 6. PROCUREMENT LINK SCREEN (Mandatory Bill Upload + Edit/Delete)
// =============================================================================
class _ProcurementLinkScreen extends StatefulWidget {
  const _ProcurementLinkScreen({required this.currencyCode});
  final String currencyCode;

  @override
  State<_ProcurementLinkScreen> createState() => _ProcurementLinkScreenState();
}

class _ProcurementLinkScreenState extends State<_ProcurementLinkScreen> {
  List<InputItem> _bills = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await InputService.instance.fetchInputs(category: 'procurement');
      if (!mounted) return;
      setState(() {
        _bills = res.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({InputItem? existing}) async {
    const types = ['Seed', 'Fertiliser', 'Pesticide', 'Bio-Input'];
    String linkedType = existing?.subType.isNotEmpty == true && types.contains(existing!.subType)
        ? existing.subType
        : 'Seed';
    final itemCtrl = TextEditingController(text: existing?.title ?? '');
    final vendorCtrl = TextEditingController(text: existing?.brandOrSupplier ?? '');
    final invoiceCtrl = TextEditingController(text: existing?.invoiceNumber ?? '');
    final qtyCtrl = TextEditingController(text: existing != null ? existing.quantity.toString() : '');
    final amountCtrl = TextEditingController(text: existing != null ? existing.cost.toString() : '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String unit = existing?.unit.isNotEmpty == true ? existing!.unit : 'kg';
    String date = existing?.applicationDate.isNotEmpty == true
        ? existing!.applicationDate
        : DateTime.now().toIso8601String().split('T').first;
    List<String> billPhotos = List<String>.from(existing?.photoUrls ?? []);
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add Purchase Bill' : 'Edit Purchase Bill', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: linkedType,
                  decoration: _compactDropdownDecoration('Input Category'),
                  items: types.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => linkedType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: itemCtrl, decoration: const InputDecoration(labelText: 'Item Name*')),
                const SizedBox(height: 10),
                TextField(controller: vendorCtrl, decoration: const InputDecoration(labelText: 'Vendor / Supplier Name*')),
                const SizedBox(height: 10),
                _DateFieldTile(
                  label: 'Purchase Date',
                  value: date,
                  onTap: () async {
                    final d = await _pickDate(ctx, date);
                    setS(() => date = d);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity Purchased'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: ['kg', 'quintal', 'bags', 'litres'].contains(unit) ? unit : 'kg',
                        decoration: _compactDropdownDecoration('Unit'),
                        items: const ['kg', 'quintal', 'bags', 'litres']
                            .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setS(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: invoiceCtrl, decoration: const InputDecoration(labelText: 'Invoice / Bill No.'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Total (${widget.currencyCode})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MultiPhotoUploadBox(
                  label: 'Invoice / Bill Copy Photos',
                  photoUrls: billPhotos,
                  requiredBadge: true,
                  onAdd: () async {
                    final added = await _pickAndUploadMultiplePhotos(ctx);
                    if (added.isNotEmpty) setS(() => billPhotos.addAll(added));
                  },
                  onRemoveAt: (i) => setS(() => billPhotos.removeAt(i)),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (itemCtrl.text.trim().isEmpty || vendorCtrl.text.trim().isEmpty) return;
                          if (billPhotos.isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Uploading the bill/invoice copy is mandatory.'),
                                backgroundColor: AppColors.warning,
                              ),
                            );
                            return;
                          }
                          setS(() => saving = true);
                          try {
                            await InputService.instance.saveInput(
                              id: existing?.id,
                              category: 'procurement',
                              subType: linkedType,
                              title: itemCtrl.text.trim(),
                              brandOrSupplier: vendorCtrl.text.trim(),
                              invoiceNumber: invoiceCtrl.text.trim(),
                              quantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
                              unit: unit,
                              cost: double.tryParse(amountCtrl.text.trim()) ?? 0,
                              currency: widget.currencyCode,
                              applicationDate: date,
                              photoUrls: billPhotos,
                              status: 'ordered',
                              notes: notesCtrl.text.trim(),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } finally {
                            if (ctx.mounted) setS(() => saving = false);
                          }
                        },
                  child: Text(existing == null ? 'Save & Link Bill' : 'Update Bill'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final sym = InputService.currencySymbol(widget.currencyCode);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Procurement Link')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Purchase Bill'),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.accentMint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_user_rounded, color: AppColors.primaryDarkGreen),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Upload purchase bills/invoices to verify your organic & input traceability for buyers.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primaryDarkGreen),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
                : _bills.isEmpty
                    ? _emptyState('No purchase bills uploaded', 'Tap + Add Purchase Bill to attach proof.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: _bills.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final r = _bills[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoThumbnail(r.photoUrls, size: 58, context: context),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(child: Text(r.brandOrSupplier, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                                              const _BadgePill(
                                                text: 'Bill Attached',
                                                bg: Color(0xFFE8F5E9),
                                                fg: Color(0xFF2E7D32),
                                              ),
                                            ],
                                          ),
                                          _InfoRow(icon: Icons.inventory_2_outlined, text: '${r.subType} • ${r.title}'),
                                          _InfoRow(icon: Icons.calendar_today_outlined, text: 'Date: ${r.applicationDate}'),
                                          _InfoRow(icon: Icons.scale_outlined, text: 'Qty: ${r.quantity} ${r.unit}  •  $sym${r.cost.toStringAsFixed(2)}'),
                                          if (r.invoiceNumber.isNotEmpty)
                                            _InfoRow(icon: Icons.receipt_outlined, text: 'Invoice: ${r.invoiceNumber}'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                _NotesBox(notes: r.notes),
                                const Divider(height: 16, color: AppColors.divider),
                                _CardActions(
                                  onEdit: () => _openForm(existing: r),
                                  onDelete: () async {
                                    if (await _confirmDelete(context, r.title)) {
                                      await InputService.instance.deleteInput(r.id);
                                      _load();
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

Widget _emptyState(String title, String subtitle) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 52, color: AppColors.textHint),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    ),
  );
}
