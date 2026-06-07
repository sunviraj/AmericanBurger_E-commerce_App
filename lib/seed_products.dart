import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (e.toString().contains('duplicate-app')) {
      Firebase.app(); // App is already initialized
    } else {
      rethrow;
    }
  }

  final firestore = FirebaseFirestore.instance;
  final productsCollection = firestore.collection('products');

  final List<Map<String, dynamic>> dummyProducts = [
    {
      'name': 'Beef Grilled Classic Burger',
      'description': 'Juicy grilled beef patty with fresh vegetables and our signature sauce.',
      'price': 350.0,
      'imageUrl': 'assets/images/beef_grilled_classic_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Beef Grilled Classic Cheese Burger',
      'description': 'Grilled beef patty, melted cheese, fresh vegetables and signature sauce.',
      'price': 390.0,
      'imageUrl': 'assets/images/beef_grilled_classic_cheese_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Classic Chicken Burger',
      'description': 'Crispy chicken patty with fresh vegetables and special sauce.',
      'price': 250.0,
      'imageUrl': 'assets/images/classic_chicken_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Classic Chicken Cheese Burger',
      'description': 'Crispy chicken patty with melted cheese, fresh vegetables and special sauce.',
      'price': 290.0,
      'imageUrl': 'assets/images/classic_chicken_cheese_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Double Classic Chicken Burger',
      'description': 'Two crispy chicken patties with fresh vegetables and special sauce.',
      'price': 420.0,
      'imageUrl': 'assets/images/double_classic_chicken_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Double Classic Chicken Cheese Burger',
      'description': 'Two crispy chicken patties with melted cheese and fresh vegetables.',
      'price': 460.0,
      'imageUrl': 'assets/images/double_classic_chicken_cheese_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Dubble Beef Classic Burger',
      'description': 'Two juicy grilled beef patties with fresh vegetables and signature sauce.',
      'price': 450.0,
      'imageUrl': 'assets/images/dubble_beef_classic_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Dubble Beef Classic Cheese Burger',
      'description': 'Two grilled beef patties with melted cheese and fresh vegetables.',
      'price': 490.0,
      'imageUrl': 'assets/images/dubble_beef_classic_cheese_burger.jpeg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Chicken Grilled Cheese Sandwich',
      'description': 'Grilled chicken and melted cheese in toasted sandwich bread.',
      'price': 280.0,
      'imageUrl': 'assets/images/chicken_grilled_cheese_sandwich.jpeg',
      'category': 'SANDWICH',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Chicken Sandwich',
      'description': 'Classic chicken sandwich with fresh vegetables and spread.',
      'price': 220.0,
      'imageUrl': 'assets/images/chicken_sandwich_new.jpeg',
      'category': 'SANDWICH',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Club Cheese Sandwich',
      'description': 'Triple layered sandwich with chicken, egg, and extra cheese.',
      'price': 320.0,
      'imageUrl': 'assets/images/club_cheese_sandwich.jpeg',
      'category': 'SANDWICH',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Club Sandwich',
      'description': 'Triple layered sandwich with chicken, egg, and fresh vegetables.',
      'price': 290.0,
      'imageUrl': 'assets/images/club_sandwich_new.jpeg',
      'category': 'SANDWICH',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Coke',
      'description': 'Refreshing 250ml Coca-Cola.',
      'price': 40.0,
      'imageUrl': 'assets/images/coke.jpeg',
      'category': 'DRINKS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'French Fry',
      'description': 'Crispy golden fries served with seasoning.',
      'price': 150.0,
      'imageUrl': 'assets/images/french_fry_new.jpeg',
      'category': 'FRIES',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Beef Grilled Cheese',
      'description': 'Beef patty with extra melted cheese on toast.',
      'price': 310.0,
      'imageUrl': 'assets/images/beef_grilled_cheese.jpg',
      'category': 'SANDWICH',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Chicken Cheese Burger Special',
      'description': 'Our special chicken cheese burger with extra toppings.',
      'price': 320.0,
      'imageUrl': 'assets/images/chicken_cheese_burger.jpg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
    {
      'name': 'Double Beef Cheese Special',
      'description': 'Extra large double beef burger for the hungry hubs!',
      'price': 520.0,
      'imageUrl': 'assets/images/double_beef_cheese.jpg',
      'category': 'BURGERS',
      'isAvailable': true,
      'createdAt': Timestamp.now(),
    },
  ];

  print('Cleaning existing products...');
  final existing = await productsCollection.get();
  for (var doc in existing.docs) {
    await doc.reference.delete();
  }
  print('Market cleared.');
  
  print('Starting to seed actual product data...');

  for (var product in dummyProducts) {
    try {
      await productsCollection.add(product);
      print('Successfully added: ${product['name']}');
    } catch (e) {
      print('Error adding ${product['name']}: $e');
    }
  }

  print('Finished seeding database with actual menu!');

  print('Initializing homepage settings...');
  await firestore.collection('settings').doc('homepage').set({
    'title': 'American Burger',
    'subtitle': 'The Best Burgers in Dhaka!',
    'updatedAt': Timestamp.now(),
  });
  print('Homepage settings initialized.');
}
