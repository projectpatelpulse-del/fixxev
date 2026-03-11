import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio _dio;
  static String? _token;
  static Map<String, dynamic>? _currentAdmin;
  static SharedPreferences? _prefs;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _getBaseUrl(),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (_token != null) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  static String _getBaseUrl() {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;

    if (kDebugMode) {
      return 'http://localhost:5001/api';
    }

    return 'https://api.fixxev.in/api';
  }

  // Public getter for Base URL
  static String get baseUrl => _getBaseUrl();

  // Public getter for Token
  static String? get authToken => _token;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _token = _prefs?.getString('auth_token');
  }

  // --- Auth ---
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );
      _token = response.data['token'];
      _currentAdmin = response.data['admin'];

      if (_prefs != null && _token != null) {
        await _prefs!.setString('auth_token', _token!);
      }

      return response.data;
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw e.response?.data['error'] ?? 'Login failed';
      }
      throw Exception('Login failed: $e');
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    try {
      final response = await _dio.get('/auth/profile');
      _currentAdmin = response.data;
      return response.data;
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 401) {
        logout(); // Clear invalid token
      }
      throw Exception('Failed to load profile: $e');
    }
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _dio.patch('/auth/profile', data: data);
      _currentAdmin = response.data;
      return response.data;
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    try {
      await _dio.post(
        '/auth/change-password',
        data: {'oldPassword': oldPassword, 'newPassword': newPassword},
      );
    } catch (e) {
      if (e is DioException && e.response != null) {
        throw e.response?.data['error'] ?? 'Failed to change password';
      }
      throw Exception('Failed to change password: $e');
    }
  }

  Map<String, dynamic>? get currentAdmin => _currentAdmin;
  String? get token => _token;

  void logout() {
    _token = null;
    _currentAdmin = null;
    _prefs?.remove('auth_token');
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

  Future<dynamic> createService(Map<String, dynamic> serviceData) async {
    try {
      final response = await _dio.post('/services', data: serviceData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create service: $e');
    }
  }

  Future<dynamic> updateService(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/services/$id', data: data);
      return response.data;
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

  // --- Team ---
  Future<List<dynamic>> getTeam() async {
    try {
      final response = await _dio.get('/team');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load team: $e');
    }
  }

  Future<dynamic> createTeamMember(Map<String, dynamic> memberData) async {
    try {
      final response = await _dio.post('/team', data: memberData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to add team member: $e');
    }
  }

  Future<dynamic> updateTeamMember(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/team/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update team member: $e');
    }
  }

  Future<void> deleteTeamMember(String id) async {
    try {
      await _dio.delete('/team/$id');
    } catch (e) {
      throw Exception('Failed to delete team member: $e');
    }
  }

  // --- Products ---
  Future<List<dynamic>> getProducts() async {
    try {
      final response = await _dio.get('/products');
      if (response.data is Map && response.data.containsKey('products')) {
        return response.data['products'];
      }
      return response.data;
    } catch (e) {
      throw Exception('Failed to load products: $e');
    }
  }

  Future<dynamic> createProduct(Map<String, dynamic> productData) async {
    try {
      final response = await _dio.post('/products', data: productData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to add product: $e');
    }
  }

  Future<dynamic> updateProduct(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/products/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update product: $e');
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      await _dio.delete('/products/$id');
    } catch (e) {
      throw Exception('Failed to delete product: $e');
    }
  }

  // --- Categories ---
  Future<List<dynamic>> getCategories() async {
    try {
      final response = await _dio.get('/categories');
      if (response.data is Map && response.data.containsKey('categories')) {
        return response.data['categories'];
      }
      return response.data;
    } catch (e) {
      throw Exception('Failed to load categories: $e');
    }
  }

  Future<dynamic> createCategory(Map<String, dynamic> categoryData) async {
    try {
      final response = await _dio.post('/categories', data: categoryData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to add category: $e');
    }
  }

  Future<dynamic> updateCategory(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/categories/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update category: $e');
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _dio.delete('/categories/$id');
    } catch (e) {
      throw Exception('Failed to delete category: $e');
    }
  }

  Future<dynamic> toggleCategoryStatus(String id) async {
    try {
      final response = await _dio.patch('/categories/$id/toggle-status');
      return response.data;
    } catch (e) {
      throw Exception('Failed to toggle category status: $e');
    }
  }

  Future<void> reorderCategories(List<Map<String, dynamic>> categories) async {
    try {
      await _dio.patch('/categories/reorder', data: {'categories': categories});
    } catch (e) {
      throw Exception('Failed to reorder categories: $e');
    }
  }

  // --- Blog ---
  Future<List<dynamic>> getBlogs() async {
    try {
      final response = await _dio.get('/blog');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load blogs: $e');
    }
  }

  Future<dynamic> createBlog(Map<String, dynamic> blogData) async {
    try {
      final response = await _dio.post('/blog', data: blogData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to add blog: $e');
    }
  }

  Future<dynamic> updateBlog(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/blog/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update blog: $e');
    }
  }

  Future<void> deleteBlog(String id) async {
    try {
      await _dio.delete('/blog/$id');
    } catch (e) {
      throw Exception('Failed to delete blog: $e');
    }
  }

  // --- Settings ---
  Future<dynamic> getSettings() async {
    try {
      final response = await _dio.get('/settings');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load settings: $e');
    }
  }

  Future<dynamic> updateSettings(Map<String, dynamic> settingsData) async {
    try {
      final response = await _dio.put('/settings', data: settingsData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update settings: $e');
    }
  }

  // --- Dashboard ---
  Future<dynamic> getDashboardStats() async {
    try {
      final response = await _dio.get('/dashboard/stats');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load dashboard stats: $e');
    }
  }

  // --- Media ---
  Future<List<dynamic>> getMedia() async {
    try {
      final response = await _dio.get('/media');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load media: $e');
    }
  }

  Future<dynamic> createMedia(Map<String, dynamic> mediaData) async {
    try {
      final response = await _dio.post('/media', data: mediaData);
      return response.data;
    } catch (e) {
      throw Exception('Failed to add media: $e');
    }
  }

  Future<void> deleteMedia(String id) async {
    try {
      await _dio.delete('/media/$id');
    } catch (e) {
      throw Exception('Failed to delete media: $e');
    }
  }

  Future<void> seedMedia() async {
    try {
      await _dio.post('/media/seed');
    } catch (e) {
      throw Exception('Failed to seed media: $e');
    }
  }

  // --- Page Content ---
  Future<Map<String, dynamic>> getPageContent(String pageName) async {
    try {
      final response = await _dio.get('/page-content/$pageName');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load page content: $e');
    }
  }

  Future<List<dynamic>> getAllPagesContent() async {
    try {
      final response = await _dio.get('/page-content');
      return response.data;
    } catch (e) {
      return [];
    }
  }

  Future<void> updatePageContent(
    String pageName,
    Map<String, dynamic> content,
  ) async {
    try {
      await _dio.post('/page-content/$pageName', data: {'content': content});
    } catch (e) {
      throw Exception('Failed to update page content: $e');
    }
  }

  // --- Leads ---
  Future<List<dynamic>> getLeads() async {
    try {
      final response = await _dio.get('/leads');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load leads: $e');
    }
  }

  Future<void> updateLeadStatus(String id, String status) async {
    try {
      await _dio.put('/leads/$id', data: {'status': status});
    } catch (e) {
      throw Exception('Failed to update lead status: $e');
    }
  }

  Future<void> deleteLead(String id) async {
    try {
      await _dio.delete('/leads/$id');
    } catch (e) {
      throw Exception('Failed to delete lead: $e');
    }
  }

  // --- About Sections ---
  Future<List<Map<String, dynamic>>> getAboutSections() async {
    try {
      final response = await _dio.get('/about-sections');
      return (response.data as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<dynamic> createAboutSection(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/about-sections', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create section: $e');
    }
  }

  Future<dynamic> updateAboutSection(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.put('/about-sections/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update section: $e');
    }
  }

  Future<void> deleteAboutSection(String id) async {
    try {
      await _dio.delete('/about-sections/$id');
    } catch (e) {
      throw Exception('Failed to delete section: $e');
    }
  }

  Future<void> seedAboutSections() async {
    try {
      await _dio.post('/about-sections/seed');
    } catch (e) {
      throw Exception('Failed to seed about sections: $e');
    }
  }

  // --- Franchise Types ---
  Future<List<Map<String, dynamic>>> getFranchiseTypes() async {
    try {
      final response = await _dio.get('/franchise-types');
      return (response.data as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<dynamic> createFranchiseType(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/franchise-types', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create franchise type: $e');
    }
  }

  Future<dynamic> updateFranchiseType(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _dio.put('/franchise-types/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update franchise type: $e');
    }
  }

  Future<void> deleteFranchiseType(String id) async {
    try {
      await _dio.delete('/franchise-types/$id');
    } catch (e) {
      throw Exception('Failed to delete franchise type: $e');
    }
  }

  Future<void> seedFranchiseTypes() async {
    try {
      await _dio.post('/franchise-types/seed');
    } catch (e) {
      throw Exception('Failed to seed franchise types: $e');
    }
  }

  // --- CKD Features ---
  Future<List<Map<String, dynamic>>> getCKDFeatures() async {
    try {
      final response = await _dio.get('/ckd-features');
      return (response.data as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<dynamic> createCKDFeature(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/ckd-features', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create feature: $e');
    }
  }

  Future<dynamic> updateCKDFeature(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/ckd-features/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update feature: $e');
    }
  }

  Future<void> deleteCKDFeature(String id) async {
    try {
      await _dio.delete('/ckd-features/$id');
    } catch (e) {
      throw Exception('Failed to delete feature: $e');
    }
  }

  Future<void> seedCKDFeatures() async {
    try {
      await _dio.post('/ckd-features/seed');
    } catch (e) {
      throw Exception('Failed to seed CKD features: $e');
    }
  }

  // --- New Products ---
  Future<List<dynamic>> getNewProducts({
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
      if (response.data is Map && response.data.containsKey('products')) {
        return response.data['products'];
      }
      return response.data;
    } catch (e) {
      throw Exception('Failed to load new products: $e');
    }
  }

  Future<dynamic> getNewProduct(String id) async {
    try {
      final response = await _dio.get('/new-products/$id');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load product details: $e');
    }
  }

  Future<dynamic> createNewProduct(Map<String, dynamic> data) async {
    try {
      final response = await _dio.post('/new-products', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to create new product: $e');
    }
  }

  Future<dynamic> updateNewProduct(String id, Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/new-products/$id', data: data);
      return response.data;
    } catch (e) {
      throw Exception('Failed to update product: $e');
    }
  }

  Future<void> deleteNewProduct(String id) async {
    try {
      await _dio.delete('/new-products/$id');
    } catch (e) {
      throw Exception('Failed to delete product: $e');
    }
  }

  Future<void> toggleNewProductStatus(String id) async {
    try {
      await _dio.patch('/new-products/$id/toggle-status');
    } catch (e) {
      throw Exception('Failed to toggle product status: $e');
    }
  }

  // --- Upload ---
  Future<String> uploadImage(List<int> bytes, String fileName) async {
    try {
      final formData = FormData.fromMap({
        'image': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post('/upload', data: formData);
      return response.data['url'];
    } catch (e) {
      if (e is DioException && e.response != null) {
        final message = e.response?.data?['message'] ?? e.message;
        throw message;
      }
      throw 'Failed to upload image: $e';
    }
  }
}
