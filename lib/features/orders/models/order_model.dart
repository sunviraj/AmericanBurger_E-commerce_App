import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { pending, preparing, ready, delivered, cancelled }
enum DeliveryMethod { dineIn, homeDelivery, pickup }

class OrderModel {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final double totalAmount;
  final OrderStatus status;
  final DeliveryMethod deliveryMethod;
  final DeliveryDetails deliveryDetails; // Polymorphic details
  final DateTime createdAt;
  final DateTime updatedAt;

  final String paymentMethod; // 'CASH' or 'BKASH'
  final String? last4Digits;
  final bool isPaid;

  // New fields
  final String? cookingInstructions;
  final String? deliveryInstructions;
  final String? riderId;
  final String? customerName;
  final String? customerPhone;
  final String? sslTransactionId; 
  final String? paymentResponse; 

  OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.deliveryMethod,
    required this.deliveryDetails,
    required this.createdAt,
    required this.updatedAt,
    this.paymentMethod = 'CASH',
    this.last4Digits,
    this.isPaid = false,
    this.cookingInstructions,
    this.deliveryInstructions,
    this.riderId,
    this.customerName,
    this.customerPhone,
    this.sslTransactionId,
    this.paymentResponse,
  });

  factory OrderModel.fromMap(Map<String, dynamic> map, String documentId) {
    final method = _methodFromString(map['deliveryMethod']);
    return OrderModel(
      id: documentId,
      userId: map['userId'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((item) => OrderItem.fromMap(item as Map<String, dynamic>))
              .toList() ?? [],
      totalAmount: (map['totalAmount'] ?? 0.0).toDouble(),
      status: _statusFromString(map['status']),
      deliveryMethod: method,
      deliveryDetails: DeliveryDetails.fromMap(
        map['deliveryDetails'] as Map<String, dynamic>? ?? {}, 
        method,
      ),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      paymentMethod: map['paymentMethod'] ?? 'CASH',
      last4Digits: map['last4Digits'],
      isPaid: map['isPaid'] ?? false,
      cookingInstructions: map['cookingInstructions'],
      deliveryInstructions: map['deliveryInstructions'],
      riderId: map['riderId'],
      customerName: map['customerName'],
      customerPhone: map['customerPhone'],
      sslTransactionId: map['sslTransactionId'],
      paymentResponse: map['paymentResponse'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': status.name,
      'deliveryMethod': deliveryMethod.name,
      'deliveryDetails': deliveryDetails.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'paymentMethod': paymentMethod,
      'last4Digits': last4Digits,
      'isPaid': isPaid,
      'cookingInstructions': cookingInstructions,
      'deliveryInstructions': deliveryInstructions,
      'riderId': riderId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'sslTransactionId': sslTransactionId,
      'paymentResponse': paymentResponse,
    };
  }

  static OrderStatus _statusFromString(String? status) {
    return OrderStatus.values.firstWhere(
      (e) => e.name == status, 
      orElse: () => OrderStatus.pending
    );
  }

  static DeliveryMethod _methodFromString(String? method) {
    return DeliveryMethod.values.firstWhere(
      (e) => e.name == method, 
      orElse: () => DeliveryMethod.dineIn
    );
  }
}

class OrderItem {
  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String category;

  OrderItem({required this.productId, required this.name, required this.price, required this.quantity, required this.category});

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        productId: map['productId'] ?? '',
        name: map['name'] ?? '',
        price: (map['price'] ?? 0.0).toDouble(),
        quantity: map['quantity'] ?? 1,
        category: map['category'] ?? '',
      );

  Map<String, dynamic> toMap() => 
      {'productId': productId, 'name': name, 'price': price, 'quantity': quantity, 'category': category};
}

// ============== Polymorphic Delivery Mapping ============== 

abstract class DeliveryDetails {
  Map<String, dynamic> toMap();

  factory DeliveryDetails.fromMap(Map<String, dynamic> map, DeliveryMethod method) {
    switch (method) {
      case DeliveryMethod.dineIn:
        return DineInDetails(tableNumber: map['tableNumber'] ?? '', phoneNumber: map['phoneNumber'] ?? '');
      case DeliveryMethod.homeDelivery:
        return HomeDeliveryDetails(
          address: map['address'] ?? '',
          phoneNumber: map['phoneNumber'] ?? '',
          latitude: (map['latitude'] ?? 0.0).toDouble(),
          longitude: (map['longitude'] ?? 0.0).toDouble(),
          areaName: map['areaName'],
        );
      case DeliveryMethod.pickup:
        return PickupDetails(
          phoneNumber: map['phoneNumber'] ?? '',
          estimatedTime: map['estimatedTime'] != null 
              ? (map['estimatedTime'] as Timestamp).toDate() 
              : DateTime.now(),
        );
    }
  }
}

class DineInDetails implements DeliveryDetails {
  final String tableNumber;
  final String phoneNumber;
  DineInDetails({required this.tableNumber, required this.phoneNumber});
  @override Map<String, dynamic> toMap() => {'tableNumber': tableNumber, 'phoneNumber': phoneNumber};
}

class HomeDeliveryDetails implements DeliveryDetails {
  final String address;
  final String phoneNumber;
  final double latitude;
  final double longitude;
  final String? areaName;
  HomeDeliveryDetails({required this.address, required this.phoneNumber, required this.latitude, required this.longitude, this.areaName});
  @override Map<String, dynamic> toMap() => {'address': address, 'phoneNumber': phoneNumber, 'latitude': latitude, 'longitude': longitude, 'areaName': areaName};
}

class PickupDetails implements DeliveryDetails {
  final DateTime estimatedTime;
  final String phoneNumber;
  PickupDetails({required this.estimatedTime, required this.phoneNumber});
  @override Map<String, dynamic> toMap() => {'estimatedTime': Timestamp.fromDate(estimatedTime), 'phoneNumber': phoneNumber};
}
