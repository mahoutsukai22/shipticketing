import 'category.dart';

class Ship {
  final String id;
  final String name;
  final String code;
  final String description;
  final String? imageUrl;
  final String? categoryId;
  final ShipCategory? category;
  final int capacity;
  final DateTime createdAt;

  const Ship({
    required this.id,
    required this.name,
    required this.code,
    this.description = '',
    this.imageUrl,
    this.categoryId,
    this.category,
    this.capacity = 40,
    required this.createdAt,
  });

  factory Ship.fromJson(Map<String, dynamic> json) {
    // Handle the case where category is joined
    ShipCategory? parsedCategory;
    if (json['categories'] != null) {
      if (json['categories'] is List) {
        if ((json['categories'] as List).isNotEmpty) {
          parsedCategory = ShipCategory.fromJson(
            (json['categories'] as List).first as Map<String, dynamic>,
          );
        }
      } else {
        parsedCategory = ShipCategory.fromJson(
          json['categories'] as Map<String, dynamic>,
        );
      }
    }

    return Ship(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Ship',
      code: json['code']?.toString() ?? json['name']?.toString() ?? 'SHIP',
      description: json['description']?.toString() ?? '',
      imageUrl: json['image_url'] as String?,
      categoryId: json['category_id']?.toString(),
      category: parsedCategory,
      capacity: json['capacity'] as int? ?? 40,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at'] as String) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id, 
      'name': name, 
      'code': code, 
      'description': description,
      'image_url': imageUrl,
      'category_id': categoryId,
      'capacity': capacity,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
