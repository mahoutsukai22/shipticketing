class Seat {
  final String id;
  final String scheduleId;
  final String seatNumber;
  final bool isBooked;

  const Seat({
    required this.id,
    required this.scheduleId,
    required this.seatNumber,
    required this.isBooked,
  });

  factory Seat.fromJson(Map<String, dynamic> json) {
    return Seat(
      id: json['id']?.toString() ?? '',
      scheduleId: json['schedule_id']?.toString() ?? '',
      seatNumber: json['seat_number']?.toString() ?? '',
      isBooked: json['is_booked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'schedule_id': scheduleId,
      'seat_number': seatNumber,
      'is_booked': isBooked,
    };
  }
}
