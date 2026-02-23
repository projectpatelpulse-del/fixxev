import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:franchise_app/core/google_auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'steps/intro_step.dart';
part 'steps/eligibility_step.dart';
part 'steps/registration_step.dart';
part 'steps/document_upload_step.dart';
part 'steps/workshop_step.dart';
part 'steps/terms_step.dart';
part 'steps/submission_step.dart';
part 'steps/review_status_step.dart';

class OnboardingScreen extends StatefulWidget {
  final bool showStatus;
  const OnboardingScreen({super.key, this.showStatus = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.showStatus ? 7 : 0;
    _pageController = PageController(initialPage: _currentStep);
  }

  // Step Headers
  final List<String> _stepTitles = [
    '', // Intro (No header)
    'Eligibility Check',
    'Registration',
    'Documents',
    'Workshop Setup',
    'Terms & Conditions',
    'Submission',
    'Application Status',
  ];

  void _nextStep() {
    if (_currentStep < _stepTitles.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutQuint,
      );
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutQuint,
      );
      setState(() => _currentStep--);
    }
  }

  // To simulate "Application Submitted" -> "Under Review" transition
  void _submitApplication() {
    _nextStep();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: _currentStep > 0 && _currentStep < 7
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios,
                  color: Colors.black,
                  size: 20,
                ),
                onPressed: _prevStep,
              ),
              title: Text(
                'Step $_currentStep of 6',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: _currentStep / 6,
                  backgroundColor: AppColors.lightGrey,
                  color: AppColors.primaryGreen,
                  minHeight: 2,
                ),
              ),
            )
          : null,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(), // Disable swipe
        children: [
          IntroStep(onNext: _nextStep),
          EligibilityStep(onNext: _nextStep),
          RegistrationStep(onNext: _nextStep),
          DocumentUploadStep(onNext: _nextStep),
          WorkshopStep(onNext: _nextStep),
          TermsStep(onNext: _submitApplication),
          SubmissionStep(
            onNext: _nextStep,
          ), // Shows submitted, then moves to review
          const ReviewStatusStep(),
        ],
      ),
    );
  }
}
