import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/field_service.dart';
import '../../core/theme/app_colors.dart';

/// REAL Field Mapping Screen matching the meeting requirements:
/// - Farmer taps Point A / B / C / D to capture real phone GPS coordinates
/// - Shows live GPS accuracy (±meters)
/// - Automatically computes polygon area (acres, hectares, m²)
/// - Country-wise Bank / Credit Society selection
/// - Saves & loads field mappings from the MySQL + Sequelize backend.
class FieldMappingScreen extends StatefulWidget {
  const FieldMappingScreen({
    super.key,
    this.isOnboarding = false,
    this.onCompleteOnboarding,
  });

  final bool isOnboarding;
  final VoidCallback? onCompleteOnboarding;

  @override
  State<FieldMappingScreen> createState() => _FieldMappingScreenState();
}

class _FieldMappingScreenState extends State<FieldMappingScreen> {
  final _fieldNameController = TextEditingController(text: 'My Field');
  final List<String> _labels = const ['Point A', 'Point B', 'Point C', 'Point D'];
  final Map<String, FieldPoint> _captured = {};

  String? _capturingLabel;
  String _selectedBank = '';
  bool _isSaving = false;
  bool _isLoadingSaved = true;

  @override
  void initState() {
    super.initState();
    final banks = _countryBanks;
    if (banks.isNotEmpty) {
      _selectedBank = banks.first;
    }
    _loadExistingField();
  }

  @override
  void dispose() {
    _fieldNameController.dispose();
    super.dispose();
  }

  List<String> get _countryBanks {
    final iso = AuthService.instance.currentUser?.countryIsoCode ?? '';
    return FieldService.banksForCountry(iso);
  }

  List<FieldPoint> get _orderedPoints {
    return _labels
        .where((l) => _captured.containsKey(l))
        .map((l) => _captured[l]!)
        .toList();
  }

  double get _areaSqMeters => FieldService.calculateAreaSqMeters(_orderedPoints);
  double get _areaAcres => _areaSqMeters / 4046.8564224;
  double get _areaHectares => _areaSqMeters / 10000.0;

