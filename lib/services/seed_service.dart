import '../models/product.dart';
import '../services/firestore_service.dart';

/// Service to seed sample product data into Firestore
class SeedService {
  final FirestoreService _firestoreService = FirestoreService();

  /// Seed sample products into Firestore
  Future<void> seedProducts() async {
    final products = _getSampleProducts();
    for (final product in products) {
      await _firestoreService.addProduct(product);
    }
  }

  /// Get list of sample products
  List<Product> _getSampleProducts() {
    return [
      // Electronics
      Product(
        id: 'elec_001',
        name: 'Wireless Bluetooth Headphones',
        description:
            'Premium noise-cancelling wireless headphones with 40-hour battery life, deep bass, and crystal clear sound. Features Bluetooth 5.3, foldable design, and built-in microphone for calls.',
        price: 79.99,
        imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400',
        category: 'Electronics',
        stock: 50,
        rating: 4.5,
        reviewCount: 234,
      ),
      Product(
        id: 'elec_002',
        name: 'Smart Watch Pro',
        description:
            'Advanced smartwatch with heart rate monitoring, GPS tracking, sleep analysis, and 7-day battery life. Water resistant up to 50m with AMOLED display.',
        price: 199.99,
        imageUrl: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=400',
        category: 'Electronics',
        stock: 30,
        rating: 4.7,
        reviewCount: 189,
      ),
      Product(
        id: 'elec_003',
        name: 'Portable Bluetooth Speaker',
        description:
            'Compact waterproof speaker with 360° surround sound, 12-hour playtime, and built-in power bank. Perfect for outdoor adventures.',
        price: 49.99,
        imageUrl: 'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=400',
        category: 'Electronics',
        stock: 75,
        rating: 4.3,
        reviewCount: 156,
      ),

      // Fashion
      Product(
        id: 'fash_001',
        name: 'Classic Leather Backpack',
        description:
            'Handcrafted genuine leather backpack with laptop compartment, multiple pockets, and adjustable straps. Perfect for work or travel.',
        price: 129.99,
        imageUrl: 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=400',
        category: 'Fashion',
        stock: 25,
        rating: 4.6,
        reviewCount: 98,
      ),
      Product(
        id: 'fash_002',
        name: 'Premium Sunglasses',
        description:
            'UV400 protected polarized sunglasses with titanium frame. Lightweight, durable, and stylish for everyday wear.',
        price: 59.99,
        imageUrl: 'https://images.unsplash.com/photo-1572635196237-14b3f281503f?w=400',
        category: 'Fashion',
        stock: 60,
        rating: 4.4,
        reviewCount: 210,
      ),
      Product(
        id: 'fash_003',
        name: 'Running Shoes Ultra',
        description:
            'Lightweight running shoes with responsive cushioning, breathable mesh upper, and durable rubber outsole. Ideal for daily training.',
        price: 89.99,
        imageUrl: 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=400',
        category: 'Fashion',
        stock: 40,
        rating: 4.8,
        reviewCount: 312,
      ),

      // Home & Living
      Product(
        id: 'home_001',
        name: 'Minimalist Desk Lamp',
        description:
            'Modern LED desk lamp with adjustable brightness, color temperature control, and wireless charging base. Energy-efficient and eye-friendly.',
        price: 45.99,
        imageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400',
        category: 'Home & Living',
        stock: 35,
        rating: 4.2,
        reviewCount: 87,
      ),
      Product(
        id: 'home_002',
        name: 'Ceramic Plant Pot Set',
        description:
            'Set of 3 handmade ceramic pots with drainage holes and bamboo saucers. Available in matte white, grey, and terracotta.',
        price: 34.99,
        imageUrl: 'https://images.unsplash.com/photo-1485955900006-10f4d324d411?w=400',
        category: 'Home & Living',
        stock: 45,
        rating: 4.5,
        reviewCount: 142,
      ),
      Product(
        id: 'home_003',
        name: 'Scented Candle Collection',
        description:
            'Luxury soy wax candle set with essential oils. Includes Lavender, Vanilla, and Sandalwood scents. 45-hour burn time each.',
        price: 29.99,
        imageUrl: 'https://images.unsplash.com/photo-1602028915047-37269d1a73f7?w=400',
        category: 'Home & Living',
        stock: 80,
        rating: 4.6,
        reviewCount: 203,
      ),

      // Sports
      Product(
        id: 'sport_001',
        name: 'Yoga Mat Premium',
        description:
            'Extra thick 6mm non-slip yoga mat with alignment lines. Made from eco-friendly TPE material. Includes carrying strap.',
        price: 39.99,
        imageUrl: 'https://images.unsplash.com/photo-1601925260368-ae2f83cf8b7f?w=400',
        category: 'Sports',
        stock: 55,
        rating: 4.7,
        reviewCount: 178,
      ),
      Product(
        id: 'sport_002',
        name: 'Stainless Steel Water Bottle',
        description:
            'Double-wall insulated water bottle that keeps drinks cold 24h or hot 12h. BPA-free, leak-proof cap, 750ml capacity.',
        price: 24.99,
        imageUrl: 'https://images.unsplash.com/photo-1602143407151-7111542de6e8?w=400',
        category: 'Sports',
        stock: 100,
        rating: 4.4,
        reviewCount: 267,
      ),
      Product(
        id: 'sport_003',
        name: 'Resistance Bands Set',
        description:
            'Set of 5 resistance bands with different tension levels. Includes door anchor, handles, ankle straps, and carry bag.',
        price: 19.99,
        imageUrl: 'https://images.unsplash.com/photo-1598289431512-b97b0917affc?w=400',
        category: 'Sports',
        stock: 65,
        rating: 4.3,
        reviewCount: 145,
      ),

      // Books
      Product(
        id: 'book_001',
        name: 'The Art of Programming',
        description:
            'Comprehensive guide to modern software development practices, design patterns, and clean code principles. 500+ pages of expert insights.',
        price: 42.99,
        imageUrl: 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=400',
        category: 'Books',
        stock: 30,
        rating: 4.8,
        reviewCount: 356,
      ),
      Product(
        id: 'book_002',
        name: 'Mindful Living Journal',
        description:
            'Guided journal with daily prompts for mindfulness, gratitude, and personal growth. Premium paper, lay-flat binding.',
        price: 18.99,
        imageUrl: 'https://images.unsplash.com/photo-1531346878377-a5be20888e57?w=400',
        category: 'Books',
        stock: 50,
        rating: 4.5,
        reviewCount: 124,
      ),
    ];
  }
}
