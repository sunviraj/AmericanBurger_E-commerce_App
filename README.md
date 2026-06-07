# 🍔 American Burger App

A premium, modern Flutter & Firebase-powered food delivery and restaurant management application. This repository includes both the customer-facing mobile application and the secure, hidden Admin & Staff portals, powered by a serverless Firebase backend.

---

## 📱 Features & Highlights

### 👤 Customer Experience
* **Visual Menu Catalog**: High-performance scrolling catalog featuring diverse food categories (Burgers, Sandwiches, Fries, Drinks) with vibrant, high-quality product imagery.
* **Smart Shopping Cart**: Real-time quantity adjustments, price calculations, and item descriptions.
* **Order Customization & Instructions**: Integrated text-fields during checkout for:
  * **Cooking Instructions**: Custom preferences (e.g., *"No onions"*, *"Extra cheese"*).
  * **Delivery Instructions**: Precise directions or door codes (e.g., *"Drop at gate 3"*, *"Ring bell"*).
* **Real-time Order Tracking**: Live visual tracking of orders as they transition from **Pending** ➔ **Preparing** ➔ **Ready** ➔ **Completed**.
* **In-App Live Support**: Direct chat interface (support tickets) communicating in real-time with restaurant staff.
* **Secure Authentication**: Quick, secure customer login using Firebase Auth.

### 🛡️ Admin & Staff Portals
* **Hidden Entry Point**: Secured access to the Admin Portal. The login button is removed from public screens; instead, admins access the portal via a hidden **triple-tap gesture** on the *American Burger* logo on the Home Screen.
* **Role-Based Authentication**:
  * **Admin**: Complete access to dashboard, products, customer records, and employee rosters.
  * **Counter Manager**: Focused operational view to manage live orders and customer chats.
* **Real-time Operations Dashboard**:
  * Live-updating list of orders with customer contact info, ordered items, custom instructions, and status controls.
  * Status updates instantly trigger sound and high-priority push notifications to the customer's device.
* **Inventory & Catalog Management**: Direct interface to add, update, or remove menu items and product categories.
* **Staff Management**: Create, view, and modify staff credentials and roles.
* **Customer Registry**: Directory of registered customers for loyalty tracking and assistance.

---

## 🛠️ Technology Stack & Architecture

This project is built using a modern mobile development stack adhering to **Clean Architecture** principles (feature-first approach):

* **Framework**: [Flutter](https://flutter.dev) (Dart SDK `^3.10.0`)
* **State Management**: [Riverpod & Flutter Riverpod](https://riverpod.dev) (for decoupled, robust, and testable state layers)
* **Routing**: [GoRouter](https://pub.dev/packages/go_router) (Declarative routing with deep-link support and redirection middleware)
* **Backend Services**:
  * **Firebase Authentication**: User sign-in and credential verification.
  * **Cloud Firestore**: Real-time, scalable NoSQL database for products, orders, chat messages, and user documents.
  * **Firebase Storage**: Reliable cloud storage hosting high-resolution product catalog images.
  * **Firebase Cloud Functions**: Serverless Javascript microservices handling payments and push notification triggers.
  * **Firebase Cloud Messaging (FCM)**: Real-time background push alerts.
* **Payment Gateway**: [SSLCommerz Integration](https://sslcommerz.com) (Digital payment processing using Firebase Cloud Functions & webviews).
* **Local Notifications**: `flutter_local_notifications` for high-importance, priority lock-screen alerts.
* **Audio**: `audioplayers` for local audio cues during order status changes.

---

## 📂 Project Directory Structure

```
americanburger_app/
├── android/                         # Android native project configuration
├── ios/                             # iOS native project configuration
├── assets/                          # Local assets (icons, sounds, product images)
├── functions/                       # Serverless Firebase Cloud Functions (Node.js)
│   ├── index.js                     # Payment gateways, notification triggers, and IPN receivers
│   └── package.json
├── firestore.rules                  # Security rules for Cloud Firestore
├── firebase.json                    # Firebase hosting and functions configuration
├── lib/                             # Dart Application Source Code
│   ├── main.dart                    # Application entry point & service initialization
│   ├── firebase_options.dart        # Auto-generated Firebase configurations
│   ├── core/                        # Shared application layers
│   │   ├── router/                  # GoRouter configuration & route guards
│   │   ├── theme/                   # Brand colors, typography, styles (AppTheme)
│   │   └── utils/                   # Shared services (FCM, Notifications, Listener)
│   └── features/                    # Feature-first modularized clean components
│       ├── admin/                   # Admin credentials, product management, staff dashboard
│       ├── authentication/          # Customer registration & login screen (AuthRepository)
│       ├── cart_checkout/           # Shopping cart, checkout screen, item aggregates
│       ├── catalog/                 # Main store catalog, categories, product details
│       ├── orders/                  # Order model, tracking page, status streams
│       ├── profile/                 # Customer profiles, settings, order history
│       └── support/                 # Help tickets, real-time customer-staff chat
└── pubspec.yaml                     # Dependencies and asset registrations
```

---

## ⚡ Backend Setup & Deployment

The application utilizes Firebase Cloud Functions to automate back-of-house operations. Follow these steps to configure your environment:

### 1. Prerequisites
* Install Node.js (v18+ recommended)
* Install Firebase CLI globally:
  ```bash
  npm install -g firebase-tools
  ```
* Log in and initialize Firebase in the project directory:
  ```bash
  firebase login
  firebase init
  ```
  *(Select Firestore, Functions, and Storage configurations)*

### 2. Deploy Cloud Functions
The functions in `functions/index.js` handle two critical triggers:
1. **`sendOrderUpdateNotification`**: Listens for order status updates in Firestore and sends a push notification directly to the customer.
2. **`notifyStaffOnNewOrder`**: Listens for new order creations and broadcasts a high-priority sound and banner notification to all registered Admin and Staff devices.
3. **`initiateSSLPayment`**: Creates secure checkouts via SSLCommerz.

To install dependencies and deploy functions:
```bash
cd functions
npm install
cd ..
firebase deploy --only functions
```

### 3. Deploy Firestore Rules
Apply standard security rules to restrict reading and writing based on roles (customer vs. admin):
```bash
firebase deploy --only firestore:rules
```

---

## 🚀 Getting Started (Flutter Client)

### 1. Configure Firebase
Run the FlutterFire CLI command in the root folder to link the client app to your active Firebase project:
```bash
flutterfire configure
```
This updates [firebase_options.dart](file:///d:/AmericanBurger_App%20(1)/AmericanBurger_App/lib/firebase_options.dart) automatically.

### 2. Install Dependencies
Retrieve all pub packages:
```bash
flutter pub get
```

### 3. Generate App Icons (Optional)
If modifying the application logo under `assets/icon/app_icon.png`, run launcher generator:
```bash
flutter pub run flutter_launcher_icons
```

### 4. Run the Application
Launch the dev client on an emulator or physically connected device:
```bash
flutter run
```

---

## 💼 Operational Guidelines

### Accessing the Admin Panel
1. Launch the app and navigate to the **Home Screen**.
2. Locate the **American Burger** brand logo at the top header.
3. **Triple-tap** directly on the logo text/image.
4. A hidden redirection will trigger, forwarding you to `/admin`.
5. Authenticate using pre-provisioned employee/admin credentials.
