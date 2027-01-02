import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/config/api_config.dart';
import '../../core/services/irrigation_service.dart';
import '../../core/theme/app_colors.dart';

/// Real Smart Irrigation Screen powered by:
/// - Live Open-Meteo global Weather, Soil Moisture/Temp, ET0 & 7-day Forecast
///   (auto-linked to the farmer's mapped field, with GPS & global city search fallback)
/// - Full MySQL CRUD Daily Irrigation Usage Log (linked to User & Field)
/// - Honest status indicators for IoT SoilSens & Pump controller integration.
class SmartIrrigationScreen extends StatefulWidget {
  const SmartIrrigationScreen({super.key});

  @override
  State<SmartIrrigationScreen> createState() => _SmartIrrigationScreenState();
}

class _SmartIrrigationScreenState extends State<SmartIrrigationScreen> {
  WeatherBundle? _weather;
  String? _locationSource;
  String? _noLocationMessage;
  String? _weatherError;
  bool _loadingWeather = true;
  bool _usingGps = false;

  IrrigationSummary _summary = IrrigationSummary.empty();
  List<IrrigationLogItem> _logs = const [];
  bool _loadingLogs = true;

  @override
  void initState() {
    super.initState();
    _loadWeather();
    _loadLogs();
  }

  void _showSnack(String message, {Color color = AppColors.primaryGreen}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _loadWeather({
    double? lat,
    double? lng,
    String? label,
  }) async {
    setState(() {
      _loadingWeather = true;
      _weatherError = null;
    });
    try {
      final result = await IrrigationService.instance.fetchWeather(
        lat: lat,
        lng: lng,
        label: label,
      );
      if (!mounted) return;
      setState(() {
        _weather = result.weather;
        _locationSource = result.locationSource;
        _noLocationMessage = result.hasLocation ? null : result.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _weatherError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

  Future<void> _loadLogs() async {
    setState(() => _loadingLogs = true);
    try {
      final result = await IrrigationService.instance.fetchLogs();
      if (!mounted) return;
      setState(() {
        _summary = result.summary;
        _logs = result.logs;
      });
    } catch (_) {
      // Non-fatal: logs screen shows retry if needed.
    } finally {
      if (mounted) setState(() => _loadingLogs = false);
    }
  }

  Future<void> _useCurrentGps() async {
    if (_usingGps) return;
    setState(() => _usingGps = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _showSnack('Turn on Location Services to fetch local weather.',
            color: AppColors.warning);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showSnack('Location permission is required for GPS weather.',
            color: AppColors.error);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      await _loadWeather(
        lat: pos.latitude,
        lng: pos.longitude,
        label: 'Current GPS Location',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Could not get GPS location: $e', color: AppColors.error);
    } finally {
      if (mounted) setState(() => _usingGps = false);
    }
  }

  Future<void> _openCitySearch() async {
    final picked = await showModalBottomSheet<GeocodePlace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _CitySearchSheet(),
    );
    if (picked != null && mounted) {
      await _loadWeather(
        lat: picked.lat,
        lng: picked.lng,
        label: picked.displayName,
      );
    }
  }

  void _openModule(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _SoilSensScreen(weather: _weather),
          ),
        );
        break;
      case 1:
        if (_weather == null) {
          _openCitySearch();
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _WeatherDetailScreen(
              weather: _weather!,
              onSearchCity: _openCitySearch,
              onUseGps: _useCurrentGps,
            ),
          ),
        );
        break;
      case 2:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _PumpAutomationScreen(
              advisory: _weather?.advisory,
              onLogged: _loadLogs,
            ),
          ),
        );
        break;
      case 3:
        Navigator.of(context)
            .push(
              MaterialPageRoute<void>(
                builder: (_) => const _IrrigationUsageLogScreen(),
              ),
            )
            .then((_) => _loadLogs());
        break;
      case 4:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const _WaterCarbonCreditScreen(),
          ),
        );
        break;
      case 5:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _WaterloggingAlertScreen(weather: _weather),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final riskLevel = _weather?.advisory.waterloggingRisk.level ?? '';
    final riskColor = switch (riskLevel) {
      'high' => const Color(0xFFB91C1C),
      'moderate' => const Color(0xFFB45309),
      _ => const Color(0xFF0F766E),
    };

    final cards = [
      (
        title: 'SoilSens Network',
        subtitle: _weather?.current.soilMoisturePct != null
            ? 'Est. ${_weather!.current.soilMoisturePct!.toStringAsFixed(0)}% moisture'
            : 'Soil model & IoT',
        metric: _weather?.current.soilMoisturePct != null
            ? '${_weather!.current.soilMoisturePct!.toStringAsFixed(0)}%'
            : '',
        imageAsset: 'assets/images/irrigation_soilsens.jpg',
        accent: const Color(0xFF0F766E),
      ),
      (
        title: 'Weather Integration',
        subtitle: _weather != null
            ? '7-day forecast & ET₀'
            : 'Set location',
        metric: _weather != null
            ? '${_weather!.current.temperatureC.toStringAsFixed(1)}°C'
            : '',
        imageAsset: 'assets/images/irrigation_weather.jpg',
        accent: const Color(0xFF0369A1),
      ),
      (
        title: 'Pump Automation',
        subtitle: 'Schedule & quick log',
        metric: _weather?.advisory.status == 'hold' ? 'Hold' : '',
        imageAsset: 'assets/images/irrigation_pump.jpg',
        accent: const Color(0xFF1B5E20),
      ),
      (
        title: 'Daily Usage Log',
        subtitle: _loadingLogs
            ? 'Loading logs...'
            : _formatLitres(_summary.totalLitres),
        metric: _loadingLogs ? '' : '${_summary.totalSessions} logs',
        imageAsset: 'assets/images/irrigation_usage_log.jpg',
        accent: const Color(0xFF1D4ED8),
      ),
      (
        title: 'Water → Carbon Credit',
        subtitle: 'Program & benefits',
        metric: '',
        imageAsset: 'assets/images/irrigation_carbon.jpg',
        accent: const Color(0xFF2E6F2B),
      ),
      (
        title: 'Waterlogging Alert',
        subtitle: '72h drainage risk',
        metric: riskLevel.isNotEmpty ? riskLevel.toUpperCase() : '',
        imageAsset: 'assets/images/irrigation_waterlogging.jpg',
        accent: riskColor,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Smart Irrigation'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search city / region',
            onPressed: _openCitySearch,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh weather',
            onPressed: _loadingWeather
                ? null
                : () => _loadWeather(
                      lat: _locationSource == 'custom' ? _weather?.lat : null,
                      lng: _locationSource == 'custom' ? _weather?.lng : null,
                      label:
                          _locationSource == 'custom' ? _weather?.label : null,
                    ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryGreen,
          onRefresh: () async {
            await Future.wait([
              _loadWeather(
                lat: _locationSource == 'custom' ? _weather?.lat : null,
                lng: _locationSource == 'custom' ? _weather?.lng : null,
                label: _locationSource == 'custom' ? _weather?.label : null,
              ),
              _loadLogs(),
            ]);
          },
          child: CustomScrollView(
            slivers: [
              // Real Irrigation Photo Hero Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: _IrrigationPhotoHeroBanner(
                    hasLiveWeather: _weather != null,
                  ),
                ),
              ),

              // Live Weather & Smart Advisory Card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: _LiveWeatherHeroCard(
                    weather: _weather,
                    loading: _loadingWeather,
                    usingGps: _usingGps,
                    error: _weatherError,
                    noLocationMessage: _noLocationMessage,
                    locationSource: _locationSource,
                    onUseGps: _useCurrentGps,
                    onSearchCity: _openCitySearch,
                    onTapForecast: () => _openModule(1),
                  ),
                ),
              ),

              // Section Header
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 8),
                  child: Text(
                    'Irrigation Controls & Insights',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),

              // 2-Column Mature Enterprise Card Grid
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = cards[index];
                      return _IrrigationModuleCard(
                        title: item.title,
                        subtitle: item.subtitle,
                        metric: item.metric,
                        imageAsset: item.imageAsset,
                        accentColor: item.accent,
                        onTap: () => _openModule(index),
                      );
                    },
                    childCount: cards.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.96,
                  ),
                ),
              ),

              if (_logs.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.subtleGreenTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.history_rounded,
                                size: 18, color: AppColors.primaryGreen),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Last irrigation: ${_logs.first.logDate} • ${_capitalize(_logs.first.method)} • ${_formatLitres(_logs.first.waterLitres)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openModule(3),
                            child: const Text('View'),
                          ),
                        ],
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

