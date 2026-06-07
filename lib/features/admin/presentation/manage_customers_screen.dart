import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

class ManageCustomersScreen extends StatefulWidget {
  const ManageCustomersScreen({super.key});

  @override
  State<ManageCustomersScreen> createState() => _ManageCustomersScreenState();
}

class _ManageCustomersScreenState extends State<ManageCustomersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> getCustomers() {
    return _firestore.collection('users').snapshots().asyncMap((snapshot) async {
      List<Map<String, dynamic>> finalUsers = [];
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        
        // Grab their most recent order to find their phone number
        final ordersQuery = await _firestore
            .collection('orders')
            .where('userId', isEqualTo: doc.id)
            .limit(1)
            .get();
            
        if (ordersQuery.docs.isNotEmpty) {
           final orderData = ordersQuery.docs.first.data();
           final deliveryDetails = orderData['deliveryDetails'];
           if (deliveryDetails != null && deliveryDetails['phoneNumber'] != null) {
              data['phone'] = deliveryDetails['phoneNumber'];
           } else {
              data['phone'] = 'No Phone Record';
           }
        } else {
           data['phone'] = 'Not Ordered Yet';
        }
        
        finalUsers.add(data);
      }
      return finalUsers;
    });
  }

  void _deleteCustomer(String id, String? name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ban Customer: ${name ?? 'Unknown'}?'),
        content: const Text('Are you absolutely sure you want to permanently delete this user account from the system? They will lose all order history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ban / Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _firestore.collection('users').doc(id).delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Customers', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: getCustomers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \${snapshot.error}'));
          }

          final customers = snapshot.data ?? [];
          if (customers.isEmpty) {
            return const Center(child: Text('No registered customers found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: customers.length,
            itemBuilder: (context, index) {
              final user = customers[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.blueAccent,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  title: Text(user['name'] ?? 'Guest User', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${user['email'] ?? 'No Email'} \nPhone: ${user['phone'] ?? 'N/A'}'),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.block, color: Colors.red),
                    tooltip: 'Ban User',
                    onPressed: () => _deleteCustomer(user['id'], user['name']),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
