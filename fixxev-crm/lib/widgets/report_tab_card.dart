import 'package:flutter/material.dart';
import '../constants/colors.dart';

enum ReportType { party, sales, expense, purchase, profitLoss, warehouse }

class ReportTabCard extends StatefulWidget {
  final ReportType type;
  final String title;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const ReportTabCard({
    super.key,
    required this.type,
    required this.title,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<ReportTabCard> createState() => _ReportTabCardState();
}

class _ReportTabCardState extends State<ReportTabCard> {
  bool _isHovered = false;
  bool _isTapped = false;

  @override
  Widget build(BuildContext context) {
    // Determine dynamic scale based on hover/tap
    double scale = 1.0;
    if (_isTapped) {
      scale = 0.97;
    } else if (_isHovered) {
      scale = 1.02;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isTapped = true),
        onTapUp: (_) => setState(() => _isTapped = false),
        onTapCancel: () => setState(() => _isTapped = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: 140, // Slightly wider for safer layout
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            decoration: BoxDecoration(
              color: widget.isActive ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: widget.isActive 
                    ? AppColors.primary.withOpacity(0.4) 
                    : (_isHovered ? Colors.black.withOpacity(0.08) : Colors.black.withOpacity(0.04)),
                  blurRadius: widget.isActive ? 20 : (_isHovered ? 15 : 10),
                  offset: Offset(0, widget.isActive ? 6 : 4),
                ),
              ],
              border: Border.all(
                color: widget.isActive 
                  ? AppColors.primary 
                  : (_isHovered ? AppColors.primary.withOpacity(0.3) : Colors.grey.shade100),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: widget.isActive 
                      ? Colors.white.withOpacity(0.25) 
                      : AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.isActive ? Colors.white : AppColors.primary,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: widget.isActive ? Colors.white : AppColors.textBlack,
                    fontWeight: widget.isActive ? FontWeight.bold : FontWeight.w600,
                    fontSize: 14,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
