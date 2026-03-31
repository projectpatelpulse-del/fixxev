import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReportService {
  String get _baseUrl => ApiService.baseUrl;

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// GET /api/reports/party
  /// [partyId] optional MongoDB ObjectId string
  Future<Map<String, dynamic>> getPartyReport({
    DateTime? startDate,
    DateTime? endDate,
    String? partyId,
    String? warehouseId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (partyId != null && partyId.isNotEmpty) params['partyId'] = partyId;
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;

    final uri = Uri.parse('$_baseUrl/reports/party').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('Party Report Error: ${response.body}');
    throw Exception('Failed to load party report (${response.statusCode})');
  }

  /// GET /api/reports/sales
  Future<Map<String, dynamic>> getSalesReport({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;

    final uri = Uri.parse('$_baseUrl/reports/sales').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('Sales Report Error: ${response.body}');
    throw Exception('Failed to load sales report (${response.statusCode})');
  }

  /// GET /api/reports/expenses
  Future<Map<String, dynamic>> getExpenseReport({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;

    final uri = Uri.parse('$_baseUrl/reports/expenses').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('Expense Report Error: ${response.body}');
    throw Exception('Failed to load expense report (${response.statusCode})');
  }

  /// GET /api/reports/purchases
  Future<Map<String, dynamic>> getPurchaseReport({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;

    final uri = Uri.parse('$_baseUrl/reports/purchases').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('Purchase Report Error: ${response.body}');
    throw Exception('Failed to load purchase report (${response.statusCode})');
  }

  /// GET /api/reports/profit-loss
  Future<Map<String, dynamic>> getProfitLoss({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;

    final uri = Uri.parse('$_baseUrl/reports/profit-loss').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('P&L Report Error: ${response.body}');
    throw Exception('Failed to load profit & loss report (${response.statusCode})');
  }

  /// GET /api/reports/warehouse
  Future<Map<String, dynamic>> getWarehouseReport({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
    String? search,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;
    if (search != null && search.isNotEmpty) params['search'] = search;

    final uri = Uri.parse('$_baseUrl/reports/warehouse').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    debugPrint('Warehouse Report Error: ${response.body}');
    throw Exception('Failed to load warehouse report (${response.statusCode})');
  }

  /// GET /api/reports/sales-detailed
  Future<Map<String, dynamic>> getSalesReportDetailed({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
    String? customerId,
    String? customerName,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;
    if (customerId != null && customerId.isNotEmpty) params['customerId'] = customerId;
    if (customerName != null && customerName.isNotEmpty) params['customerName'] = customerName;

    final uri = Uri.parse('$_baseUrl/reports/sales-detailed').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to load detailed sales report');
  }

  /// GET /api/reports/purchase-detailed
  Future<Map<String, dynamic>> getPurchaseReportDetailed({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
    String? supplierId,
  }) async {
    final params = <String, String>{};
    if (startDate != null) params['startDate'] = _formatDate(startDate);
    if (endDate != null) params['endDate'] = _formatDate(endDate);
    if (warehouseId != null && warehouseId.isNotEmpty) params['warehouseId'] = warehouseId;
    if (supplierId != null && supplierId.isNotEmpty) params['supplierId'] = supplierId;

    final uri = Uri.parse('$_baseUrl/reports/purchase-detailed').replace(queryParameters: params);
    final response = await http.get(uri, headers: await _getHeaders());

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to load detailed purchase report');
  }
}

