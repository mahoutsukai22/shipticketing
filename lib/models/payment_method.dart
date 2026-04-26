class PaymentMethod {
  final String id;
  final String userId;
  final String type; // 'VISA', 'Mastercard', 'GCash', etc. paymongo initil
  final String lastFour;
  final String? expiry;
  final bool isDefault;

  PaymentMethod({
    required this.id,
    required this.userId,
    required this.type,
    required this.lastFour,
    this.expiry,
    this.isDefault = false,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: json['id'].toString(),
      userId: json['user_id'] as String,
      type: json['type'] as String,
      lastFour: json['last_four'] as String,
      expiry: json['expiry'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'type': type,
      'last_four': lastFour,
      'expiry': expiry,
      'is_default': isDefault,
    };
  }
}