class _LiveWeatherHeroCard extends StatelessWidget {
  const _LiveWeatherHeroCard({
    required this.weather,
    required this.loading,
    required this.usingGps,
    required this.error,
    required this.noLocationMessage,
    required this.locationSource,
    required this.onUseGps,
    required this.onSearchCity,
    required this.onTapForecast,
  });

  final WeatherBundle? weather;
  final bool loading;
  final bool usingGps;
  final String? error;
  final String? noLocationMessage;
  final String? locationSource;
  final VoidCallback onUseGps;
  final VoidCallback onSearchCity;
  final VoidCallback onTapForecast;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.primaryGreen,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Loading live field weather...',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    if (error != null || weather == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_searching_rounded,
                    color: AppColors.primaryGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error != null
                        ? 'Weather unavailable'
                        : 'Select Field Location',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              error ??
                  noLocationMessage ??
                  'Use your phone GPS or search any city worldwide to load live temperature, rain & irrigation advice.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: usingGps ? null : onUseGps,
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: Text(usingGps ? 'Locating...' : 'Use GPS'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onSearchCity,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Search City'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final w = weather!;
    final cur = w.current;
    final today = w.daily.isNotEmpty ? w.daily.first : null;
    final advisoryColor = switch (w.advisory.status) {
      'hold' => const Color(0xFF1565C0),
      'irrigate' => const Color(0xFFE65100),
      'light' => const Color(0xFF2E7D32),
      _ => AppColors.primaryDarkGreen,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapForecast,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0277BD), Color(0xFF01579B)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF01579B).withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_rounded,
                      size: 16, color: Colors.white70),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      w.label.isNotEmpty
                          ? w.label
                          : '${w.lat.toStringAsFixed(2)}, ${w.lng.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      locationSource == 'mapped_field'
                          ? 'Mapped Field'
                          : 'Live',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(_weatherIcon(cur.weatherCode),
                      size: 42, color: Colors.amberAccent),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${cur.temperatureC.toStringAsFixed(1)}°C',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        '${cur.condition} • Feels ${cur.feelsLikeC.toStringAsFixed(0)}°C',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _MiniWhiteStat(
                        icon: Icons.water_drop_outlined,
                        text: '${cur.humidityPct.toStringAsFixed(0)}%',
                      ),
                      const SizedBox(height: 4),
                      _MiniWhiteStat(
                        icon: Icons.air_rounded,
                        text: '${cur.windSpeedKmh.toStringAsFixed(0)} km/h',
                      ),
                      if (today != null) ...[
                        const SizedBox(height: 4),
                        _MiniWhiteStat(
                          icon: Icons.umbrella_rounded,
                          text:
                              '${today.rainProbabilityPct.toStringAsFixed(0)}% rain',
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.eco_rounded, color: advisoryColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.advisory.headline,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: advisoryColor,
                            ),
                          ),
                          Text(
                            w.advisory.reason,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textHint, size: 20),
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

