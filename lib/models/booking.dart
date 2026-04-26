import 'schedule.dart';

class Booking {
  final String id;
  final String userId;
  final String scheduleId;
  final double totalPrice;
  final DateTime createdAt;
  final List<String> seats;
  final Schedule? schedule;

  const Booking({
    required this.id,
    required this.userId,
    required this.scheduleId,
    required this.totalPrice,
    required this.createdAt,
    this.seats = const [],
    this.schedule,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    final seatsList = json['booking_seats'] as List<dynamic>? ?? [];
    
    // Check for trip_schedules (new table name) or schedules (old name)
    final scheduleData = json['trip_schedules'] ?? json['schedules'];
    
    return Booking(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      scheduleId: json['schedule_id']?.toString() ?? '',
      totalPrice: (json['total_price'] as num? ?? 0).toDouble(),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
      seats: seatsList.map((s) => s['seat_number']?.toString() ?? '').where((s) => s.isNotEmpty).toList(),
      schedule: scheduleData != null
          ? Schedule.fromJson(scheduleData as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'schedule_id': scheduleId,
      'total_price': totalPrice,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
