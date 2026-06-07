import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/domain/auth_repository.dart';
import '../../authentication/data/firebase_auth_repository.dart';
import 'package:go_router/go_router.dart';
import '../../orders/models/order_model.dart';
import '../../orders/data/order_service.dart';
import 'providers/cart_provider.dart';
import 'payment_webview_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  DeliveryMethod _selectedMethod = DeliveryMethod.dineIn;
  final TextEditingController _tableController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _promoController = TextEditingController();
  final TextEditingController _digitsController = TextEditingController();
  final TextEditingController _cookingInstructionsController = TextEditingController();
  final TextEditingController _deliveryInstructionsController = TextEditingController();
  bool _isPromoApplied = false;
  String _paymentMethod = 'CASH';
  final OrderService _orderService = OrderService();

  // Logistics Data
  String? _selectedArea;
  final Map<String, double> _dhakaAreas = {
    'Bashundhara R/A': 50.0,
    'Uttara': 100.0,
    'Gulshan/Banani': 80.0,
    'Dhanmondi': 90.0,
    'Mirpur': 100.0,
    'Khilgaon/Rampura': 70.0,
    'Badda/Notun Bazar': 60.0,
    'Other (Dhaka Only)': 120.0,
  };

  @override
  void initState() {
    super.initState();
    final user = ref.read(authRepositoryProvider).currentUser;
    _nameController.text = user?.displayName ?? '';
    if (user?.phoneNumber != null) {
      _phoneController.text = user!.phoneNumber!;
    }
  }

  @override
  void dispose() {
    _tableController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    _promoController.dispose();
    _digitsController.dispose();
    _cookingInstructionsController.dispose();
    _deliveryInstructionsController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cartState = ref.read(cartProvider);
    final user = ref.read(authRepositoryProvider).currentUser;

    if (user == null) return;

    // Security Gate: Email Verification
    if (!user.emailVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please verify your email address before ordering.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (cartState.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your cart is empty!')),
      );
      return;
    }

    if (_phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a contact phone number.')),
      );
      return;
    }

    if (_selectedMethod == DeliveryMethod.homeDelivery && _selectedArea == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your delivery area.')),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide your name.')),
      );
      return;
    }

    try {
      DeliveryDetails details;
      if (_selectedMethod == DeliveryMethod.dineIn) {
        details = DineInDetails(tableNumber: _tableController.text.trim(), phoneNumber: _phoneController.text.trim());
      } else if (_selectedMethod == DeliveryMethod.homeDelivery) {
        details = HomeDeliveryDetails(
            address: _addressController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            latitude: 0.0, 
            longitude: 0.0,
            areaName: _selectedArea);
      } else {
        // Pickup
        details = PickupDetails(
            phoneNumber: _phoneController.text.trim(),
            estimatedTime: DateTime.now().add(const Duration(minutes: 15)));
      }

      // Discount Logic
      int burgerCount = cartState.items
          .where((i) => i.category == 'Burgers')
          .fold(0, (sum, i) => sum + i.quantity);
      double friesDiscount = (burgerCount ~/ 2) * 150.0;
      
      double subtotalAfterFries = cartState.totalAmount - friesDiscount;
      double promoDiscount = _isPromoApplied ? subtotalAfterFries * 0.1 : 0.0;
      double amountBeforeDelivery = subtotalAfterFries - promoDiscount;
      
      // Dynamic Delivery Logic
      double deliveryCharge = 0.0;
      if (_selectedMethod == DeliveryMethod.homeDelivery) {
        deliveryCharge = _dhakaAreas[_selectedArea!] ?? 70.0;
        if (amountBeforeDelivery > 1599) deliveryCharge = 0.0; // Free delivery for large orders
      }
      
      double finalAmount = amountBeforeDelivery + deliveryCharge;

      final String orderId = await _orderService.createOrder(
        items: cartState.items,
        totalAmount: finalAmount,
        deliveryMethod: _selectedMethod,
        deliveryDetails: details,
        paymentMethod: _paymentMethod,
        last4Digits: _paymentMethod == 'BKASH' ? _digitsController.text.trim() : null,
        cookingInstructions: _cookingInstructionsController.text.trim(),
        deliveryInstructions: _deliveryInstructionsController.text.trim(),
        customerName: _nameController.text.trim(),
        customerPhone: _phoneController.text.trim(),
      );

      if (_paymentMethod == 'DIGITAL') {
        // Digital Payment Flow
        try {
          final result = await FirebaseFunctions.instance
              .httpsCallable('initiateSSLPayment')
              .call({
                'orderId': orderId,
                'amount': finalAmount,
                'customerName': _nameController.text.trim(),
                'customerPhone': _phoneController.text.trim(),
                'customerEmail': user.email ?? 'guest@americanburger.com',
              });

          if (result.data['status'] == 'SUCCESS') {
            final String gatewayUrl = result.data['GatewayPageURL'];
            
            if (mounted) {
              final String? paymentResult = await Navigator.push<String>(
                context,
                MaterialPageRoute(
                  builder: (context) => PaymentWebViewScreen(initialUrl: gatewayUrl),
                ),
              );

              if (paymentResult == 'SUCCESS') {
                await _awardLoyaltyPoints(user.uid, finalAmount);
                _showSuccessDialog();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment was not completed. Order remains pending.')),
                );
                context.go('/profile');
              }
            }
            return; 
          } else {
            throw Exception(result.data['failedreason'] ?? 'Failed to initiate payment');
          }
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Payment Error: $e')),
          );
          return;
        }
      }

      // Cash/bKash Flow
      await _awardLoyaltyPoints(user.uid, finalAmount);
      _showSuccessDialog();

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _awardLoyaltyPoints(String uid, double amount) async {
    final int pointsToAward = (amount / 100).floor() * 10;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'loyaltyPoints': FieldValue.increment(pointsToAward),
      'orderCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void _showSuccessDialog() {
    ref.read(cartProvider.notifier).clearCart();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 80),
            SizedBox(height: 16),
            Text('Order Placed!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Redirecting to your profile...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        context.pop(); // Close dialog
        context.go('/profile');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Delivery Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SegmentedButton<DeliveryMethod>(
              segments: const [
                ButtonSegment(
                  value: DeliveryMethod.dineIn,
                  label: Text('Dine-In'),
                  icon: Icon(Icons.restaurant),
                ),
                ButtonSegment(
                  value: DeliveryMethod.homeDelivery,
                  label: Text('Delivery'),
                  icon: Icon(Icons.delivery_dining),
                ),
                ButtonSegment(
                  value: DeliveryMethod.pickup,
                  label: Text('Pickup'),
                  icon: Icon(Icons.storefront),
                ),
              ],
              selected: {_selectedMethod},
              onSelectionChanged: (Set<DeliveryMethod> newSelection) {
                setState(() {
                  _selectedMethod = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 16),
            if (_selectedMethod == DeliveryMethod.homeDelivery) ...[
               DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Delivery Area (Inside Dhaka Only)',
                  prefixIcon: Icon(Icons.location_city),
                  border: OutlineInputBorder(),
                ),
                value: _selectedArea,
                items: _dhakaAreas.keys.map((area) {
                  return DropdownMenuItem(
                    value: area,
                    child: Text('$area (৳${_dhakaAreas[area]!.toInt()})'),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedArea = val),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Contact Phone Number *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              'Optional Instructions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cookingInstructionsController,
              decoration: const InputDecoration(
                labelText: 'Cooking Instructions (e.g. No Onions)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.soup_kitchen),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _deliveryInstructionsController,
              decoration: const InputDecoration(
                labelText: 'Delivery Instructions (e.g. Gate Code)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.delivery_dining),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Select Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Column(
              children: [
                RadioListTile<String>(
                  title: const Text('Cash on Delivery'),
                  value: 'CASH',
                  groupValue: _paymentMethod,
                  onChanged: (val) => setState(() => _paymentMethod = val!),
                  activeColor: Colors.deepOrange,
                ),
                RadioListTile<String>(
                  title: const Text('bKash (Manual)'),
                  value: 'BKASH',
                  groupValue: _paymentMethod,
                  onChanged: (val) => setState(() => _paymentMethod = val!),
                  activeColor: Colors.deepOrange,
                ),
                RadioListTile<String>(
                  title: const Text('Online Payment (Coming Soon)'),
                  subtitle: const Text('Cards / Mobile Banking / Net Banking'),
                  value: 'DIGITAL',
                  groupValue: _paymentMethod,
                  onChanged: null,
                  activeColor: Colors.deepOrange,
                ),
              ],
            ),
            if (_paymentMethod == 'BKASH') ...[
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    const Text('Scan for digital support (Manual)', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/QR_Code/payment_support.png',
                        width: 250,
                        height: 250,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _digitsController,
                      decoration: const InputDecoration(
                        labelText: 'Last 4 Digits of Tranx ID *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.password),
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            const Text(
              'Promo Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promoController,
                    decoration: const InputDecoration(
                      hintText: 'Enter Promo Code',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    if (_promoController.text.trim().toUpperCase() == 'HUNGRYHUB') {
                      setState(() {
                        _isPromoApplied = true;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('10% Discount Applied!')),
                      );
                    } else {
                       ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invalid Promo Code')),
                      );
                    }
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
            if (_isPromoApplied) ...[
              const SizedBox(height: 8),
              const Text('Promo Applied: 10% OFF', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 24),
            // Price Breakdown Section
            Card(
              elevation: 0,
              color: Colors.orange.withOpacity(0.05),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12), 
                side: BorderSide(color: Colors.orange.withOpacity(0.2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Order Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildPriceRow('Subtotal', cartState.totalAmount),
                    
                    // Buy 2 Get 1 Fries Logic for real-time display
                    () {
                       int burgerCount = cartState.items
                          .where((i) => i.category == 'Burgers')
                          .fold(0, (sum, i) => sum + i.quantity);
                      int freeFriesCount = burgerCount ~/ 2;
                      double friesDiscount = freeFriesCount * 150.0;
                      if (freeFriesCount > 0) {
                        return _buildPriceRow('Buy 2 Burgers, Get 1 Fries Free (x$freeFriesCount)', -friesDiscount, color: Colors.green);
                      }
                      return const SizedBox.shrink();
                    }(),

                    if (_isPromoApplied)
                      () {
                        int burgerCount = cartState.items
                            .where((i) => i.category == 'Burgers')
                            .fold(0, (sum, i) => sum + i.quantity);
                        double friesDiscount = (burgerCount ~/ 2) * 150.0;
                        double promoDiscount = (cartState.totalAmount - friesDiscount) * 0.1;
                        return _buildPriceRow('Promo Discount (10%)', -promoDiscount, color: Colors.green);
                      }(),
                    if (_selectedMethod == DeliveryMethod.homeDelivery)
                      () {
                         int burgerCount = cartState.items
                            .where((i) => i.category == 'Burgers')
                            .fold(0, (sum, i) => sum + i.quantity);
                        double friesDiscount = (burgerCount ~/ 2) * 150.0;
                        double subtotalAfterFries = cartState.totalAmount - friesDiscount;
                        double promoDiscount = _isPromoApplied ? subtotalAfterFries * 0.1 : 0.0;
                        double amountBeforeDelivery = subtotalAfterFries - promoDiscount;
                        
                        double deliveryCharge = amountBeforeDelivery > 1599 ? 0 : 70.0;
                        return _buildPriceRow(
                            'Delivery Charge', 
                            deliveryCharge, 
                            color: deliveryCharge == 0 ? Colors.green : null,
                            isBold: deliveryCharge == 0
                        );
                      }(),
                    const Divider(height: 24),
                    () {
                        int burgerCount = cartState.items
                            .where((i) => i.category == 'Burgers')
                            .fold(0, (sum, i) => sum + i.quantity);
                        double friesDiscount = (burgerCount ~/ 2) * 150.0;
                        double subtotalAfterFries = cartState.totalAmount - friesDiscount;
                        double promoDiscount = _isPromoApplied ? subtotalAfterFries * 0.1 : 0.0;
                        double amountBeforeDelivery = subtotalAfterFries - promoDiscount;
                        
                        double deliveryCharge = (_selectedMethod == DeliveryMethod.homeDelivery && amountBeforeDelivery <= 1599) ? 70.0 : 0.0;
                        double finalTotal = amountBeforeDelivery + deliveryCharge;
                        
                        return _buildPriceRow('Final Total', finalTotal, isBold: true, fontSize: 18);
                    }(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_selectedMethod == DeliveryMethod.dineIn) ...[
              TextField(
                controller: _tableController,
                decoration: const InputDecoration(
                  labelText: 'Table Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                ),
                keyboardType: TextInputType.number,
              ),
            ] else if (_selectedMethod == DeliveryMethod.homeDelivery) ...[
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Delivery Address (Campus Area)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              const Text(
                'Note: Driver GPS will track precisely upon dispatch.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ] else if (_selectedMethod == DeliveryMethod.pickup) ...[
              const SizedBox(height: 16),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Icon(Icons.timer, size: 48, color: Colors.deepOrange),
                      SizedBox(height: 16),
                      Text(
                        'Pickup Ready in 15 mins',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'We will notify you when your order is ready to grab from the front counter.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            onPressed: _placeOrder,
            child: const Text('Place Order', style: TextStyle(fontSize: 18)),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount, {bool isBold = false, double fontSize = 14, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '${amount < 0 ? "-" : ""}৳${amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color ?? (isBold ? Colors.black : Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
