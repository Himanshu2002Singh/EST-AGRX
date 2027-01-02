import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class WeatherCurrent {
  const WeatherCurrent({
    required this.time,
    required this.temperatureC,
    required this.feelsLikeC,
    required this.humidityPct,
    required this.precipitationMm,
    required this.windSpeedKmh,
    required this.cloudCoverPct,
    required this.weatherCode,
    required this.condition,
    this.soilMoisturePct,
    this.soilTempC,
  });

  final String time;
  final double temperatureC;
  final double feelsLikeC;
  final double humidityPct;
  final double precipitationMm;
  final double windSpeedKmh;
  final double cloudCoverPct;
  final int weatherCode;
  final String condition;
  final double? soilMoisturePct;
  final double? soilTempC;

  factory WeatherCurrent.fromJson(Map<String, dynamic> json) {
    return WeatherCurrent(
      time: (json['time'] as String?) ?? '',
      temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 0,
      feelsLikeC: (json['feelsLikeC'] as num?)?.toDouble() ?? 0,
      humidityPct: (json['humidityPct'] as num?)?.toDouble() ?? 0,
      precipitationMm: (json['precipitationMm'] as num?)?.toDouble() ?? 0,
      windSpeedKmh: (json['windSpeedKmh'] as num?)?.toDouble() ?? 0,
      cloudCoverPct: (json['cloudCoverPct'] as num?)?.toDouble() ?? 0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      condition: (json['condition'] as String?) ?? 'Variable sky',
      soilMoisturePct: (json['soilMoisturePct'] as num?)?.toDouble(),
      soilTempC: (json['soilTempC'] as num?)?.toDouble(),
    );
  }
}

class WeatherDaily {
  const WeatherDaily({
    required this.date,
    required this.weatherCode,
    required this.condition,
    required this.tempMaxC,
    required this.tempMinC,
    required this.precipitationSumMm,
    required this.rainProbabilityPct,
    required this.evapotranspirationMm,
    required this.windSpeedMaxKmh,
  });

  final String date;
  final int weatherCode;
  final String condition;
  final double tempMaxC;
  final double tempMinC;
  final double precipitationSumMm;
  final double rainProbabilityPct;
  final double evapotranspirationMm;
  final double windSpeedMaxKmh;

  factory WeatherDaily.fromJson(Map<String, dynamic> json) {
    return WeatherDaily(
      date: (json['date'] as String?) ?? '',
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      condition: (json['condition'] as String?) ?? 'Variable sky',
      tempMaxC: (json['tempMaxC'] as num?)?.toDouble() ?? 0,
      tempMinC: (json['tempMinC'] as num?)?.toDouble() ?? 0,
      precipitationSumMm: (json['precipitationSumMm'] as num?)?.toDouble() ?? 0,
      rainProbabilityPct: (json['rainProbabilityPct'] as num?)?.toDouble() ?? 0,
      evapotranspirationMm:
          (json['evapotranspirationMm'] as num?)?.toDouble() ?? 0,
      windSpeedMaxKmh: (json['windSpeedMaxKmh'] as num?)?.toDouble() ?? 0,
    );
  }
}

class WaterloggingRisk {
  const WaterloggingRisk({
    required this.level,
    required this.rainNext24hMm,
    required this.rainNext72hMm,
    required this.advice,
  });

  final String level; // 'low' | 'moderate' | 'high'
  final double rainNext24hMm;
  final double rainNext72hMm;
  final String advice;

  factory WaterloggingRisk.fromJson(Map<String, dynamic> json) {
    return WaterloggingRisk(
      level: (json['level'] as String?) ?? 'low',
      rainNext24hMm: (json['rainNext24hMm'] as num?)?.toDouble() ?? 0,
      rainNext72hMm: (json['rainNext72hMm'] as num?)?.toDouble() ?? 0,
      advice: (json['advice'] as String?) ?? '',
    );
  }
}

class IrrigationAdvisory {
  const IrrigationAdvisory({
    required this.status,
    required this.headline,
    required this.reason,
    required this.waterloggingRisk,
  });

  final String status; // 'hold' | 'light' | 'moderate' | 'irrigate'
  final String headline;
  final String reason;
  final WaterloggingRisk waterloggingRisk;

