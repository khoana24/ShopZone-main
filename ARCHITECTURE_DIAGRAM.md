# 🏗️ ShopZone Firebase Architecture & Data Flow Diagram

## Database Structure Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                    FIRESTORE DATABASE SCHEMA                         │
└─────────────────────────────────────────────────────────────────────┘

ROOT COLLECTIONS:
├── users/
│   └── {userId}
│       ├── uid: String
│       ├── email: String
│       ├── fullName: String
│       ├── phoneNumber: String
│       ├── role: String (customer, admin)
│       ├── addresses[]: Array<Map>
│       ├── createdAt: Timestamp
│       └── ...
│
├── products/
│   └── {productId}
│       ├── name: String
│       ├── categoryId: String (→ categories)
│       ├── price: Number
│       ├── stock: Number
│       ├── rating: Number
│       ├── images: Array<String>
│       ├── specifications: Map
│       ├── isActive: Boolean
│       ├── isFeatured: Boolean
│       └── ...
│
├── categories/
│   └── {categoryId}
│       ├── name: String
│       ├── imageUrl: String
│       ├── parentCategoryId: String (optional)
│       ├── displayOrder: Number
│       └── ...
│
├── carts/
│   └── {userId}  [Document ID = userId]
│       ├── totalItems: Number
│       ├── totalPrice: Number
│       ├── updatedAt: Timestamp
│       │
│       └── items/ [SUBCOLLECTION]
│           └── {itemId}
│               ├── productId: String (→ products)
│               ├── productName: String (cache)
│               ├── quantity: Number
│               ├── price: Number
│               ├── subtotal: Number
│               └── ...
│
├── orders/
│   └── {orderId}
│       ├── userId: String (→ users)
│       ├── orderStatus: String
│       ├── paymentStatus: String
│       ├── totalAmount: Number
│       ├── shippingAddress: Map
│       ├── createdAt: Timestamp
│       │
│       └── items/ [SUBCOLLECTION]
│           └── {itemId}
│               ├── productId: String
│               ├── productName: String (snapshot)
│               ├── quantity: Number
│               ├── price: Number
│               └── ...
│
├── notifications/
│   └── {notificationId}
│       ├── userId: String (→ users)
│       ├── title: String
│       ├── body: String
│       ├── type: String (order_update, promo, chat)
│       ├── relatedOrderId: String (optional)
│       ├── isRead: Boolean
│       ├── createdAt: Timestamp
│       └── ...
│
├── stores/
│   └── {storeId}
│       ├── name: String
│       ├── address: String
│       ├── phone: String
│       ├── location: GeoPoint (latitude, longitude)
│       ├── operatingHours: Map
│       ├── isOpen: Boolean
│       └── ...
│
├── chats/
│   └── {chatId}
│       ├── customerId: String (→ users)
│       ├── supportStaffId: String (→ users)
│       ├── subject: String
│       ├── status: String (active, resolved)
│       ├── lastMessage: String (cache)
│       ├── unreadCount: Number
│       │
│       └── messages/ [SUBCOLLECTION]
│           └── {messageId}
│               ├── senderId: String
│               ├── senderName: String
│               ├── text: String
│               ├── attachments[]: Array<Map>
│               ├── isRead: Boolean
│               ├── createdAt: Timestamp
│               └── ...
│
└── reviews/
    └── {reviewId}
        ├── productId: String (→ products)
        ├── userId: String (→ users)
        ├── orderId: String (→ orders)
        ├── rating: Number (1-5)
        ├── comment: String
        ├── images: Array<String>
        ├── isVerified: Boolean
        └── ...
```

---

## User Authentication & Authorization Flow

```
┌──────────────────────────────────────────────────────────────┐
│         FIREBASE AUTHENTICATION FLOW                          │
└──────────────────────────────────────────────────────────────┘

                    [User Login/Register]
                            │
                            ▼
                    Firebase Auth
                    (Email/Password)
                            │
                ┌───────────┴──────────┐
                ▼                      ▼
            [Generate JWT]      [Create Custom Claims]
                │                      │
                │                  (Admin Setup)
                │                      │
                ▼                      ▼
            [Access Token]        [user.admin = true]
            [Refresh Token]       [user.role = "admin"]
                │                      │
                ▼                      ▼
        [Security Rules Check]  [Permission Granted]
                │
        ┌───────┴────────┐
        ▼                ▼
    [ALLOW]          [DENY]
    (Read/Write)     (Firestore Block)
```

---

## E-Commerce Purchase Flow & Data Changes

```
┌──────────────────────────────────────────────────────────────┐
│         PURCHASE FLOW - FIRESTORE OPERATIONS                 │
└──────────────────────────────────────────────────────────────┘

