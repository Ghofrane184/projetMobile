import '../data/dummy_data.dart';
import '../models/user_profile.dart';
import 'database_helper.dart';

/// ✅ Seeds the database with dummy outfits if empty
Future<void> seedDatabase() async {
  final db = DatabaseHelper.instance;

  // Check if outfits already exist
  final existingOutfits = await db.getAllOutfits();
  if (existingOutfits.isNotEmpty) {
    print('✅ Database already seeded with ${existingOutfits.length} outfits.');
    return;
  }

  print('🌱 Seeding database with dummy outfits...');

  // Insert dummy outfits
  for (var outfit in dummyOutfits) {
    await db.insertOutfit(outfit);
  }

  print('✅ Database seeded successfully!');
}
