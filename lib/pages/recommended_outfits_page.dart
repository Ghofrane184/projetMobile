import 'package:flutter/material.dart';
import '../widgets/outfit_card.dart';
import '../widgets/user_profile_card.dart';
import '../widgets/filter_chip_widget.dart';
import '../models/outfit.dart';
import '../models/user_profile.dart';
import '../database/database_helper.dart';
import '../models/product.dart';
import '../services/product_db.dart' as proddb;
import '../main.dart';
import 'try_on_page.dart';
import 'favorites_page.dart';
import 'tryon_history_page.dart';

class RecommendedOutfitsPage extends StatefulWidget {
  const RecommendedOutfitsPage({super.key});

  @override
  State<RecommendedOutfitsPage> createState() => _RecommendedOutfitsPageState();
}

class _RecommendedOutfitsPageState extends State<RecommendedOutfitsPage> {
  final db = DatabaseHelper.instance;
  final _productDb = proddb.DatabaseHelper.instance;
  UserProfile? userProfile; // kept for compatibility but not used for filtering
  List<Outfit> outfits = [];
  final List<Outfit> _selectedOutfits = [];
  bool isLoading = true;
  String _debugInfo = '';
  String _tempGender = '';

  String _normGender(String? g) {
    final t = (g ?? '').trim().toLowerCase();
    if (t.isEmpty) return 'unisex';
    // English common
    if (t == 'male' || t == 'man' || t == 'm') return 'male';
    if (t == 'female' || t == 'woman' || t == 'w' || t == 'f') return 'female';
    if (t == 'unisex' || t == 'uni') return 'unisex';
    // French common
    if (t == 'homme' || t == 'h') return 'male';
    if (t == 'femme') return 'female';
    if (t == 'unisexe') return 'unisex';
    return 'unisex';
  }

