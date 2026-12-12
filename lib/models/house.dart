class House {
  final String id;
  final String ownerName;
  final String phone;
  final String description;
  final bool buy;
  final bool rent;
  final String? buyPrice;
  final String? rentPrice;

  const House({
    required this.id,
    required this.ownerName,
    required this.phone,
    required this.description,
    required this.buy,
    required this.rent,
    this.buyPrice,
    this.rentPrice,
  });

  String displayPrice({String mode = 'buy'}) {
    if (mode == 'rent') {
      return (rent && rentPrice != null && rentPrice!.trim().isNotEmpty)
          ? rentPrice!.trim()
          : 'غير محدد';
    }
    return (buy && buyPrice != null && buyPrice!.trim().isNotEmpty)
        ? buyPrice!.trim()
        : 'غير محدد';
  }

  static bool _parseBool(dynamic val) {
    if (val is bool) return val;
    if (val == null) return false;
    final s = val.toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes' || s == 'نعم';
  }

  static String? _parseNullablePrice(dynamic val) {
    if (val == null) return null;
    final s = val.toString().trim();
    if (s.isEmpty ||
        s.toLowerCase() == 'null' ||
        s.toLowerCase() == 'true' ||
        s.toLowerCase() == 'false') {
      return null;
    }
    return s;
  }

  factory House.fromJson(Map<String, dynamic> json) {
    final buyVal = _parseBool(json['buy']);
    final rentVal = _parseBool(json['rent']);

    return House(
      id: (json['id'] ?? '').toString().trim(),
      ownerName: (json['owner_name'] ?? '').toString().trim(),
      phone: (json['phone'] ?? '').toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
      buy: buyVal,
      rent: rentVal,
      buyPrice: buyVal ? _parseNullablePrice(json['buy_price']) : null,
      rentPrice: rentVal ? _parseNullablePrice(json['rent_price']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final cleanBuyPrice =
        buy && buyPrice != null && buyPrice!.trim().isNotEmpty
            ? buyPrice!.trim()
            : null;
    final cleanRentPrice =
        rent && rentPrice != null && rentPrice!.trim().isNotEmpty
            ? rentPrice!.trim()
            : null;

    return {
      if (id.isNotEmpty) 'id': id,
      'owner_name': ownerName.trim(),
      'phone': phone.trim(),
      'description': description.trim(),
      'buy': buy,
      'rent': rent,
      'buy_price': cleanBuyPrice,
      'rent_price': cleanRentPrice,
    };
  }
}