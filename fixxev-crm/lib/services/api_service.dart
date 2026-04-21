import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static String get baseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;

    if (kIsWeb) {
      final host = Uri.base.host;
      final isLocalHost = host.isEmpty ||
          host == 'localhost' ||
          host == '127.0.0.1' ||
          host == '::1';

      if (isLocalHost) {
        return 'http://localhost:5001/api';
      }

      if (host.contains('fixxev.in') || host.contains('vercel.app')) {
        return 'https://api.fixxev.in/api';
      }

      return 'http://localhost:5001/api';
    }

    return 'http://10.0.2.2:5001/api';
  }

  static String get rootUrl => baseUrl.replaceAll('/api', '');

  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    String cleanPath = imagePath.trim();

    if (cleanPath.startsWith('public/')) {
      cleanPath = cleanPath.substring(7);
    } else if (cleanPath.startsWith('/public/')) {
      cleanPath = cleanPath.substring(8);
    }

    if (cleanPath.startsWith('/')) {
      return '$rootUrl$cleanPath';
    }

    return '$rootUrl/$cleanPath';
  }

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Exception _handleError(http.Response response, {String? fallbackMessage}) {
    try {
      final body = json.decode(response.body);
      if (body is Map<String, dynamic>) {
        final message = body['message'] ??
            body['error'] ??
            fallbackMessage ??
            'Request failed';
        return Exception(message);
      }
    } catch (_) {}

    return Exception(
        fallbackMessage ?? 'Request failed: ${response.statusCode}');
  }

  // -------------------- Auth --------------------

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('token', data['token'] ?? '');
      await prefs.setString('user', json.encode(data['admin'] ?? {}));
      await prefs.setString(
        'role',
        (data['admin']?['role'] ?? 'super_admin').toString(),
      );

      if (data['admin']?['warehouseId'] != null) {
        await prefs.setString(
          'warehouseId',
          data['admin']['warehouseId'].toString(),
        );
      }

      if (data['admin']?['storeId'] != null) {
        await prefs.setString(
          'storeId',
          data['admin']['storeId'].toString(),
        );
      }

      return data;
    }

    throw _handleError(response, fallbackMessage: 'Failed to login');
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) return null;

    final response = await http.get(
      Uri.parse('$baseUrl/auth/profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    if (response.statusCode == 401) {
      return null;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load profile');
  }

  Future<Map<String, dynamic>?> updateProfile(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) return null;

    final response = await http.patch(
      Uri.parse('$baseUrl/auth/profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to update profile');
  }

  Future<String?> uploadProfileImage(dynamic bytes, String fileName) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) return null;

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/upload/'),
    );

    request.headers['Authorization'] = 'Bearer $token';

    if (bytes is Uint8List || bytes is List<int>) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: fileName,
        ),
      );
    } else {
      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          bytes.toString(),
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return data['url']?.toString();
    }

    throw _handleError(response, fallbackMessage: 'Failed to upload image');
  }

  // -------------------- Products --------------------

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
    final List<String> params = [
      'page=$page',
      'limit=$limit',
    ];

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
    if (statusFilter != null &&
        statusFilter.isNotEmpty &&
        statusFilter != 'All') {
      params.add('stockStatus=${Uri.encodeComponent(statusFilter)}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {
          'products': decoded,
          'total': decoded.length,
          'page': 1,
        };
      }
      return decoded as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load products');
  }

  Future<void> deleteProduct(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/new-products/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to delete product');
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
    }

    throw _handleError(response, fallbackMessage: 'Failed to create product');
  }

  Future<dynamic> updateProduct(
    String id,
    Map<String, dynamic> productData,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/new-products/$id'),
      headers: await _getHeaders(),
      body: json.encode(productData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update product');
  }

  Future<Map<String, dynamic>> getProductById(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/new-products/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to load product detail',
    );
  }

  // -------------------- Stock Requests --------------------

  Future<List<dynamic>> getStockRequests({String? warehouseId}) async {
    String url = '$baseUrl/stock-requests';
    if (warehouseId != null && warehouseId.isNotEmpty) {
      url += '?warehouseId=${Uri.encodeComponent(warehouseId)}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to load stock requests');
  }

  Future<Map<String, dynamic>> createStockRequest(
    String productId,
    int quantity,
    String? notes,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/stock-requests'),
      headers: await _getHeaders(),
      body: json.encode({
        'productId': productId,
        'quantity': quantity,
        'notes': notes,
      }),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to create stock request');
  }

  Future<void> approveStockRequest(String id, String? actionNotes) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/approve'),
      headers: await _getHeaders(),
      body: json.encode({'actionNotes': actionNotes}),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to approve request');
    }
  }

  Future<void> rejectStockRequest(String id, String? actionNotes) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/reject'),
      headers: await _getHeaders(),
      body: json.encode({'actionNotes': actionNotes}),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to reject request');
    }
  }

  Future<void> completeStockRequest(String id, String? actionNotes) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/complete'),
      headers: await _getHeaders(),
      body: json.encode({'actionNotes': actionNotes}),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to complete request');
    }
  }

  Future<void> shipStockRequest(String id, String? actionNotes) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/stock-requests/$id/ship'),
      headers: await _getHeaders(),
      body: json.encode({'actionNotes': actionNotes}),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to ship request');
    }
  }

  // -------------------- Orders --------------------

  Future<Map<String, dynamic>> getOrders({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/orders?page=$page&limit=$limit'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {
          'orders': decoded,
          'total': decoded.length,
          'page': 1,
        };
      }
      return decoded as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load orders');
  }

  Future<dynamic> updateOrderStatus(String id, String status) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/status'),
      headers: await _getHeaders(),
      body: json.encode({'status': status}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to update order status');
  }

  Future<dynamic> updateOrder(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update order');
  }

  Future<dynamic> assignWarehouseToOrder(String id, String? warehouseId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/assign-warehouse'),
      headers: await _getHeaders(),
      body: json.encode({'warehouseId': warehouseId}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to assign warehouse');
  }

  Future<void> deleteOrder(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/orders/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to delete order');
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
    }

    throw _handleError(response, fallbackMessage: 'Failed to create order');
  }

  // -------------------- Dashboard --------------------

  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await http.get(
      Uri.parse('$baseUrl/dashboard/stats'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to load dashboard stats');
  }

  // -------------------- Stores --------------------

  Future<List<dynamic>> getStores() async {
    final response = await http.get(
      Uri.parse('$baseUrl/stores'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return List<dynamic>.from(json.decode(response.body));
    }

    throw _handleError(response, fallbackMessage: 'Failed to load stores');
  }

  Future<Map<String, dynamic>> getStoreDetail(String id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/stores/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to load store detail');
  }

  Future<dynamic> createStore(Map<String, dynamic> storeData) async {
    if (storeData['adminEmail'] == null && storeData['email'] != null) {
      storeData['adminEmail'] = storeData['email'];
    }
    if (storeData['adminPassword'] == null && storeData['password'] != null) {
      storeData['adminPassword'] = storeData['password'];
    }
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
    }

    throw _handleError(response, fallbackMessage: 'Failed to create franchise');
  }

  Future<dynamic> updateStore(String id, Map<String, dynamic> storeData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/stores/$id'),
      headers: await _getHeaders(),
      body: json.encode(storeData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update franchise');
  }

  Future<void> deleteStore(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/stores/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to delete franchise');
    }
  }

  // -------------------- Categories --------------------

  Future<Map<String, dynamic>> getCategories({
    int page = 1,
    int limit = 20,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/categories?page=$page&limit=$limit'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) {
        return {
          'categories': decoded,
          'total': decoded.length,
          'page': 1,
        };
      }
      return decoded as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load categories');
  }

  Future<dynamic> createCategory(Map<String, dynamic> categoryData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/categories'),
      headers: await _getHeaders(),
      body: json.encode(categoryData),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to create category');
  }

  Future<dynamic> updateCategory(
    String id,
    Map<String, dynamic> categoryData,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/categories/$id'),
      headers: await _getHeaders(),
      body: json.encode(categoryData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update category');
  }

  Future<void> deleteCategory(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/categories/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to delete category');
    }
  }

  Future<dynamic> toggleCategoryStatus(String id) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/categories/$id/toggle-status'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to toggle category status',
    );
  }

  // -------------------- Billing --------------------

  Future<List<dynamic>> getBilling() async {
    final response = await http.get(
      Uri.parse('$baseUrl/billing'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return List<dynamic>.from(json.decode(response.body));
    }

    throw _handleError(response, fallbackMessage: 'Failed to load billing');
  }

  // -------------------- Settings & Security --------------------

  Future<void> changePassword(String oldPassword, String newPassword) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('No authentication token found');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/auth/change-password'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to update password');
    }
  }

  // -------------------- Warehouses --------------------

  Future<List<dynamic>> getWarehouses() async {
    final response = await http.get(
      Uri.parse('$baseUrl/warehouses'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load warehouses');
  }

  Future<dynamic> createWarehouse(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/warehouses'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to create warehouse');
  }

  Future<dynamic> updateWarehouse(String id, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/warehouses/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update warehouse');
  }

  Future<dynamic> deleteWarehouse(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/warehouses/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to delete warehouse');
  }

  // -------------------- Inventory --------------------

  Future<List<dynamic>> getInventory({
    String? warehouseId,
    String? productId,
    bool onlyLowStock = false,
  }) async {
    String url = '$baseUrl/inventory';
    final List<String> params = [];

    if (warehouseId != null && warehouseId.isNotEmpty) {
      params.add('warehouseId=${Uri.encodeComponent(warehouseId)}');
    }
    if (productId != null && productId.isNotEmpty) {
      params.add('productId=${Uri.encodeComponent(productId)}');
    }
    if (onlyLowStock) {
      params.add('onlyLowStock=true');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load inventory');
  }

  Future<dynamic> adjustStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/adjust'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to adjust stock');
  }

  Future<dynamic> bulkAdjustStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/bulk-adjust'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed bulk adjustment');
  }

  Future<dynamic> transferStock(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/inventory/transfer'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to transfer stock');
  }

  Future<List<dynamic>> getStockMovements({
    String? warehouseId,
    String? productId,
  }) async {
    String url = '$baseUrl/inventory/movements';
    final List<String> params = [];

    if (warehouseId != null && warehouseId.isNotEmpty) {
      params.add('warehouseId=${Uri.encodeComponent(warehouseId)}');
    }
    if (productId != null && productId.isNotEmpty) {
      params.add('productId=${Uri.encodeComponent(productId)}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to load stock movements');
  }

  // -------------------- Purchases --------------------

  Future<Map<String, dynamic>> recordPurchase(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/purchases'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to record purchase');
  }

  Future<List<dynamic>> getPurchases() async {
    final response = await http.get(
      Uri.parse('$baseUrl/purchases'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load purchases');
  }

  Future<dynamic> saveInvoiceDetails(
    String id,
    Map<String, dynamic> details,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/orders/$id/invoice-details'),
      headers: await _getHeaders(),
      body: json.encode(details),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to save invoice details',
    );
  }

  Future<dynamic> savePurchaseInvoiceDetails(
    String id,
    Map<String, dynamic> details,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/purchases/$id/invoice-details'),
      headers: await _getHeaders(),
      body: json.encode(details),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to save purchase invoice details',
    );
  }

  // -------------------- Parties --------------------

  Future<List<dynamic>> getParties() async {
    final response = await http.get(
      Uri.parse('$baseUrl/parties'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load parties');
  }

  Future<dynamic> createParty(Map<String, dynamic> partyData) async {
    final response = await http.post(
      Uri.parse('$baseUrl/parties'),
      headers: await _getHeaders(),
      body: json.encode(partyData),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to create party');
  }

  Future<dynamic> updateParty(String id, Map<String, dynamic> partyData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/parties/$id'),
      headers: await _getHeaders(),
      body: json.encode(partyData),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update party');
  }

  Future<void> deleteParty(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/parties/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to delete party');
    }
  }

  // -------------------- CRM Invoices --------------------

  Future<List<dynamic>> getCRMInvoices({
    String? type,
    String? customerName,
    String? invoiceId,
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    String url = '$baseUrl/crm-invoices';
    final List<String> params = [];

    if (type != null && type.isNotEmpty) {
      params.add('type=${Uri.encodeComponent(type)}');
    }
    if (customerName != null && customerName.isNotEmpty) {
      params.add('customerName=${Uri.encodeComponent(customerName)}');
    }
    if (invoiceId != null && invoiceId.isNotEmpty) {
      params.add('invoiceId=${Uri.encodeComponent(invoiceId)}');
    }
    if (startDate != null && startDate.isNotEmpty) {
      params.add('startDate=${Uri.encodeComponent(startDate)}');
    }
    if (endDate != null && endDate.isNotEmpty) {
      params.add('endDate=${Uri.encodeComponent(endDate)}');
    }
    if (status != null && status.isNotEmpty) {
      params.add('status=${Uri.encodeComponent(status)}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      print('CRM Invoices raw response: ${response.body}');
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to load invoices');
  }

  Future<String> getNextCRMInvoiceId(String type) async {
    final response = await http.get(
      Uri.parse(
          '$baseUrl/crm-invoices/next-id?type=${Uri.encodeComponent(type)}'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return data['nextId'].toString();
    }

    throw _handleError(response, fallbackMessage: 'Failed to get next ID');
  }

  Future<dynamic> createCRMInvoice(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/crm-invoices'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to create invoice');
  }

  Future<dynamic> updateCRMInvoice(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/crm-invoices/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(response, fallbackMessage: 'Failed to update invoice');
  }

  Future<void> deleteCRMInvoice(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/crm-invoices/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response, fallbackMessage: 'Failed to delete invoice');
    }
  }

  // -------------------- Invoice Templates --------------------

  Future<List<dynamic>> getInvoiceTemplates() async {
    final response = await http.get(
      Uri.parse('$baseUrl/invoice-templates'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to load invoice templates',
    );
  }

  Future<Map<String, dynamic>> uploadInvoiceTemplate({
    required Uint8List bytes,
    required String fileName,
    required String name,
    bool isDefault = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('No authentication token found');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/invoice-templates/upload'),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.fields['name'] = name;
    request.fields['isDefault'] = isDefault.toString();

    request.files.add(
      http.MultipartFile.fromBytes(
        'template',
        bytes,
        filename: fileName,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw _handleError(response, fallbackMessage: 'Failed to upload template');
  }

  Future<void> deleteInvoiceTemplate(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/invoice-templates/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(response,
          fallbackMessage: 'Failed to delete template');
    }
  }

  String getInvoiceDownloadUrl(String orderId, {String? templateId}) {
    String url = '$baseUrl/invoice-templates/generate/$orderId';
    if (templateId != null && templateId.isNotEmpty) {
      url += '?templateId=${Uri.encodeComponent(templateId)}';
    }
    return url;
  }

  // -------------------- Bill Of Supply --------------------

  Future<List<dynamic>> getBillsOfSupply({
    String? partyName,
    String? billId,
    String? startDate,
    String? endDate,
    String? status,
    String? supplyPlace,
  }) async {
    String url = '$baseUrl/bill-of-supply';
    final List<String> params = [];

    if (partyName != null && partyName.isNotEmpty) {
      params.add('partyName=${Uri.encodeComponent(partyName)}');
    }
    if (billId != null && billId.isNotEmpty) {
      params.add('billId=${Uri.encodeComponent(billId)}');
    }
    if (startDate != null && startDate.isNotEmpty) {
      params.add('startDate=${Uri.encodeComponent(startDate)}');
    }
    if (endDate != null && endDate.isNotEmpty) {
      params.add('endDate=${Uri.encodeComponent(endDate)}');
    }
    if (status != null && status.isNotEmpty) {
      params.add('status=${Uri.encodeComponent(status)}');
    }
    if (supplyPlace != null && supplyPlace.isNotEmpty) {
      params.add('supplyPlace=${Uri.encodeComponent(supplyPlace)}');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body) as List<dynamic>;
    }

    throw _handleError(response,
        fallbackMessage: 'Failed to load bills of supply');
  }

  Future<dynamic> createBillOfSupply(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/bill-of-supply'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to create bill of supply',
    );
  }

  Future<dynamic> updateBillOfSupply(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/bill-of-supply/$id'),
      headers: await _getHeaders(),
      body: json.encode(data),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw _handleError(
      response,
      fallbackMessage: 'Failed to update bill of supply',
    );
  }

  Future<void> deleteBillOfSupply(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/bill-of-supply/$id'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw _handleError(
        response,
        fallbackMessage: 'Failed to delete bill of supply',
      );
    }
  }
}
