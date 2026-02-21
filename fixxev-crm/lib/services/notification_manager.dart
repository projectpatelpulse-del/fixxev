import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'socket_service.dart';

class NotificationManager {
  static final NotificationManager _instance = NotificationManager._internal();
  factory NotificationManager() => _instance;
  NotificationManager._internal();

  final ApiService _apiService = ApiService();
  final SocketService _socketService = SocketService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  final List<dynamic> _notifications = [];
  final Set<String> _readNotifIds = {};
  final _notificationsController = StreamController<List<dynamic>>.broadcast();

  Stream<List<dynamic>> get notificationsStream =>
      _notificationsController.stream;
  List<dynamic> get currentNotifications => List.unmodifiable(_notifications);

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Load read status from local storage
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedReadIds = prefs.getStringList('read_notification_ids') ?? [];
      _readNotifIds.addAll(savedReadIds);
    } catch (e) {
      debugPrint('Error loading read status: $e');
    }

    // Fetch initial notifications
    await fetchNotifications();

    // Initialize socket
    _socketService.initSocket((data) async {
      // Play sound
      try {
        await _audioPlayer.play(UrlSource(
            'https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'));
      } catch (e) {
        debugPrint('Error playing sound: $e');
      }

      final newNotification = {
        'id': data['_id'] ?? DateTime.now().millisecondsSinceEpoch,
        'title': 'New Order Received',
        'message':
            'Order #${data["orderId"] ?? "Unknown"} from ${data["customerName"] ?? "Customer"}',
        'time': 'Just now',
        'isRead': false,
        'type': 'order',
        'data': data
      };

      _notifications.insert(0, newNotification);
      _notificationsController.add(_notifications);
    });
  }

  Future<void> fetchNotifications() async {
    try {
      final data = await _apiService.getDashboardStats();
      if (data['notifications'] != null) {
        _notifications.clear();
        final rawNotifications = data['notifications'] as List<dynamic>;

        // Apply local read status to freshly fetched notifications
        for (var n in rawNotifications) {
          final id = n['id'].toString();
          if (_readNotifIds.contains(id)) {
            n['isRead'] = true;
          }
        }

        _notifications.addAll(rawNotifications);
        _notificationsController.add(List.from(_notifications));
      }
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
    }
  }

  Future<void> _saveReadStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          'read_notification_ids', _readNotifIds.toList());
    } catch (e) {
      debugPrint('Error saving read status: $e');
    }
  }

  void markAsRead(dynamic id) {
    final String idStr = id.toString();
    if (_readNotifIds.contains(idStr)) return;

    final index = _notifications.indexWhere((n) => n['id'].toString() == idStr);
    if (index != -1) {
      _notifications[index]['isRead'] = true;
      _readNotifIds.add(idStr);
      _notificationsController.add(List.from(_notifications));
      _saveReadStatus();
    }
  }

  void markAllAsRead() {
    bool changed = false;
    for (var n in _notifications) {
      final idStr = n['id'].toString();
      if (!_readNotifIds.contains(idStr)) {
        n['isRead'] = true;
        _readNotifIds.add(idStr);
        changed = true;
      }
    }
    if (changed) {
      _notificationsController.add(List.from(_notifications));
      _saveReadStatus();
    }
  }

  void dispose() {
    _socketService.dispose();
    _audioPlayer.dispose();
    _notificationsController.close();
  }
}
