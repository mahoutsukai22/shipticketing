import 'port.dart';
import 'ship.dart';
import 'route.dart';

class Schedule {
  final String id;
  final String originPortId;
  final String destinationPortId;
  final String shipId;
  final DateTime departureTime;
  final DateTime arrivalTime;
  final double price;
  final int totalSeats;
  final int availableSeats;
  final Port? originPort;
  final Port? destinationPort;
  final Ship? ship;

  const Schedule({
    required this.id,
    required this.originPortId,
    required this.destinationPortId,
    required this.shipId,
    required this.departureTime,
    required this.arrivalTime,
    required this.price,
    this.totalSeats = 40,
    this.availableSeats = 40,
    this.originPort,
    this.destinationPort,
    this.ship,
  });

  BusRoute? get route {
    if (originPort == null && destinationPort == null) return null;
    return BusRoute(
      id: id,
      origin: originPort?.city ?? originPort?.name ?? '',
      destination: destinationPort?.city ?? destinationPort?.name ?? '',
    );
  }

  factory Schedule.fromJson(Map<String, dynamic> json) {
    // Helper to handle nested objects that might come back as Maps or Lists from Supabase
    T? parseNested<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) {
      if (data == null) return null;
      if (data is List) {
        return data.isNotEmpty ? fromJson(data.first as Map<String, dynamic>) : null;
      }
      if (data is Map) {
        return fromJson(data as Map<String, dynamic>);
      }
      return null;
    }

    // Try multiple keys for nested vessel/ship data
    final shipData = json['ships'] ?? json['vessels'] ?? json['ship'] ?? json['vessel'];

    return Schedule(
      id: json['id']?.toString() ?? '',
      originPortId: json['origin_port_id']?.toString() ?? '',
      destinationPortId: json['destination_port_id']?.toString() ?? '',
      shipId: (json['vessel_id'] ?? json['ship_id'])?.toString() ?? '',
      departureTime: json['departure_time'] != null 
          ? DateTime.parse(json['departure_time'] as String) 
          : DateTime.now(),
      arrivalTime: json['arrival_time'] != null 
          ? DateTime.parse(json['arrival_time'] as String) 
          : DateTime.now().add(const Duration(hours: 4)),
      price: (json['price'] as num? ?? json['base_price'] as num? ?? 0).toDouble(),
      totalSeats: (json['total_seats'] as num? ?? 40).toInt(),
      availableSeats: (json['available_seats'] as num? ?? 40).toInt(),
      originPort: parseNested(json['origin_port'], (m) => Port.fromJson(m)),
      destinationPort: parseNested(json['destination_port'], (m) => Port.fromJson(m)),
      ship: parseNested(shipData, (m) => Ship.fromJson(m)),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'origin_port_id': originPortId,
      'destination_port_id': destinationPortId,
      'vessel_id': shipId,
      'departure_time': departureTime.toIso8601String(),
      'arrival_time': arrivalTime.toIso8601String(),
      'price': price,
      'total_seats': totalSeats,
      'available_seats': availableSeats,
    };
  }
}
