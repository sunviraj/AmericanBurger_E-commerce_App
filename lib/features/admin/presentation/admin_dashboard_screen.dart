import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../orders/models/order_model.dart';
import '../../authentication/domain/auth_repository.dart';
import '../providers/admin_auth_provider.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _orderSubscription;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isInitialLoad = true;
  bool _isAlarmActive = false;

  @override
  void initState() {
    super.initState();
    _listenForNewOrders();
  }

  void _listenForNewOrders() {
    _orderSubscription = _firestore.collection('orders').snapshots().listen((snapshot) {
      if (_isInitialLoad) {
        _isInitialLoad = false;
        return;
      }
      
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          _startAlarm();
          break; // Only play once per batch of additions
        }
      }
    });
  }

  Future<void> _startAlarm() async {
    if (_isAlarmActive) return;
    
    setState(() {
      _isAlarmActive = true;
    });

    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/alarms/spaceship_alarm.ogg'));
    } catch (e) {
      debugPrint('Error playing alarm: $e');
    }
  }

  Future<void> _stopAlarm() async {
    try {
      await _audioPlayer.stop();
      setState(() {
        _isAlarmActive = false;
      });
    } catch (e) {
      debugPrint('Error stopping alarm: $e');
    }
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Stream<List<OrderModel>> getLiveOrders() {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus newStatus) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': newStatus.name,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<void> confirmPayment(String orderId) async {
    await _firestore.collection('orders').doc(orderId).update({
      'isPaid': true,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<int> getTotalUsers() async {
    final snapshot = await _firestore.collection('users').count().get();
    return snapshot.count ?? 0;
  }

  Future<void> _syncProductMenu() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sync Product Menu'),
        content: const Text('This will delete all existing products and re-seed the menu with the latest data. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sync Menu', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Syncing menu...')));
      
      try {
        final productsCollection = _firestore.collection('products');
        
        // Clean existing
        final existing = await productsCollection.get();
        for (var doc in existing.docs) {
          await doc.reference.delete();
        }

        final List<Map<String, dynamic>> newProducts = [
          {
            'name': 'Beef Grilled Classic Burger',
            'description': 'Juicy grilled beef patty with fresh vegetables and our signature sauce.',
            'price': 350.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Beef Grilled Classic Burger/Beef Grilled Classic Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Beef Grilled Classic Cheese Burger',
            'description': 'Grilled beef patty, melted cheese, fresh vegetables and signature sauce.',
            'price': 390.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Beef Grilled Classic Cheese Burger/Dubble Beef Classic Cheese Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Classic Chicken Burger',
            'description': 'Crispy chicken patty with fresh vegetables and special sauce.',
            'price': 250.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Classic Chicken Burger/Classic Chicken Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Classic Chicken Cheese Burger',
            'description': 'Crispy chicken patty with melted cheese, fresh vegetables and special sauce.',
            'price': 290.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Classic Chicken Cheese Burger/Classic Chicken Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Double Classic Chicken Burger',
            'description': 'Two crispy chicken patties with fresh vegetables and special sauce.',
            'price': 420.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Double Classic Chicken Burger/Double Chicken Cheese Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Double Classic Chicken Cheese Burger',
            'description': 'Two crispy chicken patties with melted cheese and fresh vegetables.',
            'price': 460.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Double Classic Chicken Cheese Burger/Double Classic Chicken Cheese Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Dubble Beef Classic Burger',
            'description': 'Two juicy grilled beef patties with fresh vegetables and signature sauce.',
            'price': 450.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Dubble Beef Classic Burger/Dubble Beef Classic Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Dubble Beef Classic Cheese Burger',
            'description': 'Two grilled beef patties with melted cheese and fresh vegetables.',
            'price': 490.0,
            'imageUrl': 'assets/images/Product Images/BURGERS/Dubble Beef Classic Cheese Burger/Dubble Beef Classic Cheese Burger.jpeg',
            'category': 'BURGERS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Chicken Grilled Cheese Sandwich',
            'description': 'Grilled chicken and melted cheese in toasted sandwich bread.',
            'price': 280.0,
            'imageUrl': 'assets/images/Product Images/SANDWICH/Chicken Grilled Cheese Sandwich/Chicken Grilled Cheese Sandwich.jpeg',
            'category': 'SANDWICH',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Chicken Sandwich',
            'description': 'Classic chicken sandwich with fresh vegetables and spread.',
            'price': 220.0,
            'imageUrl': 'assets/images/Product Images/SANDWICH/Chicken Sandwich/Chicken_Sandwich_202603192344.jpeg',
            'category': 'SANDWICH',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Club Cheese Sandwich',
            'description': 'Triple layered sandwich with chicken, egg, and extra cheese.',
            'price': 320.0,
            'imageUrl': 'assets/images/Product Images/SANDWICH/Club Cheese Sandwich/Club Cheese Sandwich.jpeg',
            'category': 'SANDWICH',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Club Sandwich',
            'description': 'Triple layered sandwich with chicken, egg, and fresh vegetables.',
            'price': 290.0,
            'imageUrl': 'assets/images/Product Images/SANDWICH/Club Sandwich/Club_Sandwich_product_202603200015.jpeg',
            'category': 'SANDWICH',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'Coke',
            'description': 'Refreshing 250ml Coca-Cola.',
            'price': 40.0,
            'imageUrl': 'assets/images/Product Images/DRINKS/Coke/coke.jpeg',
            'category': 'DRINKS',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
          {
            'name': 'French Fry',
            'description': 'Crispy golden fries served with seasoning.',
            'price': 150.0,
            'imageUrl': 'assets/images/Product Images/FRIES/Frech fry/French Fry.jpeg',
            'category': 'FRIES',
            'isAvailable': true,
            'createdAt': Timestamp.now(),
          },
        ];

        for (var product in newProducts) {
          await productsCollection.add(product);
        }

        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menu synced successfully!')));
        }
      } catch (e) {
        if (mounted) {
           String message = e.toString();
           if (message.contains('permission-denied')) {
             message = 'Permission Denied: Ensure you are logged in and authorized to manage products.';
           }
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error syncing menu: $message')));
        }
      }
    }
  }

// Removed _deleteOrder functionality as requested for professional audit trails.

  void _showCreateOrderDialog() {
    final nameController = TextEditingController();
    final itemController = TextEditingController();
    final totalController = TextEditingController();
    final phoneController = TextEditingController();
    String selectedMethod = 'DINE_IN';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateBuilder) => AlertDialog(
          title: const Text('Create Manual Order'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Customer Name (Optional)')),
                TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Contact Phone Number *')),
                TextField(controller: itemController, decoration: const InputDecoration(labelText: 'Items (comma separated)')),
                TextField(
                  controller: totalController,
                  decoration: const InputDecoration(labelText: 'Total Value (৳)'),
                  keyboardType: TextInputType.number,
                ),
                DropdownButtonFormField<String>(
                  initialValue: selectedMethod,
                  decoration: const InputDecoration(labelText: 'Fulfillment Method'),
                  items: ['DINE_IN', 'PICKUP', 'HOME_DELIVERY']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) => setStateBuilder(() => selectedMethod = val!),
                )
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final deliveryMode = selectedMethod == 'DINE_IN' 
                    ? DeliveryMethod.dineIn 
                    : selectedMethod == 'PICKUP' 
                        ? DeliveryMethod.pickup 
                        : DeliveryMethod.homeDelivery;
                
                final details = selectedMethod == 'DINE_IN' 
                    ? DineInDetails(tableNumber: "Counter", phoneNumber: phoneController.text.trim()) 
                    : selectedMethod == 'PICKUP' 
                        ? PickupDetails(estimatedTime: DateTime.now().add(const Duration(minutes: 15)), phoneNumber: phoneController.text.trim()) 
                        : HomeDeliveryDetails(address: "Counter Picked Up", latitude: 0.0, longitude: 0.0, phoneNumber: phoneController.text.trim());

                final rawItems = itemController.text.split(',');
                List<OrderItem> builtItems = [];
                for(var st in rawItems) {
                    if (st.trim().isNotEmpty) {
                        builtItems.add(OrderItem(productId: "pos", name: st.trim(), price: 0, quantity: 1, category: "pos"));
                    }
                }

                // If no items parsed just add a generic item
                if (builtItems.isEmpty) {
                   builtItems.add(OrderItem(productId: "pos", name: "POS Order", price: 0, quantity: 1, category: "pos"));
                }

                final customOrder = OrderModel(
                    id: _firestore.collection('orders').doc().id,
                    userId: nameController.text.trim().isEmpty ? 'Guest POS' : nameController.text.trim(),
                    items: builtItems,
                    totalAmount: double.tryParse(totalController.text) ?? 0.0,
                    status: OrderStatus.pending,
                    deliveryMethod: deliveryMode,
                    deliveryDetails: details,
                    createdAt: DateTime.now(),
                    updatedAt: DateTime.now(),
                );
                
                await _firestore.collection('orders').doc(customOrder.id).set(customOrder.toMap());
                
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Orders Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.deepPurple),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.admin_panel_settings, color: Colors.white, size: 48),
                  SizedBox(height: 12),
                  Text('Admin Portal', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard, color: Colors.deepPurple),
              title: const Text('Dashboard'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.inventory, color: Colors.deepPurple),
              title: const Text('Manage Products'),
              onTap: () {
                Navigator.pop(context);
                context.push('/admin_products');
              },
            ),
            ListTile(
              leading: const Icon(Icons.people, color: Colors.deepPurple),
              title: const Text('Customers'),
              onTap: () {
                Navigator.pop(context);
                context.push('/admin_customers');
              },
            ),
            ListTile(
              leading: const Icon(Icons.badge, color: Colors.deepPurple),
              title: const Text('Employees'),
              onTap: () {
                Navigator.pop(context);
                context.push('/admin_employees');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.home_work, color: Colors.deepPurple),
              title: const Text('Homepage Settings'),
              onTap: () {
                Navigator.pop(context);
                _showHomepageSettingsDialog();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.sync, color: Colors.deepPurple),
              title: const Text('Sync Product Menu'),
              subtitle: const Text('Update menu from latest assets'),
              onTap: () {
                Navigator.pop(context);
                _syncProductMenu();
              },
            ),
            const Divider(),
            Consumer(
              builder: (context, ref, child) {
                return ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Sign Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  onTap: () async {
                    Navigator.pop(context);
                    try {
                      await ref.read(authRepositoryProvider).signOut();
                    } catch (e) {
                      debugPrint('Error signing out from Firebase: $e');
                    }
                    ref.read(isAdminAuthProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  },
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateOrderDialog,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: Stack(
        children: [
          StreamBuilder<List<OrderModel>>(
            stream: getLiveOrders(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                String error = snapshot.error.toString();
                if (error.contains('permission-denied')) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_person, size: 64, color: Colors.red),
                          SizedBox(height: 16),
                          Text(
                            'Access Denied',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'You do not have permission to view orders. Please ensure you are logged in as an administrator.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Center(child: Text('Error: $error'));
              }

              final orders = snapshot.data ?? [];
              final pendingOrders = orders.where((o) => o.status == OrderStatus.pending).toList();
              final preparingOrders = orders.where((o) => o.status == OrderStatus.preparing).toList();
              final readyOrders = orders.where((o) => o.status == OrderStatus.ready).toList();
              final completedOrders = orders.where((o) => o.status == OrderStatus.delivered).toList();

              return Column(
                children: [
                  _buildAnalyticsHeader(pendingOrders.length, preparingOrders.length, completedOrders.length),
                  const Divider(thickness: 2),
                  Expanded(
                    child: orders.isEmpty 
                        ? const Center(child: Text('No orders yet.'))
                        : ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              SizedBox(width: 300, child: _buildKanbanColumn('Pending', pendingOrders, Colors.orange, OrderStatus.preparing)),
                              SizedBox(width: 300, child: _buildKanbanColumn('Preparing', preparingOrders, Colors.blue, OrderStatus.ready)),
                              SizedBox(width: 300, child: _buildKanbanColumn('Ready', readyOrders, Colors.green, OrderStatus.delivered)),
                              SizedBox(width: 300, child: _buildKanbanColumn('Completed', completedOrders, Colors.grey, null)),
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
          if (_isAlarmActive)
            _buildAlarmOverlay(),
        ],
      ),
    );
  }

  Widget _buildAnalyticsHeader(int pending, int preparing, int delivered) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      color: Colors.deepPurple.shade50,
      child: FutureBuilder<int>(
        future: getTotalUsers(),
        builder: (context, userSnapshot) {
          final totalUsers = userSnapshot.data ?? 0;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatCard('Registered Users', totalUsers.toString(), Icons.people, Colors.deepPurple),
                _buildStatCard('Pending Orders', pending.toString(), Icons.assignment_late, Colors.orange),
                _buildStatCard('Preparing', preparing.toString(), Icons.soup_kitchen, Colors.blue),
                _buildStatCard('Total Delivered', delivered.toString(), Icons.check_circle, Colors.green),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildKanbanColumn(String title, List<OrderModel> orders, Color color, OrderStatus? nextStatus) {
    return Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.5), width: 2),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  CircleAvatar(radius: 12, backgroundColor: color, child: Text('${orders.length}', style: const TextStyle(fontSize: 12, color: Colors.white))),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return Card(
                    elevation: 4,
                    shadowColor: color.withOpacity(0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '#${order.id.length >= 5 ? order.id.substring(0, 5).toUpperCase() : order.id.toUpperCase()}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    '৳${order.totalAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(color: Colors.green, fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (order.customerName != null || order.customerPhone != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.person, size: 14, color: Colors.blue),
                                      const SizedBox(width: 4),
                                      Text(order.customerName ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Icon(Icons.phone, size: 14, color: Colors.blue),
                                      const SizedBox(width: 4),
                                      Text(order.customerPhone ?? 'No Phone', style: const TextStyle(fontSize: 12, color: Colors.blue)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          _buildPaymentInfo(order),
                          const SizedBox(height: 4),
                          _buildDeliveryInfo(order),
                          if (order.cookingInstructions != null && order.cookingInstructions!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(6)),
                                child: Row(
                                  children: [
                                    const Icon(Icons.soup_kitchen, size: 14, color: Colors.orange),
                                    const SizedBox(width: 4),
                                    Expanded(child: Text('Cook: ${order.cookingInstructions}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic))),
                                  ],
                                ),
                              ),
                            ),
                          if (order.deliveryInstructions != null && order.deliveryInstructions!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                                child: Row(
                                  children: [
                                    const Icon(Icons.delivery_dining, size: 14, color: Colors.blue),
                                    const SizedBox(width: 4),
                                    Expanded(child: Text('Delivery: ${order.deliveryInstructions}', style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic))),
                                  ],
                                ),
                              ),
                            ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8.0),
                            child: Divider(),
                          ),
                          const Text('ITEMS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
                          const SizedBox(height: 4),
                          ...order.items.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${item.quantity}x ', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Expanded(child: Text(item.name, style: const TextStyle(fontSize: 13))),
                                  ],
                                ),
                              )),
                          if (nextStatus != null) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: color,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  elevation: 0,
                                ),
                                onPressed: () => updateOrderStatus(order.id, nextStatus),
                                child: Text(
                                  'MOVE TO ${nextStatus == OrderStatus.preparing ? "PREPARING" : nextStatus == OrderStatus.ready ? "READY" : "COMPLETED"}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildDeliveryInfo(OrderModel order) {
    String method = order.deliveryMethod == DeliveryMethod.dineIn ? "DINE-IN" : order.deliveryMethod == DeliveryMethod.homeDelivery ? "DELIVERY" : "PICKUP";
    IconData icon = order.deliveryMethod == DeliveryMethod.dineIn ? Icons.restaurant : order.deliveryMethod == DeliveryMethod.homeDelivery ? Icons.local_shipping : Icons.shopping_bag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: Colors.deepOrange),
            const SizedBox(width: 4),
            Text(method, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.deepOrange)),
          ],
        ),
        if (order.deliveryMethod == DeliveryMethod.dineIn && order.deliveryDetails is DineInDetails)
            Text('Table: ${(order.deliveryDetails as DineInDetails).tableNumber}', style: const TextStyle(fontSize: 12)),
        if (order.deliveryMethod == DeliveryMethod.homeDelivery && order.deliveryDetails is HomeDeliveryDetails)
            Text('Addr: ${(order.deliveryDetails as HomeDeliveryDetails).address}', style: const TextStyle(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        if (order.deliveryMethod == DeliveryMethod.pickup && order.deliveryDetails is PickupDetails)
            const Text('Pickup at Counter', style: TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildPaymentInfo(OrderModel order) {
    bool isBkash = order.paymentMethod == 'BKASH';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(isBkash ? Icons.qr_code_scanner : Icons.money, size: 14, color: isBkash ? Colors.pink : Colors.green),
            const SizedBox(width: 4),
            Text(isBkash ? 'bKash' : 'Cash', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: isBkash ? Colors.pink : Colors.green)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: order.isPaid ? Colors.green : Colors.red,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(order.isPaid ? 'PAID' : 'UNPAID', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        if (isBkash && order.last4Digits != null)
           Padding(
             padding: const EdgeInsets.only(top: 4.0),
             child: Row(
               children: [
                 Text('Digits: ${order.last4Digits}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                 const Spacer(),
                 if (!order.isPaid)
                   SizedBox(
                     height: 24,
                     child: TextButton(
                       onPressed: () => confirmPayment(order.id),
                       style: TextButton.styleFrom(
                         padding: const EdgeInsets.symmetric(horizontal: 8),
                         backgroundColor: Colors.pink.withOpacity(0.1),
                         minimumSize: Size.zero,
                       ),
                       child: const Text('Confirm', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.pink)),
                     ),
                   ),
               ],
             ),
           ),
      ],
    );
  }

  Widget _buildAlarmOverlay() {
    return Container(
      color: Colors.red.withOpacity(0.9),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 100),
            const SizedBox(height: 24),
            const Text(
              'NEW ORDER RECEIVED!',
              style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
              ),
              onPressed: _stopAlarm,
              child: const Text('STOP ALARM', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showHomepageSettingsDialog() async {
    final doc = await _firestore.collection('settings').doc('homepage').get();
    final data = doc.data() ?? {};
    
    final titleController = TextEditingController(text: data['title'] ?? 'American Burger');
    final subtitleController = TextEditingController(text: data['subtitle'] ?? '');

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Homepage Texts'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Main Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: subtitleController,
              decoration: const InputDecoration(labelText: 'Subtitle / Tagline'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await _firestore.collection('settings').doc('homepage').set({
                'title': titleController.text.trim(),
                'subtitle': subtitleController.text.trim(),
                'updatedAt': Timestamp.now(),
              }, SetOptions(merge: true));
              if (context.mounted) Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Homepage updated successfully!')),
              );
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  Widget _buildRiderSection(OrderModel order) {
    final riderController = TextEditingController(text: order.riderId);
    return Row(
      children: [
        const Icon(Icons.motorcycle, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 30,
            child: TextField(
              controller: riderController,
              onSubmitted: (val) async {
                await _firestore.collection('orders').doc(order.id).update({'riderId': val.trim()});
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rider ID Updated')));
              },
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: 'Assign Rider ID',
                isDense: true,
                border: UnderlineInputBorder(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
