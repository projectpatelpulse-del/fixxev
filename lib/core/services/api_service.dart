import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: getBaseUrl(),
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  static String getBaseUrl() {
    // Priority 1: Environment variable if provided via --dart-define
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;

    // Check if we are running on the actual domain even in debug mode
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.contains('fixxev.in') || host.contains('vercel.app')) {
        return 'https://api.fixxev.in/api';
      }
    }

    // Priority 2: Keep website aligned with CRM data source in local debug.
    // This ensures products created/updated from CRM are visible on website too.
    if (kDebugMode) {
      if (kIsWeb) return 'http://localhost:5001/api';
      return 'http://localhost:5001/api';
    }

    // Priority 3: Production fallback
    return 'https://api.fixxev.in/api';
  }

  static String get baseUrl => getBaseUrl();

  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';
    if (imagePath.startsWith('http')) return imagePath;

    // Remove /api from baseUrl to get the server root
    final root = baseUrl.replaceAll('/api', '');

    // Ensure relative paths work correctly
    if (imagePath.startsWith('/')) {
      return '$root$imagePath';
    }
    return '$root/$imagePath';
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
      final response = await _dio.get(
        '/categories',
        queryParameters: {'limit': 1000},
      );
      if (response.data is Map) {
        return (response.data['categories'] as List?) ?? [];
      }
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
      if (response.data is Map) {
        return (response.data['products'] as List?) ?? [];
      }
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
      if (response.data is Map) {
        return (response.data['products'] as List?) ?? [];
      }
      return response.data is List ? response.data : [];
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
      if (e is DioException) {
        final errorData = e.response?.data;
        final errorMessage = errorData is Map ? errorData['error'] : errorData;
        throw Exception(errorMessage?.toString() ?? e.message);
      }
      throw Exception('Google Auth failed: $e');
    }
  }

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> updateData,
  ) async {
    try {
      final response = await _dio.post(
        '/user-auth/update-profile',
        data: updateData,
      );
      return response.data;
    } catch (e) {
      if (e is DioException) {
        final errorData = e.response?.data;
        final errorMessage = errorData is Map ? errorData['error'] : errorData;
        throw Exception(errorMessage?.toString() ?? e.message);
      }
      throw Exception('Profile update failed: $e');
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

  Future<String?> uploadImage(XFile file) async {
    try {
      String fileName = file.name;
      String? mimeType = lookupMimeType(fileName);

      FormData formData = FormData.fromMap({
        'image': await MultipartFile.fromBytes(
          await file.readAsBytes(),
          filename: fileName,
          contentType: mimeType != null ? MediaType.parse(mimeType) : null,
        ),
      });

      final response = await _dio.post('/upload', data: formData);
      return response.data['url'];
    } catch (e) {
      if (kDebugMode) print('Image upload failed: $e');
      return null;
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

  // --- Orders ---
  Future<Map<String, dynamic>> createOrder(
    Map<String, dynamic> orderData,
  ) async {
    try {
      final response = await _dio.post('/orders', data: orderData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create order: $e');
    }
  }
}
