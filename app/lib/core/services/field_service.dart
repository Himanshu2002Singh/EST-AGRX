import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class FieldPoint {
  const FieldPoint({
    required this.label,
    required this.lat,
    required this.lng,
    this.accuracy,
  });

  final String label;
  final double lat;
  final double lng;
  final double? accuracy;

  Map<String, dynamic> toJson() => {
        'label': label,
        'lat': lat,
        'lng': lng,
        if (accuracy != null) 'accuracy': accuracy,
      };

  factory FieldPoint.fromJson(Map<String, dynamic> json) {
    return FieldPoint(
      label: (json['label'] as String?) ?? 'Point',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
    );
  }
}

class MappedField {
  const MappedField({
    required this.id,
    required this.fieldName,
    required this.points,
    required this.areaSqMeters,
    required this.areaAcres,
    required this.areaHectares,
    required this.bankPartner,
  });

  final int id;
  final String fieldName;
  final List<FieldPoint> points;
  final double areaSqMeters;
  final double areaAcres;
  final double areaHectares;
  final String bankPartner;

  factory MappedField.fromJson(Map<String, dynamic> json) {
    final rawPoints = (json['points'] as List<dynamic>? ?? []);
    return MappedField(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fieldName: (json['fieldName'] as String?) ?? 'My Field',
      points: rawPoints
          .map((p) => FieldPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
      areaSqMeters: (json['areaSqMeters'] as num?)?.toDouble() ?? 0,
      areaAcres: (json['areaAcres'] as num?)?.toDouble() ?? 0,
      areaHectares: (json['areaHectares'] as num?)?.toDouble() ?? 0,
      bankPartner: (json['bankPartner'] as String?) ?? '',
    );
  }
}

class FieldService {
  FieldService._();
  static final FieldService instance = FieldService._();

  static const double _earthRadiusMeters = 6378137.0;

  static double _toRad(double deg) => deg * math.pi / 180.0;

  /// Spherical excess polygon area in square meters (matches backend PostGIS/Turf math).
  static double calculateAreaSqMeters(List<FieldPoint> points) {
    if (points.length < 3) return 0;
    double total = 0;
    for (int i = 0; i < points.length; i++) {
      final p1 = points[i];
      final p2 = points[(i + 1) % points.length];
      total += (_toRad(p2.lng) - _toRad(p1.lng)) *
          (2 + math.sin(_toRad(p1.lat)) + math.sin(_toRad(p2.lat)));
    }
    return ((total * _earthRadiusMeters * _earthRadiusMeters) / 2).abs();
  }

  /// Country-wise banks / credit societies (meeting requirement: country-specific).
  static List<String> banksForCountry(String isoCode) {
    switch (isoCode.trim().toUpperCase()) {
      case 'IN':
        return ['SBI Agri', 'HDFC Bank', 'IndusInd Bank', 'Local Credit Society'];
      case 'US':
        return ['Farm Credit System', 'AgAmerica', 'Local Co-op Bank'];
      case 'KE':
        return ['Equity Bank', 'Co-op Bank Kenya', 'AFC Kenya'];
      case 'NG':
        return ['Bank of Agriculture', 'Sterling Bank', 'Local Microfinance'];
      case 'BR':
        return ['Banco do Brasil', 'Sicredi Co-op', 'Sicoob'];
      case 'GB':
        return ['Lloyds Agri', 'Barclays Farming', 'Regional Credit Union'];
      default:
        return ['Global AgriBank', 'Local Credit Society', 'Co-op Finance'];
    }
  }

  Map<String, String> _headers() {
    final token = AuthService.instance.token;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<MappedField?> fetchMyField() async {
    if (AuthService.demoMode) return null;
    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/fields/me'),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final fieldJson = body['field'] as Map<String, dynamic>?;
      if (fieldJson == null) return null;
      return MappedField.fromJson(fieldJson);
    } catch (_) {
      return null;
    }
  }

  Future<MappedField> saveField({
    required String fieldName,
    required List<FieldPoint> points,
    required String bankPartner,
  }) async {
    final areaSqm = calculateAreaSqMeters(points);
    if (AuthService.demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return MappedField(
        id: 1,
        fieldName: fieldName,
        points: points,
        areaSqMeters: areaSqm,
        areaAcres: areaSqm / 4046.8564224,
        areaHectares: areaSqm / 10000.0,
        bankPartner: bankPartner,
      );
    }

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/fields'),
          headers: _headers(),
          body: jsonEncode({
            'fieldName': fieldName,
            'points': points.map((p) => p.toJson()).toList(),
            'bankPartner': bankPartner,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return MappedField.fromJson(body['field'] as Map<String, dynamic>);
    }
    throw Exception(
      (body['message'] as String?) ?? 'Failed to save field mapping.',
    );
  }
}