  factory IrrigationAdvisory.fromJson(Map<String, dynamic> json) {
    return IrrigationAdvisory(
      status: (json['status'] as String?) ?? 'moderate',
      headline: (json['headline'] as String?) ?? '',
      reason: (json['reason'] as String?) ?? '',
      waterloggingRisk: WaterloggingRisk.fromJson(
        (json['waterloggingRisk'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class WeatherBundle {
  const WeatherBundle({
    required this.source,
    required this.lat,
    required this.lng,
    required this.label,
    required this.timezone,
    required this.current,
    required this.daily,
    required this.advisory,
  });

  final String source;
  final double lat;
  final double lng;
  final String label;
  final String timezone;
  final WeatherCurrent current;
  final List<WeatherDaily> daily;
  final IrrigationAdvisory advisory;

  factory WeatherBundle.fromJson(Map<String, dynamic> json) {
    final loc = (json['location'] as Map<String, dynamic>?) ?? const {};
    final dailyRaw = (json['daily'] as List<dynamic>? ?? const []);
    return WeatherBundle(
      source: (json['source'] as String?) ?? 'Open-Meteo',
      lat: (loc['lat'] as num?)?.toDouble() ?? 0,
      lng: (loc['lng'] as num?)?.toDouble() ?? 0,
      label: (loc['label'] as String?) ?? '',
      timezone: (loc['timezone'] as String?) ?? 'UTC',
      current: WeatherCurrent.fromJson(
        (json['current'] as Map<String, dynamic>?) ?? const {},
      ),
      daily: dailyRaw
          .map((d) => WeatherDaily.fromJson(d as Map<String, dynamic>))
          .toList(),
      advisory: IrrigationAdvisory.fromJson(
        (json['advisory'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}

class WeatherFetchResult {
  const WeatherFetchResult({
    required this.hasLocation,
    this.locationSource,
    this.message,
    this.weather,
  });

  final bool hasLocation;
  final String? locationSource;
  final String? message;
  final WeatherBundle? weather;
}

class GeocodePlace {
  const GeocodePlace({
    required this.name,
    required this.admin1,
    required this.country,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String admin1;
  final String country;
  final double lat;
  final double lng;

  String get displayName {
    final parts = [name, admin1, country].where((p) => p.isNotEmpty).toList();
    return parts.join(', ');
  }

  factory GeocodePlace.fromJson(Map<String, dynamic> json) {
    return GeocodePlace(
      name: (json['name'] as String?) ?? '',
      admin1: (json['admin1'] as String?) ?? '',
      country: (json['country'] as String?) ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0,
    );
  }
}

class IrrigationLogItem {
  const IrrigationLogItem({
    required this.id,
    required this.logDate,
    required this.method,
    required this.durationMinutes,
    required this.waterLitres,
    required this.pumpSource,
    required this.waterSavedLitres,
    this.soilMoisturePct,
    this.notes = '',
    this.photoUrls = const [],
  });

  final int id;
  final String logDate;
  final String method;
  final int durationMinutes;
  final double waterLitres;
  final double? soilMoisturePct;
  final String pumpSource;
  final double waterSavedLitres;
  final String notes;
  final List<String> photoUrls;

  factory IrrigationLogItem.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['photoUrl'] as String?;
    final rawList = (json['photoUrls'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final photos = (rawList != null && rawList.isNotEmpty)
        ? rawList
        : (rawUrl != null && rawUrl.isNotEmpty ? [rawUrl] : <String>[]);

    return IrrigationLogItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      logDate: (json['logDate'] as String?) ?? '',
      method: (json['method'] as String?) ?? 'drip',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      waterLitres: (json['waterLitres'] as num?)?.toDouble() ?? 0,
      soilMoisturePct: (json['soilMoisturePct'] as num?)?.toDouble(),
      pumpSource: (json['pumpSource'] as String?) ?? 'electric',
      waterSavedLitres: (json['waterSavedLitres'] as num?)?.toDouble() ?? 0,
      notes: (json['notes'] as String?) ?? '',
      photoUrls: photos,
    );
  }
}

class IrrigationSummary {
  const IrrigationSummary({
    required this.totalSessions,
    required this.totalMinutes,
    required this.totalLitres,
    required this.totalSavedLitres,
    required this.solarSessions,
    required this.estimatedCo2SavedKg,
  });

  final int totalSessions;
  final int totalMinutes;
  final double totalLitres;
  final double totalSavedLitres;
  final int solarSessions;
  final double estimatedCo2SavedKg;

  factory IrrigationSummary.empty() => const IrrigationSummary(
        totalSessions: 0,
        totalMinutes: 0,
        totalLitres: 0,
        totalSavedLitres: 0,
        solarSessions: 0,
        estimatedCo2SavedKg: 0,
      );

  factory IrrigationSummary.fromJson(Map<String, dynamic> json) {
    return IrrigationSummary(
      totalSessions: (json['totalSessions'] as num?)?.toInt() ?? 0,
      totalMinutes: (json['totalMinutes'] as num?)?.toInt() ?? 0,
      totalLitres: (json['totalLitres'] as num?)?.toDouble() ?? 0,
      totalSavedLitres: (json['totalSavedLitres'] as num?)?.toDouble() ?? 0,
      solarSessions: (json['solarSessions'] as num?)?.toInt() ?? 0,
      estimatedCo2SavedKg:
          (json['estimatedCo2SavedKg'] as num?)?.toDouble() ?? 0,
    );
  }
}

class IrrigationLogsResult {
  const IrrigationLogsResult({
    required this.summary,
    required this.logs,
  });

  final IrrigationSummary summary;
  final List<IrrigationLogItem> logs;
}

class IrrigationService {
  IrrigationService._();
  static final IrrigationService instance = IrrigationService._();

  Map<String, String> _headers() {
    final token = AuthService.instance.token;
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<WeatherFetchResult> fetchWeather({
    double? lat,
    double? lng,
    String? label,
  }) async {
    final query = <String, String>{};
    if (lat != null && lng != null) {
      query['lat'] = lat.toString();
      query['lng'] = lng.toString();
    }
    if (label != null && label.isNotEmpty) {
      query['label'] = label;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/irrigation/weather')
        .replace(queryParameters: query.isEmpty ? null : query);

    final response = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 15));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (body['message'] as String?) ?? 'Failed to load weather data.',
      );
    }

    final hasLocation = body['hasLocation'] == true;
    final weatherJson = body['weather'] as Map<String, dynamic>?;
    return WeatherFetchResult(
      hasLocation: hasLocation,
      locationSource: body['locationSource'] as String?,
      message: body['message'] as String?,
      weather: weatherJson != null ? WeatherBundle.fromJson(weatherJson) : null,
    );
  }

  Future<List<GeocodePlace>> searchLocations(String query) async {
    final clean = query.trim();
    if (clean.length < 2) return const [];

    final uri = Uri.parse('${ApiConfig.baseUrl}/irrigation/geocode')
        .replace(queryParameters: {'q': clean});
    final response = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (body['message'] as String?) ?? 'Location search failed.',
      );
    }
    final list = (body['results'] as List<dynamic>? ?? const []);
    return list
        .map((item) => GeocodePlace.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<IrrigationLogsResult> fetchLogs() async {
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/irrigation/logs'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (body['message'] as String?) ?? 'Failed to load irrigation logs.',
      );
    }
    final logsRaw = (body['logs'] as List<dynamic>? ?? const []);
    return IrrigationLogsResult(
      summary: IrrigationSummary.fromJson(
        (body['summary'] as Map<String, dynamic>?) ?? const {},
      ),
      logs: logsRaw
          .map((e) => IrrigationLogItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<List<String>> uploadPhotos(List<String> filePaths) async {
    if (filePaths.isEmpty) return [];
    final token = AuthService.instance.token;
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/irrigation/upload-multiple'),
    );
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    for (final filePath in filePaths) {
      request.files.add(await http.MultipartFile.fromPath('photos', filePath));
    }

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final bodyText = await streamed.stream.bytesToString();
    final body = jsonDecode(bodyText) as Map<String, dynamic>;

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return (body['photoUrls'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
    }
    throw Exception((body['message'] as String?) ?? 'Photo upload failed.');
  }

  Future<IrrigationLogItem> saveLog({
    int? id,
    required String logDate,
    required String method,
    required int durationMinutes,
    required double waterLitres,
    required String pumpSource,
    double? soilMoisturePct,
    String notes = '',
    List<String>? photoUrls,
  }) async {
    final isEdit = id != null && id > 0;
    final uri = isEdit
        ? Uri.parse('${ApiConfig.baseUrl}/irrigation/logs/$id')
        : Uri.parse('${ApiConfig.baseUrl}/irrigation/logs');
    final resolvedPhotos = photoUrls ?? const <String>[];
    final payload = jsonEncode({
      'logDate': logDate,
      'method': method,
      'durationMinutes': durationMinutes,
      'waterLitres': waterLitres,
      'pumpSource': pumpSource,
      'soilMoisturePct': soilMoisturePct,
      'notes': notes,
      'photoUrl': resolvedPhotos.isNotEmpty ? resolvedPhotos.first : null,
      'photoUrls': resolvedPhotos,
    });

    final response = await (isEdit
            ? http.put(uri, headers: _headers(), body: payload)
            : http.post(uri, headers: _headers(), body: payload))
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (body['message'] as String?) ?? 'Failed to save irrigation log.',
      );
    }
    return IrrigationLogItem.fromJson(body['log'] as Map<String, dynamic>);
  }

  Future<void> deleteLog(int id) async {
    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/irrigation/logs/$id'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        (body['message'] as String?) ?? 'Failed to delete irrigation log.',
      );
    }
  }
}
