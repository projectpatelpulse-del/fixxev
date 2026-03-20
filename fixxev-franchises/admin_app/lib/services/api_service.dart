import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/franchise_model.dart';

class ApiService {
  late final Dio _dio;

  ApiService() {
    // Safely get base URL with fallback
    String baseUrl = 'https://fixxev-api.onrender.com/api';
    try {
      baseUrl = dotenv.get(
        'API_URL',
        fallback: 'https://fixxev-api.onrender.com/api',
      );
    } catch (e) {
      // dotenv not initialized, use default
      print('Warning: Dotenv not initialized, using default API URL: $baseUrl');
    }

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Add auth interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  // Login
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', response.data['token']);
      await prefs.setString('admin_name', response.data['name'] ?? 'Admin');
      await prefs.setString('admin_email', response.data['email']);

      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(e.response!.data['message'] ?? 'Login failed');
      }
      throw Exception('Login failed: $e');
    }
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Get all franchises
  Future<List<FranchiseModel>> getFranchises() async {
    try {
      final response = await _dio.get('/franchises');
      final List data = response.data;
      return data.map((e) => FranchiseModel.fromJson(e)).toList();
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['message'] ?? 'Failed to load franchises',
        );
      }
      throw Exception('Failed to load franchises: $e');
    }
  }

  // Update franchise
  Future<void> updateFranchise(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/franchises/$id', data: data);
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['message'] ?? 'Failed to update franchise',
        );
      }
      throw Exception('Failed to update franchise: $e');
    }
  }

  // Delete franchise
  Future<void> deleteFranchise(String id) async {
    try {
      await _dio.delete('/franchises/$id');
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['message'] ?? 'Failed to delete franchise',
        );
      }
      throw Exception('Failed to delete franchise: $e');
    }
  }

  // --- Services ---
  Future<void> updateService(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/services/$id', data: data);
    } catch (e) {
      throw Exception('Failed to update service: $e');
    }
  }

  Future<void> deleteService(String id) async {
    try {
      await _dio.delete('/services/$id');
    } catch (e) {
      throw Exception('Failed to delete service: $e');
    }
  }

  // --- File Upload ---
  Future<String> uploadFile(List<int> bytes, String filename) async {
    try {
      FormData formData = FormData.fromMap({
        'image': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final response = await _dio.post('/upload', data: formData);
      return response.data['url'];
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }

  // Get all users
  Future<List<dynamic>> getUsers() async {
    try {
      final response = await _dio.get('/users');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load users: $e');
    }
  }

  // Get user by UID
  Future<Map<String, dynamic>> getUserById(String uid) async {
    try {
      final response = await _dio.get('/users/$uid');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load user details: $e');
    }
  }

  // Get all KYC records
  Future<List<dynamic>> getKycRecords() async {
    try {
      final response = await _dio.get('/kyc');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load KYC records: $e');
    }
  }

  // Get KYC history for a specific user
  Future<List<dynamic>> getKycByUserId(String userId) async {
    try {
      final response = await _dio.get('/kyc/user/$userId');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load user KYC history: $e');
    }
  }

  // Verify or Reject KYC
  Future<void> verifyKyc(
    String kycId,
    String status, {
    String? rejectionReason,
  }) async {
    try {
      await _dio.put(
        '/kyc/$kycId/verify',
        data: {'status': status, 'rejectionReason': rejectionReason},
      );
    } catch (e) {
      throw Exception('Failed to update KYC status: $e');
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

  // Update general settings
  Future<void> updateSettings(Map<String, dynamic> data) async {
    try {
      await _dio.put('/settings', data: data);
    } catch (e) {
      throw Exception('Failed to update settings: $e');
    }
  }

  // Change password
  Future<void> changePassword(String oldPassword, String newPassword) async {
    try {
      await _dio.post(
        '/auth/change-password',
        data: {'oldPassword': oldPassword, 'newPassword': newPassword},
      );
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw Exception(
          e.response!.data['error'] ?? 'Failed to change password',
        );
      }
      throw Exception('Failed to change password: $e');
    }
  }

  // --- Service Management ---
  Future<List<dynamic>> getServiceRequests() async {
    try {
      final response = await _dio.get('/franchises/admin/service-requests/all');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load service requests: $e');
    }
  }

  Future<void> approveServiceRequest(
    String franchiseId,
    String requestId,
    String status,
  ) async {
    try {
      await _dio.post(
        '/franchises/admin/service-approve',
        data: {
          'franchiseId': franchiseId,
          'requestId': requestId,
          'status': status,
        },
      );
    } catch (e) {
      throw Exception('Failed to update service request status: $e');
    }
  }

  // --- Analytics ---
  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final response = await _dio.get('/analytics/admin-stats');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load analytics: $e');
    }
  }

  // --- Bookings ---
  Future<List<dynamic>> getBookings() async {
    try {
      final response = await _dio.get('/bookings');
      return response.data['bookings'] ?? [];
    } catch (e) {
      throw Exception('Failed to load bookings: $e');
    }
  }

  // --- Notifications ---
  Future<List<dynamic>> getAdminNotifications() async {
    try {
      final response = await _dio.get('/notifications/admin/admin');
      return response.data['notifications'] ?? [];
    } catch (e) {
      throw Exception('Failed to load notifications: $e');
    }
  }

  // --- Services ---
  Future<List<dynamic>> getAllServices() async {
    try {
      final response = await _dio.get('/services');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load services: $e');
    }
  }

  Future<void> addService(Map<String, dynamic> data) async {
    try {
      await _dio.post('/services', data: data);
    } catch (e) {
      throw Exception('Failed to create service: $e');
    }
  }

  // --- Offers ---
  Future<List<dynamic>> getOffers() async {
    try {
      final response = await _dio.get('/offers');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load offers: $e');
    }
  }

  Future<void> createOffer(Map<String, dynamic> data) async {
    try {
      await _dio.post('/offers', data: data);
    } catch (e) {
      throw Exception('Failed to create offer: $e');
    }
  }

  Future<void> updateOffer(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/offers/$id', data: data);
    } catch (e) {
      throw Exception('Failed to update offer: $e');
    }
  }

  Future<void> deleteOffer(String id) async {
    try {
      await _dio.delete('/offers/$id');
    } catch (e) {
      throw Exception('Failed to delete offer: $e');
    }
  }

  // --- Expert Tips ---
  Future<List<dynamic>> getTips() async {
    try {
      final response = await _dio.get('/expert-tips');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load tips: $e');
    }
  }

  Future<void> createTip(Map<String, dynamic> data) async {
    try {
      await _dio.post('/expert-tips', data: data);
    } catch (e) {
      throw Exception('Failed to create tip: $e');
    }
  }

  Future<void> updateTip(String id, Map<String, dynamic> data) async {
    try {
      await _dio.put('/expert-tips/$id', data: data);
    } catch (e) {
      throw Exception('Failed to update tip: $e');
    }
  }

  Future<void> deleteTip(String id) async {
    try {
      await _dio.delete('/expert-tips/$id');
    } catch (e) {
      throw Exception('Failed to delete tip: $e');
    }
  }
}
