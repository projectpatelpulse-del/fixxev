class FranchiseModel {
  final String id;
  final String name;
  final String ownerName;
  final String email;
  final String status;
  final Map<String, dynamic> workshopDetails;
  final List<dynamic> documents;
  final DateTime joinedDate;

  // New Fields
  final String? profileImage;
  final String? address;
  final String? city;
  final String? pincode;
  final String? mobile;
  final String? gstNumber;
  final String? category;
  final String? yearsInBusiness;
  final bool isCertified;
  final num rating;

  FranchiseModel({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.email,
    required this.status,
    required this.workshopDetails,
    required this.documents,
    required this.joinedDate,
    this.profileImage,
    this.address,
    this.city,
    this.pincode,
    this.mobile,
    this.gstNumber,
    this.category,
    this.yearsInBusiness,
    this.isCertified = false,
    this.rating = 0,
  });

  factory FranchiseModel.fromJson(Map<String, dynamic> json) {
    // Safe parsing for documents
    List<dynamic> docs = [];
    if (json['documents'] != null) {
      if (json['documents'] is List) {
        docs = json['documents'] as List;
      } else if (json['documents'] is Map) {
        docs = (json['documents'] as Map).values.toList();
      }
    }

    // Safe parsing for workshopDetails
    Map<String, dynamic> workshop = {};
    if (json['workshopDetails'] != null && json['workshopDetails'] is Map) {
      workshop = Map<String, dynamic>.from(json['workshopDetails']);
    }

    return FranchiseModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      ownerName: json['ownerName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
      workshopDetails: workshop,
      documents: docs,
      joinedDate: json['joinedDate'] != null
          ? DateTime.tryParse(json['joinedDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      // Parse new root-level fields
      profileImage: json['profileImage']?.toString(),
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      pincode: json['pincode']?.toString(),
      mobile: json['mobile']?.toString(),
      gstNumber: json['gstNumber']?.toString(),
      category: json['category']?.toString(),
      yearsInBusiness: json['yearsInBusiness']?.toString(),
      isCertified: json['isCertified'] == true,
      rating: num.tryParse(json['rating']?.toString() ?? '0') ?? 0,
    );
  }
}
