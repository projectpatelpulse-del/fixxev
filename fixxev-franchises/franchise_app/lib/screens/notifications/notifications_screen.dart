import 'package:franchise_app/core/api_service.dart';
import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FranchiseNotificationsScreen extends StatefulWidget {
  const FranchiseNotificationsScreen({super.key});

  @override
  State<FranchiseNotificationsScreen> createState() =>
      _FranchiseNotificationsScreenState();
}

class _FranchiseNotificationsScreenState
    extends State<FranchiseNotificationsScreen> {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiService().baseUrl));
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    // In a real app, get franchiseId from auth provider or prefs
    final prefs = await SharedPreferences.getInstance();
    final franchiseId =
        prefs.getString('franchise_id') ?? '696f38bc234900fccddfb757';

    setState(() => _isLoading = true);
    try {
      final response = await _dio.get('notifications/franchise/$franchiseId');
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(
          response.data['notifications'],
        );
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsRead(String id) async {
    try {
      await _dio.put('notifications/$id/read');
      _loadNotifications();
    } catch (e) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  return _buildNotificationItem(_notifications[index]);
                },
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No new notifications',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> notification) {
    bool isRead = notification['isRead'] ?? false;
    final date = DateTime.parse(notification['createdAt']);

    return ListTile(
      onTap: () {
        if (!isRead) _markAsRead(notification['_id']);
      },
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryGreen.withOpacity(0.1),
        child: const Icon(Icons.notifications, color: AppColors.primaryGreen),
      ),
      title: Text(
        notification['title'] ?? '',
        style: TextStyle(
          fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(notification['message'] ?? ''),
          const SizedBox(height: 4),
          Text(
            DateFormat('MMM dd, hh:mm a').format(date),
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
      trailing: !isRead
          ? Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
