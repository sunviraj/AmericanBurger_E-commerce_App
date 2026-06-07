import 'package:flutter/material.dart';

class AdminSupportDashboard extends StatelessWidget {
  const AdminSupportDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard - Support Tickets'),
        backgroundColor: Colors.red[900],
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text(
          'Admin Dashboard Placeholder\n(Here admins will see all active tickets)',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
