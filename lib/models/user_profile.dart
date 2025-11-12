class UserProfile {
  final int? id; // Auto-increment, nullable pour nouveau profil
  final String name;
  final String gender; // Male, Female, Unisex
  final String morphology; // Triangle, Rectangle, Hourglass, Pear, Oval
  final String season; // Summer, Winter, Spring, Autumn
  final String? avatarPath; // Chemin de la photo de profil (optionnel)

  UserProfile({
    this.id,
    required this.name,
    required this.gender,
    required this.morphology,
    required this.season,
    this.avatarPath,
  });

  // ✅ Convertir en Map pour SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gender': gender,
      'morphology': morphology,
      'season': season,
      'avatarPath': avatarPath,
    };
  }


  // ✅ Créer depuis Map (lecture SQLite)
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as int?,
      name: map['name'] as String,
      gender: map['gender'] as String,
      morphology: map['morphology'] as String,
      season: map['season'] as String,
      avatarPath: map['avatarPath'] as String?,
    );
  }
}
