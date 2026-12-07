import 'dart:convert';
import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gas_models.dart';

class FrappeException implements Exception {
  final String message;
  const FrappeException(this.message);

  @override
  String toString() => message;
}

class FrappeClient {
  FrappeClient._();
  static final FrappeClient instance = FrappeClient._();

  static const _prefUrlKey = 'frappe_server_url';
  static const _prefUserKey = 'frappe_last_user';

  Dio? _dio;
  CookieJar? _cookieJar;
  String _baseUrl = '';
  String _lastUser = '';

  String get baseUrl => _baseUrl;
  String get lastUser => _lastUser;

  Future<void> init() async {
    if (_dio != null) return;
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_prefUrlKey) ?? '';
    _lastUser = prefs.getString(_prefUserKey) ?? '';

    try {
      final dir = await getApplicationDocumentsDirectory();
      _cookieJar = PersistCookieJar(
        storage: FileStorage('${dir.path}/.frappe_cookies/'),
      );
    } catch (_) {
      _cookieJar = CookieJar();
    }

    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        headers: {'Accept': 'application/json'},
      ),
    );
    _dio!.interceptors.add(CookieManager(_cookieJar!));
  }

  String _normaliseUrl(String raw) {
    var url = raw.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  Future<void> setServerUrl(String raw) async {
    await init();
    _baseUrl = _normaliseUrl(raw);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUrlKey, _baseUrl);
  }

  Future<void> login({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    await setServerUrl(serverUrl);
    await _post('/api/method/login', data: {
      'usr': username.trim(),
      'pwd': password,
    });
    _lastUser = username.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUserKey, _lastUser);
  }

  Future<void> logout() async {
    await init();
    if (_baseUrl.isNotEmpty) {
      try {
        await _post('/api/method/logout');
      } catch (_) {}
    }
    await _cookieJar?.deleteAll();
  }

  String absoluteUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    return '$_baseUrl${pathOrUrl.startsWith('/') ? '' : '/'}$pathOrUrl';
  }

  Future<String> downloadFile(String pathOrUrl, String filename) async {
    await init();
    if (_baseUrl.isEmpty) {
      throw const FrappeException('Please sign in to a server first.');
    }
    final dir = await getTemporaryDirectory();
    final safeName = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final savePath = '${dir.path}/$safeName';
    try {
      await _dio!.download(absoluteUrl(pathOrUrl), savePath);
      return savePath;
    } on DioException catch (e) {
      throw FrappeException(_extractError(e));
    }
  }

  Future<dynamic> _get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    await init();
    if (_baseUrl.isEmpty) {
      throw const FrappeException('Please sign in to a server first.');
    }
    try {
      final res = await _dio!.get('$_baseUrl$path', queryParameters: query);
      return _unwrap(res.data);
    } on DioException catch (e) {
      throw FrappeException(_extractError(e));
    }
  }

  Future<dynamic> _post(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    await init();
    if (_baseUrl.isEmpty) {
      throw const FrappeException('Please sign in to a server first.');
    }
    try {
      final res = await _dio!.post(
        '$_baseUrl$path',
        data: data,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return _unwrap(res.data);
    } on DioException catch (e) {
      throw FrappeException(_extractError(e));
    }
  }

  dynamic _unwrap(dynamic data) {
    if (data is Map<String, dynamic> && data.containsKey('message')) {
      return data['message'];
    }
    return data;
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      if (data['_server_messages'] != null) {
        try {
          final outer = jsonDecode(data['_server_messages'].toString()) as List;
          final parts = outer.map((entry) {
            final inner = jsonDecode(entry.toString());
            if (inner is Map && inner['message'] != null) {
              return _stripHtml(inner['message'].toString());
            }
            return _stripHtml(entry.toString());
          }).toList();
          if (parts.isNotEmpty) return parts.join('\n');
        } catch (_) {}
      }
      if (data['message'] != null) {
        return _stripHtml(data['message'].toString());
      }
      if (data['exception'] != null) {
        return _stripHtml(data['exception'].toString());
      }
    }
    if (e.type == DioExceptionType.connectionError ||
        e.error is SocketException) {
      return 'Could not reach the server. Check your connection and URL.';
    }
    return e.message ?? 'Request failed.';
  }

  String _stripHtml(String input) {
    return input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  // --- Home & Driver ---

  Future<HomeState> getHome() async {
    final res = await _get('/api/method/gas_distribution.api.driver.get_home');
    return HomeState.fromJson(Map<String, dynamic>.from(res));
  }

  Future<TripDetail> getTrip(String trip) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.get_trip',
      query: {'trip': trip},
    );
    return TripDetail.fromJson(Map<String, dynamic>.from(res));
  }

  Future<List<TripSaleRow>> getTripSales(String trip) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.get_trip_sales',
      query: {'trip': trip},
    );
    return (res as List? ?? const [])
        .map((e) => TripSaleRow.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<CustomerSearchHit>> searchCustomers(String text) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.search_customers',
      query: {'text': text},
    );
    return (res as List? ?? const [])
        .map((e) => CustomerSearchHit.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<CustomerDetail> getCustomer(String customer) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.get_customer',
      query: {'customer': customer},
    );
    return CustomerDetail.fromJson(Map<String, dynamic>.from(res));
  }

  Future<VoucherPreview> validateVoucher(String code) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.validate_voucher',
      query: {'voucher_code': code},
    );
    return VoucherPreview.fromJson(Map<String, dynamic>.from(res));
  }

  Future<SaleReceipt> createSale({
    required String trip,
    required String customer,
    required List<Map<String, dynamic>> lines,
    required String paymentMethod,
    String? chequeNumber,
    String? chequeDate,
    String? voucherCode,
    String? voucherImage,
    String? signature,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.driver.create_sale',
      data: {
        'trip': trip,
        'customer': customer,
        'lines': jsonEncode(lines),
        'payment_method': paymentMethod,
        if (chequeNumber != null && chequeNumber.isNotEmpty)
          'cheque_number': chequeNumber,
        if (chequeDate != null && chequeDate.isNotEmpty)
          'cheque_date': chequeDate,
        if (voucherCode != null && voucherCode.isNotEmpty)
          'voucher_code': voucherCode,
        if (voucherImage != null && voucherImage.isNotEmpty)
          'voucher_image': voucherImage,
        if (signature != null && signature.isNotEmpty) 'signature': signature,
      },
    );
    return SaleReceipt.fromJson(Map<String, dynamic>.from(res));
  }

  Future<String> returnLoan({
    required String trip,
    required String loan,
    required String cylinderType,
    required int quantity,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.driver.return_loan',
      data: {
        'trip': trip,
        'loan': loan,
        'cylinder_type': cylinderType,
        'quantity': quantity,
      },
    );
    return res.toString();
  }

  Future<String> raiseComplaint({
    required String customer,
    required String complaintType,
    required String description,
    String? cylinderType,
    String? salesInvoice,
    String? photoBase64,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.driver.raise_complaint',
      data: {
        'customer': customer,
        'complaint_type': complaintType,
        'description': description,
        if (cylinderType != null && cylinderType.isNotEmpty)
          'cylinder_type': cylinderType,
        if (salesInvoice != null && salesInvoice.isNotEmpty)
          'sales_invoice': salesInvoice,
        if (photoBase64 != null && photoBase64.isNotEmpty) 'photo': photoBase64,
      },
    );
    return res.toString();
  }

  Future<String> requestCredit({
    required String trip,
    required String customer,
    required double amount,
    required String reason,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.driver.request_credit',
      data: {
        'trip': trip,
        'customer': customer,
        'amount': amount,
        'reason': reason,
      },
    );
    return res.toString();
  }

  Future<List<Map<String, dynamic>>> getCreditRequests({
    required String trip,
    required String customer,
  }) async {
    final res = await _get(
      '/api/method/gas_distribution.api.driver.get_credit_requests',
      query: {'trip': trip, 'customer': customer},
    );
    return (res as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // --- Yard & Security ---

  Future<List<YardTrip>> getOpenYardTrips() async {
    final res =
        await _get('/api/method/gas_distribution.api.yard.get_open_trips');
    return (res as List? ?? const [])
        .map((e) => YardTrip.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> getTripOptions() async {
    final res =
        await _get('/api/method/gas_distribution.api.yard.get_trip_options');
    return Map<String, dynamic>.from(res);
  }

  Future<String> startTrip({
    required String vehicle,
    required String driver,
    String? route,
    List<String> helpers = const [],
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.yard.start_trip',
      data: {
        'vehicle': vehicle,
        'driver': driver,
        if (route != null && route.isNotEmpty) 'route': route,
        'helpers': jsonEncode(helpers),
      },
    );
    return res.toString();
  }

  Future<CountSheet> getCountSheet({
    required String trip,
    required String count,
  }) async {
    final res = await _get(
      '/api/method/gas_distribution.api.yard.get_count_sheet',
      query: {'trip': trip, 'count': count},
    );
    return CountSheet.fromJson(Map<String, dynamic>.from(res));
  }

  Future<String> submitCount({
    required String trip,
    required String count,
    List<Map<String, dynamic>>? rows,
    int? total,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.yard.submit_count',
      data: {
        'trip': trip,
        'count': count,
        if (rows != null) 'rows': jsonEncode(rows),
        'total': ?total,
      },
    );
    return res.toString();
  }

  Future<String> dispatchTrip(String trip) async {
    final res = await _post(
      '/api/method/gas_distribution.api.yard.dispatch',
      data: {'trip': trip},
    );
    return res.toString();
  }

  Future<String> closeTrip(String trip) async {
    final res = await _post(
      '/api/method/gas_distribution.api.yard.close_trip',
      data: {'trip': trip},
    );
    return res.toString();
  }

  Future<GateStatus> getGateStatus(String code) async {
    final res = await _get(
      '/api/method/gas_distribution.api.yard.get_gate_status',
      query: {'code': code},
    );
    return GateStatus.fromJson(Map<String, dynamic>.from(res));
  }

  Future<String> confirmGateExit(String trip) async {
    final res = await _post(
      '/api/method/gas_distribution.api.yard.confirm_gate_exit',
      data: {'trip': trip},
    );
    return res.toString();
  }

  // --- Cashier ---

  Future<List<CashierSettlement>> getSettlements() async {
    final res =
        await _get('/api/method/gas_distribution.api.cashier.get_settlements');
    return (res as List? ?? const [])
        .map((e) => CashierSettlement.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<double> settleTrip({
    required String trip,
    required double cashCounted,
    required double chequesCounted,
    String? reason,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.cashier.settle',
      data: {
        'trip': trip,
        'cash_counted': cashCounted,
        'cheques_counted': chequesCounted,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return (res as num?)?.toDouble() ?? 0;
  }

  // --- Manager / Credit / Director ---

  Future<DecisionsPayload> getDecisions() async {
    final res =
        await _get('/api/method/gas_distribution.api.approvals.get_decisions');
    return DecisionsPayload.fromJson(Map<String, dynamic>.from(res));
  }

  Future<String> resolveTrip({
    required String trip,
    required String action,
    String? reason,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.approvals.resolve_trip',
      data: {
        'trip': trip,
        'action': action,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return res.toString();
  }

  Future<String> approveFreeIssue(String name) async {
    final res = await _post(
      '/api/method/gas_distribution.api.approvals.approve_free_issue',
      data: {'name': name},
    );
    return res.toString();
  }

  Future<String> approveCredit(String name) async {
    final res = await _post(
      '/api/method/gas_distribution.api.approvals.approve_credit',
      data: {'name': name},
    );
    return res.toString();
  }

  Future<String> extendLoan({
    required String loan,
    required String newDueDate,
    required String reason,
  }) async {
    final res = await _post(
      '/api/method/gas_distribution.api.approvals.extend_loan',
      data: {
        'loan': loan,
        'new_due_date': newDueDate,
        'reason': reason,
      },
    );
    return res.toString();
  }

  Future<List<Map<String, dynamic>>> getFloatSummary() async {
    final res = await _get(
      '/api/method/gas_distribution.api.approvals.get_float_summary',
    );
    return (res as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getCustomerBalances() async {
    final res = await _get(
      '/api/method/gas_distribution.api.approvals.get_customer_balances',
    );
    return (res as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
