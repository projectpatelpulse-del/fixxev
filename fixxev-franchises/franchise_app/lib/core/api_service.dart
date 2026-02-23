import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  late final Dio _dio;
  late final String baseUrl;

  // Singleton instance
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  ApiService._internal() {
    // Load from .env
    baseUrl = dotenv.env['API_URL'] ?? 'https://fixxev-api.onrender.com/api/';

    // Auto-adjust for Android Emulator if on localhost and not web
    if (!kIsWeb && baseUrl.contains('localhost')) {
      if (Platform.isAndroid) {
        baseUrl = baseUrl.replaceFirst('localhost', '10.0.2.2');
      }
    }

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('franchise_token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          return handler.next(e);
        },
      ),
    );
  }

  // Login
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/franchises/login',
        data: {'email': email, 'password': password},
      );

      final token = response.data['token'];
      final franchise = response.data['franchise'];
      final id = franchise['id'];
      final name = franchise['name'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('franchise_token', token);
      await prefs.setString('franchise_id', id);
      await prefs.setString('franchise_name', name);

      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Login failed');
      }
      throw Exception('Login failed: $e');
    }
  }

  // Google Login
  Future<Map<String, dynamic>> googleLogin(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/franchises/google-login', data: data);

      final token = response.data['token'];
      final franchise = response.data['franchise'];
      final id = franchise['id'];
      final name = franchise['name'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('franchise_token', token);
      await prefs.setString('franchise_id', id);
      await prefs.setString('franchise_name', name);

      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Google Login failed');
      }
      throw Exception('Google Login failed: $e');
    }
  }

  // Register
  Future<Map<String, dynamic>> registerFranchise(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.post('/franchises/register', data: data);

      if (response.data['token'] != null) {
        final token = response.data['token'];
        final franchise = response.data['franchise'];
        final id = franchise['id'];
        final name = franchise['name'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('franchise_token', token);
        await prefs.setString('franchise_id', id);
        if (name != null) await prefs.setString('franchise_name', name);
      }
      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Registration failed');
      }
      throw Exception('Registration failed: $e');
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await _dio.get('/franchises/me');
      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['message'] ?? 'Failed to load profile',
        );
      }
      throw Exception('Failed to load profile: $e');
    }
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception('No franchise ID found');
      await _dio.put('/franchises/$id', data: data);
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Update failed');
      }
      throw Exception('Update failed: $e');
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Upload File (Returns URL)
  Future<String> uploadFile(List<int> bytes, String filename) async {
    try {
      // Determine content type from filename
      String ext = filename.split('.').last.toLowerCase();
      String mimeType = 'image/jpeg'; // Default
      if (ext == 'png')
        mimeType = 'image/png';
      else if (ext == 'webp')
        mimeType = 'image/webp';
      else if (ext == 'gif')
        mimeType = 'image/gif';
      else if (ext == 'svg')
        mimeType = 'image/svg+xml';

      // Ensure filename has extension if missing (common in some pickers)
      if (!filename.contains('.')) {
        filename = '$filename.jpg';
      }

      FormData formData = FormData.fromMap({
        'image': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: MediaType.parse(mimeType),
        ),
      });

      final response = await _dio.post(
        '/upload',
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          headers: {'Accept': 'application/json'},
        ),
      );
      return response.data['url'];
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Upload failed');
      }
      throw Exception('Upload failed: $e');
    }
  }

  // Update Franchise (for Step 3, 4, etc.)
  Future<void> updateFranchise(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/franchises/$id', data: data);
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Update failed');
      }
      throw Exception('Update failed: $e');
    }
  }

  // Get general settings
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await _dio.get('/settings');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load settings: $e');
    }
  }

  // --- Service Management ---
  Future<Map<String, dynamic>> getMyServices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception('No franchise ID found');
      final response = await _dio.get('/franchises/services/my/$id');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load services: $e');
    }
  }

  Future<List<dynamic>> getAllServices() async {
    try {
      final response = await _dio.get('/services');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load all services: $e');
    }
  }

  Future<void> requestService({
    List<String>? serviceIds,
    List<Map<String, dynamic>>? customServices,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception('No franchise ID found');
      await _dio.post(
        '/franchises/services/request',
        data: {
          'franchiseId': id,
          'serviceIds': serviceIds,
          'customServices': customServices,
        },
      );
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['message'] ?? 'Service request failed',
        );
      }
      throw Exception('Service request failed: $e');
    }
  }

  // --- Product & Ordering ---
  Future<List<dynamic>> getCategories() async {
    try {
      final response = await _dio.get('/categories');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load categories: $e');
    }
  }

  Future<List<dynamic>> getMasterProducts({
    String? categoryId,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (categoryId != null) queryParams['categoryId'] = categoryId;
      if (search != null) queryParams['search'] = search;

      final response = await _dio.get(
        '/new-products',
        queryParameters: queryParams,
      );
      return response.data;
    } catch (e) {
      throw Exception('Failed to load products: $e');
    }
  }

  Future<Map<String, dynamic>> placePurchaseOrder({
    required List<Map<String, dynamic>> items,
    required double totalAmount,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      final name = prefs.getString('franchise_name') ?? 'Franchise';
      if (id == null) throw Exception('No franchise ID found');

      final response = await _dio.post(
        '/orders',
        data: {
          'customerName': name,
          'source': 'Franchise',
          'franchiseId': id,
          'type': 'Purchase',
          'items': items,
          'totalAmount': totalAmount,
          'paymentStatus': 'Pending',
        },
      );
      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Failed to place order');
      }
      throw Exception('Failed to place order: $e');
    }
  }

  Future<List<dynamic>> getMyOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('franchise_id');
      if (id == null) throw Exception('No franchise ID found');
      final response = await _dio.get('/orders/franchise/$id');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load orders: $e');
    }
  }
}
