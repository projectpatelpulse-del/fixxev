import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class ProfileManager extends ChangeNotifier {
  static final ProfileManager _instance = ProfileManager._internal();
  factory ProfileManager() => _instance;
  ProfileManager._internal();

  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? get profile => _profile;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      _profile = json.decode(userStr);
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? name,
    String? role,
    String? profileImage,
    String? signatureUrl,
    String? designation,
    String? phone,
    String? address,
    Map<String, dynamic>? accountingDetails,
    List<dynamic>? templates,
  }) async {
    if (_profile == null) _profile = {};

    Map<String, dynamic> updates = {};
    if (name != null) {
      _profile!['name'] = name;
      updates['name'] = name;
    }
    if (role != null) {
      _profile!['role'] = role;
      updates['role'] = role;
    }
    if (profileImage != null) {
      _profile!['profileImage'] = profileImage;
      updates['profileImage'] = profileImage;
    }
    if (signatureUrl != null) {
      _profile!['signatureUrl'] = signatureUrl;
      updates['signatureUrl'] = signatureUrl;
    }
    if (designation != null) {
      _profile!['designation'] = designation;
      updates['designation'] = designation;
    }
    if (phone != null) {
      _profile!['phone'] = phone;
      updates['phone'] = phone;
    }
    if (address != null) {
      _profile!['address'] = address;
      updates['address'] = address;
    }
    if (accountingDetails != null) {
      _profile!['accountingDetails'] = {
        ...(_profile!['accountingDetails'] ?? {}),
        ...accountingDetails
      };
      updates['accountingDetails'] = accountingDetails;
    }
    if (templates != null) {
      _profile!['templates'] = templates;
      updates['templates'] = templates;
    }

    // Persist locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', json.encode(_profile));
    notifyListeners();

    // Persist to backend if there are updates
    if (updates.isNotEmpty) {
      try {
        await _apiService.updateProfile(updates);
      } catch (e) {
        debugPrint('Error updating profile on backend: $e');
      }
    }
  }

  void setProfile(Map<String, dynamic> profile) {
    _profile = profile;
    notifyListeners();
  }
}
