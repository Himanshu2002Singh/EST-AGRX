import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class InputItem {
  const InputItem({
    required this.id,
    required this.category,
    required this.cropType,
    required this.subType,
    required this.title,
    required this.brandOrSupplier,
    required this.batchNumber,
    required this.invoiceNumber,
    required this.quantity,
    required this.unit,
    required this.applicationMethod,
    required this.targetPest,
    required this.cost,
    required this.currency,
    required this.paymentMode,
    required this.applicationDate,
    required this.isOrganic,
    required this.formType,
    required this.status,
    required this.notes,
    this.linkedBillId,
    this.safeHarvestDays,
    this.photoUrl,
    this.photoUrls = const [],
  });

  final int id;
  final String category;
  final String cropType;
  final String subType;
  final String title;
  final String brandOrSupplier;
  final String batchNumber;
  final String invoiceNumber;
  final double quantity;
  final String unit;
  final String applicationMethod;
  final String targetPest;
  final double cost;
  final String currency;
  final String paymentMode;
  final int? linkedBillId;
  final String applicationDate;
  final int? safeHarvestDays;
  final bool isOrganic;
  final String formType;
  final String? photoUrl;
  final List<String> photoUrls;
  final String status;
  final String notes;

  factory InputItem.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['photoUrl'] as String?;
    final rawList = (json['photoUrls'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final photos = (rawList != null && rawList.isNotEmpty)
        ? rawList
        : (rawUrl != null && rawUrl.isNotEmpty ? [rawUrl] : <String>[]);

    return InputItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      category: (json['category'] as String?) ?? 'seed',
      cropType: (json['cropType'] as String?) ?? '',
      subType: (json['subType'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      brandOrSupplier: (json['brandOrSupplier'] as String?) ?? '',
      batchNumber: (json['batchNumber'] as String?) ?? '',
      invoiceNumber: (json['invoiceNumber'] as String?) ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      unit: (json['unit'] as String?) ?? 'kg',
      applicationMethod: (json['applicationMethod'] as String?) ?? '',
      targetPest: (json['targetPest'] as String?) ?? '',
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?) ?? 'USD',
      paymentMode: (json['paymentMode'] as String?) ?? 'Cash',
      linkedBillId: (json['linkedBillId'] as num?)?.toInt(),
      applicationDate: (json['applicationDate'] as String?) ?? '',
      safeHarvestDays: (json['safeHarvestDays'] as num?)?.toInt(),
      isOrganic: json['isOrganic'] == true,
      formType: (json['formType'] as String?) ?? '',
      photoUrl: photos.isNotEmpty ? photos.first : null,
      photoUrls: photos,
      status: (json['status'] as String?) ?? 'logged',
      notes: (json['notes'] as String?) ?? '',
    );
  }
}

class InputSummary {
  const InputSummary({
    required this.totalRecords,
    required this.totalCost,
    required this.totalBilledAmount,
    required this.counts,
    required this.costByCategory,
  });

  final int totalRecords;
  final double totalCost;
  final double totalBilledAmount;
  final Map<String, int> counts;
  final Map<String, double> costByCategory;

  factory InputSummary.empty() => const InputSummary(
        totalRecords: 0,
        totalCost: 0,
        totalBilledAmount: 0,
        counts: {},
        costByCategory: {},
      );

  factory InputSummary.fromJson(Map<String, dynamic> json) {
    final rawCounts = (json['counts'] as Map<String, dynamic>? ?? {});
    final rawCosts = (json['costByCategory'] as Map<String, dynamic>? ?? {});
    return InputSummary(
      totalRecords: (json['totalRecords'] as num?)?.toInt() ?? 0,
      totalCost: (json['totalCost'] as num?)?.toDouble() ?? 0,
      totalBilledAmount: (json['totalBilledAmount'] as num?)?.toDouble() ?? 0,
      counts: rawCounts.map((k, v) => MapEntry(k, (v as num).toInt())),
      costByCategory:
          rawCosts.map((k, v) => MapEntry(k, (v as num).toDouble())),
    );
  }
}

class InputListResult {
  const InputListResult({
    required this.summary,
    required this.records,
  });

  final InputSummary summary;
  final List<InputItem> records;
}

class InputService {
  InputService._();
  static final InputService instance = InputService._();

  static String currencyForCountry(String isoCode) {
    switch (isoCode.trim().toUpperCase()) {
      case 'AU':
        return 'AUD';
      case 'BD':
        return 'BDT';
      case 'BR':
        return 'BRL';
      case 'CA':
        return 'CAD';
      case 'EG':
        return 'EGP';
      case 'ET':
        return 'ETB';
      case 'DE':
      case 'FR':
      case 'ES':
      case 'NL':
        return 'EUR';
      case 'GH':
        return 'GHS';
      case 'IN':
        return 'INR';
      case 'ID':
        return 'IDR';
      case 'KE':
        return 'KES';
      case 'MY':
        return 'MYR';
      case 'MX':
        return 'MXN';
      case 'NG':
        return 'NGN';
      case 'PK':
        return 'PKR';
      case 'PH':
        return 'PHP';
      case 'ZA':
        return 'ZAR';
      case 'TZ':
        return 'TZS';
      case 'TH':
        return 'THB';
      case 'UG':
        return 'UGX';
      case 'AE':
        return 'AED';
      case 'GB':
        return 'GBP';
      case 'US':
        return 'USD';
      case 'VN':
        return 'VND';
      default:
        return 'USD';
    }
  }

  static String currencySymbol(String code) {
    switch (code.trim().toUpperCase()) {
      case 'AUD':
        return 'A\$';
      case 'BDT':
        return '৳';
      case 'BRL':
        return 'R\$';
      case 'CAD':
        return 'C\$';
      case 'EGP':
        return 'E£';
      case 'ETB':
        return 'Br ';
      case 'EUR':
        return '€';
      case 'GHS':
        return '₵';
      case 'INR':
        return '₹';
      case 'IDR':
        return 'Rp ';
      case 'KES':
        return 'KSh ';
      case 'MYR':
        return 'RM ';
      case 'MXN':
        return 'MX\$';
      case 'NGN':
        return '₦';
      case 'PKR':
        return 'Rs ';
      case 'PHP':
        return '₱';
      case 'ZAR':
        return 'R';
      case 'TZS':
        return 'TSh ';
      case 'THB':
        return '฿';
      case 'UGX':
        return 'USh ';
      case 'AED':
        return 'AED ';
      case 'GBP':
        return '£';
      case 'VND':
        return '₫';
      case 'USD':
        return '\$';
      default:
        return '$code ';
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

  Future<InputListResult> fetchInputs({String? category}) async {
    final query = category != null && category.isNotEmpty
        ? '?category=$category'
        : '';
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/inputs$query'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 12));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final summary = InputSummary.fromJson(
        body['summary'] as Map<String, dynamic>? ?? {},
      );
      final rawList = (body['records'] as List<dynamic>? ?? []);
      return InputListResult(
        summary: summary,
        records: rawList
            .map((e) => InputItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    throw Exception((body['message'] as String?) ?? 'Failed to load records.');
  }

  Future<InputItem> saveInput({
    int? id,
    required String category,
    required String title,
    String cropType = '',
    String subType = '',
    String brandOrSupplier = '',
    String batchNumber = '',
    String invoiceNumber = '',
    double quantity = 0,
    String unit = 'kg',
    String applicationMethod = '',
    String targetPest = '',
    double cost = 0,
    required String currency,
    String paymentMode = 'Cash',
    int? linkedBillId,
    required String applicationDate,
    int? safeHarvestDays,
    bool isOrganic = false,
    String formType = '',
    String? photoUrl,
    List<String>? photoUrls,
    String? status,
    String notes = '',
  }) async {
    final resolvedPhotos = photoUrls ??
        (photoUrl != null && photoUrl.isNotEmpty ? [photoUrl] : <String>[]);
    final payload = jsonEncode({
      'category': category,
      'cropType': cropType,
      'subType': subType,
      'title': title,
      'brandOrSupplier': brandOrSupplier,
      'batchNumber': batchNumber,
      'invoiceNumber': invoiceNumber,
      'quantity': quantity,
      'unit': unit,
      'applicationMethod': applicationMethod,
      'targetPest': targetPest,
      'cost': cost,
      'currency': currency,
      'paymentMode': paymentMode,
      'linkedBillId': ?linkedBillId,
      'applicationDate': applicationDate,
      'safeHarvestDays': ?safeHarvestDays,
      'isOrganic': isOrganic,
      'formType': formType,
      'photoUrl': resolvedPhotos.isNotEmpty ? resolvedPhotos.first : null,
      'photoUrls': resolvedPhotos,
      'status': ?status,
      'notes': notes,
    });

    final uri = id == null
        ? Uri.parse('${ApiConfig.baseUrl}/inputs')
        : Uri.parse('${ApiConfig.baseUrl}/inputs/$id');

    final response = id == null
        ? await http
            .post(uri, headers: _headers(), body: payload)
            .timeout(const Duration(seconds: 15))
        : await http
            .put(uri, headers: _headers(), body: payload)
            .timeout(const Duration(seconds: 15));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return InputItem.fromJson(body['record'] as Map<String, dynamic>);
    }
    throw Exception((body['message'] as String?) ?? 'Failed to save record.');
  }

  /// Uploads an image file to `POST /api/inputs/upload` (stored in backend/uploads/).
  /// Returns the relative server path (e.g. `/uploads/input-xxx.jpg`).
  Future<String> uploadPhoto(String filePath) async {
    final token = AuthService.instance.token;
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/inputs/upload'),
    );
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(await http.MultipartFile.fromPath('photo', filePath));

    final streamed = await request.send().timeout(const Duration(seconds: 20));
    final bodyText = await streamed.stream.bytesToString();
    final body = jsonDecode(bodyText) as Map<String, dynamic>;

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return body['photoUrl'] as String;
    }
    throw Exception((body['message'] as String?) ?? 'Photo upload failed.');
  }

  /// Uploads multiple image files to `POST /api/inputs/upload-multiple`.
  Future<List<String>> uploadPhotos(List<String> filePaths) async {
    if (filePaths.isEmpty) return [];
    final token = AuthService.instance.token;
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/inputs/upload-multiple'),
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

  Future<void> deleteInput(int id) async {
    final response = await http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}/inputs/$id'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception((body['message'] as String?) ?? 'Failed to delete record.');
    }
  }
}
