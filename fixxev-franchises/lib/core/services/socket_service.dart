import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

class SocketService with ChangeNotifier {
  IO.Socket? _socket;
  final String _serverUrl =
      'http://10.123.243.94:5001'; // Matches your current backend IP

  IO.Socket? get socket => _socket;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  void initSocket(AuthProvider authProvider, {String type = 'user'}) {
    if (_socket != null) return;

    _socket = IO.io(
      _serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .setReconnectionAttempts(10)
          .setReconnectionDelay(5000)
          .build(),
    );

    _socket!.onConnect((_) {
      print('Socket connected: ${_socket!.id}');
      _isConnected = true;
      notifyListeners();

      // Join appropriate room
      if (authProvider.user != null) {
        _socket!.emit('join', {'type': type, 'id': authProvider.user!.uid});
        print('Joined room: user_${authProvider.user!.uid}');
      }
    });

    _socket!.onDisconnect((_) {
      print('Socket disconnected');
      _isConnected = false;
      notifyListeners();
    });

    _socket!.on('notification', (data) {
      print('New Notification received: $data');
      if (data is Map) {
        NotificationService.showNotification(
          title: data['title'] ?? 'New Notification',
          body: data['message'] ?? '',
        );
      }
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket = null;
    _isConnected = false;
    notifyListeners();
  }
}
