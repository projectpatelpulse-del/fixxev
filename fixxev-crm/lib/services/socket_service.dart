import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/material.dart';

class SocketService {
  late IO.Socket socket;
  String get _baseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) {
      // API_URL usually includes /api, we need just the domain for socket
      return envUrl.replaceAll('/api', '');
    }
    return 'http://localhost:5001';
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
        onNewOrder(data);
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
