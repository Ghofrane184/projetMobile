class Outfit {
  final String id;
  final String name;
  final String imagePath;
  final double price;
  final String gender;
  final List<String> morphologies;
  final List<String> seasons;
  final double matchScore;

  Outfit({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.price,
    required this.gender,
    required this.morphologies,
    required this.seasons,
    required this.matchScore,
  });

  // ✅ Convert to Map for SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'imagePath': imagePath,
      'price': price,
      'gender': gender,
      'morphologies': morphologies.join(','),
      'seasons': seasons.join(','),
      'matchScore': matchScore,
    };
  }

  // ✅ Create from Map (SQLite read)
  factory Outfit.fromMap(Map<String, dynamic> map) {
    return Outfit(
      id: map['id'] as String,
      name: map['name'] as String,
      imagePath: map['imagePath'] as String,
      price: (map['price'] as num).toDouble(),
      gender: map['gender'] as String,
      morphologies: (map['morphologies'] as String).split(','),
      seasons: (map['seasons'] as String).split(','),
      matchScore: (map['matchScore'] as num).toDouble(),
    );
  }

  // ✅ CopyWith method (lets us update immutable fields)
  Outfit copyWith({
    String? id,
    String? name,
    String? imagePath,
    double? price,
    String? gender,
    List<String>? morphologies,
    List<String>? seasons,
    double? matchScore,
  }) {
    return Outfit(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      price: price ?? this.price,
      gender: gender ?? this.gender,
      morphologies: morphologies ?? this.morphologies,
      seasons: seasons ?? this.seasons,
      matchScore: matchScore ?? this.matchScore,
    );
  }
}
