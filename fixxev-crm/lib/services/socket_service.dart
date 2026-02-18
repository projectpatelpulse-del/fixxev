import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/material.dart';

class SocketService {
  late IO.Socket socket;
  final String _baseUrl = 'http://localhost:5001'; // Update if deployed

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
