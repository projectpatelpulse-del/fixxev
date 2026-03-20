import 'dart:async';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:audioplayers/audioplayers.dart';
import 'package:go_router/go_router.dart';
import 'package:franchise_app/core/global_navigation.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? socket;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isRinging = false;

  final _inventoryUpdateController = StreamController<void>.broadcast();
  Stream<void> get inventoryUpdateStream => _inventoryUpdateController.stream;

  void init(String franchiseId) {
    if (socket != null && socket!.connected) return;

    // Standardize URL - should match your backend.
    // For Android Emulator use 10.0.2.2, for real device use your IP.
    // Keeping localhost as per your existing code, but verify your environment.
    socket = IO.io('https://api.fixxev.in', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    socket!.onConnect((_) {
      print('Connected to Socket.IO');
      socket!.emit('join', 'franchise_$franchiseId');
    });

    socket!.on('notification', (data) {
      if (data['type'] == 'booking_created') {
        _handleNewBooking(data);
      } else if (data['type'] == 'inventory_updated') {
        _handleInventoryUpdate(data);
      }
    });

    socket!.onDisconnect((_) => print('Disconnected from Socket.IO'));
  }

  void _handleNewBooking(dynamic data) {
    _startRinging();

    // Use the global navigator key to find the current context
    final context = rootNavigatorKey.currentContext;
    if (context != null) {
      _showBookingPopup(context, data);
    } else {
      print('Error: No context available to show popup');
    }
  }

  void _handleInventoryUpdate(dynamic data) {
    _inventoryUpdateController.add(null);

    final context = rootNavigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data['message'] ?? 'Inventory updated by admin'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1A532A),
        ),
      );
    }
  }

  void _startRinging() async {
    if (_isRinging) return;
    _isRinging = true;
    try {
      _audioPlayer.setReleaseMode(ReleaseMode.loop);
      // Use a distinct ringtone
      await _audioPlayer.play(
        UrlSource(
          'https://assets.mixkit.co/active_storage/sfx/2358/2358-preview.mp3',
        ),
      );
    } catch (e) {
      print('AudioPlayer Error: $e');
    }
  }

  void stopRinging() {
    _audioPlayer.stop();
    _isRinging = false;
  }

  void _showBookingPopup(BuildContext context, dynamic data) {
    showDialog(
      context: context,
      barrierDismissible: false, // Force them to interact
      builder: (ctx) => PopScope(
        canPop: false, // Prevent back button dismissal
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'New Booking Alert!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data['message'] ?? 'You have a new service request.',
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.confirmation_number_outlined,
                      size: 20,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'ID: ${data['relatedBookingId'] ?? "N/A"}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.all(20),
          actions: [
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  stopRinging();
                  // Close the dialog
                  Navigator.of(ctx).pop();

                  // Navigate to the booking details
                  // Using the global context/router to ensure we go there
                  if (data['relatedBookingId'] != null) {
                    final bookingId = data['data'] != null
                        ? data['data']['bookingId']
                        : data['relatedBookingId'];
                    // Use GoRouter to push to the details page
                    GoRouter.of(context).push('/booking-details/$bookingId');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A532A), // Primary Green
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: const Text(
                  'SEE BOOKING',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void dispose() {
    socket?.dispose();
    _audioPlayer.dispose();
    _inventoryUpdateController.close();
  }
}
