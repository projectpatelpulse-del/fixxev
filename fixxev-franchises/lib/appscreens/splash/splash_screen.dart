import 'package:flutter/material.dart';
import 'package:fixxev/core/theme/app_colors.dart';
import 'package:fixxev/core/theme/app_text_styles.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final bool isReady;

  const SplashScreen({
    super.key,
    required this.onFinish,
    required this.isReady,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  final String _text = 'FIXX EV';
  final List<Animation<double>> _characterAnimations = [];
  bool _animationFinished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Stagger letters
    double start = 0.0;
    double step = 1.0 / _text.length;
    for (int i = 0; i < _text.length; i++) {
      _characterAnimations.add(
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(start, start + step, curve: Curves.easeOut),
          ),
        ),
      );
      start += step * 0.5; // Overlap letters slightly
    }

    _controller.forward().then((_) {
      setState(() {
        _animationFinished = true;
      });
      _checkCompletion();
    });
  }

  @override
  void didUpdateWidget(SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isReady != oldWidget.isReady) {
      _checkCompletion();
    }
  }

  void _checkCompletion() {
    if (_animationFinished && widget.isReady) {
      // Small delay for smooth transition
      Future.delayed(const Duration(milliseconds: 800), () {
        widget.onFinish();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getCharColor(String char, int index) {
    // F, X, X -> Blue
    // I, E, V -> Green
    char = char.toUpperCase();
    if (char == 'F' || char == 'X') {
      return AppColors.electricBlue;
    }
    if (char == 'I' || char == 'E' || char == 'V' || char == 'V') {
      return AppColors.accentTeal;
    }
    return AppColors.textDark;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cleanWhite,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(_text.length, (index) {
                final char = _text[index];
                if (char == ' ') {
                  return const SizedBox(width: 20);
                }
                return AnimatedBuilder(
                  animation: _characterAnimations[index],
                  builder: (context, child) {
                    return Opacity(
                      opacity: _characterAnimations[index].value,
                      child: Transform.translate(
                        offset: Offset(
                          0,
                          20 * (1 - _characterAnimations[index].value),
                        ),
                        child: Text(
                          char,
                          style: AppTextStyles.heading1.copyWith(
                            color: _getCharColor(char, index),
                            fontSize: 60,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
            const SizedBox(height: 48),
            // Minimalist loader
            if (_animationFinished && !widget.isReady)
              const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.electricBlue,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
