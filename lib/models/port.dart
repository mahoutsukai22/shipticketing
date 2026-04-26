class Port {
  final String id;
  final String name;
  final String city;
  final String code;
  final String country;
  final DateTime createdAt;

  Port({
    required this.id,
    required this.name,
    required this.city,
    required this.code,
    required this.country,
    required this.createdAt,
  });

  factory Port.fromJson(Map<String, dynamic> json) {
    return Port(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Port',
      city: json['city']?.toString() ?? json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? 'PRT',
      country: json['country']?.toString() ?? 'Indonesia',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'city': city,
      'code': code,
      'country': country,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
