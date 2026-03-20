import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';

class AddTechnicianScreen extends StatelessWidget {
  const AddTechnicianScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        title: const Text('Add Technician'),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: const Center(child: Text('Add Technician Form - Coming Soon')),
    );
  }
}
