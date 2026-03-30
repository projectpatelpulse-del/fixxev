import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  static String get baseUrl {
    // Forcing local for now to ensure we hit the local server with my changes
    return 'http://localhost:5001/api';
  }

  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';
    if (imagePath.startsWith('http')) return imagePath;

    // If we are running locally but the images are relative, 
    // they are almost certainly on the production server unless a local backend is used.
    String root = baseUrl.replaceAll('/api', '');
    if (root.contains('localhost') || root.contains('127.0.0.1')) {
      // If we are testing locally, relative paths should point to the live server
      // so images actually show up.
      root = 'https://api.fixxev.in';
    }

    // Ensure relative paths work correctly and handle 'public/' if present
    String cleanPath = imagePath;
    if (cleanPath.startsWith('public/')) {
      cleanPath = cleanPath.substring(7);
    } else if (cleanPath.startsWith('/public/')) {
      cleanPath = cleanPath.substring(8);
    }

    if (cleanPath.startsWith('/')) {
      return '$root$cleanPath';
    }
    return '$root/$cleanPath';
  }

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- Auth ---
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('user', json.encode(data['admin']));
      await prefs.setString('role', data['admin']['role'] ?? 'super_admin');
      if (data['admin']['warehouseId'] != null) {
        await prefs.setString('warehouseId', data['admin']['warehouseId']);
      }
      if (data['admin']['storeId'] != null) {
        await prefs.setString('storeId', data['admin']['storeId']);
      }
      return data;
    } else {
      throw Exception('Failed to login: ${response.statusCode}');
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return null;

    final response = await http.get(
      Uri.parse('$baseUrl/auth/profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'
      },
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    return null;
  }

  Future<Map<String, dynamic>?> updateProfile(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return null;

    final response = await http.patch(
      Uri.parse('$baseUrl/auth/profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'
      },
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    throw Exception('Failed to update profile: ${response.statusCode}');
  }

  Future<String?> uploadProfileImage(dynamic bytes, String fileName) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return null;

    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload/'));
    request.headers['Authorization'] = 'Bearer $token';

    if (bytes is List<int>) {
      request.files.add(
          http.MultipartFile.fromBytes('image', bytes, filename: fileName));
    } else {
      // Fallback for non-bytes if needed
      request.files
          .add(await http.MultipartFile.fromPath('image', bytes.toString()));
    }

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = json.decode(response.body);
      return data['url'];
    }
    throw Exception('Failed to upload image: ${response.statusCode}');
  }

  Future<Map<String, dynamic>> getProducts({
    String? search,
    String? categoryId,
    String? categoryName,
    bool onlyActive = false,
    bool onlyMyProducts = false,
    String? statusFilter,
    int page = 1,
    int limit = 20,
  }) async {
    String url = '$baseUrl/new-products';
    List<String> params = [];
    params.add('page=$page');
    params.add('limit=$limit');
    if (search != null && search.isNotEmpty) {
      params.add('search=${Uri.encodeComponent(search)}');
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      params.add('categoryId=${Uri.encodeComponent(categoryId)}');
    }
    if (categoryName != null && categoryName.isNotEmpty) {
      params.add('categoryName=${Uri.encodeComponent(categoryName)}');
    }
    if (onlyActive) {
      params.add('onlyActiveCategories=true');
    }
    if (onlyMyProducts) {
      params.add('onlyMyProducts=true');
    }
    if (statusFilter != null && statusFilter != 'All') {
      params.add('stockStatus=${Uri.encodeComponent(statusFilter)}');
    }
    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final headers = await _getHeaders();
    final response = await http.get(Uri.parse(url), headers: headers);
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {'products': decoded, 'total': decoded.length, 'page': 1};
      }
      return decoded;
    } else {
      throw Exception('Failed to load products');
    }
  }

  // --- Stock Requests ---
  Future<List<dynamic>> getStockRequests({String? warehouseId}) async {
    final headers = await _getHeaders();
    String url = '$baseUrl/stock-requests';
    if (warehouseId != null) url += '?warehouseId=$warehouseId';

    final response = await http.get(Uri.parse(url), headers: headers);
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load stock requests');
    }
  }

  Future<Map<String, dynamic>> createStockRequest(
      String productId, int quantity, String? notes) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/stock-requests'),
      headers: headers,
      body: json.encode({
        'productId': productId,
        'quantity': quantity,
        'notes': notes,
      }),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to create stock request');
    }
  }

  Future<void> approveStockRequest(String id, String? actionNotes) async {
    final headers = await _getHeaders();
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/approve'),
      headers: headers,
      body: json.encode({'actionNotes': actionNotes}),
    );
    if (response.statusCode != 200) {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to approve request');
    }
  }

  Future<void> rejectStockRequest(String id, String? actionNotes) async {
    final headers = await _getHeaders();
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/reject'),
      headers: headers,
      body: json.encode({'actionNotes': actionNotes}),
    );
    if (response.statusCode != 200) {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to reject request');
    }
  }

  Future<void> completeStockRequest(String id, String? actionNotes) async {
    final headers = await _getHeaders();
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/complete'),
      headers: headers,
      body: json.encode({'actionNotes': actionNotes}),
    );
    if (response.statusCode != 200) {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to complete request');
    }
  }

  Future<void> shipStockRequest(String id, String? actionNotes) async {
    final headers = await _getHeaders();
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/ship'),
      headers: headers,
      body: json.encode({'actionNotes': actionNotes}),
    );
    if (response.statusCode != 200) {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ?? 'Failed to ship request');
    }
  }

  // --- Products (Continued) ---
  Future<void> deleteProduct(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/new-products/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete product');
    }
  }

  Future<dynamic> createProduct(Map<String, dynamic> productData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/new-products'),
      headers: await _getHeaders(),
      body: json.encode(productData),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create product: ${response.body}');
    }
  }

  Future<dynamic> updateProduct(
      String id, Map<String, dynamic> productData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/new-products/$id'),
      headers: await _getHeaders(),
      body: json.encode(productData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update product: ${response.body}');
    }
  }

  // --- Orders ---

  Future<Map<String, dynamic>> getOrders({int page = 1, int limit = 20}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/orders?page=$page&limit=$limit'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {'orders': decoded, 'total': decoded.length, 'page': 1};
      }
      return decoded;
    } else {
      throw Exception('Failed to load orders');
    }
  }

  Future<dynamic> updateOrderStatus(String id, String status) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/status'),
      headers: await _getHeaders(),
      body: json.encode({'status': status}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      try {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Failed to update order status');
      } catch (e) {
        if (e is Exception && e.toString().contains('Exception: ')) {
          rethrow;
        }
        throw Exception('Failed to update order status: ${response.body}');
      }
    }
  }

  Future<dynamic> assignWarehouseToOrder(String id, String? warehouseId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/assign-warehouse'),
      headers: await _getHeaders(),
      body: json.encode({'warehouseId': warehouseId}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to assign warehouse: ${response.body}');
    }
  }

  Future<void> deleteOrder(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/orders/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete order: ${response.body}');
    }
  }

  Future<dynamic> createOrder(Map<String, dynamic> orderData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: await _getHeaders(),
      body: json.encode(orderData),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create order: ${response.body}');
    }
  }

  // --- Dashboard ---
  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await http.get(
      Uri.parse('$baseUrl/dashboard/stats'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load dashboard stats');
    }
  }

  // --- Stores ---
  Future<List<dynamic>> getStores() async {
    final response = await http.get(
      Uri.parse('$baseUrl/stores'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return List<dynamic>.from(json.decode(response.body));
    } else {
      throw Exception('Failed to load stores');
    }
  }

  Future<Map<String, dynamic>> getStoreDetail(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/stores/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load store detail');
    }
  }

  Future<dynamic> createStore(Map<String, dynamic> storeData) async {
    // Bidirectional mirroring to ensure backend compatibility
    // 1. Mirror from top-level to admin fields
    if (storeData['adminEmail'] == null && storeData['email'] != null) {
      storeData['adminEmail'] = storeData['email'];
    }
    if (storeData['adminPassword'] == null && storeData['password'] != null) {
      storeData['adminPassword'] = storeData['password'];
    }
    // 2. Mirror from admin fields back to top-level if missing
    if (storeData['email'] == null && storeData['adminEmail'] != null) {
      storeData['email'] = storeData['adminEmail'];
    }
    if (storeData['password'] == null && storeData['adminPassword'] != null) {
      storeData['password'] = storeData['adminPassword'];
    }

    final response = await http.post(
      Uri.parse('$baseUrl/stores'),
      headers: await _getHeaders(),
      body: json.encode(storeData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create franchise: ${response.body}');
    }
  }

  Future<dynamic> updateStore(String id, Map<String, dynamic> storeData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/stores/$id'),
      headers: await _getHeaders(),
      body: json.encode(storeData),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update franchise: ${response.body}');
    }
  }

  Future<void> deleteStore(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/stores/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete franchise');
    }
  }

  Future<Map<String, dynamic>> getCategories(
      {int page = 1, int limit = 20}) async {
    final response = await http
        .get(Uri.parse('$baseUrl/categories?page=$page&limit=$limit'));
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {'categories': decoded, 'total': decoded.length, 'page': 1};
      }
      return decoded;
    } else {
      throw Exception('Failed to load categories');
    }
  }

  Future<dynamic> createCategory(Map<String, dynamic> categoryData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/categories'),
      headers: await _getHeaders(),
      body: json.encode(categoryData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create category: ${response.body}');
    }
  }

  Future<dynamic> updateCategory(
      String id, Map<String, dynamic> categoryData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/categories/$id'),
      headers: await _getHeaders(),
      body: json.encode(categoryData),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update category: ${response.body}');
    }
  }

  Future<void> deleteCategory(String id) async {
    final response = await http.delete(Uri.parse('$baseUrl/categories/$id'));
    if (response.statusCode != 200) {
      throw Exception('Failed to delete category');
    }
  }

  Future<dynamic> toggleCategoryStatus(String id) async {
    final response =
        await http.patch(Uri.parse('$baseUrl/categories/$id/toggle-status'));
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to toggle category status');
    }
  }

  // --- Billing ---
  Future<List<dynamic>> getBilling() async {
    final response = await http.get(Uri.parse('$baseUrl/billing'));
    if (response.statusCode == 200) {
      return List<dynamic>.from(json.decode(response.body));
    } else {
      throw Exception('Failed to load billing');
    }
  }

  // --- Settings & Security ---
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('No authentication token found');

    final response = await http.post(
      Uri.parse('$baseUrl/auth/change-password'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'
      },
      body: json.encode({
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      final data = json.decode(response.body);
      throw Exception(data['error'] ?? 'Failed to update password');
    }
  }

  // --- Warehouse & Inventory (WMS) ---
  Future<List<dynamic>> getWarehouses() async {
    final response = await http.get(
      Uri.parse('$baseUrl/warehouses'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load warehouses');
    }
  }

  Future<dynamic> createWarehouse(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/warehouses'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      final errorData = json.decode(response.body);
      throw Exception(errorData['error'] ??
          errorData['message'] ??
          'Failed to create warehouse: ${response.statusCode}');
    }
  }

  Future<dynamic> updateWarehouse(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/warehouses/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update warehouse: ${response.statusCode}');
    }
  }

  Future<dynamic> saveInvoiceDetails(
      String id, Map<String, dynamic> details) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/invoice-details'),
      headers: await _getHeaders(),
      body: json.encode(details),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to save invoice details: ${response.statusCode}');
    }
  }

  Future<dynamic> savePurchaseInvoiceDetails(
      String id, Map<String, dynamic> details) async {
    final response = await http.put(
      Uri.parse('$baseUrl/purchases/$id/invoice-details'),
      headers: await _getHeaders(),
      body: json.encode(details),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception(
          'Failed to save purchase invoice details: ${response.statusCode}');
    }
  }

  Future<dynamic> deleteWarehouse(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/warehouses/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to delete warehouse: ${response.statusCode}');
    }
  }

  Future<List<dynamic>> getInventory(
      {String? warehouseId,
      String? productId,
      bool onlyLowStock = false}) async {
    String url = '$baseUrl/inventory';
    List<String> params = [];
    if (warehouseId != null) params.add('warehouseId=$warehouseId');
    if (productId != null) params.add('productId=$productId');
    if (onlyLowStock) params.add('onlyLowStock=true');
    if (params.isNotEmpty) url += '?${params.join('&')}';

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load inventory');
    }
  }

  Future<dynamic> adjustStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/adjust'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to adjust stock: ${response.statusCode}');
    }
  }

  Future<dynamic> bulkAdjustStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/bulk-adjust'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed bulk adjustment: ${response.statusCode}');
    }
  }

  Future<dynamic> transferStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/transfer'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to transfer stock: ${response.statusCode}');
    }
  }

  Future<List<dynamic>> getStockMovements(
      {String? warehouseId, String? productId}) async {
    String url = '$baseUrl/inventory/movements';
    List<String> params = [];
    if (warehouseId != null) params.add('warehouseId=$warehouseId');
    if (productId != null) params.add('productId=$productId');
    if (params.isNotEmpty) url += '?${params.join('&')}';

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load stock movements');
    }
  }

  Future<Map<String, dynamic>> recordPurchase(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/purchases'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to record purchase: ${response.statusCode}');
    }
  }

  Future<List<dynamic>> getPurchases() async {
    final response = await http.get(
      Uri.parse('$baseUrl/purchases'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return (json.decode(response.body) as List);
    } else {
      throw Exception('Failed to load purchases');
    }
  }

  // --- Parties ---
  Future<List<dynamic>> getParties() async {
    final response = await http.get(
      Uri.parse('$baseUrl/parties'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load parties');
    }
  }

  Future<dynamic> createParty(Map<String, dynamic> partyData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/parties'),
      headers: await _getHeaders(),
      body: json.encode(partyData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create party: ${response.body}');
    }
  }

  // --- CRM Invoices ---
  Future<List<dynamic>> getCRMInvoices({
    String? type,
    String? customerName,
    String? invoiceId,
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    String url = '$baseUrl/crm-invoices';
    List<String> params = [];
    if (type != null) params.add('type=${Uri.encodeComponent(type)}');
    if (customerName != null && customerName.isNotEmpty) params.add('customerName=${Uri.encodeComponent(customerName)}');
    if (invoiceId != null && invoiceId.isNotEmpty) params.add('invoiceId=${Uri.encodeComponent(invoiceId)}');
    if (startDate != null && startDate.isNotEmpty) params.add('startDate=${Uri.encodeComponent(startDate)}');
    if (endDate != null && endDate.isNotEmpty) params.add('endDate=${Uri.encodeComponent(endDate)}');
    if (status != null && status.isNotEmpty) params.add('status=${Uri.encodeComponent(status)}');
    
    if (params.isNotEmpty) url += '?${params.join('&')}';

    final response = await http.get(Uri.parse(url), headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load invoices');
    }
  }

  Future<String> getNextCRMInvoiceId(String type) async {
    final response = await http.get(
      Uri.parse('$baseUrl/crm-invoices/next-id?type=$type'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['nextId'];
    } else {
      throw Exception('Failed to get next ID');
    }
  }

  Future<dynamic> createCRMInvoice(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/crm-invoices'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create invoice: ${response.body}');
    }
  }

  Future<dynamic> updateCRMInvoice(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/crm-invoices/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update invoice: ${response.body}');
    }
  }

  Future<void> deleteCRMInvoice(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/crm-invoices/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete invoice');
    }
  }

  Future<dynamic> updateParty(String id, Map<String, dynamic> partyData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/parties/$id'),
      headers: await _getHeaders(),
      body: json.encode(partyData),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update party: ${response.body}');
    }
  }

  Future<void> deleteParty(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/parties/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete party: ${response.body}');
    }
  }

  // --- Invoice Templates ---
  Future<List<dynamic>> getInvoiceTemplates() async {
    final response = await http.get(
      Uri.parse('$baseUrl/invoice-templates'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load invoice templates');
    }
  }

  Future<Map<String, dynamic>> uploadInvoiceTemplate({
    required Uint8List bytes,
    required String fileName,
    required String name,
    bool isDefault = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('No authentication token found');

    var request = http.MultipartRequest(
        'POST', Uri.parse('$baseUrl/invoice-templates/upload'));
    request.headers['Authorization'] = 'Bearer $token';

    request.fields['name'] = name;
    request.fields['isDefault'] = isDefault.toString();

    request.files.add(
        http.MultipartFile.fromBytes('template', bytes, filename: fileName));

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    }
    throw Exception('Failed to upload template: ${response.body}');
  }

  Future<void> deleteInvoiceTemplate(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/invoice-templates/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete template: ${response.body}');
    }
  }

  String getInvoiceDownloadUrl(String orderId, {String? templateId}) {
    String url = '$baseUrl/invoice-templates/generate/$orderId';
    if (templateId != null) {
      url += '?templateId=$templateId';
    }
    return url;
  }

  // --- Bill Of Supply ---
  Future<List<dynamic>> getBillsOfSupply({
    String? partyName,
    String? billId,
    String? startDate,
    String? endDate,
    String? status,
    String? supplyPlace,
  }) async {
    String url = '$baseUrl/bill-of-supply';
    List<String> params = [];
    if (partyName != null && partyName.isNotEmpty) params.add('partyName=${Uri.encodeComponent(partyName)}');
    if (billId != null && billId.isNotEmpty) params.add('billId=${Uri.encodeComponent(billId)}');
    if (startDate != null && startDate.isNotEmpty) params.add('startDate=${Uri.encodeComponent(startDate)}');
    if (endDate != null && endDate.isNotEmpty) params.add('endDate=${Uri.encodeComponent(endDate)}');
    if (status != null && status.isNotEmpty) params.add('status=${Uri.encodeComponent(status)}');
    if (supplyPlace != null && supplyPlace.isNotEmpty) params.add('supplyPlace=${Uri.encodeComponent(supplyPlace)}');
    if (params.isNotEmpty) url += '?${params.join('&')}';

    final response = await http.get(Uri.parse(url), headers: await _getHeaders());
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load bills of supply');
    }
  }

  Future<dynamic> createBillOfSupply(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/bill-of-supply'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to create bill of supply: ${response.body}');
    }
  }

  Future<dynamic> updateBillOfSupply(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/bill-of-supply/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to update bill of supply: ${response.body}');
    }
  }

  Future<void> deleteBillOfSupply(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/bill-of-supply/$id'),
      headers: await _getHeaders(),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to delete bill of supply');
    }
  }
}