1. ADD TO CART
   ┌──────────────────────┐
   │  products/{pid}      │ ← Read product info
   └──────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  carts/{userId}                  │
   │  ├─ totalItems++                 │ ← Update cart totals
   │  └─ totalPrice += price          │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  carts/{userId}/items/{itemId}   │ ← Create/Update item
   │  ├─ productId: "prod_123"        │
   │  ├─ quantity: 1                  │
   │  └─ subtotal: 28990000           │
   └──────────────────────────────────┘

2. VIEW CART
   ┌──────────────────────────────────┐
   │  carts/{userId}                  │ ← Read cart header
   │  └─ items/ [20 items limit]      │ ← Read items (paginated)
   └──────────────────────────────────┘

3. CHECKOUT (Create Order)
   ┌──────────────────────────────────┐
   │  carts/{userId}                  │ ← Read cart total
   │  └─ totalPrice: 31980000         │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  orders/{orderId}                │ ← Create order
   │  ├─ orderStatus: "pending"       │
   │  ├─ paymentStatus: "unpaid"      │
   │  ├─ totalAmount: 35228000        │
   │  └─ createdAt: now               │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  orders/{orderId}/items/         │ ← Copy items from cart
   │  ├─ item1 (productId: prod_123)  │
   │  └─ item2 (productId: prod_456)  │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  carts/{userId}                  │ ← Clear cart
   │  ├─ totalItems: 0                │
   │  └─ totalPrice: 0                │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  notifications/{notifId}         │ ← Create notification
   │  ├─ userId: "user_123"           │
   │  ├─ title: "Đơn hàng tạo thành"  │
   │  ├─ relatedOrderId: "orderId"    │
   │  └─ isRead: false                │
   └──────────────────────────────────┘

4. UPDATE ORDER STATUS (Admin Action)
   ┌──────────────────────────────────┐
   │  orders/{orderId}                │ ← Update
   │  ├─ orderStatus: "shipped"       │
   │  ├─ shippedAt: now               │
   │  └─ updatedAt: now               │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  notifications/{notifId}         │ ← Create notification
   │  ├─ userId: "user_123"           │
   │  ├─ title: "Đơn hàng đang giao"  │
   │  ├─ type: "order_update"         │
   │  └─ isRead: false                │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  User App (Flutter)              │
   │  ├─ Listen to notifications      │ ← Real-time update
   │  ├─ Show push notification       │
   │  └─ Update order status UI       │
   └──────────────────────────────────┘
```

---

## Messaging Flow - Chat & Support

```
┌──────────────────────────────────────────────────────────────┐
│         CHAT FLOW - REAL-TIME MESSAGING                      │
└──────────────────────────────────────────────────────────────┘

1. CUSTOMER INITIATES CHAT
   
   [Customer App]
        │
        ▼
   ┌──────────────────────────────────┐
   │  chats/{chatId}                  │ ← Create/Get chat room
   │  ├─ customerId: "user_123"       │
   │  ├─ supportStaffId: "admin_456"  │
   │  └─ subject: "Hỏi về bảo hành"   │
   └──────────────────────────────────┘

2. SEND MESSAGE

   ┌────────────────────────────────────────────┐
   │  chats/{chatId}/messages/{msgId}           │
   │  ├─ senderId: "user_123"                   │
   │  ├─ text: "Xin chào..."                    │
   │  ├─ isRead: false                          │
   │  └─ createdAt: now                         │
   │                                            │
   │  SIMULTANEOUSLY UPDATE:                    │
   │  chats/{chatId}                            │
   │  ├─ lastMessage: "Xin chào..."             │
   │  ├─ lastMessageTime: now                   │
   │  └─ unreadCount++                          │
   └────────────────────────────────────────────┘
           │
           ├─────────────────────┬──────────────┐
           │                     │              │
           ▼                     ▼              ▼
      [Customer View]    [Support View]  [Real-time Listener]
      (Message sent)     (New message)    (Push Notification)
                         (Unread count++)

3. MARK MESSAGE AS READ

   ┌──────────────────────────────────┐
   │  chats/{chatId}/messages/{msgId} │ ← Update
   │  ├─ isRead: true                 │
   │  └─ readAt: now                  │
   └──────────────────────────────────┘
           │
           ▼
   ┌──────────────────────────────────┐
   │  chats/{chatId}                  │ ← Update
   │  └─ unreadCount--                │
   └──────────────────────────────────┘

4. REAL-TIME LISTENER (Flutter)

   Stream<QuerySnapshot> messagesStream = 
   db.collection('chats').doc(chatId)
     .collection('messages')
     .orderBy('createdAt')
     .snapshots()
   
   Stream automatically updates UI when:
   ├─ New message added
   ├─ Message marked as read
   └─ Message deleted (if admin)
