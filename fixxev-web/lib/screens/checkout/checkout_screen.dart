import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';
import 'package:fixxev/widgets/custom_app_bar.dart';
import 'package:fixxev/widgets/footer_widget.dart';
import 'package:fixxev/widgets/buttons/primary_button.dart';
import 'package:fixxev/core/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:fixxev/core/providers/auth_provider.dart';
import 'package:fixxev/core/services/api_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final List<Map<String, dynamic>> _messages = [];
  String _chatState = 'init'; // init, confirm_check, submitting, completed
  bool _hasAutoOpened = false;
  StateSetter? _sheetSetState; // Reference to bottom sheet's setState

  // Helper: update both parent and sheet state
  void _syncState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
    _sheetSetState?.call(() {});
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _syncState(() {
          _messages.add({
            'text': 'Do you want to edit your order?',
            'isUser': false,
          });
        });
      }
    });
  }

  void _handleOption(String option) async {
    _syncState(() {
      _messages.add({'text': option, 'isUser': true});
    });

    if (_chatState == 'init') {
      if (option == 'Yes') {
        _syncState(() {
          _messages.add({
            'text': 'Redirecting to products...',
            'isUser': false,
          });
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) context.go('/products');
      } else {
        _syncState(() => _chatState = 'confirm_check');
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) {
          _syncState(() {
            _messages.add({
              'text': 'Are you confirm your order?',
              'isUser': false,
            });
          });
        }
      }
    } else if (_chatState == 'confirm_check') {
      if (option == 'Yes') {
        _startOrderSubmission();
      } else {
        _syncState(() {
          _messages.add({
            'text': 'Okay, order not confirmed. You can continue browsing.',
            'isUser': false,
          });
          _chatState = 'cancelled';
        });
      }
    }
  }

  Future<void> _startOrderSubmission() async {
    _syncState(() => _chatState = 'submitting');

    final cart = Provider.of<CartProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final apiService = ApiService();

    try {
      final orderData = {
        'userId': auth.user?['_id'],
        'customerName': auth.user?['name'] ?? 'FixxEV User',
        'customerPhone': auth.user?['phone'],
        'gstNumber': auth.user?['gstin'],
        'customerEmail': auth.user?['email'], // Added email
        'designation': auth.user?['designation'], // Added designation
        'billingAddress': auth.user?['billingAddress'],
        'billingCity': auth.user?['city'],
        'billingZip': auth.user?['zipCode'],
        'state': auth.user?['state'],
        'source': 'Online',
        'items': cart.items.values
            .map(
              (item) => {
                'productId': item.id,
                'name': item.name,
                'quantity': item.quantity,
                'price': item.price,
                'image': item.image,
              },
            )
            .toList(),
        'totalAmount': cart.totalAmount,
        'paymentStatus': 'Pending',
      };

      await apiService.createOrder(orderData);

      if (mounted) {
        cart.clear();
        _syncState(() {
          _chatState = 'completed';
          _messages.add({
            'text':
                'Your Order has been placed successfully! Your PI will be sent to your WhatsApp.',
            'isUser': false,
          });
        });
      }
    } catch (e) {
      if (mounted) {
        _syncState(() {
          _chatState = 'confirm_check';
          _messages.add({'text': 'Failed to place order: $e', 'isUser': false});
        });
      }
    }
  }

  // Open chat as a bottom sheet on mobile
  void _openMobileChatSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            _sheetSetState = setSheetState; // Store reference
            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  // Chat Header with close
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryNavy,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Colors.white,
                          radius: 18,
                          child: Icon(
                            Icons.support_agent,
                            color: AppColors.primaryNavy,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fixxev Assistant',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text(
                                'Online',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Messages Area
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount:
                          _messages.length +
                          (_chatState == 'submitting' ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_chatState == 'submitting' &&
                            index == _messages.length) {
                          return _buildTypingIndicator();
                        }
                        final msg = _messages[index];
                        final isUser = msg['isUser'] as bool;
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            constraints: const BoxConstraints(maxWidth: 260),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? AppColors.electricBlue
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(14),
                                topRight: const Radius.circular(14),
                                bottomLeft: Radius.circular(isUser ? 14 : 0),
                                bottomRight: Radius.circular(isUser ? 0 : 14),
                              ),
                            ),
                            child: Text(
                              msg['text'],
                              style: TextStyle(
                                color: isUser
                                    ? Colors.white
                                    : AppColors.textDark,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Action Area
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade100),
                      ),
                    ),
                    child: _buildActionButtonsForSheet(setSheetState),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _sheetSetState = null; // Clear reference when sheet closes
    });
  }

  // Action buttons used inside bottom sheet
  Widget _buildActionButtonsForSheet(StateSetter setSheetState) {
    if (_chatState == 'init') {
      return Row(
        children: [
          Expanded(
            child: PrimaryButton(
              text: 'No',
              onPressed: () => _handleOption('No'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SecondaryButton(
              text: 'Yes',
              onPressed: () => _handleOption('Yes'),
            ),
          ),
        ],
      );
    } else if (_chatState == 'confirm_check') {
      return Row(
        children: [
          Expanded(
            child: SecondaryButton(
              text: 'No',
              onPressed: () => _handleOption('No'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PrimaryButton(
              text: 'Yes',
              onPressed: () => _handleOption('Yes'),
            ),
          ),
        ],
      );
    } else if (_chatState == 'completed' || _chatState == 'cancelled') {
      return PrimaryButton(
        text: 'Back to Products',
        onPressed: () {
          Navigator.pop(context);
          context.go('/products');
        },
        width: double.infinity,
      );
    }
    return const SizedBox(height: 48);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      // Floating chat button for mobile
      floatingActionButton: isMobile
          ? FloatingActionButton.extended(
              onPressed: _openMobileChatSheet,
              backgroundColor: Colors.white,
              elevation: 6,
              icon: Icon(Icons.chat, color: AppColors.primaryNavy, size: 20),
              label: Text(
                'Ask',
                style: TextStyle(
                  color: AppColors.primaryNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            )
          : null,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 60),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 16 : 80,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Checkout',
                        style: AppTextStyles.heroTitle.copyWith(
                          fontSize: 32,
                          color: AppColors.electricBlue,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (isMobile)
                        // Mobile: Only Order Summary
                        _buildOrderSummary()
                      else
                        // Desktop: Chat + Order Summary side by side
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: _buildChatInterface()),
                            const SizedBox(width: 60),
                            Expanded(flex: 1, child: _buildOrderSummary()),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 80),
                const FooterWidget(),
              ],
            ),
          ),
          const Positioned(top: 0, left: 0, right: 0, child: CustomAppBar()),
          // Auto-open chat on first mobile load
          if (isMobile)
            Builder(
              builder: (context) {
                if (!_hasAutoOpened) {
                  _hasAutoOpened = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _openMobileChatSheet();
                  });
                }
                return const SizedBox.shrink();
              },
            ),
        ],
      ),
    );
  }

  // Desktop Chat Interface (unchanged)
  Widget _buildChatInterface() {
    return Container(
      height: 500,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20),
        ],
      ),
      child: Column(
        children: [
          // Chat Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              color: AppColors.primaryNavy,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 20,
                  child: Icon(
                    Icons.support_agent,
                    color: AppColors.primaryNavy,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fixxev Assistant',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Online',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Messages Area
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount:
                  _messages.length + (_chatState == 'submitting' ? 1 : 0),
              itemBuilder: (context, index) {
                if (_chatState == 'submitting' && index == _messages.length) {
                  return _buildTypingIndicator();
                }

                final msg = _messages[index];
                final isUser = msg['isUser'] as bool;
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    constraints: const BoxConstraints(maxWidth: 300),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppColors.electricBlue
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 0),
                        bottomRight: Radius.circular(isUser ? 0 : 16),
                      ),
                    ),
                    child: Text(
                      msg['text'],
                      style: TextStyle(
                        color: isUser ? Colors.white : AppColors.textDark,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Action Area
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: _buildActionButtons(),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
        ),
        child: SizedBox(
          width: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _dot(0),
              const SizedBox(width: 4),
              _dot(1),
              const SizedBox(width: 4),
              _dot(2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(int index) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: Colors.grey,
        shape: BoxShape.circle,
      ),
    );
  }

  // Desktop action buttons
  Widget _buildActionButtons() {
    if (_chatState == 'init') {
      return Row(
        children: [
          Expanded(
            child: PrimaryButton(
              text: 'No',
              onPressed: () => _handleOption('No'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SecondaryButton(
              text: 'Yes',
              onPressed: () => _handleOption('Yes'),
            ),
          ),
        ],
      );
    } else if (_chatState == 'confirm_check') {
      return Row(
        children: [
          Expanded(
            child: SecondaryButton(
              text: 'No',
              onPressed: () => _handleOption('No'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: PrimaryButton(
              text: 'Yes',
              onPressed: () => _handleOption('Yes'),
            ),
          ),
        ],
      );
    } else if (_chatState == 'completed' || _chatState == 'cancelled') {
      return PrimaryButton(
        text: 'Back to Products',
        onPressed: () => context.go('/products'),
        width: double.infinity,
      );
    }
    return const SizedBox(height: 48);
  }

  Widget _buildOrderSummary() {
    final cart = Provider.of<CartProvider>(context);
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Summary', style: AppTextStyles.heading3),
          const SizedBox(height: 24),
          Container(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: cart.items.length,
              itemBuilder: (context, index) {
                final item = cart.items.values.elementAt(index);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            item.image,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                                  Icons.image_not_supported,
                                  size: 20,
                                  color: Colors.grey,
                                ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'x${item.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const Divider(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Items', style: AppTextStyles.bodyMedium),
              Text(
                '${cart.itemCount}',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
