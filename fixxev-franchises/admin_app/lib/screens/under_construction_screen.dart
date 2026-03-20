import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

class FeatureUnderConstructionScreen extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const FeatureUnderConstructionScreen({
    super.key,
    required this.title,
    this.description =
        'This advanced feature is currently under development. Check back soon for the best UI animated administration experience.',
    this.icon = Icons.construction_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F46E5).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 64, color: const Color(0xFF4F46E5)),
                )
                .animate(onPlay: (controller) => controller.repeat())
                .shimmer(
                  duration: 2.seconds,
                  color: const Color(0xFF818CF8).withOpacity(0.5),
                )
                .animate() // separate animation for scale logic if needed
                .scale(duration: 600.ms, curve: Curves.easeOutBack),

            const SizedBox(height: 32),

            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ).animate().fadeIn().slideY(begin: 0.2, end: 0, delay: 200.ms),

            const SizedBox(height: 16),

            SizedBox(
              width: 500,
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  color: const Color(0xFF64748B),
                  height: 1.5,
                ),
              ).animate().fadeIn().slideY(begin: 0.2, end: 0, delay: 300.ms),
            ),

            const SizedBox(height: 48),

            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                _buildActionBtn('Documentation', Icons.description_outlined),
                _buildActionBtn('Contact Support', Icons.support_agent_rounded),
              ],
            ).animate().fadeIn().slideY(begin: 0.2, end: 0, delay: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildActionBtn(String label, IconData icon) {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF4F46E5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        side: BorderSide(color: const Color(0xFF4F46E5).withOpacity(0.2)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
