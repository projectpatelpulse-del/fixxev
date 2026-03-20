import 'package:flutter/material.dart';
import 'package:franchise_app/core/app_colors.dart';
import 'package:franchise_app/core/app_text_styles.dart';
import 'package:franchise_app/models/technician_model.dart';
import 'package:franchise_app/screens/technicians/widgets/technician_card.dart';
import 'package:franchise_app/widgets/common/dark_stat_card.dart';
import 'package:franchise_app/core/api_service.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class TechniciansScreen extends StatefulWidget {
  const TechniciansScreen({super.key});

  @override
  State<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends State<TechniciansScreen> {
  final ApiService _apiService = ApiService();
  final ImagePicker _picker = ImagePicker();
  List<Technician> _technicians = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTechnicians();
  }

  Future<void> _loadTechnicians() async {
    try {
      final profile = await _apiService.getProfile();
      if (profile['technicians'] != null) {
        final List techsJson = profile['technicians'];
        setState(() {
          _technicians = techsJson.map((t) => Technician.fromJson(t)).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error loading technicians: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _syncWithProfile() async {
    try {
      final List<Map<String, dynamic>> techsJson = _technicians
          .map((t) => t.toJson())
          .toList();
      await _apiService.updateProfile({'technicians': techsJson});
    } catch (e) {
      debugPrint('Error syncing technicians: $e');
    }
  }

  void _showAddTechnicianDialog() {
    final nameController = TextEditingController();
    final specController = TextEditingController();
    final expController = TextEditingController();
    String tempImageUrl = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Technician'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final XFile? image = await _picker.pickImage(
                      source: ImageSource.gallery,
                    );
                    if (image != null) {
                      final bytes = await image.readAsBytes();
                      final url = await _apiService.uploadFile(
                        bytes,
                        image.name,
                      );
                      setDialogState(() => tempImageUrl = url);
                    }
                  },
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: tempImageUrl.isNotEmpty
                        ? NetworkImage(tempImageUrl)
                        : null,
                    child: tempImageUrl.isEmpty
                        ? const Icon(Icons.add_a_photo)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: specController,
                  decoration: const InputDecoration(
                    labelText: 'Specialization',
                  ),
                ),
                TextField(
                  controller: expController,
                  decoration: const InputDecoration(
                    labelText: 'Experience (Years)',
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
                if (nameController.text.isNotEmpty) {
                  final newTech = Technician(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text,
                    specialization: specController.text,
                    experience: expController.text,
                    imageUrl: tempImageUrl,
                  );
                  setState(() => _technicians.add(newTech));
                  _syncWithProfile();
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    int active = _technicians
        .where((t) => t.status == TechnicianStatus.active)
        .length;
    int onJob = _technicians
        .where((t) => t.status == TechnicianStatus.onJob)
        .length;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Technicians', style: AppTextStyles.heading2),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primaryGreen,
            ),
            onPressed: _showAddTechnicianDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 185,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                DarkStatCard(
                  title: 'Total Techs',
                  value: '${_technicians.length}',
                  icon: Icons.group,
                ),
                const SizedBox(width: 8),
                DarkStatCard(
                  title: 'Active Now',
                  value: '$active',
                  icon: Icons.person_pin_circle,
                  subtext: 'ONLINE',
                ),
                const SizedBox(width: 8),
                DarkStatCard(
                  title: 'On Jobs',
                  value: '$onJob',
                  icon: Icons.build_circle,
                ),
              ],
            ),
          ),
          Expanded(
            child: _technicians.isEmpty
                ? const Center(
                    child: Text('No technicians found. Add your first tech!'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _technicians.length,
                    itemBuilder: (context, index) {
                      return TechnicianCard(
                        technician: _technicians[index],
                        onTap: () {
                          if (_technicians[index].id.isNotEmpty) {
                            context.push(
                              '/technician-details/${_technicians[index].id}',
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Error: Technician ID missing'),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
