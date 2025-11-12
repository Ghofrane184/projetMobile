import 'package:flutter/material.dart';
import '../../data/models/product.dart';

class WishlistScreen extends StatelessWidget {
  final List<Product> wishlist;
  const WishlistScreen({super.key, required this.wishlist});

  @override
  Widget build(BuildContext context) {
    if (wishlist.isEmpty) {
      return const Center(
        child: Text(
          'Your Wishlist is empty ❤️',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      itemCount: wishlist.length,
      itemBuilder: (context, index) {
        final product = wishlist[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(product.imageUrl, width: 60, height: 60, fit: BoxFit.cover,
                errorBuilder: (c,e,s) => const Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
              ),
            ),
            title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(product.description, maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Text('TND ${product.price.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
          ),
        );
      },
    );
  }
}
