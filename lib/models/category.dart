class ShipCategory {
  final String id;
  final String name;
  final String iconName;

  ShipCategory({
    required this.id,
    required this.name,
    this.iconName = 'directions_boat',
  });

  factory ShipCategory.fromJson(Map<String, dynamic> json) {
    return ShipCategory(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'General',
      iconName: json['icon_name'] as String? ?? 'directions_boat',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon_name': iconName,
    };
  }
}
