/// App-wide constants
class AppConstants {
  // App info
  static const String appName = 'ShopZone';
  static const String appTagline = 'Shop Smart, Live Better';

  // Firestore collection names
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String cartsCollection = 'carts';
  static const String cartItemsSubcollection = 'items';
  static const String ordersCollection = 'orders';
  static const String chatsCollection = 'chats';
  static const String messagesSubcollection = 'messages';
  static const String notificationsCollection = 'notifications';

  // Product categories
  static const List<String> categories = [
    'All',
    'Electronics',
    'Fashion',
    'Home & Living',
    'Sports',
    'Books',
  ];

  // Order statuses
  static const String orderPending = 'Pending';
  static const String orderProcessing = 'Processing';
  static const String orderShipped = 'Shipped';
  static const String orderDelivered = 'Delivered';
  static const String orderCancelled = 'Cancelled';

  // Store locations (for map screen)
  static const List<Map<String, dynamic>> storeLocations = [
    {
      'name': 'ShopZone - District 1',
      'address': '123 Nguyen Hue Blvd, District 1, HCMC',
      'lat': 10.7769,
      'lng': 106.7009,
      'phone': '+84 28 1234 5678',
    },
    {
      'name': 'ShopZone - District 7',
      'address': '45 Nguyen Luong Bang, District 7, HCMC',
      'lat': 10.7295,
      'lng': 106.7218,
      'phone': '+84 28 2345 6789',
    },
    {
      'name': 'ShopZone - Thu Duc',
      'address': '789 Vo Van Ngan, Thu Duc, HCMC',
      'lat': 10.8494,
      'lng': 106.7719,
      'phone': '+84 28 3456 7890',
    },
  ];

  // Support chat ID
  static const String supportChatId = 'support';
  static const String supportUserId = 'support_bot';
  static const String supportUserName = 'ShopZone Support';
}
