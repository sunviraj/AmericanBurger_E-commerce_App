import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../orders/models/order_model.dart';
import '../../../catalog/models/product_model.dart';

class CartState {
  final List<OrderItem> items;

  CartState({this.items = const []});

  double get totalAmount =>
      items.fold(0, (sum, item) => sum + (item.price * item.quantity));

  CartState copyWith({List<OrderItem>? items}) {
    return CartState(items: items ?? this.items);
  }
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    return CartState();
  }

  void addProduct(ProductModel product) {
    final existingIndex = state.items.indexWhere(
      (i) => i.productId == product.id,
    );

    if (existingIndex >= 0) {
      final updatedItems = List<OrderItem>.from(state.items);
      final existingItem = updatedItems[existingIndex];
      updatedItems[existingIndex] = OrderItem(
        productId: existingItem.productId,
        name: existingItem.name,
        price: existingItem.price,
        quantity: existingItem.quantity + 1,
        category: existingItem.category,
      );
      state = state.copyWith(items: updatedItems);
    } else {
      final newItem = OrderItem(
        productId: product.id,
        name: product.name,
        price: product.price,
        quantity: 1,
        category: product.category,
      );
      state = state.copyWith(items: [...state.items, newItem]);
    }
  }

  void removeProduct(String productId) {
    final updatedItems = state.items
        .where((i) => i.productId != productId)
        .toList();
    state = state.copyWith(items: updatedItems);
  }

  void decreaseQuantity(String productId) {
    final existingIndex = state.items.indexWhere(
      (i) => i.productId == productId,
    );
    if (existingIndex >= 0) {
      final updatedItems = List<OrderItem>.from(state.items);
      final existingItem = updatedItems[existingIndex];
      if (existingItem.quantity > 1) {
        updatedItems[existingIndex] = OrderItem(
          productId: existingItem.productId,
          name: existingItem.name,
          price: existingItem.price,
          quantity: existingItem.quantity - 1,
          category: existingItem.category,
        );
        state = state.copyWith(items: updatedItems);
      } else {
        removeProduct(productId);
      }
    }
  }

  void increaseQuantity(String productId) {
    final existingIndex = state.items.indexWhere(
      (i) => i.productId == productId,
    );
    if (existingIndex >= 0) {
      final updatedItems = List<OrderItem>.from(state.items);
      final existingItem = updatedItems[existingIndex];
      updatedItems[existingIndex] = OrderItem(
        productId: existingItem.productId,
        name: existingItem.name,
        price: existingItem.price,
        quantity: existingItem.quantity + 1,
        category: existingItem.category,
      );
      state = state.copyWith(items: updatedItems);
    }
  }

  void clearCart() {
    state = CartState();
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(() {
  return CartNotifier();
});
