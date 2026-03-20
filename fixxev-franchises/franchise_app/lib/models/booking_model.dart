enum BookingStatus { pending, confirmed, inProgress, completed, cancelled }

class Booking {
  final String id;
  final String bookingId;
  final String customerName;
  final String? vehicleModel;
  final String services;
  final String status;
  final String? technicianName;
  final String appointmentDate;
  final String timeSlot;
  final double totalAmount;
  final String? customerImage;
  final String? firstServiceImage;

  final DateTime createdAt;

  Booking({
    required this.id,
    required this.bookingId,
    required this.customerName,
    this.vehicleModel,
    required this.services,
    required this.status,
    this.technicianName,
    required this.appointmentDate,
    required this.timeSlot,
    required this.totalAmount,
    this.customerImage,
    this.firstServiceImage,
    required this.createdAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    final servicesList = json['services'] as List?;
    final servicesStr = servicesList != null
        ? servicesList.map((s) => s['serviceName']).join(', ')
        : 'General Service';

    return Booking(
      id: json['_id'],
      bookingId: json['bookingId'],
      customerName: json['userDetails']?['name'] ?? 'Unknown',
      vehicleModel: json['vehicleDetails']?['model'],
      services: servicesStr,
      status: json['status'] ?? 'pending',
      appointmentDate: json['appointmentDate'],
      timeSlot: json['timeSlot'],
      totalAmount: (json['totalAmount'] ?? 0).toDouble(),
      customerImage: json['userDetails']?['image'],
      firstServiceImage: (json['services'] as List?)?.isNotEmpty == true
          ? json['services'][0]['serviceImage']
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}
