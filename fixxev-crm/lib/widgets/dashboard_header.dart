import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../widgets/responsive.dart';
import '../services/api_service.dart';

class DashboardHeader extends StatelessWidget {
  final Map<String, dynamic>? user;
  final List<dynamic>? notifications;
  final Function(String)? onSearch;
  final Function(dynamic)? onNotificationTap;

  const DashboardHeader({
    super.key,
    this.user,
    this.notifications,
    this.onSearch,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = Responsive.isDesktop(context);
    final bool isMobile = Responsive.isMobile(context);
    final String name = user?['name'] ?? 'Admin';
    final String role = user?['role'] ?? 'Administrator';
    final int notifCount =
        notifications?.where((n) => n['isRead'] == false).length ?? 0;

    return Row(
      children: [
        if (!isDesktop)
          IconButton(
            icon: const Icon(Icons.menu, color: AppColors.textBlack),
            onPressed: () {
              Scaffold.of(context).openDrawer();
            },
          ),
        Expanded(
          child: Text(
            'Inventory Control',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isMobile ? 16 : 20,
              color: AppColors.textBlack,
            ),
          ),
        ),
        if (isDesktop) ...[
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: TextField(
                onSubmitted: onSearch,
                decoration: InputDecoration(
                  hintText: 'Search product...',
                  prefixIcon: const Icon(Icons.search,
                      color: AppColors.textGray, size: 18),
                  filled: true,
                  fillColor: AppColors.cardBackground,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
        PopupMenuButton<String>(
          offset: const Offset(0, 40),
          onSelected: (value) async {
            if (value == 'logout') {
              await ApiService().logout();
              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (route) => false);
              }
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'profile', child: Text('My Profile')),
            const PopupMenuItem(value: 'settings', child: Text('Settings')),
            const PopupMenuItem(
              value: 'logout',
              child: Text('Log Out', style: TextStyle(color: Colors.red)),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.person, size: 18, color: Colors.white),
                ),
                if (isDesktop) ...[
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: AppColors.textBlack,
                        ),
                      ),
                      Text(
                        role,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                  const Icon(Icons.keyboard_arrow_down,
                      color: AppColors.textGray),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        PopupMenuButton<String>(
          icon: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.cardBackground,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_none,
                    color: AppColors.textGray, size: 20),
              ),
              if (notifCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          itemBuilder: (context) {
            if (notifications == null || notifications!.isEmpty) {
              return [const PopupMenuItem(child: Text('No notifications'))];
            }
            return notifications!.map((n) {
              return PopupMenuItem(
                value: n['id'].toString(),
                onTap: () {
                  // Small delay to allow popup to close before navigation
                  Future.delayed(
                    const Duration(milliseconds: 100),
                    () => onNotificationTap?.call(n),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          n['title'] ?? 'Notification',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (n['time'] != null)
                          Text(
                            n['time'],
                            style: const TextStyle(
                                fontSize: 10, color: Colors.grey),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n['message'] ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Divider(),
                  ],
                ),
              );
            }).toList();
          },
        ),
      ],
    );
  }
}
