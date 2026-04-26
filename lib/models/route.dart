class BusRoute {
  final String id;
  final String origin;
  final String destination;

  const BusRoute({
    required this.id,
    required this.origin,
    required this.destination,
  });

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    return BusRoute(
      id: json['id'] as String,
      origin: json['origin'] as String,
      destination: json['destination'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'origin': origin, 'destination': destination};
  }
}