  String _normMorph(String? m) {
    final t = (m ?? '').trim().toLowerCase();
    if (t.isEmpty) return t;
    // Canonical forms: rectangle, hourglass, oval, triangle, inverted_triangle, pear, apple
    // Rectangle
    if (t == 'rectangle' || t == 'rect' || t == 'straight' || t == 'athletic') return 'rectangle';
    // Hourglass
    if (t == 'hourglass' || t == 'x' || t == '8') return 'hourglass';
    // Oval / Apple
    if (t == 'oval' || t == 'apple' || t == 'round' || t == 'circle') return 'oval';
    // Triangle (shoulders narrower than hips)
    if (t == 'triangle' || t == 'a-shape' || t == 'pear' || t == 'triangle down' || t == 'triangle_down') return 'triangle';
    // Inverted Triangle (shoulders wider than hips)
    if (t == 'inverted triangle' || t == 'inverted_triangle' || t == 'v' || t == 'v-shape' || t == 'v shape' || t == 't') return 'inverted_triangle';
    // Pear
    if (t == 'pear') return 'triangle';
    // Apple maps to oval already above
    return t;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      // Use authenticated user's info from user.dart via AuthScope (non-listening)
      final auth = AuthScope.read(context);
      final appUser = auth.currentUser; // AppUser from user.dart

      // Load products from marketplace
      final List<Product> products = await _productDb.getProducts();

      final List<Outfit> mapped = [];
      final ug = (appUser != null)
          ? _normGender(appUser.gender)
          : (_tempGender.isNotEmpty ? _normGender(_tempGender) : '');

      for (final p in products) {
      final pg = _normGender(p.gender);
      final pmList = <String>[]; // morphology ignored

      bool include = false;
      double score = 0;
      if (appUser != null || _tempGender.isNotEmpty) {
        final genderOk = (pg == ug);
        include = genderOk;
        if (pg == ug) score += 40;
      } else {
        // No profile and no temporary gender: include all products, give Unisex a small boost
        include = true;
        if (pg == 'unisex') score += 20;
      }

      if (!include) continue;

      final outfit = Outfit(
        id: 'prod-${p.id}',
        name: p.name,
        imagePath: p.imageUrl,
        price: p.price,
        gender: p.gender ?? 'Unisex',
        morphologies: pmList,
        seasons: const <String>[],
        matchScore: score,
      );

      await db.insertOutfit(outfit); // keep favorites/try-on working
      mapped.add(outfit);
      }

      _debugInfo = (appUser == null && _tempGender.isEmpty)
          ? 'Not reading user_profile. Using account info only. No account gender set -> showing all (Unisex boosted).'
          : 'Using account gender: '+(ug)+' | matched: '+mapped.length.toString();

      // Sort by match score desc then price asc
      mapped.sort((a, b) {
        final sc = b.matchScore.compareTo(a.matchScore);
        if (sc != 0) return sc;
        return a.price.compareTo(b.price);
      });

      outfits = mapped;
    } catch (e) {
      _debugInfo = 'Error loading recommendations: '+e.toString();
      outfits = [];
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _toggleSelection(Outfit outfit) {
    setState(() {
      if (_selectedOutfits.contains(outfit)) {
        _selectedOutfits.remove(outfit);
      } else {
        _selectedOutfits.add(outfit);
      }
    });
  }

  void _trySelected() {
    if (_selectedOutfits.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one outfit')),
      );
      return;
    }

    final outfit = _selectedOutfits.first;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TryOnPage(outfit: outfit)),
    );
  }

  /// ✅ FIXED FAVORITE LOGIC
  Future<void> _toggleFavorite(Outfit outfit) async {
    final auth = AuthScope.read(context);
    final userId = auth.currentUser?.id ?? 0;
    final isFav = await db.isFavorite(outfit.id, userId: userId);

    if (isFav) {
      // Instead of removing, just show a message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('💜 This outfit is already in your favorites!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      await db.addFavorite(outfit.id, userId: userId);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Added to favorites!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Go to Favorites so the user can see it immediately
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FavoritesPage()),
      );
    }

    setState(() {});
  }

  Future<void> _resetProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Profile?'),
        content: const Text(
          'This will delete your profile and restart the setup process.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await db.deleteUserProfile();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile reset')));
    }
  }

  void _skipOutfit(Outfit outfit) async {
    await db.deleteOutfit(outfit.id);
    setState(() {
      outfits.removeWhere((o) => o.id == outfit.id);
      _selectedOutfits.remove(outfit);
    });
  }

  

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recommended Outfits'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            tooltip: 'Favorites',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Try-on History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TryOnHistoryPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_backup_restore),
            tooltip: 'Reset Profile',
            onPressed: _resetProfile,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (userProfile != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: UserProfileCard(
                  morphology: userProfile!.morphology,
                  gender: userProfile!.gender,
                  season: userProfile!.season,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Wrap(
                spacing: 8,
                children: const [
                  FilterChipWidget(label: 'Recommended'),
                  FilterChipWidget(label: 'Trending'),
                  FilterChipWidget(label: 'New'),
                ],
              ),
            ),
            if (_debugInfo.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
                child: Text(_debugInfo, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: outfits.isEmpty
                  ? const Center(child: Text('No outfits available'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: outfits.length,
                      itemBuilder: (context, index) {
                        final outfit = outfits[index];
                        final isSelected = _selectedOutfits.contains(outfit);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GestureDetector(
                            onTap: () => _toggleSelection(outfit),
                            child: Stack(
                              children: [
                                OutfitCard(
                                  outfit: outfit,
                                  onAddToCart: () => _toggleFavorite(outfit),
                                  onSkip: () => _skipOutfit(outfit),
                                ),
                                if (isSelected)
                                  const Positioned(
                                    top: 8,
                                    right: 8,
                                    child: CircleAvatar(
                                      radius: 14,
                                      backgroundColor: Colors.green,
                                      child: Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (outfits.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ElevatedButton.icon(
                  onPressed: _trySelected,
                  icon: const Icon(Icons.play_circle_fill),
                  label: Text(
                    _selectedOutfits.isEmpty
                        ? 'Select outfits to try'
                        : 'Try ${_selectedOutfits.length} selected outfit(s)',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
