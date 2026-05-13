# 🚀 Hướng Dẫn Cài Đặt & Khởi Động Project ShopZone

**Ngày cập nhật:** May 12, 2026  
**Project:** ShopZone E-Commerce App (Flutter)  
**Phiên bản Flutter:** 3.0+

---

## 📋 Mục Lục
1. [Yêu cầu hệ thống](#yêu-cầu-hệ-thống)
2. [VS Code Extensions](#vs-code-extensions)
3. [Cài đặt Flutter SDK](#cài-đặt-flutter-sdk)
4. [Clone & Setup Project](#clone--setup-project)
5. [Cài đặt Dependencies](#cài-đặt-dependencies)
6. [Khởi động Project](#khởi-động-project)
7. [Lệnh Hữu Ích](#lệnh-hữu-ích)
8. [Troubleshooting](#troubleshooting)

---

## ✅ Yêu Cầu Hệ Thống

### **Yêu cầu tối thiểu:**
- **OS:** Windows 10+, macOS 10.14+, hoặc Linux
- **RAM:** 4GB (khuyến nghị 8GB+)
- **Disk Space:** 10GB (cho Flutter SDK + Android SDK)
- **Internet:** Kết nối ổn định

### **Software cần cài đặt:**
- ✅ Flutter SDK (3.0 hoặc mới hơn)
- ✅ Dart SDK (đi kèm theo Flutter)
- ✅ Android Studio / Visual Studio Code
- ✅ Android SDK (API level 21+) - nếu target Android
- ✅ Xcode (nếu target iOS trên macOS)
- ✅ Git (để clone project)

---

## � VS Code Extensions

### **Extensions Bắt Buộc:**

#### **1. Flutter (Official)**
- **ID:** `Dart-Code.flutter`
- **Link:** [Flutter Extension](https://marketplace.visualstudio.com/items?itemName=Dart-Code.flutter)
- **Chức năng:** 
  - ✅ Hot Reload / Hot Restart
  - ✅ Debugging Flutter apps
  - ✅ Code completion cho Flutter
  - ✅ Widget preview

**Cài đặt:**
```bash
# Via CLI (trong VS Code terminal)
code --install-extension Dart-Code.flutter
```

**Hoặc:** Mở VS Code → Extensions (Ctrl+Shift+X) → Tìm "Flutter" → Cài Official extension

---

#### **2. Dart (Official)**
- **ID:** `Dart-Code.dart-code`
- **Link:** [Dart Extension](https://marketplace.visualstudio.com/items?itemName=Dart-Code.dart-code)
- **Chức năng:**
  - ✅ Dart language support
  - ✅ Code analysis & linting
  - ✅ Debugging Dart code
  - ✅ Syntax highlighting

**Cài đặt:**
```bash
code --install-extension Dart-Code.dart-code
```

**Note:** Thường cài Flutter extension sẽ tự cài Dart extension

---

### **Extensions Khuyến Cáo (Highly Recommended):**

#### **3. Awesome Flutter Snippets**
- **ID:** `Nash.awesome-flutter-snippets`
- **Chức năng:** Code snippets cho Flutter widget
- **Tiết kiệm:** Tự động tạo boilerplate code

```bash
code --install-extension Nash.awesome-flutter-snippets
```

---

#### **4. Firebase Extensions Pack**
- **ID:** `mhadaily.firebase`
- **Chức năng:**
  - ✅ Firebase rules syntax highlighting
  - ✅ Firestore query support
  - ✅ Firebase console links

```bash
code --install-extension mhadaily.firebase
```

---

#### **5. Pubspec Assist**
- **ID:** `jeroen-meidam.pubspec-assist`
- **Chức năng:**
  - ✅ Quick pubspec.yaml editing
  - ✅ Auto-complete package names
  - ✅ Version management

```bash
code --install-extension jeroen-meidam.pubspec-assist
```

---

#### **6. Code Metrics**
- **ID:** `sonarsource.sonarlint-vscode`
- **Chức năng:**
  - ✅ Code quality analysis
  - ✅ Bug detection
  - ✅ Security issues

```bash
code --install-extension sonarsource.sonarlint-vscode
```

---

### **Extensions Tùy Chọn (Optional):**

#### **7. Material Icon Theme**
- **ID:** `PKief.material-icon-theme`
- **Chức năng:** Đẹp hơn file icons

```bash
code --install-extension PKief.material-icon-theme
```

---

#### **8. Peacock**
- **ID:** `johnpapa.peacock`
- **Chức năng:** Color-code multiple VS Code windows
- **Hữu ích khi:** Mở nhiều project cùng lúc

```bash
code --install-extension johnpapa.peacock
```

---

#### **9. Thunder Client** (thay cho Postman)
- **ID:** `rangav.vscode-thunder-client`
- **Chức năng:** Test API requests trực tiếp trong VS Code

```bash
code --install-extension rangav.vscode-thunder-client
```

---

#### **10. GitLens**
- **ID:** `eamodio.gitlens`
- **Chức năng:** Git history & blame inline

```bash
code --install-extension eamodio.gitlens
```

---

### **Cài Tất Cả Extensions Cùng Lúc**

**Tạo file `install-extensions.sh` (macOS/Linux):**

```bash
#!/bin/bash

# Bắt buộc
code --install-extension Dart-Code.flutter
code --install-extension Dart-Code.dart-code

# Khuyến cáo
code --install-extension Nash.awesome-flutter-snippets
code --install-extension mhadaily.firebase
code --install-extension jeroen-meidam.pubspec-assist
code --install-extension sonarsource.sonarlint-vscode

# Tùy chọn
code --install-extension PKief.material-icon-theme
code --install-extension johnpapa.peacock
code --install-extension rangav.vscode-thunder-client
code --install-extension eamodio.gitlens

echo "✓ Tất cả extensions đã cài thành công!"
```

**Chạy script:**
```bash
chmod +x install-extensions.sh
./install-extensions.sh
```

---

**Cài file `.bat` (Windows):**

```batch
REM install-extensions.bat

REM Bắt buộc
code --install-extension Dart-Code.flutter
code --install-extension Dart-Code.dart-code

REM Khuyến cáo
code --install-extension Nash.awesome-flutter-snippets
code --install-extension mhadaily.firebase
code --install-extension jeroen-meidam.pubspec-assist
code --install-extension sonarsource.sonarlint-vscode

REM Tùy chọn
code --install-extension PKief.material-icon-theme
code --install-extension johnpapa.peacock
code --install-extension rangav.vscode-thunder-client
code --install-extension eamodio.gitlens

echo Extensions installation completed!
pause
```

---

### **Cấu Hình VS Code cho Flutter**

**Tạo/Sửa file `.vscode/settings.json` trong project:**

```json
{
  // Flutter configuration
  "[dart]": {
    "editor.formatOnSave": true,
    "editor.formatOnPaste": true,
    "editor.rulers": [80, 120],
    "analysis.autoSendAnalysisResults": true
  },
  
  // Code formatting
  "dart.lineLength": 80,
  "editor.defaultFormatter": "Dart-Code.dart",
  
  // IDE behavior
  "editor.codeActionsOnSave": {
    "source.fixAll": true,
    "source.organizeImports": true
  },
  
  // Debug settings
  "dart.debugSdkLibraries": false,
  "dart.debugExternalLibraries": false,
  
  // Other settings
  "editor.wordWrap": "on",
  "editor.tabSize": 2,
  "[yaml]": {
    "editor.insertSpaces": true,
    "editor.tabSize": 2
  }
}
```

---

### **Cấu Hình Dart Format (tự động format code)**

**Tạo file `.dart_tool/dart_format.yaml` (hoặc `.analysis_options.yaml`):**

```yaml
# .analysis_options.yaml
analyzer:
  strong-mode: true
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
    
  rules:
    - always_declare_return_types
    - always_put_control_body_on_new_line
    - annotate_overrides
    - avoid_empty_else
    - avoid_function_literals_in_foreach_calls
    - avoid_init_to_null
    - avoid_null_checks_in_equality_operators
    - avoid_positional_boolean_parameters
    - avoid_private_typedef_functions
    - avoid_relative_lib_imports
    - avoid_renaming_method_parameters
    - avoid_returning_null
    - avoid_returning_null_for_future
    - avoid_returning_this
    - avoid_setters_without_getters
    - avoid_shadowing_type_parameters
    - avoid_single_cascade_in_expression_statements
    - avoid_slow_async_io
    - avoid_types_as_parameter_names
    - avoid_types_on_closure_parameters
    - avoid_unnecessary_containers
    - avoid_void_async
    - await_only_futures
    - camel_case_extensions
    - camel_case_types
    - cascade_invocations
    - cast_nullable_to_non_nullable
    - close_sinks
    - comment_references
    - conditional_uri_does_not_exist
    - constant_identifier_names
```

---

### **Kiểm Tra Extensions Đã Cài**

```bash
# Liệt kê tất cả extensions
code --list-extensions

# Nên thấy kết quả tương tự:
# Dart-Code.dart-code
# Dart-Code.flutter
# Nash.awesome-flutter-snippets
# mhadaily.firebase
# ...
```

---

### **Troubleshoot Extensions**

**Nếu Flutter extension không hoạt động:**

```bash
# 1. Reload VS Code
Ctrl+Shift+P → "Developer: Reload Window"

# 2. Kiểm tra Flutter path trong settings
Ctrl+, → Tìm "dart.flutterPath"
# Đảm bảo path đúng: C:\flutter (Windows) hoặc ~/flutter (Mac/Linux)

# 3. Kiểm tra Flutter doctor
flutter doctor

# 4. Restart VS Code hoàn toàn
# Đóng VS Code → Mở lại
```

---

## �🔧 Cài đặt Flutter SDK

### **Bước 1: Tải Flutter SDK**

```bash
# Truy cập trang chính thức Flutter
# https://flutter.dev/docs/get-started/install

# Windows - Download file .zip từ:
# https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.0.0-stable.zip

# macOS - Download file .zip từ:
# https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_3.0.0-stable.zip

# Linux - Download file .tar.xz từ:
# https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.0.0-stable.tar.xz
```

### **Bước 2: Giải nén Flutter SDK**

```bash
# Windows - Giải nén vào thư mục (ví dụ: C:\flutter)
# macOS/Linux - Giải nén vào thư mục (ví dụ: ~/flutter)

# Ví dụ Windows:
cd C:\
mkdir flutter
# Copy file flutter_windows_3.0.0-stable.zip vào C:\flutter
# Giải nén file
```

### **Bước 3: Thêm Flutter vào PATH**

**Windows:**
```
1. Bấm Windows Key + R
2. Nhập: sysdm.cpl
3. Đi đến "Advanced" tab → "Environment Variables"
4. Thêm dòng sau vào "Path":
   C:\flutter\bin
5. Nhấp OK và restart terminal
```

**macOS/Linux:**
```bash
# Mở file ~/.bashrc hoặc ~/.zshrc
nano ~/.zshrc

# Thêm dòng sau vào cuối file:
export PATH="$PATH:~/flutter/bin"

# Lưu file (Ctrl + X → Y → Enter)
# Reload shell:
source ~/.zshrc
```

### **Bước 4: Kiểm tra cài đặt Flutter**

```bash
# Lệnh này sẽ hiển thị thông tin Flutter và Dart
flutter --version

# Kết quả mong đợi:
# Flutter 3.0.0 • channel stable
# Dart 2.17.0
# DevTools 2.12.1
```

### **Bước 5: Chạy Flutter Doctor**

```bash
# Lệnh này kiểm tra tất cả dependencies
flutter doctor

# Nếu tất cả ✓ (green checkmarks) thì bạn sẵn sàng!
# Nếu có ⚠️ (warnings), hãy xem mục Troubleshooting
```

---

## 📥 Clone & Setup Project

### **Bước 1: Clone Repository từ GitHub**

```bash
# Chuyển đến thư mục muốn lưu project
cd Documents/VKU/Nam2/Ki2/doan3

# Clone project (nếu chưa clone)
git clone https://github.com/your-username/ShopZone-main.git

# Hoặc nếu đã có folder, chỉ cần mở terminal ở folder đó
cd ShopZone-main
```

### **Bước 2: Kiểm tra cấu trúc project**

```bash
# Liệt kê các thư mục chính (confirm project đã clone đúng)
# Windows:
dir

# macOS/Linux:
ls -la

# Phải thấy:
# lib/ (source code)
# android/ (Flutter Android)
# ios/ (Flutter iOS)
# pubspec.yaml (dependencies)
# pubspec.lock (locked versions)
```

---

## 📦 Cài đặt Dependencies

### **Bước 1: Cập nhật Dart SDK (nếu cần)**

```bash
# Nâng cấp Flutter (optional, nhưng khuyến khích)
flutter upgrade

# Đầu ra sẽ tương tự:
# Flutter is already up to date on channel stable
# or
# Upgrading Flutter...
```

### **Bước 2: Get Dependencies (Cài đặt tất cả packages từ pubspec.yaml)**

```bash
# Lệnh chính để cài đặt dependencies
flutter pub get

# Đầu ra mong đợi:
# Running "flutter pub get" in ShopZone-main...
# Resolving dependencies...
# Get 45 direct dependency packages...
# Got dependencies in 45.2s
```

### **Bước 3: Verify Dependencies Đã Cài Đặt**

```bash
# Kiểm tra pubspec.lock file để xem các package đã cài
cat pubspec.lock

# Hoặc liệt kê tất cả dependencies:
flutter pub deps
```

### **Danh Sách Dependencies Chính của ShopZone:**

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Firebase
  firebase_core: ^2.0.0          # Firebase initialization
  firebase_auth: ^4.0.0          # Authentication
  cloud_firestore: ^4.0.0        # Database (Firestore)
  firebase_storage: ^11.0.0      # File storage
  firebase_messaging: ^14.0.0    # Push notifications
  
  # State Management
  provider: ^6.0.0               # State management
  
  # UI & Design
  google_fonts: ^4.0.0           # Custom fonts
  shimmer: ^3.0.0                # Loading animation
  
  # Location & Map
  google_maps_flutter: ^2.0.0    # Google Maps
  geolocator: ^9.0.0             # Geolocation
  
  # Networking
  http: ^1.0.0                   # HTTP requests
  
  # Date & Time
  intl: ^0.18.0                  # Internationalization
  
  # Local Storage
  shared_preferences: ^2.0.0     # Local preferences
  
  # Image Handling
  image_picker: ^1.0.0           # Pick images
  cached_network_image: ^3.2.0   # Cache images
```

**Để cài từng package riêng lẻ:**

```bash
# Cài firebase_core
flutter pub add firebase_core

# Cài provider
flutter pub add provider

# Cài google_maps_flutter
flutter pub add google_maps_flutter

# Upgrade package cụ thể
flutter pub upgrade firebase_core
```

### **Bước 4: Clean Build (Nếu gặp lỗi)**

```bash
# Xóa build artifacts cũ
flutter clean

# Sau đó chạy lại:
flutter pub get
```

---

## 🎯 Khởi Động Project

### **Bước 1: Kết Nối Thiết Bị hoặc Emulator**

**Android Emulator:**
```bash
# Liệt kê các emulator khả dụng
flutter emulators

# Kích hoạt emulator
flutter emulators --launch emulator-5554

# Hoặc mở Android Studio → AVD Manager → Launch emulator
```

**iOS Simulator (macOS only):**
```bash
# Mở iOS Simulator
open -a Simulator

# Hoặc dùng lệnh:
xcrun simctl list
```

**Thiết bị Physical (Android):**
```bash
# Bật USB Debugging trên điện thoại
# Settings → Developer Options → USB Debugging (ON)

# Kết nối qua USB

# Kiểm tra kết nối:
flutter devices
```

### **Bước 2: Chạy Project**

**Lệnh cơ bản (chạy debug):**
```bash
# Chạy app trên emulator/device mặc định
flutter run

# Đầu ra mong đợi:
# Launching lib/main.dart on Android SDK built for x86 in debug mode...
# Running Gradle assemble task...
# ✓ Built build/app/outputs/flutter-app-debug.apk
# Installing and launching...
# D/FlutterActivity(6356): Using the launch theme as normal theme
# I/Choreographer(6356): Skipped 60 frames! The application may be doing too much work on its main thread.
# ✓ App launched successfully!
```

**Lệnh với thiết bị cụ thể:**
```bash
# Kiểm tra devices khả dụng
flutter devices

# Chạy trên device cụ thể (bằng device ID)
flutter run -d emulator-5554

# Chạy trên iPhone Simulator (macOS)
flutter run -d "iPhone 14 Pro"

# Chạy trên physical device
flutter run -d <device-id>
```

### **Bước 3: Tương Tác Với App Trong Terminal**

```bash
# Khi app đang chạy, bạn có thể nhập lệnh:

# Reload hot (cập nhật code mà không restart)
r

# Full restart (restart app hoàn toàn)
R

# Mở DevTools
d

# Hiển thị help
h

# Quit (thoát app)
q
```

### **Bước 4: Build Release (Cho Production)**

```bash
# Build APK cho Android
flutter build apk --release

# Đầu ra:
# ✓ Built build/app/outputs/flutter-app-release.apk

# Build AAB (Android App Bundle) - recommend cho Play Store
flutter build appbundle --release

# Build IPA cho iOS
flutter build ios --release
```

---

## 💡 Lệnh Hữu Ích

### **Quản Lý Dependencies:**

```bash
# Cập nhật tất cả dependencies lên version mới nhất
flutter pub upgrade

# Cập nhật dependencies nhưng keep pubspec.lock
flutter pub get

# Xem outdated packages
flutter pub outdated

# Xem dependency tree
flutter pub deps

# Thêm package mới
flutter pub add package_name

# Xóa package
flutter pub remove package_name
```

### **Development & Debugging:**

```bash
# Chạy với verbose output (debug info chi tiết)
flutter run -v

# Chạy và profile performance
flutter run --profile

# Chạy release version
flutter run --release

# Mở DevTools (debugging UI)
flutter pub global activate devtools
devtools

# Analyze code
flutter analyze

# Format code
flutter format lib/

# Lint check
dart analyze
```

### **Building:**

```bash
# Build APK (Android)
flutter build apk --release

# Build AAB (Android App Bundle)
flutter build appbundle --release

# Build iOS
flutter build ios --release

# Build Web
flutter build web --release

# Build Windows
flutter build windows --release

# Build macOS
flutter build macos --release

# Build Linux
flutter build linux --release
```

### **Cleaning:**

```bash
# Xóa build artifacts
flutter clean

# Xóa Gradle cache
rm -rf android/.gradle

# Xóa iOS build
rm -rf ios/Pods
rm -rf ios/Podfile.lock
```

### **Firebase Setup (cho ShopZone):**

```bash
# Cài đặt Firebase CLI (nếu chưa cài)
npm install -g firebase-tools

# Đăng nhập Firebase
firebase login

# Configure Firestore rules
firebase deploy --only firestore:rules

# Deploy functions
firebase deploy --only functions

# Deploy tất cả
firebase deploy
```

---

## 🐛 Troubleshooting

### **Lỗi: "Flutter command not found"**

**Nguyên nhân:** Flutter chưa được thêm vào PATH

**Giải pháp:**
```bash
# Thêm Flutter vào PATH tạm thời (session hiện tại)
export PATH="$PATH:~/flutter/bin"

# Hoặc add vĩnh viễn vào ~/.bashrc hoặc ~/.zshrc
echo 'export PATH="$PATH:~/flutter/bin"' >> ~/.zshrc
source ~/.zshrc
```

---

### **Lỗi: "Android SDK not found"**

**Nguyên nhân:** Android SDK chưa được cài đặt hoặc không được tìm thấy

**Giải pháp:**
```bash
# Chạy Flutter doctor để kiểm tra
flutter doctor

# Cài Android SDK trên MacOS/Linux
flutter doctor --android-licenses

# Hoặc mở Android Studio:
# Tools → SDK Manager → Install "Android SDK"
```

---

### **Lỗi: "pub get" failed**

**Nguyên nhân:** Kết nối internet không ổn định hoặc package không tìm thấy

**Giải pháp:**
```bash
# Xóa cache
flutter pub cache clean

# Thử lại
flutter pub get

# Hoặc clear tất cả
flutter clean
flutter pub get
```

---

### **Lỗi: Emulator không khởi động**

**Nguyên nhân:** AVD (Android Virtual Device) chưa được tạo

**Giải pháp:**
```bash
# Liệt kê emulators
flutter emulators

# Nếu rỗng, tạo emulator mới qua Android Studio:
# Tools → Device Manager → Create Virtual Device

# Hoặc qua CLI:
flutter emulators --launch <emulator_id>
```

---

### **Lỗi: "AAPT error" khi build**

**Nguyên nhân:** Resource file lỗi hoặc Gradle cache bị lỗi

**Giải pháp:**
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run

# Hoặc xóa Gradle cache
rm -rf android/.gradle
flutter run
```

---

### **Lỗi: App crash "Firebase not initialized"**

**Nguyên nhân:** Firebase chưa được khởi tạo trong main.dart

**Giải pháp:**
```dart
// Thêm vào main.dart:
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MyApp());
}
```

---

### **Lỗi: "No devices detected"**

**Nguyên nhân:** Không có emulator/device kết nối

**Giải pháp:**
```bash
# Kiểm tra devices
flutter devices

# Nếu không có, tạo emulator:
flutter emulators --launch emulator-5554

# Hoặc kết nối physical device:
# 1. Bật USB Debugging
# 2. Kết nối USB
# 3. Chấp nhận permission trên điện thoại
```

---

### **Lỗi: "null safety" issues**

**Nguyên nhân:** Code không compatible với null safety

**Giải pháp:**
```bash
# Update Dart SDK
flutter upgrade

# Atau enable null safety:
# pubspec.yaml thêm:
# environment:
#   sdk: ">=2.17.0 <3.0.0"
```

---

## 📝 Checklist Setup Hoàn Chỉnh

- [ ] Flutter SDK cài đặt và PATH được cấu hình
- [ ] `flutter doctor` cho kết quả ✓
- [ ] Project được clone thành công
- [ ] `flutter pub get` hoàn thành không lỗi
- [ ] Emulator hoặc device kết nối
- [ ] `flutter run` khởi động app thành công
- [ ] Firebase được cấu hình
- [ ] App hiển thị trên emulator/device

---

## 🚀 Quick Start Command Summary

```bash
# 1️⃣ Clone project
git clone https://github.com/your-username/ShopZone-main.git
cd ShopZone-main

# 2️⃣ Install dependencies
flutter pub get

# 3️⃣ Run emulator (if needed)
flutter emulators --launch emulator-5554

# 4️⃣ Run project
flutter run

# 5️⃣ (Optional) Open DevTools
flutter pub global activate devtools
devtools
```

---

## 📞 Cần Hỗ Trợ?

Nếu gặp lỗi:
1. Chạy `flutter doctor -v` để kiểm tra tất cả
2. Xem mục Troubleshooting ở trên
3. Tìm kiếm lỗi trên Stack Overflow hoặc Flutter GitHub Issues
4. Hỏi trong Flutter Discord community

---

**Chúc bạn development vui vẻ! 🎉**

*Last Updated: May 12, 2026*
