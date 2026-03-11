import 'package:flutter/material.dart';
import 'package:yiqimakan/product.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});

  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(),
      'quantity': quantity,
    };
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    return CartItem(
      product: Product.fromMap(map['product']),
      quantity: map['quantity'] ?? 1,
    );
  }
}

class CartProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, CartItem> _items = {};
  String? _userId;

  Map<String, CartItem> get items => {..._items};

  double get totalAmount =>
      _items.values.fold(0.0, (sum, item) => sum + item.product.price * item.quantity);

  bool get isRewardOnlyCart {
    return _items.isNotEmpty &&
        _items.values.every((item) => item.product.category.toLowerCase() == 'rewards');
  }

  // Initialize cart for current user
  Future<void> initCart() async {
    _userId = _auth.currentUser?.uid;
    if (_userId == null) return;

    await _loadCartFromFirestore();
  }

  // Load cart from Firestore
  Future<void> _loadCartFromFirestore() async {
    if (_userId == null) return;

    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        _items = (data['items'] as Map<String, dynamic>).map((key, value) =>
            MapEntry(key, CartItem.fromMap(value)));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading cart: $e');
    }
  }

  // Save cart to Firestore
  Future<void> _saveCartToFirestore() async {
    if (_userId == null) return;

    try {
      await _firestore.collection('userCarts').doc(_userId).set({
        'items': _items.map((key, value) => MapEntry(key, value.toMap())),
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  Future<void> addItem(Product product, int qty) async {
    if (_userId == null) {
      throw Exception('User not logged in');
    }

    // For regular items, update stock
    if (product.category.toLowerCase() != 'rewards') {
      await _firestore.collection('menuitems').doc(product.id).update({
        'stock': FieldValue.increment(-qty)
      });
    }

    // Update local cart
    if (_items.containsKey(product.id)) {
      _items[product.id]!.quantity += qty;
    } else {
      _items[product.id] = CartItem(product: product, quantity: qty);
    }

    notifyListeners();
    await _saveCartToFirestore();
  }

  Future<void> addReward(Product product, int qty) async {
    await addItem(product, qty); // Rewards are handled the same way now
  }

  Future<void> increase(String productId) async {
    final item = _items[productId];
    if (item != null) {
      // For regular items, check stock
      if (item.product.category.toLowerCase() != 'rewards' &&
          item.product.stock > item.quantity) {
        await _firestore.collection('menuitems').doc(productId).update({
          'stock': FieldValue.increment(-1)
        });
      }

      item.quantity++;
      notifyListeners();
      await _saveCartToFirestore();
    }
  }

  Future<void> decrease(String productId) async {
    final item = _items[productId];
    if (item != null && item.quantity > 1) {
      // For regular items, return to stock
      if (item.product.category.toLowerCase() != 'rewards') {
        await _firestore.collection('menuitems').doc(productId).update({
          'stock': FieldValue.increment(1)
        });
      }

      item.quantity--;
      notifyListeners();
      await _saveCartToFirestore();
    }
  }

  Future<void> removeItem(String productId) async {
    final item = _items[productId];
    if (item != null) {
      // For regular items, return full quantity to stock
      if (item.product.category.toLowerCase() != 'rewards') {
        await _firestore.collection('menuitems').doc(productId).update({
          'stock': FieldValue.increment(item.quantity)
        });
      }

      _items.remove(productId);
      notifyListeners();
      await _saveCartToFirestore();
    }
  }

  Future<void> clear() async {
    // Return all regular items to stock
    for (final item in _items.values) {
      if (item.product.category.toLowerCase() != 'rewards') {
        await _firestore.collection('menuitems').doc(item.product.id).update({
          'stock': FieldValue.increment(item.quantity)
        });
      }
    }

    _items.clear();
    if (_userId != null) {
      await _firestore.collection('userCarts').doc(_userId).delete();
    }
    notifyListeners();
  }

  // Call this when user logs out
  Future<void> onLogout() async {
    _userId = null;
    _items.clear();
    notifyListeners();
  }
}