class _MiniWhiteStat extends StatelessWidget {
  const _MiniWhiteStat({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white70),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

/// 1. SoilSens Network — displays satellite/model soil moisture & temp
/// honestly labeled as Open-Meteo model estimate until hardware sensors connect.
class _SoilSensScreen extends StatelessWidget {
  const _SoilSensScreen({required this.weather});

  final WeatherBundle? weather;

  @override
  Widget build(BuildContext context) {
    final moisture = weather?.current.soilMoisturePct;
    final soilTemp = weather?.current.soilTempC;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('SoilSens Network')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.opacity_rounded,
                  color: const Color(0xFF0277BD),
                  label: 'Topsoil Moisture',
                  value: moisture != null
                      ? '${moisture.toStringAsFixed(1)}%'
                      : 'N/A',
                  hint: moisture == null
                      ? 'Load weather first'
                      : (moisture < 18
                          ? 'Dry — irrigate soon'
                          : (moisture >= 38
                              ? 'Wet — hold watering'
                              : 'Balanced range')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  icon: Icons.thermostat_rounded,
                  color: const Color(0xFFE65100),
                  label: 'Surface Soil Temp',
                  value: soilTemp != null
                      ? '${soilTemp.toStringAsFixed(1)}°C'
                      : 'N/A',
                  hint: '0 cm depth estimate',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recommended Moisture Zones',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 10),
                _ZoneRow(
                    color: Color(0xFFE65100),
                    range: '< 18%',
                    label: 'Dry Stress — Irrigation recommended'),
                SizedBox(height: 6),
                _ZoneRow(
                    color: AppColors.primaryGreen,
                    range: '18% – 37%',
                    label: 'Optimal Moisture — Maintain schedule'),
                SizedBox(height: 6),
                _ZoneRow(
                    color: Color(0xFF1565C0),
                    range: '≥ 38%',
                    label: 'Saturated — Pause watering to avoid root rot'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.sensors_rounded,
                        color: AppColors.primaryGreen, size: 22),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SoilSens Official Website',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Visit the official SoilSens portal for soil moisture sensor hardware, specifications, and partner support.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const _SoilSensWebViewScreen(
                          url: 'https://www.soilsens.com',
                          title: 'SoilSens',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.public_rounded, size: 18),
                  label: const Text('Open SoilSens Inside App'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SoilSensWebViewScreen extends StatefulWidget {
  const _SoilSensWebViewScreen({
    required this.url,
    required this.title,
  });

  final String url;
  final String title;

  @override
  State<_SoilSensWebViewScreen> createState() => _SoilSensWebViewScreenState();
}

class _SoilSensWebViewScreenState extends State<_SoilSensWebViewScreen> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setUserAgent(
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              _progress = progress / 100.0;
              if (progress >= 95) {
                _isLoading = false;
              }
            });
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() {
                _progress = 1.0;
                _isLoading = false;
              });
            }
          },
          onHttpError: (HttpResponseError error) {
            final status = error.response?.statusCode ?? 0;
            debugPrint('[WebView HTTP $status] ${error.request?.uri}');
            if (status >= 400 &&
                error.request?.uri.toString().startsWith(widget.url) == true &&
                mounted) {
              setState(() {
                _isLoading = false;
                _errorMessage = 'HTTP error $status while loading site.';
              });
            }
          },
          onWebResourceError: (error) {
            debugPrint(
              '[WebView Error] main=${error.isForMainFrame} code=${error.errorCode} ${error.description}',
            );
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _isLoading = false;
                _errorMessage = error.description;
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));

    // Safety fallback: never keep the top spinner stuck forever on heavy SPAs.
    Future<void>.delayed(const Duration(seconds: 15), () {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    });
  }

  Future<void> _openExternal() async {
    final uri = Uri.parse(widget.url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reload',
            onPressed: () {
              setState(() {
                _errorMessage = null;
                _isLoading = true;
                _progress = 0;
              });
              _controller.reload();
            },
          ),
          IconButton(
            icon: const Icon(Icons.open_in_new_rounded),
            tooltip: 'Open in browser',
            onPressed: _openExternal,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isLoading && _errorMessage == null)
            LinearProgressIndicator(
              value: _progress == 0 ? null : _progress,
              minHeight: 3,
              color: AppColors.primaryGreen,
              backgroundColor: AppColors.accentMint,
            ),
          Expanded(
            child: _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 46,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Unable to load website',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                onPressed: _openExternal,
                                icon: const Icon(Icons.open_in_new_rounded,
                                    size: 18),
                                label: const Text('Browser'),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                onPressed: () {
                                  setState(() {
                                    _errorMessage = null;
                                    _isLoading = true;
                                    _progress = 0;
                                  });
                                  _controller.loadRequest(Uri.parse(widget.url));
                                },
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : WebViewWidget(controller: _controller),
          ),
        ],
      ),
    );
  }
}

