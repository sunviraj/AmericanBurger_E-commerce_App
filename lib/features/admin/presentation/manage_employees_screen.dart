import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

class ManageEmployeesScreen extends StatefulWidget {
  const ManageEmployeesScreen({super.key});

  @override
  State<ManageEmployeesScreen> createState() => _ManageEmployeesScreenState();
}

class _ManageEmployeesScreenState extends State<ManageEmployeesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> getEmployees() {
    return _firestore.collection('employees').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  void _showEmployeeDialog({Map<String, dynamic>? employee}) {
    final isEditing = employee != null;
    final nameController = TextEditingController(text: employee?['name'] ?? '');
    final roleController = TextEditingController(text: employee?['role'] ?? 'Kitchen Staff');
    final pinController = TextEditingController(text: employee?['pin'] ?? '');
    bool isManager = employee?['isManager'] ?? false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateBuilder) => AlertDialog(
          title: Text(isEditing ? 'Edit Employee' : 'Add New Employee'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Full Name')),
                TextField(controller: roleController, decoration: const InputDecoration(labelText: 'Role (e.g. Cashier, Kitchen Staff)')),
                TextField(
                  controller: pinController,
                  decoration: const InputDecoration(labelText: 'Access PIN'),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                ),
                SwitchListTile(
                  title: const Text('Admin / Manager'),
                  value: isManager,
                  onChanged: (val) => setStateBuilder(() => isManager = val),
                  subtitle: const Text('Grants full portal access'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final employeeData = {
                  'name': nameController.text.trim(),
                  'role': roleController.text.trim(),
                  'pin': pinController.text.trim(),
                  'isManager': isManager,
                };

                if (isEditing) {
                  await _firestore.collection('employees').doc(employee['id']).update(employeeData);
                } else {
                  employeeData['createdAt'] = Timestamp.now();
                  await _firestore.collection('employees').add(employeeData);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteEmployee(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terminate Employee?'),
        content: const Text('Are you sure you want to completely remove this employee record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _firestore.collection('employees').doc(id).delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Employees', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: getEmployees(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: \${snapshot.error}'));
          }

          final employees = snapshot.data ?? [];
          if (employees.isEmpty) {
            return const Center(child: Text('No employees found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: employees.length,
            itemBuilder: (context, index) {
              final emp = employees[index];
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: emp['isManager'] == true ? Colors.deepPurpleAccent : Colors.transparent,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8)
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: emp['isManager'] == true ? Colors.deepPurple : Colors.grey.shade400,
                    child: Icon(
                      emp['isManager'] == true ? Icons.admin_panel_settings : Icons.badge,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(emp['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${emp['role']} • PIN: ${emp['pin'] != null ? '****' : 'None'}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showEmployeeDialog(employee: emp),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteEmployee(emp['id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEmployeeDialog(),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.person_add),
      ),
    );
  }
}
