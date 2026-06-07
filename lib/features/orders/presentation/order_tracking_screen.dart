import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:async';
import '../../orders/models/order_model.dart';
import '../../orders/data/order_service.dart';
import '../../../core/utils/notification_service.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final OrderService _orderService = OrderService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<QuerySnapshot>? _customerOrderSubscription;
  bool _isInitialLoad = true;

  @override
  void initState() {
    super.initState();
    _listenForOrderUpdates();
  }

  void _listenForOrderUpdates() {
    final user = _auth.currentUser;
    if (user == null) return;

    _customerOrderSubscription = _firestore
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      if (_isInitialLoad) {
        _isInitialLoad = false;
        return;
      }

      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.modified) {
          final updatedOrder = OrderModel.fromMap(change.doc.data() as Map<String, dynamic>, change.doc.id);
          _playCustomerNotification(updatedOrder.status.name.toUpperCase());
          break; // Avoid spamming if multiple modify simultaneously 
        }
      }
    });
  }

  Future<void> _playCustomerNotification(String newStatus) async {
    try {
      // Play a softer "chime" or message sound for the customer side
      await _audioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/water/water_drop.ogg'));
      if (mounted) {
         NotificationService.show(
           context,
           title: 'Order Status Updated!',
           message: 'Your order is now $newStatus',
           icon: Icons.fastfood,
         );
      }
    } catch (e) {
      debugPrint('Error playing customer audio: $e');
    }
  }

  @override
  void dispose() {
    _customerOrderSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Active Orders')),
      body: StreamBuilder<List<OrderModel>>(
        stream: _orderService.getUserOrders(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading orders: \${snapshot.error}'));
          }

          final orders = snapshot.data ?? [];
          final activeOrders = orders
              .where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled)
              .toList();

          if (activeOrders.isEmpty) {
            return const Center(child: Text('You have no active orders.'));
          }

          return ListView.builder(
            itemCount: activeOrders.length,
            padding: const EdgeInsets.all(16),
            itemBuilder: (context, index) {
              final order = activeOrders[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Order: ${order.id.substring(0, 5).toUpperCase()}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Chip(
                            label: Text(
                              order.status.name.toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            backgroundColor: _getStatusColor(order.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Method: ${_getDeliveryTypeName(order.deliveryMethod)}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      const Text('Items:', style: TextStyle(decoration: TextDecoration.underline)),
                      ...order.items.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${item.quantity}x ${item.name}'),
                                Text('৳${item.price}'),
                              ],
                            ),
                          )),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text('৳${order.totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.preparing:
        return Colors.blue;
      case OrderStatus.ready:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getDeliveryTypeName(DeliveryMethod method) {
    switch (method) {
      case DeliveryMethod.dineIn:
        return 'Dine-In';
      case DeliveryMethod.homeDelivery:
        return 'Home Delivery';
      case DeliveryMethod.pickup:
        return 'Pickup';
    }
  }
}
