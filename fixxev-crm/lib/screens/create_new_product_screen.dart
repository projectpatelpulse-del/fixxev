import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../services/api_service.dart';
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

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _mrpController;
  late TextEditingController _stockController;
  late TextEditingController _subtitleController;
  late TextEditingController _hsnController;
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
    _subtitleController = TextEditingController(
      text: widget.product?['subtitle'] ?? '',
    );
    _hsnController = TextEditingController(
      text: widget.product?['hsn'] ?? '',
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
      final response = await _apiService.getCategories();
      setState(() {
        _categories = response['categories'] ?? [];
        if (_selectedCategoryId == null && _categories.isNotEmpty) {
          _selectedCategoryId = _categories[0]['_id'];
          _selectedCategoryName = _categories[0]['name'];
        }
      });
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _isUploading = true);
      try {
        final bytes = await image.readAsBytes();
        final url = await _apiService.uploadProfileImage(bytes, image.name);
        if (url != null) {
          setState(() {
            _imageUrl = url;
            _isUploading = false;
          });
        } else {
          setState(() => _isUploading = false);
        }
      } catch (e) {
        setState(() => _isUploading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e')),
          );
        }
      }
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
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
      'status': _status,
      'image': _imageUrl,
      'subtitle': _subtitleController.text,
      'hsn': _hsnController.text,
      'description': _descriptionController.text,
      'tax': double.tryParse(_taxController.text) ?? 0,
    };

    try {
      if (widget.product == null) {
        await _apiService.createProduct(data);
      } else {
        await _apiService.updateProduct(widget.product['_id'], data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mainBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textBlack),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.product == null ? 'Add New Product' : 'Edit Product',
          style: const TextStyle(
            color: AppColors.textBlack,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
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
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey[200]!),
                            image: _imageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(
                                        ApiService.getImageUrl(_imageUrl)),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _imageUrl == null
                              ? Center(
                                  child: _isUploading
                                      ? const CircularProgressIndicator()
                                      : Icon(
                                          Icons.add_a_photo,
                                          size: 40,
                                          color: Colors.grey[400],
                                        ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Product Image',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textGray)),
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
                        _buildTextField(
                          'HSN Number',
                          _hsnController,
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
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : Text(
                                    widget.product == null
                                        ? 'Create Product'
                                        : 'Save Changes',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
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
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 14, color: AppColors.textBlack),
          validator: required
              ? (val) => val == null || val.isEmpty ? 'Field required' : null
              : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.cardBackground,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primary),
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
        const Text('Category',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCategoryId,
              isExpanded: true,
              style: const TextStyle(fontSize: 14, color: AppColors.textBlack),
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
        const Text('Stock Status',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _status,
              isExpanded: true,
              style: const TextStyle(fontSize: 14, color: AppColors.textBlack),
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
