import 'package:flutter/material.dart';
import 'package:fixxev_admin/core/theme/app_colors.dart';
import 'package:fixxev_admin/core/theme/app_text_styles.dart';
import 'package:fixxev_admin/core/services/api_service.dart';
import 'package:fixxev_admin/core/services/upload_service.dart';
import 'package:image_picker/image_picker.dart';

class CreateNewProductScreen extends StatefulWidget {
  final dynamic product; // Null for create, non-null for edit
  const CreateNewProductScreen({super.key, this.product});

  @override
  State<CreateNewProductScreen> createState() => _CreateNewProductScreenState();
}

class _CreateNewProductScreenState extends State<CreateNewProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final UploadService _uploadService = UploadService();

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _mrpController;
  late TextEditingController _stockController;
  late TextEditingController _moqController;
  late TextEditingController _subtitleController;
  late TextEditingController _descriptionController;
  late TextEditingController _taxController;
  String? _selectedCategoryId;
  String? _selectedCategoryName;
  String? _imageUrl;
  String _status = 'In Stock';
  bool _isLoading = false;
  bool _isUploading = false;
  List<dynamic> _categories = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.product?['name'] ?? '',
    );
    _priceController = TextEditingController(
      text: widget.product?['price']?.toString() ?? '',
    );
    _mrpController = TextEditingController(
      text: widget.product?['mrp']?.toString() ?? '',
    );
    _stockController = TextEditingController(
      text: widget.product?['stock']?.toString() ?? '0',
    );
    _moqController = TextEditingController(
      text: widget.product?['minOrderQuantity']?.toString() ?? '1',
    );
    _subtitleController = TextEditingController(
      text: widget.product?['subtitle'] ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.product?['description'] ?? '',
    );
    _taxController = TextEditingController(
      text: widget.product?['tax']?.toString() ?? '0',
    );
    _selectedCategoryId = widget.product?['categoryId'];
    _selectedCategoryName = widget.product?['categoryName'];
    _imageUrl = widget.product?['image'];
    _status = widget.product?['status'] ?? 'In Stock';
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await _apiService.getCategories();
      setState(() {
        _categories = cats;
        if (_selectedCategoryId == null && cats.isNotEmpty) {
          _selectedCategoryId = cats[0]['_id'];
          _selectedCategoryName = cats[0]['name'];
        }
      });
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  int? _originalSize;
  int? _compressedSize;

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _isUploading = true);
      try {
        final result = await _uploadService.uploadImageWithDetails(image);
        if (result != null) {
          setState(() {
            _imageUrl = result['url'];
            _originalSize = result['originalSize'];
            _compressedSize = result['compressedSize'];
            _isUploading = false;
          });
        } else {
          setState(() => _isUploading = false);
        }
      } catch (e) {
        setState(() => _isUploading = false);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a category')));
      return;
    }

    setState(() => _isLoading = true);
    final data = {
      'name': _nameController.text,
      'categoryId': _selectedCategoryId,
      'categoryName': _selectedCategoryName,
      'price': double.tryParse(_priceController.text) ?? 0,
      'mrp': double.tryParse(_mrpController.text) ?? 0,
      'stock': int.tryParse(_stockController.text) ?? 0,
      'minOrderQuantity': int.tryParse(_moqController.text) ?? 1,
      'status': _status,
      'image': _imageUrl,
      'subtitle': _subtitleController.text,
      'description': _descriptionController.text,
      'tax': double.tryParse(_taxController.text) ?? 0,
    };

    try {
      if (widget.product == null) {
        await _apiService.createNewProduct(data);
      } else {
        await _apiService.updateNewProduct(widget.product['_id'], data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.cardDark,
        title: Text(
          widget.product == null ? 'Add New Product' : 'Edit Product',
          style: AppTextStyles.heading3,
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image Section
                  Column(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: AppColors.cardDark,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.sidebarDark),
                            image: _imageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(_imageUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _imageUrl == null
                              ? Center(
                                  child: _isUploading
                                      ? const CircularProgressIndicator()
                                      : const Icon(
                                          Icons.add_a_photo,
                                          size: 40,
                                          color: AppColors.textGrey,
                                        ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('Product Image', style: AppTextStyles.label),
                      if (_originalSize != null && _compressedSize != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.sidebarDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Original: ${_formatBytes(_originalSize!)}',
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Compressed: ${_formatBytes(_compressedSize!)}',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(width: 48),
                  // Form Fields Section
                  Expanded(
                    child: Column(
                      children: [
                        _buildTextField(
                          'Product Name',
                          _nameController,
                          required: true,
                        ),
                        const SizedBox(height: 20),
                        _buildTextField(
                          'Subtitle / Short Intro',
                          _subtitleController,
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(child: _buildCategoryDropdown()),
                            const SizedBox(width: 16),
                            Expanded(child: _buildStatusDropdown()),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                'Price (₹)',
                                _priceController,
                                isNumber: true,
                                required: true,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                'MRP (₹)',
                                _mrpController,
                                isNumber: true,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                'Stock',
                                _stockController,
                                isNumber: true,
                                required: true,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                'Min Order',
                                _moqController,
                                isNumber: true,
                                required: true,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTextField(
                                'Tax (%)',
                                _taxController,
                                isNumber: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildTextField(
                          'Description',
                          _descriptionController,
                          maxLines: 5,
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _saveProduct,
                            child: _isLoading
                                ? const CircularProgressIndicator()
                                : Text(
                                    widget.product == null
                                        ? 'Create Product'
                                        : 'Save Changes',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    bool required = false,
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: AppTextStyles.bodyLarge,
          validator: required
              ? (val) => val == null || val.isEmpty ? 'Field required' : null
              : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.cardDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Category', style: AppTextStyles.label),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCategoryId,
              isExpanded: true,
              dropdownColor: AppColors.cardDark,
              style: AppTextStyles.bodyLarge,
              items: _categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat['_id'],
                  child: Text(cat['name']),
                  onTap: () => _selectedCategoryName = cat['name'],
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Stock Status', style: AppTextStyles.label),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _status,
              isExpanded: true,
              dropdownColor: AppColors.cardDark,
              style: AppTextStyles.bodyLarge,
              items: ['In Stock', 'Low Stock', 'Out of Stock'].map((s) {
                return DropdownMenuItem<String>(value: s, child: Text(s));
              }).toList(),
              onChanged: (val) => setState(() => _status = val!),
            ),
          ),
        ),
      ],
    );
  }
}