```

---

## Data Consistency & Performance Optimization

```
┌──────────────────────────────────────────────────────────────┐
│      DENORMALIZATION STRATEGY - CACHE FIELDS                 │
└──────────────────────────────────────────────────────────────┘

SCENARIO 1: WITHOUT DENORMALIZATION (SLOW)
─────────────────────────────────────────

Order Item View:
1. Query: orders/{orderId}/items → [item1, item2]
   (1 read)
2. For each item, Query: products/{productId} → product info
   (N reads, N = number of items)
3. For each order, Query: users/{userId} → user info
   (1 read)

TOTAL: 1 + N + 1 = N + 2 reads per order!

SCENARIO 2: WITH DENORMALIZATION (FAST) ✅
───────────────────────────────────────────

Order Item Structure:
{
  orderId: "ORD-001",
  userId: "user_123",
  userName: "Nguyễn Văn A",        ← Cache user name
  userEmail: "user@example.com",   ← Cache email
  items: [
    {
      productId: "prod_123",
      productName: "iPhone 15",    ← Cache product name
      productImage: "url/...",     ← Cache image
      price: 28990000,
      quantity: 1
    }
  ]
}

Query: orders/{orderId} → All info needed in 1 read!

TRADE-OFF:
• Document size slightly larger
• Update consistency: When product name changes, old orders keep old name
  (acceptable since they're historical snapshots)

CACHE FIELDS BY COLLECTION:
────────────────────────────

products/{productId}/images → 
  ├─ Don't cache: full specs (heavy)
  └─ DO cache in carts/orders: productName, productImage, price

orders/{orderId} →
  ├─ Cache: userName, userEmail, userPhone (snapshot)
  └─ Reference: userId (link to users collection)

carts/{userId}/items →
  ├─ Cache: productName, productImage, price
  └─ Reference: productId (link to products)

notifications/{id} →
  ├─ Cache: quick access
  └─ Reference: userId, orderId (for detailed view)
```

---

## Security Rules Hierarchy

```
┌──────────────────────────────────────────────────────────────┐
│         FIRESTORE SECURITY RULES - PERMISSION MATRIX         │
└──────────────────────────────────────────────────────────────┘

                    CUSTOMER          ADMIN           GUEST
             ───────────────────────────────────────────────────

users/       
├─ Own        READ✅ WRITE✅     READ✅ WRITE✅    READ❌ WRITE❌
├─ Others     READ❌ WRITE❌     READ✅ WRITE✅    READ❌ WRITE❌

products/    
├─ Read       READ✅             READ✅            READ❌
├─ Write      WRITE❌            WRITE✅           WRITE❌

carts/{uid}/ 
├─ Own        READ✅ WRITE✅     READ✅ WRITE✅    READ❌ WRITE❌
├─ Others     READ❌ WRITE❌     READ✅ WRITE✅    READ❌ WRITE❌

orders/{oid}/
├─ Own        READ✅ CREATE✅    READ✅ CREATE❌   READ❌ CREATE❌
├─ Others     READ❌             READ✅            READ❌
├─ Update     UPDATE❌           UPDATE✅          UPDATE❌
│ (status)    (if owner)         (if admin)

notifications/
├─ Own        READ✅ UPDATE✅    READ✅ UPDATE✅   READ❌
│             (only isRead)      (all fields)
├─ Others     READ❌             READ✅            READ❌
├─ Create     CREATE❌           CREATE✅          CREATE❌

chats/{cid}/
├─ Parties    READ✅             READ✅            READ❌
├─ Messages   WRITE✅            WRITE✅           WRITE❌
  (if in chat)(if in chat)

stores/      READ✅             READ✅            READ❌
             WRITE❌            WRITE✅           WRITE❌

reviews/     
├─ Read       READ✅             READ✅            READ❌
├─ Create     CREATE✅           CREATE✅          CREATE❌
│             (verified=if       (any)
│              has order)
├─ Update     UPDATE✅           UPDATE✅          UPDATE❌
│             (own only)         (any)
```

---

## Indexes Required for Performance

```
┌──────────────────────────────────────────────────────────────┐
│         COMPOSITE INDEXES MAPPING                            │
└──────────────────────────────────────────────────────────────┘

PRODUCTS Collection:
┌─ Index 1 ──────────────────────────────────────────┐
│  (categoryId ASC, isActive ASC, price ASC)         │
│  Used by: getProductsByCategory() with price range │
│  Cost: 1 read per query (vs 3+ without index)      │
└──────────────────────────────────────────────────────┘

┌─ Index 2 ──────────────────────────────────────────┐
│  (categoryId ASC, isFeatured ASC, rating DESC)     │
│  Used by: getFeaturedProducts()                    │
│  Cost: 1 read per query                            │
└──────────────────────────────────────────────────────┘

ORDERS Collection:
┌─ Index 3 ──────────────────────────────────────────┐
│  (userId ASC, orderStatus ASC, createdAt DESC)    │
│  Used by: getOrdersByStatus()                      │
│  Cost: 1 read per query (paginated)                │
└──────────────────────────────────────────────────────┘

┌─ Index 4 ──────────────────────────────────────────┐
│  (userId ASC, paymentStatus ASC, createdAt DESC)  │
│  Used by: getOrdersByPaymentStatus()               │
│  Cost: 1 read per query                            │
└──────────────────────────────────────────────────────┘

NOTIFICATIONS Collection:
┌─ Index 5 ──────────────────────────────────────────┐
│  (userId ASC, isRead ASC, createdAt DESC)         │
│  Used by: getUnreadNotifications()                 │
│  Cost: 1 read per query                            │
└──────────────────────────────────────────────────────┘

REVIEWS Collection:
┌─ Index 6 ──────────────────────────────────────────┐
│  (productId ASC, rating DESC)                      │
│  Used by: Top-rated products query                 │
│  Cost: 1 read per query                            │
└──────────────────────────────────────────────────────┘

⚠️  WITHOUT INDEXES:
    • Firestore scans all documents in collection
    • Cost multiplies by document count
    • Queries become extremely slow

✅  WITH INDEXES:
    • Direct lookup using B-tree structure
    • Consistent 1 read cost regardless of size
    • Sub-second query response time
```

---

## Cost Analysis - Monthly Estimate

```
┌──────────────────────────────────────────────────────────────┐
│    FIRESTORE PRICING & MONTHLY COST ESTIMATE                │
└──────────────────────────────────────────────────────────────┘

SCENARIO: 10,000 Monthly Active Users (MAU)

User Behavior:
├─ 1,000 orders/day × 30 days = 30,000 orders
├─ 500 chats/day × 5 messages avg = 7,500 messages
├─ 100,000 product views/month
├─ 50,000 cart operations/month
└─ 200,000 notifications/month

OPERATIONS BREAKDOWN:
─────────────────────

Read Operations:
├─ Products (browse, search): ~100,000 reads
├─ Cart view: ~50,000 reads
├─ Orders view: ~30,000 reads
├─ Notifications: ~40,000 reads
├─ Chats: ~20,000 reads
├─ Auth checks (security rules): ~100,000 reads
└─ TOTAL READ: ~340,000 reads/month

Write Operations:
├─ Add to cart: ~50,000 writes
├─ Create order: ~30,000 writes
├─ Update order status: ~30,000 writes
├─ Send messages: ~7,500 writes
├─ Create notifications: ~40,000 writes
└─ TOTAL WRITE: ~157,500 writes/month

Delete Operations:
├─ Clear cart: ~10,000 deletes
├─ Archive messages: ~2,000 deletes
└─ TOTAL DELETE: ~12,000 deletes/month

PRICING (as of 2026):
────────────────────

Read:    $0.06 per 100,000 reads
         340,000 ÷ 100,000 × $0.06 = $2.04

Write:   $0.18 per 100,000 writes
         157,500 ÷ 100,000 × $0.18 = $2.84

Delete:  $0.02 per 100,000 deletes
         12,000 ÷ 100,000 × $0.02 = $0.0024

Storage: 1 GB free + $0.18 per GB additional
         (Assume 5GB usage) = ~$0.90

TOTAL MONTHLY: $2.04 + $2.84 + $0.90 = ~$5.78

✅ VERY COST-EFFECTIVE for this scale!

⚠️  OPTIMIZATION TIPS TO REDUCE COSTS:
────────────────────────────────────

1. Implement client-side caching
   → Cache products, categories locally
   → Reduce re-reading same data

2. Use batch operations
   → Write 500 items in 1 batch = 1 operation
   → Not individual writes

3. Implement pagination
   → Limit query results (e.g., .limit(20))
   → Don't load all 30,000 orders at once

4. Real-time listeners vs polling
   → Use snapshots() for live updates
   → Don't query repeatedly

5. Denormalization (already done)
   → Cache frequently-accessed data
   → Fewer join queries needed

Expected Savings: 30-50% reduction in operations!
```

---

**Diagram Version:** 1.0  
**Last Updated:** May 12, 2026  
**Architecture Design by:** Firebase Expert Team - ShopZone