  void _showSnack(String message, {Color color = AppColors.primaryGreen}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _loadExistingField() async {
    final saved = await FieldService.instance.fetchMyField();
    if (!mounted) return;
    if (saved != null) {
      setState(() {
        _fieldNameController.text = saved.fieldName;
        for (final pt in saved.points) {
          _captured[pt.label] = pt;
        }
        if (saved.bankPartner.isNotEmpty) {
          _selectedBank = saved.bankPartner;
        }
      });
    }
    setState(() => _isLoadingSaved = false);
  }

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnack(
        'Please turn on GPS / Location Services.',
        color: AppColors.warning,
      );
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showSnack('Location permission denied.', color: AppColors.error);
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showSnack(
        'Location permission permanently denied. Enable it in Settings.',
        color: AppColors.error,
      );
      return false;
    }
    return true;
  }

  /// High-precision capture: collects up to 5 samples using
  /// `bestForNavigation` and computes an accuracy-weighted average lat/lng.
  Future<void> _captureCorner(String label) async {
    if (_capturingLabel != null) return;
    setState(() => _capturingLabel = label);

    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed) return;

      final samples = <Position>[];
      const maxSamples = 5;

      for (int i = 0; i < maxSamples; i++) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            timeLimit: Duration(seconds: 10),
          ),
        );
        samples.add(pos);
        // If we already got a very tight fix (<= 3.0m) after 3 samples, stop early.
        if (samples.length >= 3 && pos.accuracy <= 3.0) {
          break;
        }
      }

      // Inverse-variance weighted average (1 / accuracy^2)
      double weightSum = 0;
      double latSum = 0;
      double lngSum = 0;
      double bestAccuracy = double.infinity;

      for (final s in samples) {
        final acc = s.accuracy <= 0 ? 1.0 : s.accuracy;
        if (acc < bestAccuracy) bestAccuracy = acc;
        final w = 1.0 / (acc * acc);
        weightSum += w;
        latSum += s.latitude * w;
        lngSum += s.longitude * w;
      }

      final avgLat = latSum / weightSum;
      final avgLng = lngSum / weightSum;

      if (!mounted) return;
      setState(() {
        _captured[label] = FieldPoint(
          label: label,
          lat: avgLat,
          lng: avgLng,
          accuracy: bestAccuracy,
        );
      });
      _showSnack(
        '$label captured (${samples.length} samples, ±${bestAccuracy.toStringAsFixed(1)} m)',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to capture GPS: $e', color: AppColors.error);
    } finally {
      if (mounted) setState(() => _capturingLabel = null);
    }
  }

  /// Manual lat/lng entry dialog (StatefulWidget so controllers dispose safely
  /// after the closing animation completes on iOS/Android).
  Future<void> _editCornerManually(String label) async {
    final result = await showDialog<FieldPoint>(
      context: context,
      builder: (_) => _ManualCoordinatesDialog(
        label: label,
        existing: _captured[label],
      ),
    );

    if (result != null && mounted) {
      setState(() => _captured[label] = result);
      _showSnack('$label updated manually');
    }
  }

  Future<void> _handleSaveField() async {
    final points = _orderedPoints;
    if (points.length < 3) {
      _showSnack(
        'Please tap & capture at least 3 corners (A, B, C) first.',
        color: AppColors.warning,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final saved = await FieldService.instance.saveField(
        fieldName: _fieldNameController.text.trim().isEmpty
            ? 'My Field'
            : _fieldNameController.text.trim(),
        points: points,
        bankPartner: _selectedBank,
      );
      if (!mounted) return;
      _showSnack(
        'Saved "${saved.fieldName}" • ${saved.areaAcres.toStringAsFixed(2)} acres',
      );
      if (widget.isOnboarding) {
        widget.onCompleteOnboarding?.call();
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _resetPoints() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Field Points?'),
        content: const Text(
          'This will clear all captured GPS corner points on this screen. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Points'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _captured.clear());
      _showSnack('Cleared captured points.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = _orderedPoints;
    final hasArea = points.length >= 3;
    final areaSubtitle = hasArea
        ? 'Area: ${_areaAcres.toStringAsFixed(2)} acres (${_areaHectares.toStringAsFixed(2)} ha)'
        : '${points.length}/4 corners captured';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Field Mapping'),
        actions: [
          if (_captured.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Clear points',
              onPressed: _resetPoints,
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoadingSaved
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isOnboarding) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentMint,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.map_rounded,
                              size: 20,
                              color: AppColors.primaryDarkGreen,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Step 2 of 2 • Tap Point A–D at each corner of your field',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDarkGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1. Live Polygon Map Preview
                    _DynamicPolygonMapCard(
                      fieldName: _fieldNameController.text.trim().isEmpty
                          ? 'My Field'
                          : _fieldNameController.text.trim(),
                      areaText: areaSubtitle,
                      points: points,
                    ),
                    const SizedBox(height: 12),

                    // 2. Editable Field Name
                    TextField(
                      controller: _fieldNameController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Field Name',
                        prefixIcon: Icon(
                          Icons.edit_location_alt_rounded,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. Tappable GPS Corner Cards (Point A–D)
                    ..._labels.map((label) {
                      final point = _captured[label];
                      final isBusy = _capturingLabel == label;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TappableCornerCard(
                          label: label,
                          point: point,
                          isCapturing: isBusy,
                          onTap: () => _captureCorner(label),
                          onEditManual: () => _editCornerManually(label),
                        ),
                      );
                    }),

                    // 4. Area Summary Strip when >= 3 points captured
                    if (hasArea) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.accentMint,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primaryLightGreen),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _AreaMetric(
                              label: 'Acres',
                              value: _areaAcres.toStringAsFixed(2),
                            ),
                            _AreaMetric(
                              label: 'Hectares',
                              value: _areaHectares.toStringAsFixed(2),
                            ),
                            _AreaMetric(
                              label: 'Sq. Meters',
                              value: _areaSqMeters.toStringAsFixed(0),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 5. Country-Wise Bank / Credit Society Integration (per meeting)
                    _CountryBankCard(
                      banks: _countryBanks,
                      selectedBank: _selectedBank,
                      onSelect: (bank) => setState(() => _selectedBank = bank),
                    ),
                    const SizedBox(height: 18),

                    // 6. Save / Complete Onboarding Button
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _handleSaveField,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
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
                                ? 'Save & Complete Onboarding'
                                : 'Save Field Mapping'),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _TappableCornerCard extends StatelessWidget {
  const _TappableCornerCard({
    required this.label,
    required this.point,
    required this.isCapturing,
    required this.onTap,
    required this.onEditManual,
  });

  final String label;
  final FieldPoint? point;
  final bool isCapturing;
  final VoidCallback onTap;
  final VoidCallback onEditManual;

  @override
  Widget build(BuildContext context) {
    final hasPoint = point != null;

    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: isCapturing ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasPoint ? AppColors.primaryLightGreen : AppColors.divider,
              width: hasPoint ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                hasPoint
                    ? Icons.location_on_rounded
                    : Icons.add_location_alt_outlined,
                color: hasPoint
                    ? AppColors.primaryGreen
                    : AppColors.textSecondary,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasPoint
                          ? '${point!.lat.toStringAsFixed(6)}, ${point!.lng.toStringAsFixed(6)}'
                          : 'Tap here to capture live GPS location',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: hasPoint
                            ? AppColors.textPrimary
                            : AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCapturing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.primaryGreen,
                  ),
                )
              else ...[
                if (hasPoint)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentMint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      point!.accuracy == 0.0
                          ? 'Manual'
                          : (point!.accuracy != null
                              ? '±${point!.accuracy!.toStringAsFixed(1)}m'
                              : 'Saved'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDarkGreen,
                      ),
                    ),
                  )
                else
                  const Icon(
                    Icons.my_location_rounded,
                    size: 19,
                    color: AppColors.primaryGreen,
                  ),
                IconButton(
                  icon: const Icon(
                    Icons.edit_location_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'Enter lat/lng manually',
                  onPressed: onEditManual,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicPolygonMapCard extends StatelessWidget {
  const _DynamicPolygonMapCard({
    required this.fieldName,
    required this.areaText,
    required this.points,
  });

  final String fieldName;
  final String areaText;
  final List<FieldPoint> points;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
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
            CustomPaint(
              painter: _LiveFieldPolygonPainter(points: points),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: Color(0xFFE53935),
                    size: 36,
                    shadows: [
                      Shadow(
                        color: Colors.black38,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fieldName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                    ),
                  ),
                  Text(
                    areaText,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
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

class _LiveFieldPolygonPainter extends CustomPainter {
  const _LiveFieldPolygonPainter({required this.points});

  final List<FieldPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final terrainPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7CB342), Color(0xFF558B2F)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), terrainPaint);

    // Subtle aerial grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (double x = 0; x < w; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 0; y < h; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    if (points.isEmpty) {
      // Default dashed guide rectangle
      final guideRect = Rect.fromLTRB(w * 0.18, h * 0.22, w * 0.82, h * 0.78);
      canvas.drawRect(
        guideRect,
        Paint()
          ..color = const Color(0xFFFFEB3B).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      return;
    }

    // Scale real GPS lat/lng points into the card bounds
    double minLat = points.first.lat;
    double maxLat = points.first.lat;
    double minLng = points.first.lng;
    double maxLng = points.first.lng;

    for (final p in points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }

    final latSpan = (maxLat - minLat).abs() < 0.00001 ? 0.0001 : maxLat - minLat;
    final lngSpan = (maxLng - minLng).abs() < 0.00001 ? 0.0001 : maxLng - minLng;

    Offset toCanvas(FieldPoint p) {
      final nx = (p.lng - minLng) / lngSpan;
      final ny = 1 - (p.lat - minLat) / latSpan;
      return Offset(w * (0.16 + nx * 0.68), h * (0.18 + ny * 0.64));
    }

    final offsets = points.map(toCanvas).toList();
    if (offsets.length >= 2) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (int i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      if (offsets.length >= 3) {
        path.close();
        canvas.drawPath(
          path,
          Paint()..color = const Color(0xFF2E7D32).withValues(alpha: 0.62),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFFEB3B)
          ..strokeWidth = 3.2
          ..style = PaintingStyle.stroke,
      );
    }

    // Draw corner pins A/B/C/D
    for (int i = 0; i < points.length; i++) {
      final o = offsets[i];
      canvas.drawCircle(o, 13, Paint()..color = AppColors.primaryDarkGreen);
      canvas.drawCircle(
        o,
        13,
        Paint()
          ..color = const Color(0xFFFFEB3B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final letter = points[i].label.replaceFirst('Point ', '');
      final tp = TextPainter(
        text: TextSpan(
          text: letter,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(o.dx - tp.width / 2, o.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _LiveFieldPolygonPainter oldDelegate) => true;
}

class _AreaMetric extends StatelessWidget {
  const _AreaMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDarkGreen,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CountryBankCard extends StatelessWidget {
  const _CountryBankCard({
    required this.banks,
    required this.selectedBank,
    required this.onSelect,
  });

  final List<String> banks;
  final String selectedBank;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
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
          const Row(
            children: [
              Icon(
                Icons.account_balance_rounded,
                size: 20,
                color: AppColors.primaryGreen,
              ),
              SizedBox(width: 8),
              Text(
                'Bank / Credit Society',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: banks.map((bank) {
              final selected = bank == selectedBank;
              return ChoiceChip(
                label: Text(bank),
                selected: selected,
                selectedColor: AppColors.primaryGreen,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
                onSelected: (_) => onSelect(bank),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ManualCoordinatesDialog extends StatefulWidget {
  const _ManualCoordinatesDialog({
    required this.label,
    required this.existing,
  });

  final String label;
  final FieldPoint? existing;

  @override
  State<_ManualCoordinatesDialog> createState() =>
      _ManualCoordinatesDialogState();
}

class _ManualCoordinatesDialogState extends State<_ManualCoordinatesDialog> {
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _latController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.lat.toStringAsFixed(6)
          : '',
    );
    _lngController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.lng.toStringAsFixed(6)
          : '',
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Manual Coordinates • ${widget.label}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _latController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Latitude (-90 to 90)',
              hintText: 'e.g. 28.613900',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lngController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Longitude (-180 to 180)',
              hintText: 'e.g. 77.209000',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final lat = double.tryParse(_latController.text.trim());
            final lng = double.tryParse(_lngController.text.trim());
            if (lat == null ||
                lng == null ||
                lat < -90 ||
                lat > 90 ||
                lng < -180 ||
                lng > 180) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter valid latitude and longitude values.'),
                  backgroundColor: AppColors.error,
                ),
              );
              return;
            }
            Navigator.of(context).pop(
              FieldPoint(
                label: widget.label,
                lat: lat,
                lng: lng,
                accuracy: 0.0,
              ),
            );
          },
          child: const Text('Save Point'),
        ),
      ],
    );
  }
}
