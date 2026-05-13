# 🏗️ FIRESTORE DATABASE DESIGN - ShopZone E-Commerce Application

**Ngày thiết kế:** May 12, 2026  
**Phiên bản:** 1.0  
**Kiến trúc sư:** Firebase Expert - ShopZone Team

---

## 📋 Mục lục

1. [Tổng quan cấu trúc](#tổng-quan-cấu-trúc)
2. [Root Collections & Subcollections](#root-collections--subcollections)
3. [Chi tiết từng Collection](#chi-tiết-từng-collection)
4. [Sample Data (JSON)](#sample-data-json)
5. [Querying Logic & Best Practices](#querying-logic--best-practices)
6. [Optimizations & Cost Considerations](#optimizations--cost-considerations)

---

## 🎯 Tổng quan cấu trúc

```
Firestore Database
├── users/ (Root Collection)
├── products/ (Root Collection)
├── categories/ (Root Collection)
├── carts/ (Root Collection)
│   └── [userId]/
│       └── items/ (Subcollection)
├── orders/ (Root Collection)
│   └── [orderId]/
│       └── items/ (Subcollection)
├── notifications/ (Root Collection)
├── stores/ (Root Collection)
├── chats/ (Root Collection)
│   └── [chatId]/
│       └── messages/ (Subcollection)
└── reviews/ (Root Collection)
```

---

## 📂 ROOT COLLECTIONS & SUBCOLLECTIONS

### 1️⃣ USERS COLLECTION

**Đường dẫn:** `/users/{userId}`

**Mục đích:** Lưu trữ thông tin người dùng (khách hàng, admin), profile, địa chỉ, và quyền hạn.

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `uid` | String | ✅ | ID người dùng (từ Firebase Auth) |
| `email` | String | ✅ | Email đăng nhập |
| `fullName` | String | ✅ | Tên đầy đủ |
| `phoneNumber` | String | ✅ | Số điện thoại liên hệ |
| `profilePictureUrl` | String | ❌ | URL ảnh đại diện |
| `role` | String (Enum: "customer", "admin") | ✅ | Vai trò người dùng |
| `addresses` | Array<Map> | ❌ | Danh sách địa chỉ giao hàng |
| `addresses[].addressId` | String | ✅ | ID địa chỉ |
| `addresses[].label` | String | ✅ | Nhãn địa chỉ (nhà, văn phòng, v.v.) |
| `addresses[].street` | String | ✅ | Đường phố |
| `addresses[].district` | String | ✅ | Quận/Huyện |
| `addresses[].city` | String | ✅ | Thành phố |
| `addresses[].postalCode` | String | ❌ | Mã bưu điện |
| `addresses[].isDefault` | Boolean | ✅ | Địa chỉ mặc định |
| `createdAt` | Timestamp | ✅ | Ngày tạo tài khoản |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật lần cuối |
| `isActive` | Boolean | ✅ | Trạng thái tài khoản |
| `preferredLanguage` | String | ❌ | Ngôn ngữ ưu tiên (vi, en) |
| `notificationPreferences` | Map | ❌ | Cài đặt thông báo |
| `notificationPreferences.emailNotifications` | Boolean | ✅ | Bật/tắt thông báo email |
| `notificationPreferences.pushNotifications` | Boolean | ✅ | Bật/tắt push notification |
| `lastLogin` | Timestamp | ❌ | Lần đăng nhập cuối |

---

### 2️⃣ CATEGORIES COLLECTION

**Đường dẫn:** `/categories/{categoryId}`

**Mục đích:** Lưu trữ danh sách các danh mục sản phẩm (điện thoại, laptop, phụ kiện, v.v.).

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `categoryId` | String | ✅ | ID danh mục duy nhất |
| `name` | String | ✅ | Tên danh mục (vd: "Điện thoại") |
| `description` | String | ❌ | Mô tả chi tiết danh mục |
| `imageUrl` | String | ✅ | URL hình ảnh đại diện danh mục |
| `parentCategoryId` | String (Reference) | ❌ | ID danh mục cha (nếu là danh mục con) |
| `displayOrder` | Number | ✅ | Thứ tự hiển thị (1, 2, 3...) |
| `isActive` | Boolean | ✅ | Danh mục có hoạt động hay không |
| `createdAt` | Timestamp | ✅ | Ngày tạo |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật |
| `productCount` | Number | ✅ | Số lượng sản phẩm trong danh mục (cache) |

---

### 3️⃣ PRODUCTS COLLECTION

**Đường dẫn:** `/products/{productId}`

**Mục đích:** Lưu trữ thông tin sản phẩm (tên, giá, mô tả, hình ảnh, kho).

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `productId` | String | ✅ | ID sản phẩm duy nhất |
| `name` | String | ✅ | Tên sản phẩm |
| `description` | String | ✅ | Mô tả chi tiết sản phẩm |
| `shortDescription` | String | ✅ | Mô tả ngắn (cho danh sách) |
| `categoryId` | String (Reference) | ✅ | ID danh mục (tham chiếu đến Categories) |
| `price` | Number | ✅ | Giá bán (VND) |
| `originalPrice` | Number | ❌ | Giá gốc (trước giảm giá) |
| `discount` | Number | ❌ | Phần trăm giảm giá (0-100) |
| `stock` | Number | ✅ | Số lượng tồn kho |
| `sku` | String | ✅ | Mã SKU (Stock Keeping Unit) |
| `images` | Array<String> | ✅ | Danh sách URL hình ảnh sản phẩm |
| `thumbnail` | String | ✅ | Hình ảnh đại diện |
| `rating` | Number | ✅ | Đánh giá trung bình (0-5) |
| `reviewCount` | Number | ✅ | Số lượng bình luận/đánh giá |
| `specifications` | Map | ❌ | Thông số kỹ thuật (thay đổi theo sản phẩm) |
| `tags` | Array<String> | ❌ | Thẻ tìm kiếm (hot, new, trending) |
| `isActive` | Boolean | ✅ | Sản phẩm có bán hay không |
| `isFeatured` | Boolean | ✅ | Sản phẩm nổi bật |
| `createdAt` | Timestamp | ✅ | Ngày thêm sản phẩm |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật lần cuối |
| `seller` | String (Reference) | ❌ | ID nhân viên/admin bán hàng |

**Ví dụ `specifications`:**
```
"specifications": {
  "brand": "Apple",
  "color": "Space Gray",
  "storage": "256GB",
  "ram": "8GB",
  "screen": "6.1 inches",
  "processor": "A16 Bionic"
}
```

---

### 4️⃣ CARTS COLLECTION

**Đường dẫn:** `/carts/{userId}` (Document ID = userId)

**Mục đích:** Lưu trữ giỏ hàng của từng người dùng. Mỗi user có một document cart chính, chứa subcollection `items`.

#### Carts Document Fields:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `userId` | String | ✅ | ID người dùng |
| `totalItems` | Number | ✅ | Tổng số sản phẩm trong giỏ |
| `totalPrice` | Number | ✅ | Tổng giá (VND) - cache để hiệu năng |
| `updatedAt` | Timestamp | ✅ | Lần cập nhật cuối |
| `isActive` | Boolean | ✅ | Giỏ hàng còn hoạt động |

#### Subcollection: `items` (Đường dẫn: `/carts/{userId}/items/{itemId}`)

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `itemId` | String | ✅ | ID item trong giỏ (tự động gen) |
| `productId` | String (Reference) | ✅ | ID sản phẩm (tham chiếu Products) |
| `productName` | String | ✅ | Tên sản phẩm (cache) |
| `productImage` | String | ✅ | Hình ảnh sản phẩm (cache) |
| `price` | Number | ✅ | Giá tại thời điểm thêm vào giỏ |
| `quantity` | Number | ✅ | Số lượng sản phẩm |
| `subtotal` | Number | ✅ | Tổng tiền item (price * quantity) |
| `addedAt` | Timestamp | ✅ | Ngày thêm vào giỏ |

---

### 5️⃣ ORDERS COLLECTION

**Đường dẫn:** `/orders/{orderId}`

**Mục đích:** Lưu trữ thông tin đơn hàng, trạng thái, thanh toán, địa chỉ giao hàng.

#### Orders Document Fields:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `orderId` | String | ✅ | ID đơn hàng duy nhất (vd: ORD-20260512-001) |
| `userId` | String (Reference) | ✅ | ID người đặt hàng (tham chiếu Users) |
| `userName` | String | ✅ | Tên người đặt (cache) |
| `userEmail` | String | ✅ | Email người đặt (cache) |
| `userPhone` | String | ✅ | SĐT người đặt (cache) |
| `shippingAddress` | Map | ✅ | Địa chỉ giao hàng |
| `shippingAddress.street` | String | ✅ | Đường phố |
| `shippingAddress.district` | String | ✅ | Quận/Huyện |
| `shippingAddress.city` | String | ✅ | Thành phố |
| `shippingAddress.postalCode` | String | ❌ | Mã bưu điện |
| `orderStatus` | String (Enum) | ✅ | Trạng thái đơn ("pending", "confirmed", "shipped", "delivered", "cancelled") |
| `paymentStatus` | String (Enum) | ✅ | Trạng thái thanh toán ("unpaid", "processing", "paid", "failed") |
| `paymentMethod` | String | ✅ | Phương thức thanh toán (vd: "credit_card", "bank_transfer", "cash") |
| `totalItems` | Number | ✅ | Tổng số sản phẩm |
| `subtotal` | Number | ✅ | Tổng giá sản phẩm (chưa tính shipping) |
| `shippingFee` | Number | ✅ | Phí vận chuyển |
| `taxFee` | Number | ❌ | Phí thuế |
| `discount` | Number | ❌ | Tiền giảm giá (coupon/promo) |
| `totalAmount` | Number | ✅ | Tổng tiền thanh toán |
| `notes` | String | ❌ | Ghi chú đơn hàng (nhu cầu đặc biệt, v.v.) |
| `trackingNumber` | String | ❌ | Mã vận chuyển |
| `createdAt` | Timestamp | ✅ | Ngày tạo đơn |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật lần cuối |
| `confirmedAt` | Timestamp | ❌ | Ngày xác nhận đơn |
| `shippedAt` | Timestamp | ❌ | Ngày giao hàng |
| `deliveredAt` | Timestamp | ❌ | Ngày giao thành công |

#### Subcollection: `items` (Đường dẫn: `/orders/{orderId}/items/{itemId}`)

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `itemId` | String | ✅ | ID item trong đơn |
| `productId` | String (Reference) | ✅ | ID sản phẩm |
| `productName` | String | ✅ | Tên sản phẩm (snapshot) |
| `productImage` | String | ✅ | Hình ảnh sản phẩm (snapshot) |
| `price` | Number | ✅ | Giá tại thời điểm mua |
| `quantity` | Number | ✅ | Số lượng |
| `subtotal` | Number | ✅ | Tổng tiền (price * quantity) |

---

### 6️⃣ NOTIFICATIONS COLLECTION

**Đường dẫn:** `/notifications/{notificationId}`

**Mục đích:** Lưu trữ thông báo gửi cho người dùng (cập nhật đơn hàng, khuyến mãi, v.v.).

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `notificationId` | String | ✅ | ID thông báo duy nhất |
| `userId` | String (Reference) | ✅ | ID người nhận thông báo |
| `title` | String | ✅ | Tiêu đề thông báo |
| `body` | String | ✅ | Nội dung thông báo |
| `type` | String (Enum) | ✅ | Loại thông báo ("order_update", "promotional", "chat_message", "general") |
| `relatedOrderId` | String (Reference) | ❌ | ID đơn hàng liên quan (nếu có) |
| `relatedProductId` | String (Reference) | ❌ | ID sản phẩm liên quan (nếu có) |
| `relatedChatId` | String (Reference) | ❌ | ID chat liên quan (nếu có) |
| `imageUrl` | String | ❌ | Hình ảnh thông báo |
| `actionUrl` | String | ❌ | URL để mở khi click thông báo |
| `isRead` | Boolean | ✅ | Thông báo đã đọc hay chưa |
| `readAt` | Timestamp | ❌ | Thời điểm đọc |
| `createdAt` | Timestamp | ✅ | Thời điểm tạo thông báo |
| `expiresAt` | Timestamp | ❌ | Thời hạn hiển thị thông báo |

---

### 7️⃣ STORES COLLECTION

**Đường dẫn:** `/stores/{storeId}`

**Mục đích:** Lưu trữ thông tin chi nhánh cửa hàng (tọa độ GPS, địa chỉ, giờ mở cửa).

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `storeId` | String | ✅ | ID cửa hàng duy nhất |
| `name` | String | ✅ | Tên cửa hàng |
| `address` | String | ✅ | Địa chỉ đầy đủ |
| `city` | String | ✅ | Thành phố |
| `district` | String | ✅ | Quận/Huyện |
| `phone` | String | ✅ | Số điện thoại cửa hàng |
| `email` | String | ❌ | Email cửa hàng |
| `location` | GeoPoint | ✅ | Tọa độ GPS (latitude, longitude) |
| `operatingHours` | Map | ✅ | Giờ mở cửa |
| `operatingHours.monday` | Map | ✅ | Thứ 2 |
| `operatingHours.monday.open` | String | ✅ | Giờ mở (vd: "08:00") |
| `operatingHours.monday.close` | String | ✅ | Giờ đóng (vd: "21:00") |
| `operatingHours.tuesday` | Map | ✅ | Thứ 3 |
| `operatingHours.wednesday` | Map | ✅ | Thứ 4 |
| `operatingHours.thursday` | Map | ✅ | Thứ 5 |
| `operatingHours.friday` | Map | ✅ | Thứ 6 |
| `operatingHours.saturday` | Map | ✅ | Thứ 7 |
| `operatingHours.sunday` | Map | ✅ | Chủ nhật |
| `imageUrl` | String | ❌ | Hình ảnh cửa hàng |
| `manager` | String | ❌ | Tên người quản lý |
| `managerPhone` | String | ❌ | SĐT người quản lý |
| `description` | String | ❌ | Mô tả cửa hàng |
| `isOpen` | Boolean | ✅ | Cửa hàng có đang mở không |
| `createdAt` | Timestamp | ✅ | Ngày tạo |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật |

---

### 8️⃣ CHATS COLLECTION

**Đường dẫn:** `/chats/{chatId}`

**Mục đích:** Lưu trữ phòng chat giữa khách hàng và nhân viên support.

#### Chats Document Fields:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `chatId` | String | ✅ | ID phòng chat duy nhất |
| `customerId` | String (Reference) | ✅ | ID khách hàng |
| `customerName` | String | ✅ | Tên khách hàng (cache) |
| `supportStaffId` | String (Reference) | ✅ | ID nhân viên support |
| `supportStaffName` | String | ✅ | Tên nhân viên support (cache) |
| `subject` | String | ✅ | Tiêu đề cuộc trò chuyện |
| `relatedOrderId` | String (Reference) | ❌ | ID đơn hàng liên quan (nếu có) |
| `status` | String (Enum) | ✅ | Trạng thái chat ("active", "resolved", "closed") |
| `lastMessage` | String | ❌ | Tin nhắn cuối cùng (cache) |
| `lastMessageTime` | Timestamp | ✅ | Thời gian tin nhắn cuối cùng |
| `unreadCount` | Number | ✅ | Số tin nhắn chưa đọc |
| `createdAt` | Timestamp | ✅ | Ngày tạo phòng chat |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật lần cuối |
| `closedAt` | Timestamp | ❌ | Ngày đóng chat |

#### Subcollection: `messages` (Đường dẫn: `/chats/{chatId}/messages/{messageId}`)

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `messageId` | String | ✅ | ID tin nhắn duy nhất |
| `senderId` | String (Reference) | ✅ | ID người gửi (customer hoặc support staff) |
| `senderName` | String | ✅ | Tên người gửi (cache) |
| `text` | String | ✅ | Nội dung tin nhắn |
| `attachments` | Array<Map> | ❌ | Danh sách file đính kèm |
| `attachments[].fileUrl` | String | ✅ | URL file |
| `attachments[].fileName` | String | ✅ | Tên file |
| `attachments[].fileType` | String | ✅ | Loại file (image, document, v.v.) |
| `isRead` | Boolean | ✅ | Tin nhắn đã đọc hay chưa |
| `readAt` | Timestamp | ❌ | Thời điểm đọc |
| `createdAt` | Timestamp | ✅ | Ngày gửi tin nhắn |

---

### 9️⃣ REVIEWS COLLECTION (Tùy chọn)

**Đường dẫn:** `/reviews/{reviewId}`

**Mục đích:** Lưu trữ đánh giá & bình luận sản phẩm từ khách hàng.

#### Fields Schema:

| Field | Kiểu Dữ Liệu | Bắt buộc | Mô tả |
|-------|---------------|---------|-------|
| `reviewId` | String | ✅ | ID đánh giá duy nhất |
| `productId` | String (Reference) | ✅ | ID sản phẩm được đánh giá |
| `userId` | String (Reference) | ✅ | ID người đánh giá |
| `userName` | String | ✅ | Tên người đánh giá (cache) |
| `userProfilePicture` | String | ❌ | Ảnh đại diện (cache) |
| `orderId` | String (Reference) | ✅ | ID đơn hàng mua sản phẩm này |
| `rating` | Number (1-5) | ✅ | Điểm đánh giá |
| `title` | String | ✅ | Tiêu đề đánh giá |
| `comment` | String | ❌ | Bình luận chi tiết |
| `images` | Array<String> | ❌ | Hình ảnh từ người dùng |
| `likes` | Number | ✅ | Số lượt like |
| `isVerified` | Boolean | ✅ | Đánh giá từ người mua xác thực |
| `createdAt` | Timestamp | ✅ | Ngày đánh giá |
| `updatedAt` | Timestamp | ✅ | Ngày cập nhật |

---

## 📦 SAMPLE DATA (JSON)

### Sample 1: USERS Collection

```json
{
  "uid": "user_12345",
  "email": "customer@example.com",
  "fullName": "Nguyễn Văn A",
  "phoneNumber": "0901234567",
  "profilePictureUrl": "https://storage.googleapis.com/shopzone-app/users/user_12345.jpg",
  "role": "customer",
  "addresses": [
    {
      "addressId": "addr_001",
      "label": "Nhà",
      "street": "123 Đường Lê Lợi",
      "district": "Quận 1",
      "city": "TP. Hồ Chí Minh",
      "postalCode": "700000",
      "isDefault": true
    },
    {
      "addressId": "addr_002",
      "label": "Văn phòng",
      "street": "456 Đường Nguyễn Huệ",
      "district": "Quận 3",
      "city": "TP. Hồ Chí Minh",
      "postalCode": "700001",
      "isDefault": false
    }
  ],
  "createdAt": { "_type": "timestamp", "value": "2026-01-15T08:30:00Z" },
  "updatedAt": { "_type": "timestamp", "value": "2026-05-10T14:20:00Z" },
  "isActive": true,
  "preferredLanguage": "vi",
  "notificationPreferences": {
    "emailNotifications": true,
    "pushNotifications": true
  },
  "lastLogin": { "_type": "timestamp", "value": "2026-05-12T10:15:00Z" }
}
```

---

### Sample 2: PRODUCTS Collection

```json
{
  "productId": "prod_iphone15",
  "name": "iPhone 15 Pro Max",
  "description": "Điện thoại cao cấp nhất của Apple với chip A17 Pro, camera 48MP, màn hình Super Retina XDR, hỗ trợ 5G, dung lượng pin lên tới 29 giờ",
  "shortDescription": "iPhone 15 Pro Max - Flagship Apple 2023",
  "categoryId": "cat_smartphones",
  "price": 28990000,
  "originalPrice": 32990000,
  "discount": 12,
  "stock": 45,
  "sku": "IPHONE15PM256GB",
  "images": [
    "https://storage.googleapis.com/shopzone-app/products/iphone15_1.jpg",
    "https://storage.googleapis.com/shopzone-app/products/iphone15_2.jpg",
    "https://storage.googleapis.com/shopzone-app/products/iphone15_3.jpg"
  ],
  "thumbnail": "https://storage.googleapis.com/shopzone-app/products/iphone15_thumb.jpg",
  "rating": 4.8,
  "reviewCount": 234,
  "specifications": {
    "brand": "Apple",
    "model": "iPhone 15 Pro Max",
    "color": "Space Black",
    "storage": "256GB",
    "ram": "8GB",
    "screenSize": "6.7 inches",
    "resolution": "2796 × 1290",
    "processor": "Apple A17 Pro",
    "camera": "Main 48MP, Ultra-wide 12MP, Telephoto 12MP",
    "frontCamera": "12MP",
    "battery": "4685 mAh",
    "os": "iOS 17"
  },
  "tags": ["hot", "trending", "new", "premium"],
  "isActive": true,
  "isFeatured": true,
  "createdAt": { "_type": "timestamp", "value": "2026-03-01T09:00:00Z" },
  "updatedAt": { "_type": "timestamp", "value": "2026-05-10T16:30:00Z" },
  "seller": "admin_001"
}
```

---

### Sample 3: CARTS Collection

```json
// Document: /carts/user_12345
{
  "userId": "user_12345",
  "totalItems": 3,
  "totalPrice": 31980000,
  "updatedAt": { "_type": "timestamp", "value": "2026-05-12T09:45:00Z" },
  "isActive": true
}

// Subcollection items: /carts/user_12345/items/item_001
{
  "itemId": "item_001",
  "productId": "prod_iphone15",
  "productName": "iPhone 15 Pro Max",
  "productImage": "https://storage.googleapis.com/shopzone-app/products/iphone15_thumb.jpg",
  "price": 28990000,
  "quantity": 1,
  "subtotal": 28990000,
  "addedAt": { "_type": "timestamp", "value": "2026-05-12T08:20:00Z" }
}

// Subcollection items: /carts/user_12345/items/item_002
{
  "itemId": "item_002",
  "productId": "prod_airpods",
  "productName": "AirPods Pro (2nd Gen)",
  "productImage": "https://storage.googleapis.com/shopzone-app/products/airpods_thumb.jpg",
  "price": 2990000,
  "quantity": 1,
  "subtotal": 2990000,
  "addedAt": { "_type": "timestamp", "value": "2026-05-12T09:10:00Z" }
}
```

---

### Sample 4: ORDERS Collection

```json
// Document: /orders/ORD-20260512-001
{
  "orderId": "ORD-20260512-001",
  "userId": "user_12345",
  "userName": "Nguyễn Văn A",
  "userEmail": "customer@example.com",
  "userPhone": "0901234567",
  "shippingAddress": {
    "street": "123 Đường Lê Lợi",
    "district": "Quận 1",
    "city": "TP. Hồ Chí Minh",
    "postalCode": "700000"
  },
  "orderStatus": "shipped",
  "paymentStatus": "paid",
  "paymentMethod": "credit_card",
  "totalItems": 2,
  "subtotal": 31980000,
  "shippingFee": 50000,
  "taxFee": 3198000,
  "discount": 0,
  "totalAmount": 35228000,
  "notes": "Giao hàng vào giờ hành chính",
  "trackingNumber": "VN123456789",
  "createdAt": { "_type": "timestamp", "value": "2026-05-10T14:30:00Z" },
  "updatedAt": { "_type": "timestamp", "value": "2026-05-12T10:00:00Z" },
  "confirmedAt": { "_type": "timestamp", "value": "2026-05-10T16:15:00Z" },
  "shippedAt": { "_type": "timestamp", "value": "2026-05-11T08:00:00Z" }
}

// Subcollection items: /orders/ORD-20260512-001/items/item_001
{
  "itemId": "item_001",
  "productId": "prod_iphone15",
  "productName": "iPhone 15 Pro Max",
  "productImage": "https://storage.googleapis.com/shopzone-app/products/iphone15_thumb.jpg",
  "price": 28990000,
  "quantity": 1,
  "subtotal": 28990000
}
```

---

### Sample 5: NOTIFICATIONS Collection

```json
{
  "notificationId": "notif_001",
  "userId": "user_12345",
  "title": "Đơn hàng của bạn đã được giao",
  "body": "Đơn hàng ORD-20260512-001 đã được giao thành công. Vui lòng kiểm tra hàng và để lại đánh giá.",
  "type": "order_update",
  "relatedOrderId": "ORD-20260512-001",
  "relatedProductId": null,
  "relatedChatId": null,
  "imageUrl": "https://storage.googleapis.com/shopzone-app/notifications/delivered.png",
  "actionUrl": "/orders/ORD-20260512-001",
  "isRead": false,
  "createdAt": { "_type": "timestamp", "value": "2026-05-12T10:30:00Z" }
}
```

---

### Sample 6: STORES Collection

```json
{
  "storeId": "store_hcm_001",
  "name": "ShopZone Flagship Store - TP. Hồ Chí Minh",
  "address": "123 Đường Nguyễn Huệ, Quận 1",
  "city": "TP. Hồ Chí Minh",
  "district": "Quận 1",
  "phone": "0283839999",
  "email": "hcm.store@shopzone.vn",
  "location": {
    "_type": "geopoint",
    "latitude": 10.7769,
    "longitude": 106.7009
  },
  "operatingHours": {
    "monday": { "open": "08:00", "close": "21:00" },
    "tuesday": { "open": "08:00", "close": "21:00" },
    "wednesday": { "open": "08:00", "close": "21:00" },
    "thursday": { "open": "08:00", "close": "21:00" },
    "friday": { "open": "08:00", "close": "21:00" },
    "saturday": { "open": "09:00", "close": "22:00" },
    "sunday": { "open": "09:00", "close": "21:00" }
  },
  "imageUrl": "https://storage.googleapis.com/shopzone-app/stores/hcm_001.jpg",
  "manager": "Phạm Thị B",
  "managerPhone": "0931234567",
  "description": "Cửa hàng flagship của ShopZone tại TP. Hồ Chí Minh với đầy đủ các sản phẩm và dịch vụ hỗ trợ khách hàng",
  "isOpen": true,
  "createdAt": { "_type": "timestamp", "value": "2025-06-01T10:00:00Z" },
  "updatedAt": { "_type": "timestamp", "value": "2026-05-01T14:00:00Z" }
}
```

---

### Sample 7: CHATS Collection

```json
// Document: /chats/chat_001
{
  "chatId": "chat_001",
  "customerId": "user_12345",
  "customerName": "Nguyễn Văn A",
  "supportStaffId": "admin_support_002",
  "supportStaffName": "Trần Thị C",
  "subject": "Hỏi về bảo hành iPhone 15",
  "relatedOrderId": "ORD-20260512-001",
  "status": "active",
  "lastMessage": "Cảm ơn bạn, mình sẽ liên hệ bạn trong 24h",
  "lastMessageTime": { "_type": "timestamp", "value": "2026-05-12T11:15:00Z" },
  "unreadCount": 0,
  "createdAt": { "_type": "timestamp", "value": "2026-05-12T10:45:00Z" },
  "updatedAt": { "_type": "timestamp", "value": "2026-05-12T11:15:00Z" }
}

// Subcollection messages: /chats/chat_001/messages/msg_001
{
  "messageId": "msg_001",
  "senderId": "user_12345",
  "senderName": "Nguyễn Văn A",
  "text": "Xin chào, tôi muốn hỏi về chính sách bảo hành cho iPhone 15",
  "attachments": [],
  "isRead": true,
  "readAt": { "_type": "timestamp", "value": "2026-05-12T10:46:00Z" },
  "createdAt": { "_type": "timestamp", "value": "2026-05-12T10:45:00Z" }
}

// Subcollection messages: /chats/chat_001/messages/msg_002
{
  "messageId": "msg_002",
  "senderId": "admin_support_002",
  "senderName": "Trần Thị C",
  "text": "Xin chào! ShopZone cung cấp bảo hành 24 tháng cho tất cả các sản phẩm điện thoại. Bảo hành này bao gồm...",
  "attachments": [
    {
      "fileUrl": "https://storage.googleapis.com/shopzone-app/docs/warranty_policy.pdf",
      "fileName": "warranty_policy.pdf",
      "fileType": "document"
    }
  ],
  "isRead": false,
  "createdAt": { "_type": "timestamp", "value": "2026-05-12T11:15:00Z" }
}
```

---

## 🔍 QUERYING LOGIC & BEST PRACTICES

### 1️⃣ Lấy danh sách sản phẩm trong giỏ hàng của một user

**Yêu cầu:** Lấy chi tiết tất cả sản phẩm trong giỏ hàng của user (kèm tên, giá, số lượng, hình ảnh).

**Cấu trúc dữ liệu được sử dụng:**
- `/carts/{userId}` (document chính)
- `/carts/{userId}/items/{itemId}` (subcollection)

**Dart Query (Flutter):**

```dart
import 'package:cloud_firestore/cloud_firestore.dart';

Future<List<CartItem>> getCartItems(String userId) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    // Lấy tất cả items trong subcollection
    QuerySnapshot itemsSnapshot = await db
        .collection('carts')
        .doc(userId)
        .collection('items')
        .orderBy('addedAt', descending: true)
        .get();
    
    // Chuyển đổi sang danh sách CartItem
    List<CartItem> items = itemsSnapshot.docs
        .map((doc) => CartItem.fromFirestore(doc))
        .toList();
    
    return items;
  } catch (e) {
    print('Error fetching cart items: $e');
    return [];
  }
}

// Model CartItem
class CartItem {
  final String itemId;
  final String productId;
  final String productName;
  final String productImage;
  final int price;
  final int quantity;
  final int subtotal;
  final DateTime addedAt;

  CartItem({
    required this.itemId,
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.quantity,
    required this.subtotal,
    required this.addedAt,
  });

  factory CartItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CartItem(
      itemId: doc.id,
      productId: data['productId'] ?? '',
      productName: data['productName'] ?? '',
      productImage: data['productImage'] ?? '',
      price: data['price'] ?? 0,
      quantity: data['quantity'] ?? 1,
      subtotal: data['subtotal'] ?? 0,
      addedAt: (data['addedAt'] as Timestamp).toDate(),
    );
  }
}
```

**Firestore Query (Raw):**
```
db.collection("carts")
  .doc("user_12345")
  .collection("items")
  .orderBy("addedAt", descending: true)
  .get()
```

**Cost Analysis:**
- **Read Operations:** 1 read (subcollection query)
- **Optimization:** Dữ liệu sản phẩm được cache trong items, không cần join thêm

---

### 2️⃣ Lấy lịch sử tin nhắn của một phòng chat

**Yêu cầu:** Lấy danh sách tin nhắn của một chat room, pagination support.

**Cấu trúc dữ liệu được sử dụng:**
- `/chats/{chatId}` (document chính)
- `/chats/{chatId}/messages/{messageId}` (subcollection)

**Dart Query (Flutter):**

```dart
Future<List<Message>> getChatMessages(String chatId, {int limit = 20}) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot messagesSnapshot = await db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    
    List<Message> messages = messagesSnapshot.docs
        .map((doc) => Message.fromFirestore(doc))
        .toList()
        .reversed
        .toList(); // Đảo ngược để tin nhắn cũ nhất ở trên
    
    return messages;
  } catch (e) {
    print('Error fetching messages: $e');
    return [];
  }
}

// Pagination - Load thêm tin nhắn cũ hơn
Future<List<Message>> getMoreChatMessages(
  String chatId,
  DateTime beforeDate,
  {int limit = 20}
) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot messagesSnapshot = await db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('createdAt', isLessThan: beforeDate)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    
    List<Message> messages = messagesSnapshot.docs
        .map((doc) => Message.fromFirestore(doc))
        .toList()
        .reversed
        .toList();
    
    return messages;
  } catch (e) {
    print('Error fetching more messages: $e');
    return [];
  }
}

// Real-time listener cho tin nhắn mới
StreamSubscription<QuerySnapshot> subscribeToMessages(String chatId) {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  return db
      .collection('chats')
      .doc(chatId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(1)
      .snapshots()
      .listen((snapshot) {
    for (var doc in snapshot.docs) {
      Message newMessage = Message.fromFirestore(doc);
      // Update UI với tin nhắn mới
      print('New message: ${newMessage.text}');
    }
  });
}

// Model Message
class Message {
  final String messageId;
  final String senderId;
  final String senderName;
  final String text;
  final List<Attachment>? attachments;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  Message({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.attachments,
    required this.isRead,
    this.readAt,
    required this.createdAt,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Message(
      messageId: doc.id,
      senderId: data['senderId'] ?? '',
      senderName: data['senderName'] ?? '',
      text: data['text'] ?? '',
      attachments: (data['attachments'] as List<dynamic>?)
          ?.map((a) => Attachment.fromMap(a as Map<String, dynamic>))
          .toList(),
      isRead: data['isRead'] ?? false,
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }
}

class Attachment {
  final String fileUrl;
  final String fileName;
  final String fileType;

  Attachment({
    required this.fileUrl,
    required this.fileName,
    required this.fileType,
  });

  factory Attachment.fromMap(Map<String, dynamic> map) {
    return Attachment(
      fileUrl: map['fileUrl'] ?? '',
      fileName: map['fileName'] ?? '',
      fileType: map['fileType'] ?? '',
    );
  }
}
```

**Firestore Query (Raw):**
```
// Initial load
db.collection("chats")
  .doc("chat_001")
  .collection("messages")
  .orderBy("createdAt", descending: true)
  .limit(20)
  .get()

// Pagination
db.collection("chats")
  .doc("chat_001")
  .collection("messages")
  .where("createdAt", "<", before_date)
  .orderBy("createdAt", descending: true)
  .limit(20)
  .get()
```

**Cost Analysis:**
- **Read Operations:** 1 read per query
- **Real-time:** Listener counts as 1 read per snapshot change
- **Optimization:** Subcollection reduces document size, pagination limits reads

---

### 3️⃣ Lấy danh sách đơn hàng của một user với trạng thái cụ thể

**Yêu cầu:** Lấy tất cả đơn hàng của user có trạng thái "pending" hoặc "shipped".

**Cấu trúc dữ liệu được sử dụng:**
- `/orders/{orderId}` (root collection)

**Dart Query (Flutter):**

```dart
Future<List<Order>> getUserOrdersByStatus(
  String userId,
  List<String> statuses, // e.g., ["pending", "shipped"]
) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot ordersSnapshot = await db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .where('orderStatus', whereIn: statuses)
        .orderBy('createdAt', descending: true)
        .get();
    
    List<Order> orders = ordersSnapshot.docs
        .map((doc) => Order.fromFirestore(doc))
        .toList();
    
    return orders;
  } catch (e) {
    print('Error fetching orders: $e');
    return [];
  }
}

// Lấy đơn hàng trong 7 ngày gần đây
Future<List<Order>> getRecentOrders(String userId, {int days = 7}) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    DateTime sevenDaysAgo = DateTime.now().subtract(Duration(days: days));
    
    QuerySnapshot ordersSnapshot = await db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .where('createdAt', isGreaterThanOrEqualTo: sevenDaysAgo)
        .orderBy('createdAt', descending: true)
        .get();
    
    List<Order> orders = ordersSnapshot.docs
        .map((doc) => Order.fromFirestore(doc))
        .toList();
    
    return orders;
  } catch (e) {
    print('Error fetching recent orders: $e');
    return [];
  }
}

// Model Order
class Order {
  final String orderId;
  final String userId;
  final String orderStatus; // pending, confirmed, shipped, delivered, cancelled
  final String paymentStatus; // unpaid, processing, paid, failed
  final int totalAmount;
  final DateTime createdAt;
  final DateTime updatedAt;

  Order({
    required this.orderId,
    required this.userId,
    required this.orderStatus,
    required this.paymentStatus,
    required this.totalAmount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Order(
      orderId: doc.id,
      userId: data['userId'] ?? '',
      orderStatus: data['orderStatus'] ?? 'pending',
      paymentStatus: data['paymentStatus'] ?? 'unpaid',
      totalAmount: data['totalAmount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
}
```

**Firestore Query (Raw):**
```
// By status
db.collection("orders")
  .where("userId", "==", "user_12345")
  .where("orderStatus", "in", ["pending", "shipped"])
  .orderBy("createdAt", descending: true)
  .get()

// Recent orders
db.collection("orders")
  .where("userId", "==", "user_12345")
  .where("createdAt", ">=", 7_days_ago)
  .orderBy("createdAt", descending: true)
  .get()
```

**Cost Analysis:**
- **Read Operations:** 1 read per query
- **Indexing Required:** Create composite index on (userId, orderStatus, createdAt)

---

### 4️⃣ Tìm kiếm sản phẩm theo danh mục

**Yêu cầu:** Lấy danh sách sản phẩm trong một danh mục cụ thể, có hỗ trợ lọc giá.

**Cấu trúc dữ liệu được sử dụng:**
- `/products/{productId}` (root collection)
- `/categories/{categoryId}` (root collection - reference)

**Dart Query (Flutter):**

```dart
Future<List<Product>> getProductsByCategory(
  String categoryId, {
  int minPrice = 0,
  int maxPrice = 999999999,
  int limit = 20,
}) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot productsSnapshot = await db
        .collection('products')
        .where('categoryId', isEqualTo: categoryId)
        .where('isActive', isEqualTo: true)
        .where('price', isGreaterThanOrEqualTo: minPrice)
        .where('price', isLessThanOrEqualTo: maxPrice)
        .orderBy('price') // Hoặc orderBy('isFeatured', descending: true)
        .limit(limit)
        .get();
    
    List<Product> products = productsSnapshot.docs
        .map((doc) => Product.fromFirestore(doc))
        .toList();
    
    return products;
  } catch (e) {
    print('Error fetching products: $e');
    return [];
  }
}

// Lấy sản phẩm nổi bật trong danh mục
Future<List<Product>> getFeaturedProducts(String categoryId) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot productsSnapshot = await db
        .collection('products')
        .where('categoryId', isEqualTo: categoryId)
        .where('isFeatured', isEqualTo: true)
        .where('isActive', isEqualTo: true)
        .orderBy('rating', descending: true)
        .limit(10)
        .get();
    
    List<Product> products = productsSnapshot.docs
        .map((doc) => Product.fromFirestore(doc))
        .toList();
    
    return products;
  } catch (e) {
    print('Error fetching featured products: $e');
    return [];
  }
}

// Model Product
class Product {
  final String productId;
  final String name;
  final String categoryId;
  final int price;
  final int originalPrice;
  final int discount;
  final int stock;
  final String thumbnail;
  final double rating;
  final bool isFeatured;

  Product({
    required this.productId,
    required this.name,
    required this.categoryId,
    required this.price,
    required this.originalPrice,
    required this.discount,
    required this.stock,
    required this.thumbnail,
    required this.rating,
    required this.isFeatured,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      productId: doc.id,
      name: data['name'] ?? '',
      categoryId: data['categoryId'] ?? '',
      price: data['price'] ?? 0,
      originalPrice: data['originalPrice'] ?? 0,
      discount: data['discount'] ?? 0,
      stock: data['stock'] ?? 0,
      thumbnail: data['thumbnail'] ?? '',
      rating: (data['rating'] ?? 0).toDouble(),
      isFeatured: data['isFeatured'] ?? false,
    );
  }
}
```

**Firestore Query (Raw):**
```
// By category with price filter
db.collection("products")
  .where("categoryId", "==", "cat_smartphones")
  .where("isActive", "==", true)
  .where("price", ">=", 10000000)
  .where("price", "<=", 30000000)
  .orderBy("price")
  .limit(20)
  .get()

// Featured products
db.collection("products")
  .where("categoryId", "==", "cat_smartphones")
  .where("isFeatured", "==", true)
  .where("isActive", "==", true)
  .orderBy("rating", descending: true)
  .limit(10)
  .get()
```

**Cost Analysis:**
- **Read Operations:** 1 read per query
- **Indexing Required:** 
  - Composite index on (categoryId, isActive, price, price)
  - Composite index on (categoryId, isFeatured, isActive, rating)

---

### 5️⃣ Cập nhật trạng thái đơn hàng và gửi thông báo

**Yêu cầu:** Khi trạng thái đơn hàng thay đổi, cập nhật order document và tạo notification.

**Cấu trúc dữ liệu được sử dụng:**
- `/orders/{orderId}` (update)
- `/notifications/{notificationId}` (create)

**Dart Query (Flutter):**

```dart
Future<void> updateOrderStatusAndNotify(
  String orderId,
  String newStatus,
  String newPaymentStatus,
) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    // Lấy thông tin order hiện tại
    DocumentSnapshot orderDoc = await db
        .collection('orders')
        .doc(orderId)
        .get();
    
    final data = orderDoc.data() as Map<String, dynamic>;
    String userId = data['userId'];
    String userName = data['userName'];
    
    // Update order status
    await db.collection('orders').doc(orderId).update({
      'orderStatus': newStatus,
      'paymentStatus': newPaymentStatus,
      'updatedAt': FieldValue.serverTimestamp(),
      if (newStatus == 'shipped') 'shippedAt': FieldValue.serverTimestamp(),
      if (newStatus == 'delivered') 'deliveredAt': FieldValue.serverTimestamp(),
    });
    
    // Tạo notification cho user
    String notificationId = db.collection('notifications').doc().id;
    
    String title = '';
    String body = '';
    
    switch (newStatus) {
      case 'confirmed':
        title = 'Đơn hàng được xác nhận';
        body = 'Đơn hàng $orderId của bạn đã được xác nhận. Chúng tôi sẽ giao hàng sớm.';
        break;
      case 'shipped':
        title = 'Đơn hàng đang được giao';
        body = 'Đơn hàng $orderId của bạn đang trên đường giao đến bạn.';
        break;
      case 'delivered':
        title = 'Đơn hàng đã giao thành công';
        body = 'Đơn hàng $orderId của bạn đã giao thành công. Vui lòng kiểm tra hàng.';
        break;
      case 'cancelled':
        title = 'Đơn hàng bị hủy';
        body = 'Đơn hàng $orderId của bạn đã bị hủy.';
        break;
    }
    
    await db.collection('notifications').doc(notificationId).set({
      'notificationId': notificationId,
      'userId': userId,
      'title': title,
      'body': body,
      'type': 'order_update',
      'relatedOrderId': orderId,
      'imageUrl': 'https://storage.googleapis.com/shopzone-app/notifications/$newStatus.png',
      'actionUrl': '/orders/$orderId',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    print('Order updated and notification sent successfully');
  } catch (e) {
    print('Error updating order status: $e');
    rethrow;
  }
}

// Add item quantity hoặc remove item từ cart
Future<void> updateCartItem(
  String userId,
  String itemId,
  int newQuantity,
) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    if (newQuantity <= 0) {
      // Xóa item nếu số lượng <= 0
      await db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .doc(itemId)
          .delete();
    } else {
      // Update quantity
      DocumentSnapshot itemDoc = await db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .doc(itemId)
          .get();
      
      final itemData = itemDoc.data() as Map<String, dynamic>;
      int price = itemData['price'];
      
      await db
          .collection('carts')
          .doc(userId)
          .collection('items')
          .doc(itemId)
          .update({
        'quantity': newQuantity,
        'subtotal': price * newQuantity,
      });
    }
    
    // Update cart totals
    await updateCartTotals(userId);
  } catch (e) {
    print('Error updating cart item: $e');
    rethrow;
  }
}

Future<void> updateCartTotals(String userId) async {
  final FirebaseFirestore db = FirebaseFirestore.instance;
  
  try {
    QuerySnapshot itemsSnapshot = await db
        .collection('carts')
        .doc(userId)
        .collection('items')
        .get();
    
    int totalItems = itemsSnapshot.docs.length;
    int totalPrice = 0;
    
    for (var doc in itemsSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      totalPrice += (data['subtotal'] as int? ?? 0);
    }
    
    await db.collection('carts').doc(userId).update({
      'totalItems': totalItems,
      'totalPrice': totalPrice,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  } catch (e) {
    print('Error updating cart totals: $e');
    rethrow;
  }
}
```

**Firestore Operations (Raw):**
```
// 1. Update order
db.collection("orders").doc("ORD-20260512-001").update({
  "orderStatus": "shipped",
  "paymentStatus": "paid",
  "updatedAt": timestamp,
  "shippedAt": timestamp
})

// 2. Create notification
db.collection("notifications").add({
  "userId": "user_12345",
  "title": "Đơn hàng đang được giao",
  "body": "Đơn hàng ORD-20260512-001 của bạn đang trên đường giao",
  "type": "order_update",
  "relatedOrderId": "ORD-20260512-001",
  "isRead": false,
  "createdAt": timestamp
})
```

**Cost Analysis:**
- **Read Operations:** 1-2 reads (1 get order, 1 update)
- **Write Operations:** 2 writes (1 update order, 1 create notification)
- **Total Cost:** ~2-3 operations

---

## 🚀 OPTIMIZATIONS & COST CONSIDERATIONS

### 1. Document Size Optimization

**Problem:** Documents lớn → Read/Write cost cao

**Solution:**
```
✅ GOOD: Cache dữ liệu phổ biến trong document
❌ BAD: Lưu trữ dữ liệu quá lớn (images binary, video)

Ví dụ:
- Trong /carts/{userId}/items, cache productName, productImage
- KHÔNG lưu full product specifications
```

---

### 2. Denormalization Strategy

**Khi nào denormalize:**
- Dữ liệu được đọc thường xuyên cùng nhau
- Dữ liệu không thay đổi thường xuyên

**Ví dụ:**
```json
// ❌ COSTLY: Phải join 3 collections
Order {
  items: [{ productId }]
}
=> Phải query products collection để lấy tên, giá

// ✅ OPTIMIZED: Cache dữ liệu trong Order
Order {
  items: [{
    productId,
    productName,    // Cache
    productImage,   // Cache
    price           // Cache
  }]
}
```

---

### 3. Subcollection vs Root Collection

| Scenario | Nên dùng | Lý do |
|----------|----------|-------|
| Items có **số lượng lớn** (>1000) | Subcollection | Giảm kích thước parent document |
| Cần **query độc lập** trên items | Root Collection | Root collections indexed tốt hơn |
| Items **liên kết chặt** với parent | Subcollection | Logic rõ ràng, dễ xóa cascade |
| **Thường đọc cùng lúc** | Root Collection | Giảm queries |

**Áp dụng:**
- ✅ `/carts/{userId}/items` → Subcollection (items phụ thuộc cart)
- ✅ `/orders/{orderId}/items` → Subcollection (items phụ thuộc order)
- ✅ `/chats/{chatId}/messages` → Subcollection (messages phụ thuộc chat)
- ❌ `/products` → Root Collection (query độc lập)

---

### 4. Indexing Strategy

**Composite Indexes cần tạo:**

| Collection | Kiểu Index | Fields |
|-----------|-----------|--------|
| products | Composite | (categoryId, isActive, price) |
| products | Composite | (categoryId, isFeatured, rating) |
| orders | Composite | (userId, orderStatus, createdAt) |
| orders | Composite | (userId, paymentStatus, createdAt) |
| notifications | Composite | (userId, isRead, createdAt) |
| messages | Composite | (chatId, createdAt) |

**Firestore sẽ tự suggest khi bạn query lần đầu tiên.**

---

### 5. Read/Write Cost Optimization

```
1 Request = 1 Operation

✅ GOOD PRACTICES:
- Batch write operations (≤500 writes/batch)
- Limit query results
- Use pagination
- Cache dữ liệu ở client side
- Use Realtime listeners thay vì polling

❌ AVOID:
- Queries trên toàn collection (không .limit())
- Lấy toàn bộ document khi chỉ cần vài fields
- Reads trong loops (combine vào batch queries)
```

**Ước tính chi phí hàng tháng:**
- 100,000 reads: $0.60
- 100,000 writes: $3.00
- 100,000 deletes: $1.00

---

### 6. Security Rules (Firestore)

```firestore rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users chỉ có thể đọc/ghi document của chính mình
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }

    // Products công khai (read-only)
    match /products/{productId} {
      allow read: if true;
      allow write: if request.auth.token.admin == true;
    }

    // Carts: User chỉ có thể đọc cart của chính mình
    match /carts/{userId}/{documents=**} {
      allow read, write: if request.auth.uid == userId;
    }

    // Orders: User chỉ có thể đọc orders của chính mình
    match /orders/{orderId} {
      allow read: if request.auth.uid == resource.data.userId;
      allow write: if request.auth.token.admin == true;
      
      match /items/{itemId} {
        allow read: if request.auth.uid == get(/databases/$(database)/documents/orders/$(orderId)).data.userId;
      }
    }

    // Notifications: User chỉ có thể đọc notifications của chính mình
    match /notifications/{notificationId} {
      allow read, write: if request.auth.uid == resource.data.userId;
    }

    // Chats: Chỉ customer hoặc support staff có liên quan mới có thể đọc
    match /chats/{chatId} {
      allow read: if request.auth.uid == resource.data.customerId || 
                     request.auth.uid == resource.data.supportStaffId;
      allow write: if request.auth.token.admin == true;
      
      match /messages/{messageId} {
        allow read: if request.auth.uid == get(/databases/$(database)/documents/chats/$(chatId)).data.customerId ||
                       request.auth.uid == get(/databases/$(database)/documents/chats/$(chatId)).data.supportStaffId;
        allow create: if request.auth.uid == request.resource.data.senderId;
      }
    }

    // Stores công khai (read-only)
    match /stores/{storeId} {
      allow read: if true;
      allow write: if request.auth.token.admin == true;
    }

    // Reviews
    match /reviews/{reviewId} {
      allow read: if true;
      allow create: if request.auth.uid == request.resource.data.userId;
      allow update, delete: if request.auth.uid == resource.data.userId ||
                               request.auth.token.admin == true;
    }
  }
}
```

---

## 📊 Tóm tắt Cấu trúc

| Collection | Type | Mục đích | Thường Query | Indexes |
|-----------|------|---------|-------------|---------|
| users | Root | User profile | By uid | Primary |
| products | Root | Product info | By category, price | (category, isActive, price) |
| categories | Root | Categories | All, by name | Primary |
| carts | Root | Cart header | By userId | Primary |
| carts.items | Sub | Cart items | By userId | Auto |
| orders | Root | Orders | By userId, status | (userId, status, createdAt) |
| orders.items | Sub | Order items | By orderId | Auto |
| notifications | Root | Notifications | By userId, isRead | (userId, isRead, createdAt) |
| stores | Root | Store locations | Geospatial | Location |
| chats | Root | Chat rooms | By userId | Primary |
| chats.messages | Sub | Messages | By chatId, createdAt | Auto |
| reviews | Root | Product reviews | By productId | (productId, rating) |

---

## ✨ BEST PRACTICES TÓM TẮT

1. **Denormalize Dữ liệu Phổ biến** → Giảm queries
2. **Dùng Subcollections cho Dependent Data** → Giảm kích thước doc
3. **Tạo Composite Indexes** → Tối ưu query
4. **Limit Queries Results** → Giảm chi phí
5. **Cache ở Client-side** → Giảm reads
6. **Batch Operations** → Giảm write cost
7. **Security Rules Chặt Chẽ** → Bảo vệ dữ liệu
8. **Use Timestamps** → Tracking, sorting
9. **Tránh Arrays Lớn** → Tối ưu document size
10. **Monitor với Firebase Console** → Track costs

---

**Phiên bản:** 1.0  
**Cập nhật lần cuối:** May 12, 2026  
**Kiến trúc sư:** Firebase Expert Team - ShopZone Project
