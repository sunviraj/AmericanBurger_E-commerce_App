import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class OrderStatusListener {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  static final Map<String, String> _lastKnownStatus = {};
  static final Map<String, bool> _lastKnownPaidStatus = {};

  static void listenToOrders() {
    final user = _auth.currentUser;
    if (user == null) return;

    _firestore
        .collection('orders')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final orderId = doc.id;
        final currentStatus = data['status'] as String? ?? 'pending';
        final isPaid = data['isPaid'] as bool? ?? false;

        // Check for status change
        if (_lastKnownStatus.containsKey(orderId) && _lastKnownStatus[orderId] != currentStatus) {
          _triggerNotification(
            orderId,
            'Order Status Updated',
            'Your order is now: ${currentStatus.toUpperCase()}',
          );
        }

        // Check for payment status change
        if (_lastKnownPaidStatus.containsKey(orderId) && _lastKnownPaidStatus[orderId] != isPaid && isPaid) {
          _triggerNotification(
            orderId,
            'Payment Confirmed',
            'Your bKash payment for order #${orderId.substring(0, 5).toUpperCase()} has been verified!',
          );
        }

        // Update last known values
        _lastKnownStatus[orderId] = currentStatus;
        _lastKnownPaidStatus[orderId] = isPaid;
      }
    });
  }

  static Future<void> _triggerNotification(String id, String title, String body) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'Order Updates',
      channelDescription: 'Notifications for your order status and payments.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('customer_notify'),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'customer_notify.wav',
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotificationsPlugin.show(
      id: id.hashCode,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );
  }
}
