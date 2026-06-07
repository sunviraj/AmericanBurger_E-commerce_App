import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> createOrder({
    required List<OrderItem> items,
    required double totalAmount,
    required DeliveryMethod deliveryMethod,
    required DeliveryDetails deliveryDetails,
    String paymentMethod = 'CASH',
    String? last4Digits,
    String? cookingInstructions,
    String? deliveryInstructions,
    String? customerName,
    String? customerPhone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be logged in to place an order.');
    }

    final orderRef = _firestore.collection('orders').doc();

    final order = OrderModel(
      id: orderRef.id,
      userId: user.uid,
      items: items,
      totalAmount: totalAmount,
      status: OrderStatus.pending,
      deliveryMethod: deliveryMethod,
      deliveryDetails: deliveryDetails,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      paymentMethod: paymentMethod,
      last4Digits: last4Digits,
      isPaid: false, // Always initially false
      cookingInstructions: cookingInstructions,
      deliveryInstructions: deliveryInstructions,
      customerName: customerName,
      customerPhone: customerPhone,
    );

    await orderRef.set(order.toMap());
    return orderRef.id;
  }

  Stream<List<OrderModel>> getUserOrders() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
          .toList();
      docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    });
  }
}
