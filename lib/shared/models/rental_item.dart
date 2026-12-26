class RentalItem {
  const RentalItem({
    this.id,
    required this.name,
    this.category,
    required this.totalStock,
    required this.dailyRentPrice,
    required this.replacementPrice,
    this.description,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String? category;
  final int totalStock;
  final int dailyRentPrice;
  final int replacementPrice;
  final String? description;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  factory RentalItem.fromMap(Map<String, Object?> map) {
    return RentalItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String?,
      totalStock: map['total_stock'] as int,
      dailyRentPrice: map['daily_rent_price'] as int,
      replacementPrice: map['replacement_price'] as int,
      description: map['description'] as String?,
      isActive: (map['is_active'] as int) == 1,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'total_stock': totalStock,
      'daily_rent_price': dailyRentPrice,
      'replacement_price': replacementPrice,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
