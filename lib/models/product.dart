class Product {
  final int? id;
  final String name;
  final String imageUrl;
  final double price;
  final String description;
  final String category;
  bool isFavorite;
  final bool isSold;
  final int? discount;
  final String? gender; // 'Female' | 'Male' | 'Unisex'
  final List<String>? morphologies; // comma-separated in DB

  Product({
    this.id,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.description,
    required this.category,
    this.isFavorite = false,
    this.isSold = false,
    this.discount,
    this.gender,
    this.morphologies,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'price': price,
      'description': description,
      'category': category,
      'isFavorite': isFavorite ? 1 : 0,
      'isSold': isSold ? 1 : 0,
      'discount': discount,
      'gender': gender ?? 'Unisex',
      'morphologies': (morphologies ?? const <String>[]) .join(','),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    List<String> _split(String? s) {
      if (s == null || s.trim().isEmpty) return <String>[];
      return s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return Product(
      id: map['id'],
      name: map['name'],
      imageUrl: map['imageUrl'] ?? '',
      price: (map['price'] is int)
          ? (map['price'] as int).toDouble()
          : (map['price'] ?? 0.0).toDouble(),
      description: map['description'] ?? '',
      category: map['category'] ?? '',
      isFavorite: (map['isFavorite'] ?? 0) == 1,
      isSold: (map['isSold'] ?? 0) == 1,
      discount: map['discount'] == null
          ? 0
          : (map['discount'] is double
              ? (map['discount'] as double).toInt()
              : map['discount']),
      gender: (map['gender'] ?? 'Unisex'),
      morphologies: _split(map['morphologies'] as String?),
    );
  }
}