/// 2. Detailed Weather & 7-Day Irrigation Forecast screen.
class _WeatherDetailScreen extends StatelessWidget {
  const _WeatherDetailScreen({
    required this.weather,
    required this.onSearchCity,
    required this.onUseGps,
  });

  final WeatherBundle weather;
  final VoidCallback onSearchCity;
  final VoidCallback onUseGps;

  @override
  Widget build(BuildContext context) {
    final cur = weather.current;
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Weather & 7-Day Forecast'),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'Use GPS',
            onPressed: () {
              Navigator.of(context).pop();
              onUseGps();
            },
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search city',
            onPressed: () {
              Navigator.of(context).pop();
              onSearchCity();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF0277BD), Color(0xFF01579B)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weather.label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${weather.lat.toStringAsFixed(3)}, ${weather.lng.toStringAsFixed(3)} • ${weather.timezone}',
                  style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(_weatherIcon(cur.weatherCode),
                        color: Colors.amberAccent, size: 46),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${cur.temperatureC.toStringAsFixed(1)}°C',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          cur.condition,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _MiniWhiteStat(
                      icon: Icons.water_drop_outlined,
                      text: 'Humidity ${cur.humidityPct.toStringAsFixed(0)}%',
                    ),
                    _MiniWhiteStat(
                      icon: Icons.air_rounded,
                      text: 'Wind ${cur.windSpeedKmh.toStringAsFixed(0)} km/h',
                    ),
                    _MiniWhiteStat(
                      icon: Icons.cloud_outlined,
                      text: 'Cloud ${cur.cloudCoverPct.toStringAsFixed(0)}%',
                    ),
                    _MiniWhiteStat(
                      icon: Icons.grain_rounded,
                      text: 'Rain ${cur.precipitationMm.toStringAsFixed(1)} mm',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '7-Day Forecast & Crop Water Demand (ET₀)',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...weather.daily.map((d) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Icon(_weatherIcon(d.weatherCode),
                        color: const Color(0xFF0277BD), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.date,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${d.condition} • Rain ${d.rainProbabilityPct.toStringAsFixed(0)}% (${d.precipitationSumMm.toStringAsFixed(1)} mm)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            'ET₀: ${d.evapotranspirationMm.toStringAsFixed(1)} mm/day • Wind ${d.windSpeedMaxKmh.toStringAsFixed(0)} km/h',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primaryDarkGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${d.tempMaxC.toStringAsFixed(0)}° / ${d.tempMinC.toStringAsFixed(0)}°',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 6),
          Text(
            'Source: ${weather.source}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

/// 3. Pump Automation Preview (schedule UI + direct button to log actual run).
class _PumpAutomationScreen extends StatefulWidget {
  const _PumpAutomationScreen({
    required this.advisory,
    required this.onLogged,
  });

  final IrrigationAdvisory? advisory;
  final VoidCallback onLogged;

  @override
  State<_PumpAutomationScreen> createState() => _PumpAutomationScreenState();
}

class _PumpAutomationScreenState extends State<_PumpAutomationScreen> {
  String _selectedSlot = '06:00 AM';
  int _duration = 45;

  @override
  Widget build(BuildContext context) {
    final recommendHold = widget.advisory?.status == 'hold';

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Pump Automation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: const Row(
              children: [
                Icon(Icons.sensors_off_rounded, color: Color(0xFFEF6C00)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Schedule preview only — physical smart pump relay hardware is not connected yet. Use "Record Completed Run" below to save real sessions.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF5D4037)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (recommendHold)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF90CAF9)),
              ),
              child: Text(
                'Weather Advice: ${widget.advisory!.headline}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0D47A1),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preferred Irrigation Window',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['05:30 AM', '06:00 AM', '05:30 PM', '06:30 PM']
                      .map((slot) => ChoiceChip(
                            label: Text(slot),
                            selected: _selectedSlot == slot,
                            onSelected: (_) =>
                                setState(() => _selectedSlot = slot),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Planned Duration: $_duration mins',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Slider(
                  min: 15,
                  max: 180,
                  divisions: 11,
                  value: _duration.toDouble(),
                  activeColor: AppColors.primaryGreen,
                  onChanged: (v) => setState(() => _duration = v.round()),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final saved = await showModalBottomSheet<bool>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: AppColors.surfaceWhite,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (_) => _IrrigationLogFormSheet(
                          prefillDuration: _duration,
                          prefillNotes: 'Planned window: $_selectedSlot',
                        ),
                      );
                      if (saved == true) {
                        widget.onLogged();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Irrigation session saved!'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.add_task_rounded),
                    label: const Text('Record Completed Run'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 4. Daily Usage Log — full MySQL CRUD screen with FAB, edit & delete confirmation.
class _IrrigationUsageLogScreen extends StatefulWidget {
  const _IrrigationUsageLogScreen();

  @override
  State<_IrrigationUsageLogScreen> createState() =>
      _IrrigationUsageLogScreenState();
}

class _IrrigationUsageLogScreenState extends State<_IrrigationUsageLogScreen> {
  IrrigationSummary _summary = IrrigationSummary.empty();
  List<IrrigationLogItem> _logs = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await IrrigationService.instance.fetchLogs();
      if (!mounted) return;
      setState(() {
        _summary = result.summary;
        _logs = result.logs;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([IrrigationLogItem? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _IrrigationLogFormSheet(existing: existing),
    );
    if (saved == true) {
      _load();
    }
  }

  Future<void> _confirmDelete(IrrigationLogItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Irrigation Log?'),
        content: Text(
          'Delete the ${item.logDate} (${_capitalize(item.method)}) entry permanently?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await IrrigationService.instance.deleteLog(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entry deleted.'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Daily Usage Log')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log Irrigation'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryGreen),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                  children: [
                    // Summary Strip
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDarkGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _SummaryStat(
                            value: '${_summary.totalSessions}',
                            label: 'Sessions',
                          ),
                          _SummaryStat(
                            value: _formatLitres(_summary.totalLitres),
                            label: 'Total Water',
                          ),
                          _SummaryStat(
                            value: '${_summary.totalMinutes}m',
                            label: 'Runtime',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_logs.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.water_drop_outlined,
                                size: 40, color: AppColors.textHint),
                            SizedBox(height: 10),
                            Text(
                              'No irrigation logs yet',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Tap "+ Log Irrigation" to record your first session.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._logs.map((item) => Container(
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
                                    Container(
                                      padding: const EdgeInsets.all(9),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFE3F2FD),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.water_drop_rounded,
                                        color: Color(0xFF1565C0),
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${_capitalize(item.method)} • ${_formatLitres(item.waterLitres)}',
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '${item.logDate} • ${item.durationMinutes} mins • ${_capitalize(item.pumpSource)} pump',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 20,
                                          color: AppColors.textSecondary),
                                      onPressed: () => _openForm(item),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          size: 20, color: AppColors.error),
                                      onPressed: () => _confirmDelete(item),
                                    ),
                                  ],
                                ),
                                if (item.soilMoisturePct != null ||
                                    item.waterSavedLitres > 0) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      if (item.soilMoisturePct != null)
                                        _InfoPill(
                                          label:
                                              'Soil ${item.soilMoisturePct!.toStringAsFixed(0)}%',
                                          color: const Color(0xFF0277BD),
                                        ),
                                      if (item.waterSavedLitres > 0)
                                        _InfoPill(
                                          label:
                                              'Saved ~${_formatLitres(item.waterSavedLitres)}',
                                          color: AppColors.primaryGreen,
                                        ),
                                    ],
                                  ),
                                ],
                                if (item.notes.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.subtleGreenTint,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      item.notes,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                                if (item.photoUrls.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 68,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: item.photoUrls.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (ctx, idx) {
                                        final fullUrl = ApiConfig.resolveMediaUrl(
                                          item.photoUrls[idx],
                                        );
                                        return GestureDetector(
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    _IrrigationPhotoViewerScreen(
                                                  photoUrls: item.photoUrls,
                                                  initialIndex: idx,
                                                ),
                                              ),
                                            );
                                          },
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Image.network(
                                              fullUrl,
                                              width: 68,
                                              height: 68,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  Container(
                                                width: 68,
                                                height: 68,
                                                color: AppColors.accentMint,
                                                child: const Icon(
                                                  Icons.broken_image_outlined,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )),
                  ],
                ),
    );
  }
}

class _IrrigationLogFormSheet extends StatefulWidget {
  const _IrrigationLogFormSheet({
    this.existing,
    this.prefillDuration,
    this.prefillNotes,
  });

  final IrrigationLogItem? existing;
  final int? prefillDuration;
  final String? prefillNotes;

  @override
  State<_IrrigationLogFormSheet> createState() =>
      _IrrigationLogFormSheetState();
}

class _IrrigationLogFormSheetState extends State<_IrrigationLogFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late String _method;
  late String _pumpSource;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _litresCtrl;
  late final TextEditingController _moistureCtrl;
  late final TextEditingController _notesCtrl;
  final ImagePicker _picker = ImagePicker();
  late List<String> _existingPhotoUrls;
  final List<XFile> _newPhotos = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _date = ex != null
        ? (DateTime.tryParse(ex.logDate) ?? DateTime.now())
        : DateTime.now();
    _method = ex?.method ?? 'drip';
    _pumpSource = ex?.pumpSource ?? 'electric';
    _existingPhotoUrls = List<String>.from(ex?.photoUrls ?? const []);
    _durationCtrl = TextEditingController(
      text: ex != null
          ? '${ex.durationMinutes}'
          : (widget.prefillDuration != null ? '${widget.prefillDuration}' : ''),
    );
    _litresCtrl = TextEditingController(
      text: ex != null && ex.waterLitres > 0
          ? ex.waterLitres.toStringAsFixed(0)
          : '',
    );
    _moistureCtrl = TextEditingController(
      text: ex?.soilMoisturePct != null
          ? ex!.soilMoisturePct!.toStringAsFixed(0)
          : '',
    );
    _notesCtrl = TextEditingController(
      text: ex?.notes ?? widget.prefillNotes ?? '',
    );
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    _litresCtrl.dispose();
    _moistureCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String get _isoDate =>
      '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickFromCamera() async {
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (shot != null && mounted) {
        setState(() => _newPhotos.add(shot));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open camera: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 80);
      if (picked.isNotEmpty && mounted) {
        setState(() => _newPhotos.addAll(picked));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open gallery: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final duration = int.tryParse(_durationCtrl.text.trim()) ?? 0;
    final litres = double.tryParse(_litresCtrl.text.trim()) ?? 0;
    if (duration <= 0 && litres <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter duration or water volume (litres).'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final allPhotoUrls = List<String>.from(_existingPhotoUrls);
      if (_newPhotos.isNotEmpty) {
        final uploaded = await IrrigationService.instance.uploadPhotos(
          _newPhotos.map((f) => f.path).toList(),
        );
        allPhotoUrls.addAll(uploaded);
      }

      await IrrigationService.instance.saveLog(
        id: widget.existing?.id,
        logDate: _isoDate,
        method: _method,
        durationMinutes: duration,
        waterLitres: litres,
        pumpSource: _pumpSource,
        soilMoisturePct: double.tryParse(_moistureCtrl.text.trim()),
        notes: _notesCtrl.text.trim(),
        photoUrls: allPhotoUrls,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 16, 18, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing != null
                    ? 'Edit Irrigation Log'
                    : 'Log Irrigation Session',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                  child: Text(_isoDate),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _method,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Method'),
                      items: const [
                        DropdownMenuItem(value: 'drip', child: Text('Drip')),
                        DropdownMenuItem(
                            value: 'sprinkler', child: Text('Sprinkler')),
                        DropdownMenuItem(
                            value: 'furrow', child: Text('Furrow')),
                        DropdownMenuItem(value: 'flood', child: Text('Flood')),
                        DropdownMenuItem(
                            value: 'manual', child: Text('Manual')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _method = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _pumpSource,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Pump Source'),
                      items: const [
                        DropdownMenuItem(value: 'solar', child: Text('Solar')),
                        DropdownMenuItem(
                            value: 'electric', child: Text('Electric')),
                        DropdownMenuItem(
                            value: 'diesel', child: Text('Diesel')),
                        DropdownMenuItem(value: 'canal', child: Text('Canal')),
                        DropdownMenuItem(
                            value: 'manual', child: Text('Manual')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _pumpSource = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration (mins)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _litresCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Water (litres)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _moistureCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Soil Moisture % (Optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                ),
              ),
              const SizedBox(height: 14),
              // Photo picker (Camera + Multi-Gallery)
              const Text(
                'Field / Irrigation Photos (Optional)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: _saving ? null : _pickFromCamera,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: _saving ? null : _pickFromGallery,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
              if (_existingPhotoUrls.isNotEmpty || _newPhotos.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 76,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ..._existingPhotoUrls.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final fullUrl = ApiConfig.resolveMediaUrl(entry.value);
                        return _EditablePhotoThumb(
                          image: Image.network(
                            fullUrl,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppColors.accentMint,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                          onRemove: () =>
                              setState(() => _existingPhotoUrls.removeAt(idx)),
                        );
                      }),
                      ..._newPhotos.asMap().entries.map((entry) {
                        final idx = entry.key;
                        return _EditablePhotoThumb(
                          image: Image.file(
                            File(entry.value.path),
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                          onRemove: () =>
                              setState(() => _newPhotos.removeAt(idx)),
                        );
                      }),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(widget.existing != null ? 'Update Log' : 'Save Log'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditablePhotoThumb extends StatelessWidget {
  const _EditablePhotoThumb({
    required this.image,
    required this.onRemove,
  });

  final Widget image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 72, height: 72, child: image),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IrrigationPhotoViewerScreen extends StatefulWidget {
  const _IrrigationPhotoViewerScreen({
    required this.photoUrls,
    required this.initialIndex,
  });

  final List<String> photoUrls;
  final int initialIndex;

  @override
  State<_IrrigationPhotoViewerScreen> createState() =>
      _IrrigationPhotoViewerScreenState();
}

class _IrrigationPhotoViewerScreenState
    extends State<_IrrigationPhotoViewerScreen> {
  late final PageController _pageCtrl;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _pageCtrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_current + 1} / ${widget.photoUrls.length}'),
      ),
      body: PageView.builder(
        controller: _pageCtrl,
        onPageChanged: (i) => setState(() => _current = i),
        itemCount: widget.photoUrls.length,
        itemBuilder: (_, idx) {
          final url = ApiConfig.resolveMediaUrl(widget.photoUrls[idx]);
          return InteractiveViewer(
            child: Center(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 56,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 5. Carbon Credits — fixed static EST AGRX content (no link, per client confirmation on 02/01).
class _WaterCarbonCreditScreen extends StatelessWidget {
  const _WaterCarbonCreditScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Carbon Credits')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [AppColors.primaryDarkGreen, AppColors.primaryGreen],
              ),
            ),
            child: const Column(
              children: [
                Icon(Icons.eco_rounded, size: 44, color: Colors.white),
                SizedBox(height: 8),
                Text(
                  'Carbon Credits in Agriculture',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '"Grow a greener future, one crop at a time"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Fixed EST AGRX Carbon Credits content (confirmed with client on 02/01)
          const _CarbonInfoSection(
            title: 'What is Carbon Credit in Agriculture?',
            body:
                'Carbon credits are certificates issued to farmers for adopting sustainable agricultural practices that reduce greenhouse gas emissions. These credits can be sold on carbon markets, providing an additional revenue stream for farmers.',
          ),
          const SizedBox(height: 12),
          const _CarbonInfoSection(
            title: 'Benefits of Carbon Credit in Agriculture',
            steps: [
              ('Increased Revenue', 'Sell carbon credits to generate additional income.'),
              ('Improved Soil Health', 'Adopt sustainable practices that enhance soil fertility and structure.'),
              ('Enhanced Crop Yields', 'Implement climate-resilient agriculture techniques to boost crop productivity.'),
              ('Contribution to Climate Change Mitigation', 'Play a vital role in reducing greenhouse gas emissions and combating climate change.'),
            ],
          ),
          const SizedBox(height: 12),
          const _CarbonInfoSection(
            title: 'How EST AGRX Works',
            steps: [
              ('Registration', 'Farmers register their land and agricultural practices on our platform.'),
              ('Data Collection', "We collect data on farmers' practices and emissions reductions."),
              ('Carbon Credit Verification', 'Our experts verify the carbon credits generated by farmers.'),
              ('Credit Sales', 'We facilitate the sale of carbon credits on international markets.'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.accentMint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primaryLightGreen),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join the EST AGRX Community Today!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDarkGreen,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Contact us: Learn more about our program and how to get involved.\n\nTogether, let\'s grow a more sustainable future for agriculture!',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _CarbonInfoSection extends StatelessWidget {
  const _CarbonInfoSection({
    required this.title,
    this.body,
    this.steps,
  });

  final String title;
  final String? body;
  final List<(String, String)>? steps;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDarkGreen,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: 8),
            Text(
              body!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ],
          if (steps != null) ...[
            const SizedBox(height: 10),
            ...steps!.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final (heading, desc) = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.accentMint,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$idx',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDarkGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.38,
                          ),
                          children: [
                            TextSpan(
                              text: '$heading: ',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            TextSpan(text: desc),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// 6. Waterlogging Alert powered by Open-Meteo 24h & 72h precipitation forecast.
class _WaterloggingAlertScreen extends StatelessWidget {
  const _WaterloggingAlertScreen({required this.weather});

  final WeatherBundle? weather;

  @override
  Widget build(BuildContext context) {
    final risk = weather?.advisory.waterloggingRisk;
    final Color riskColor = switch (risk?.level) {
      'high' => AppColors.error,
      'moderate' => const Color(0xFFEF6C00),
      _ => AppColors.primaryGreen,
    };

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Waterlogging Alert')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (risk == null)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.divider),
              ),
              child: const Text(
                'Load weather for your field location first to evaluate 72-hour waterlogging risk.',
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: riskColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: riskColor, width: 1.4),
              ),
              child: Column(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 44, color: riskColor),
                  const SizedBox(height: 8),
                  Text(
                    '${risk.level.toUpperCase()} RISK',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: riskColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    risk.advice,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    icon: Icons.grain_rounded,
                    color: const Color(0xFF0277BD),
                    label: 'Rain Next 24h',
                    value: '${risk.rainNext24hMm.toStringAsFixed(1)} mm',
                    hint: 'Today forecast',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricTile(
                    icon: Icons.thunderstorm_rounded,
                    color: const Color(0xFF1565C0),
                    label: 'Rain Next 72h',
                    value: '${risk.rainNext72hMm.toStringAsFixed(1)} mm',
                    hint: '3-day cumulative',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CitySearchSheet extends StatefulWidget {
  const _CitySearchSheet();

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  final _ctrl = TextEditingController();
  List<GeocodePlace> _results = const [];
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final list = await IrrigationService.instance.searchLocations(q);
      if (!mounted) return;
      setState(() => _results = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Search City or Region',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            onChanged: (v) {
              if (v.trim().length >= 3) _search(v);
            },
            decoration: InputDecoration(
              hintText: 'e.g., Arusha, Nairobi, Des Moines, Pune',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: () => _search(_ctrl.text),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primaryGreen),
              ),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.error),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (_, idx) {
                  final place = _results[idx];
                  return ListTile(
                    leading: const Icon(Icons.location_on_outlined,
                        color: AppColors.primaryGreen),
                    title: Text(place.name),
                    subtitle: Text(
                      [place.admin1, place.country]
                          .where((s) => s.isNotEmpty)
                          .join(', '),
                    ),
                    onTap: () => Navigator.of(context).pop(place),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.hint,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String hint;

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
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            hint,
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _ZoneRow extends StatelessWidget {
  const _ZoneRow({
    required this.color,
    required this.range,
    required this.label,
  });

  final Color color;
  final String range;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          range,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _IrrigationPhotoHeroBanner extends StatelessWidget {
  const _IrrigationPhotoHeroBanner({required this.hasLiveWeather});

  final bool hasLiveWeather;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 168,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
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
              'assets/images/smart_irrigation_banner.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x1A000000),
                    Color(0x40000000),
                    Color(0xCC0C2B18),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.38),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasLiveWeather
                                  ? const Color(0xFF69F0AE)
                                  : Colors.white70,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'PRECISION IRRIGATION',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Water Smart, Grow Stronger',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Weather-aware scheduling, soil estimates & usage logs',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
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

class _IrrigationModuleCard extends StatelessWidget {
  const _IrrigationModuleCard({
    required this.title,
    required this.subtitle,
    required this.metric,
    required this.imageAsset,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String metric;
  final String imageAsset;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(16),
      elevation: 1.4,
      shadowColor: Colors.black.withValues(alpha: 0.07),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE3E8E2),
              width: 1.0,
            ),
          ),
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Image.asset(
                        imageAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              if (metric.isNotEmpty)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      metric,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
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

IconData _weatherIcon(int code) {
  if (code == 0 || code == 1) return Icons.wb_sunny_rounded;
  if (code == 2) return Icons.cloud_queue_rounded;
  if (code == 3 || code == 45 || code == 48) return Icons.cloud_rounded;
  if (code >= 51 && code <= 67) return Icons.grain_rounded;
  if (code >= 71 && code <= 77) return Icons.ac_unit_rounded;
  if (code >= 80 && code <= 82) return Icons.umbrella_rounded;
  if (code >= 95) return Icons.thunderstorm_rounded;
  return Icons.wb_cloudy_rounded;
}

String _capitalize(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');
}

String _formatLitres(double litres) {
  if (litres >= 1000) {
    return '${(litres / 1000).toStringAsFixed(1)} kL';
  }
  return '${litres.toStringAsFixed(0)} L';
}
