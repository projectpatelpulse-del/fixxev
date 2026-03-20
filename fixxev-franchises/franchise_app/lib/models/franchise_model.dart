class FranchiseModel {
  final String id;
  final String name;
  final String ownerName;
  final String location;
  final int technicianCount;
  final double rating;
  final String status;
  final String email;

  FranchiseModel({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.location,
    required this.technicianCount,
    required this.rating,
    required this.status,
    required this.email,
  });

  factory FranchiseModel.fromJson(Map<String, dynamic> json) {
    return FranchiseModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      ownerName: json['ownerName'] ?? '',
      location: json['location'] ?? '',
      technicianCount: json['technicianCount'] ?? 0,
      rating: (json['rating'] ?? 0).toDouble(),
      status: json['status'] ?? 'Pending',
      email: json['email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'ownerName': ownerName,
      'location': location,
      'technicianCount': technicianCount,
      'rating': rating,
      'status': status,
      'email': email,
    };
  }
}
