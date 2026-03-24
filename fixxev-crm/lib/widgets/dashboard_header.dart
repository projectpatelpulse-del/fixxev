import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';
import '../services/notification_manager.dart';
import '../services/profile_manager.dart';
import '../screens/orders_screen.dart';
import '../screens/profile_screen.dart';
import '../widgets/order_dialogs.dart';

class DashboardHeader extends StatefulWidget {
  final Map<String, dynamic>? user;
  final List<dynamic>? notifications;
  final Function(String)? onSearch;
  final Function(dynamic)? onNotificationTap;
  final VoidCallback? onRefresh;
  final bool showSearch;

  const DashboardHeader({
    super.key,
    this.user,
    this.notifications,
    this.onSearch,
    this.onNotificationTap,
    this.onRefresh,
    this.showSearch = true,
  });

  @override
  State<DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends State<DashboardHeader> {
  final NotificationManager _notificationManager = NotificationManager();
  final ProfileManager _profileManager = ProfileManager();
  final ApiService _apiService = ApiService();
  StreamSubscription? _notifSubscription;
  final Set<dynamic> _shownNotifIds = {};

  @override
  void initState() {
    super.initState();

    _notificationManager.init();

    _notifSubscription =
        _notificationManager.notificationsStream.listen((notifications) {
      if (notifications.isNotEmpty) {
        final lastNotif = notifications.first;
        final notifId = lastNotif['id'];
        if (lastNotif['time'] == 'Just now' &&
            !_shownNotifIds.contains(notifId)) {
          _shownNotifIds.add(notifId);
          _showNewOrderSnackBar(lastNotif);
        }
      }
    });

    if (_profileManager.profile == null) {
      _fetchProfile();
    }
  }

  Future<void> _fetchProfile() async {
    try {
      final profile = await _apiService.getProfile();
      if (profile != null) {
        _profileManager.setProfile(profile);
      }
    } catch (e) {
      debugPrint('Error fetching profile: $e');
    }
  }

  void _showNewOrderSnackBar(dynamic n) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final snackBar = SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.horizontal,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.green.shade700,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    n['message'] ?? 'New Order Received!',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => messenger.hideCurrentSnackBar(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              duration: const Duration(seconds: 4),
              tween: Tween<double>(begin: 1.0, end: 0.0),
              builder: (context, value, child) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(1),
                  child: LinearProgressIndicator(
                    value: value,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 2,
                  ),
                );
              },
            ),
          ],
        ),
      ),
      action: SnackBarAction(
        label: 'View',
        textColor: Colors.white,
        onPressed: () {
          _notificationManager.markAsRead(n['id']);
          if (n['data'] != null) {
            OrderDialogs.showOrderDetail(
              context: context,
              order: n['data'],
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersScreen()),
            );
          }
        },
      ),
    );

    messenger.showSnackBar(snackBar);
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    super.dispose();
  }

  void _navigateToProfile() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ProfileScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutQuart;
          var tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  void _showNotificationsPanel() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        alignment: Alignment.topRight,
        insetPadding: const EdgeInsets.only(top: 80, right: 20),
        child: Container(
          width: 350,
          constraints: const BoxConstraints(maxHeight: 500),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Notifications',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _notificationManager.markAllAsRead();
                        Navigator.pop(context);
                      },
                      child: const Text('Mark all as read'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: StreamBuilder<List<dynamic>>(
                    stream: _notificationManager.notificationsStream,
                    initialData: _notificationManager.currentNotifications,
                    builder: (context, snapshot) {
                      final notifications = snapshot.data ?? [];
                      if (notifications.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(40),
                          child: Text('No notifications yet'),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: notifications.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final n = notifications[index];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: n['isRead'] == true
                                  ? AppColors.textGray.withOpacity(0.1)
                                  : AppColors.primary.withOpacity(0.1),
                              child: Icon(
                                Icons.notifications_active,
                                size: 20,
                                color: n['isRead'] == true
                                    ? AppColors.textGray
                                    : AppColors.primary,
                              ),
                            ),
                            title: Text(
                              n['message'] ?? 'New notification',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: n['isRead'] == true
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              n['time'] ?? 'Just now',
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () {
                              _notificationManager.markAsRead(n['id']);
                              Navigator.pop(context);
                              if (n['data'] != null) {
                                OrderDialogs.showOrderDetail(
                                  context: context,
                                  order: n['data'],
                                );
                              }
                            },
                          );
                        },
                      );
                    }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);

    return ListenableBuilder(
      listenable: _profileManager,
      builder: (context, child) {
        final profile = _profileManager.profile;
        final name = profile?['name'] ?? 'Admin';
        String role = profile?['role'] ?? 'Super Admin';
        if (role == 'super_admin') role = 'Super Admin';
        if (role == 'warehouse_admin') role = 'Warehouse Admin';
        if (role == 'franchise_admin') role = 'Franchise Admin';

        final profileImage = profile?['profileImage'];
        final bool hasProfileImage =
            profileImage != null && profileImage.toString().isNotEmpty;

        return Row(
          children: [
            if (isMobile)
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: IconButton(
                  icon: const Icon(Icons.menu, color: AppColors.textBlack),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ),
            if (!isMobile)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, $name',
                      style: TextStyle(
                        fontSize: isDesktop ? 24 : 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                    ),
                    Text(
                      'Check what\'s happening today',
                      style: TextStyle(
                        fontSize: isDesktop ? 14 : 12,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),

            if (widget.showSearch)
              Expanded(
                flex: isMobile ? 2 : 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: TextField(
                    onChanged: widget.onSearch,
                    decoration: InputDecoration(
                      hintText: isMobile ? 'Search...' : 'Search anything...',
                      prefixIcon: const Icon(Icons.search,
                          color: AppColors.textGray, size: 18),
                      filled: true,
                      fillColor: AppColors.cardBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              )
            else if (!isMobile)
              const Spacer(),

            const SizedBox(width: 8),

            // Notification Icon
            StreamBuilder<List<dynamic>>(
                stream: _notificationManager.notificationsStream,
                initialData: _notificationManager.currentNotifications,
                builder: (context, snapshot) {
                  final unreadCount = (snapshot.data ?? [])
                      .where((n) => n['isRead'] != true)
                      .length;
                  return Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined,
                            size: 22, color: AppColors.textGray),
                        onPressed: _showNotificationsPanel,
                      ),
                      if (unreadCount > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 14,
                              minHeight: 14,
                            ),
                            child: Text(
                              '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  );
                }),

            const SizedBox(width: 8),
            PopupMenuButton<String>(
              offset: const Offset(0, 50),
              onSelected: (value) async {
                if (value == 'profile') {
                  _navigateToProfile();
                } else if (value == 'settings') {
                  Navigator.pushNamed(context, '/settings');
                } else if (value == 'logout') {
                  await _apiService.logout();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/login', (route) => false);
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                    value: 'profile', child: Text('My Profile')),
                const PopupMenuItem(value: 'settings', child: Text('Settings')),
                const PopupMenuItem(
                  value: 'logout',
                  child: Text('Log Out', style: TextStyle(color: Colors.red)),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      backgroundImage: hasProfileImage
                          ? NetworkImage(profileImage.toString())
                          : null,
                      child: !hasProfileImage
                          ? const Icon(Icons.person,
                              color: AppColors.primary, size: 20)
                          : null,
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textBlack,
                            ),
                          ),
                          Text(
                            role,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 18, color: AppColors.textGray),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
