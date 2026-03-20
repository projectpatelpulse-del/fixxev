import 'package:flutter/material.dart';
import '../constants/colors.dart';

class CategoryDialogs {
  static void showCategoryDialog(
    BuildContext context, {
    Map<String, dynamic>? category,
    required Function(Map<String, dynamic>) onSave,
  }) {
    final nameController = TextEditingController(text: category?['name'] ?? '');
    final descController =
        TextEditingController(text: category?['description'] ?? '');
    final iconController =
        TextEditingController(text: category?['icon'] ?? 'category');
    final isEdit = category != null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Category' : 'Add New Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Category Name'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: iconController,
                decoration: const InputDecoration(
                  labelText: 'Icon Name (Material Icon Name)',
                  helperText: 'e.g. settings, category, electrical_services',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name is required')),
                );
                return;
              }
              onSave({
                'name': nameController.text,
                'description': descController.text,
                'icon': iconController.text,
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(isEdit ? 'Update' : 'Save'),
          ),
        ],
      ),
    );
  }
}
