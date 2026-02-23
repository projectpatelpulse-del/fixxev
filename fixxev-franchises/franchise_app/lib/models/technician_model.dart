enum TechnicianStatus { active, offline, onJob, onLeave }

class Technician {
  final String id;
  final String name;
  final String specialization;
  final String experience;
  final String imageUrl;
  final double rating;
  final int jobsToday;
  final int jobsInProgress;
  final int jobsCompleted;
  final TechnicianStatus status;
  final List<String> skills;
  final String phone;
  final String email;

  Technician({
    required this.id,
    required this.name,
    required this.specialization,
    required this.experience,
    required this.imageUrl,
    this.rating = 4.5,
    this.jobsToday = 0,
    this.jobsInProgress = 0,
    this.jobsCompleted = 0,
    this.status = TechnicianStatus.active,
    this.skills = const [],
    this.phone = '+91 9876543210',
    this.email = 'tech@fixxev.com',
  });

  factory Technician.fromJson(Map<String, dynamic> json) {
    return Technician(
      id: json['id'] ?? json['_id'] ?? '',
      name: json['name'] ?? '',
      specialization: json['specialization'] ?? '',
      experience: json['experience'] ?? '',
      imageUrl: json['image'] ?? '',
      rating: (json['rating'] ?? 4.5).toDouble(),
      phone: json['phone'] ?? '+91 9876543210',
      email: json['email'] ?? 'tech@fixxev.com',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'specialization': specialization,
      'experience': experience,
      'image': imageUrl,
      'rating': rating,
      'phone': phone,
      'email': email,
    };
  }
}
