import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class SocketService {
  late IO.Socket socket;
  String get _baseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) {
      return envUrl.replaceAll('/api', '');
    }

    if (kIsWeb) {
      final host = Uri.base.host;
      final isLocalHost = host.isEmpty ||
          host == 'localhost' ||
          host == '127.0.0.1' ||
          host == '::1';

      if (isLocalHost) {
        return 'http://localhost:5001';
      }

      if (host.contains('fixxev.in') || host.contains('vercel.app')) {
        return 'https://api.fixxev.in';
      }

      return 'http://localhost:5001';
    }

    if (kDebugMode) {
      return 'http://localhost:5001';
    }

    return 'https://api.fixxev.in';
  }

  void initSocket(Function(dynamic) onNewOrder) {
    try {
      socket = IO.io(_baseUrl, <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': false,
      });

      socket.connect();

      socket.onConnect((_) {
        debugPrint('Connected to Socket.io');
      });

      socket.on('new_order', (data) {
        debugPrint('New Order Received: $data');
        onNewOrder({'type': 'new_order', 'data': data});
      });

      socket.on('orderAssigned', (data) {
        debugPrint('Order Assigned Received: $data');
        onNewOrder({'type': 'order_assigned', 'data': data});
      });

      socket.on('dashboardUpdate', (data) {
        debugPrint('Dashboard Update Received: $data');
        onNewOrder({'type': 'dashboard_update', 'data': data});
      });

      socket.onDisconnect((_) => debugPrint('Disconnected from Socket.io'));
      socket.onError((err) => debugPrint('Socket Error: $err'));
    } catch (e) {
      debugPrint('Socket Init Error: $e');
    }
  }

  void dispose() {
    socket.dispose();
  }
}
