import 'package:flutter/material.dart';
import '../../data/database/database_helper.dart';
import '../../data/models/product.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'product_detail_screen.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Product> allProducts = [];
  List<Product> displayedProducts = [];
  List<Product> wishlist = [];

  TextEditingController searchController = TextEditingController();
  String selectedSort = 'None';
  int _selectedIndex = 0;
  String selectedCategory = 'All';

  final List<String> categories = [
    'All',
    'Discounts',
    'Shoes',
    'Pants',
    'Shirts',
    'Bags',
    'Jackets',
  ];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final dbHelper = DatabaseHelper.instance;
    final products = await dbHelper.getProducts();
    setState(() {
      allProducts = products;

    });

    final updatedProducts = await dbHelper.getProducts();


    setState(() {
      allProducts = updatedProducts;
      displayedProducts = updatedProducts;
    });
  }

  void _filterProducts() {
    List<Product> filtered = allProducts;

    if (selectedCategory != 'All') {
      if (selectedCategory.toLowerCase() == 'discounts') {
        // 🟢 Show only discounted products
        filtered = filtered.where((p) => p.discount != null && p.discount! > 0).toList();
      } else {
        // 🟢 Normal category filtering
        filtered = filtered
            .where((p) =>
        p.category.toLowerCase() == selectedCategory.toLowerCase())
            .toList();
      }
    }

    final query = searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      filtered =
          filtered.where((p) => p.name.toLowerCase().contains(query)).toList();
    }

    setState(() {
      displayedProducts = filtered;
    });

    _applySort();
  }

  void _searchProducts(String query) => _filterProducts();

  void _onCategorySelected(String category) {
    setState(() {
      selectedCategory = category;
    });
    _filterProducts();
  }

  void _applySort() {
    if (selectedSort == 'Price: Low to High') {
      displayedProducts.sort((a, b) => a.price.compareTo(b.price));
    } else if (selectedSort == 'Price: High to Low') {
      displayedProducts.sort((a, b) => b.price.compareTo(a.price));
    }
  }

  void _onSortChanged(String? value) {
    if (value == null) return;
    setState(() {
      selectedSort = value;
      _applySort();
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _toggleWishlist(Product product) {
    setState(() {
      if (wishlist.contains(product)) {
        wishlist.remove(product);
      } else {
        wishlist.add(product);
      }
    });
  }

  // 🏠 HOME TAB
  Widget _buildHomeTab() {
    return Column(
      children: [
        // 🔍 Modern Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[900]
                  : Colors.grey[100],
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(Icons.search, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: _searchProducts,
                    decoration: const InputDecoration(
                      hintText:
                      'Search for clothes, shoes, or accessories...',
                      hintStyle: TextStyle(color: Colors.grey, fontSize: 16),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      searchController.clear();
                      _filterProducts();
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.tune, color: Colors.blueAccent),
                  onPressed: () {
                    // optional: open filter dialog
                  },
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),

        // 🏷️ Categories
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category == selectedCategory;

              final String imagePath =
                  'lib/assets/categories/${category.toLowerCase()}.png';

              return GestureDetector(
                onTap: () => _onCategorySelected(category),
                child: Container(
                  width: 90,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 65,
                        height: 65,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? Colors.blueAccent.withOpacity(0.2)
                              : Colors.grey[200],
                          border: Border.all(
                            color: isSelected
                                ? Colors.blueAccent
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Image.asset(
                          imagePath,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.image_not_supported,
                                color: Colors.grey);
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        category,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // 🧭 Modern Sort Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Icon(Icons.sort, color: Colors.blueAccent),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('None'),
                  selected: selectedSort == 'None',
                  onSelected: (_) => _onSortChanged('None'),
                  selectedColor: Colors.blueAccent.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: selectedSort == 'None' ? Colors.blueAccent : Colors.grey[700],
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Low → High'),
                  selected: selectedSort == 'Price: Low to High',
                  onSelected: (_) => _onSortChanged('Price: Low to High'),
                  selectedColor: Colors.blueAccent.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: selectedSort == 'Price: Low to High'
                        ? Colors.blueAccent
                        : Colors.grey[700],
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('High → Low'),
                  selected: selectedSort == 'Price: High to Low',
                  onSelected: (_) => _onSortChanged('Price: High to Low'),
                  selectedColor: Colors.blueAccent.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: selectedSort == 'Price: High to Low'
                        ? Colors.blueAccent
                        : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 5),

        // 🧢 Products Grid
        Expanded(
          child: displayedProducts.isEmpty
              ? const Center(child: Text('No products found 😔'))
              : Padding(
            padding: const EdgeInsets.all(10),
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              itemCount: displayedProducts.length,
              itemBuilder: (context, index) {
                final product = displayedProducts[index];
                final isFavorite = wishlist.contains(product);

                return Stack(
                  children: [
                    ProductCard(
                      product: product,
                      onTap: () async {
                        final deleted = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product)),
                        );

                        if (deleted == true) {
                          setState(() {
                            _loadProducts(); // ✅ Reload the products from DB
                          });
                        }


                      },
                      onToggleFavorite: () => _toggleWishlist(product),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        icon: Icon(
                          isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: isFavorite ? Colors.red : Colors.grey,
                        ),
                        onPressed: () => _toggleWishlist(product),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ❤️ Wishlist Tab
  Widget _buildWishlistTab() {
    return Column(
      children: [
        Expanded(
          child: wishlist.isEmpty
              ? const Center(
            child: Text(
              '❤️ Your Wishlist is empty',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          )
              : Padding(
            padding: const EdgeInsets.all(10),
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              itemCount: wishlist.length,
              itemBuilder: (context, index) {
                final product = wishlist[index];
                return Stack(
                  children: [
                    ProductCard(
                      product: product,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductDetailScreen(
                              product: product,
                            ),
                          ),
                        );
                      },
                      onToggleFavorite: () => _toggleWishlist(product),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        icon: const Icon(Icons.favorite, color: Colors.red),
                        onPressed: () => _toggleWishlist(product),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // 👤 Profile Tab
  Widget _buildProfileTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            '👤 Profile Page',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // ✅ New Admin Button added here
          ElevatedButton.icon(
            icon: const Icon(Icons.admin_panel_settings),
            label: const Text("Admin Dashboard"),
            onPressed: () async {
              final Uri url = Uri.parse("https://google.com");

              // ✅ spécial pour Android 11+ le navigateur doit exister
              final bool launched = await launchUrl(
                url,
                mode: LaunchMode.externalApplication, // ✅ ouvre dans navigateur externe
              );

              if (!launched) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Impossible d’ouvrir le site.")),
                );
              }
            },
          ),


        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      _buildHomeTab(),
      _buildWishlistTab(),
      _buildProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'Clothes Marketplace'
              : _selectedIndex == 1
              ? 'Wishlist'
              : 'Profile',
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              widget.isDarkMode ? Icons.dark_mode : Icons.light_mode,
            ),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: tabs[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border), label: 'Wishlist'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),

      // ⬇️ ADD THIS FLOATING BUTTON
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
        onPressed: () async {
          // Wait until the user closes the AddProductScreen
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddProductScreen(
                onProductAdded: () {}, // We won't call it here anymore
              ),
            ),
          );

          // Then refresh the product list after returning
          await _loadProducts();
        },
        icon: const Icon(Icons.add),
        label: const Text("Add Product"),
      )
          : null,

    );

  }

}
