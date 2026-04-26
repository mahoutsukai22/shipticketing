class ScheduleFare {
  final String id;
  final String scheduleId;
  final String seatClass;
  final double price;
  final DateTime createdAt;

  ScheduleFare({
    required this.id,
    required this.scheduleId,
    required this.seatClass,
    required this.price,
    required this.createdAt,
  });

  factory ScheduleFare.fromJson(Map<String, dynamic> json) {
    return ScheduleFare(
      id: json['id'] as String,
      scheduleId: json['schedule_id'] as String,
      seatClass: json['seat_class'] as String,
      price: (json['price'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'schedule_id': scheduleId,
      'seat_class': seatClass,
      'price': price,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
