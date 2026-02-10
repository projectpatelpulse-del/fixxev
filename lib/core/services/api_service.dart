import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _getBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  static String _getBaseUrl() {
    // Priority 1: Environment variable if provided via --dart-define
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;

    // Priority 2: Use local backend if in debug mode on web/local
    if (kDebugMode) {
      return 'http://localhost:5001/api';
    }

    // Priority 3: Production fallback
    return 'https://api.fixxev.in/api';
  }

  // --- Services ---
  Future<List<dynamic>> getServices() async {
    try {
      final response = await _dio.get('/services');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load services: $e');
    }
  }

  // --- Team ---
  Future<List<dynamic>> getTeam() async {
    try {
      final response = await _dio.get('/team');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load team: $e');
    }
  }

  // --- Products ---
  Future<List<dynamic>> getProducts() async {
    try {
      final response = await _dio.get('/products');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load products: $e');
    }
  }

  // --- New Products System ---
  Future<List<dynamic>> getCategories() async {
    try {
      final response = await _dio.get('/categories');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load categories: $e');
    }
  }

  Future<List<dynamic>> getNewProducts({
    String? categoryId,
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final queryParams = {
        if (categoryId != null) 'categoryId': categoryId,
        'page': page,
        'limit': limit,
      };
      final response = await _dio.get(
        '/new-products',
        queryParameters: queryParams,
      );
      return response.data;
    } catch (e) {
      throw Exception('Failed to load new products: $e');
    }
  }

  Future<dynamic> getProductById(String id) async {
    try {
      final response = await _dio.get('/new-products/$id');
      return response.data;
    } catch (e) {
      return null;
    }
  }

  Future<List<dynamic>> getTopRatedProducts() async {
    try {
      // Mocking for now by fetching top 8 products
      final response = await _dio.get(
        '/new-products',
        queryParameters: {'limit': 8},
      );
      return response.data;
    } catch (e) {
      return [];
    }
  }

  // --- Blogs ---
  Future<List<dynamic>> getBlogs() async {
    try {
      final response = await _dio.get('/blog');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load blogs: $e');
    }
  }

  // --- Page Content ---
  Future<Map<String, dynamic>> getPageContent(String pageName) async {
    try {
      final response = await _dio.get('/page-content/$pageName');
      final content = response.data['content'];
      if (content != null) {
        return (content as Map).cast<String, dynamic>();
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // --- Leads ---
  Future<bool> submitLead(Map<String, dynamic> leadData) async {
    try {
      final response = await _dio.post('/leads', data: leadData);
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  // --- Maintenance ---
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await _dio.get('/settings');
      if (response.data != null) {
        return (response.data as Map).cast<String, dynamic>();
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // --- User Auth ---
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/user-auth/login',
        data: {'email': email, 'password': password},
      );
      return response.data;
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<Map<String, dynamic>> signup(Map<String, dynamic> userData) async {
    try {
      final response = await _dio.post('/user-auth/signup', data: userData);
      return response.data;
    } catch (e) {
      throw Exception('Signup failed: $e');
    }
  }

  Future<Map<String, dynamic>> googleAuth(
    Map<String, dynamic> googleData,
  ) async {
    try {
      final response = await _dio.post('/user-auth/google', data: googleData);
      return response.data;
    } catch (e) {
      throw Exception('Google Auth failed: $e');
    }
  }

  // --- About Sections ---
  Future<List<dynamic>> getAboutSections() async {
    try {
      final response = await _dio.get('/about-sections');
      return response.data;
    } catch (e) {
      return [];
    }
  }

  // --- Franchise Types ---
  Future<List<dynamic>> getFranchiseTypes() async {
    try {
      final response = await _dio.get('/franchise-types');
      return response.data;
    } catch (e) {
      return [];
    }
  }

  // --- CKD Features ---
  Future<List<dynamic>> getCKDFeatures() async {
    try {
      final response = await _dio.get('/ckd-features');
      return response.data;
    } catch (e) {
      return [];
    }
  }
}
