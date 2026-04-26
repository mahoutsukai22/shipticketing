class ShipRoute {
  final String id;
  final String fromPort;
  final String toPort;
  final String fromPortId;
  final String toPortId;
  final String duration;
  final double startingPrice;
  final String? imageUrl;

  ShipRoute({
    required this.id,
    required this.fromPort,
    required this.toPort,
    required this.fromPortId,
    required this.toPortId,
    required this.duration,
    required this.startingPrice,
    this.imageUrl,
  });
}
