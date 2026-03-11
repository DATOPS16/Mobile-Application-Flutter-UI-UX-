import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:yiqimakan/product.dart';
import '/cart_module/cart.dart';

class FirestoreService {
  final _col = FirebaseFirestore.instance.collection('menuitems');

  /// All products with stock > 0
  Stream<List<Product>> streamAllProducts() => _col.where('stock', isGreaterThan: 0).snapshots().map((snap) => snap.docs.map((doc) => Product.fromFirestore(doc.data(), doc.id)).toList());

  /// Products in a specific category with stock > 0
  Stream<List<Product>> streamProductsByCategory(String category) => _col.where('category', isEqualTo: category).where('stock', isGreaterThan: 0).snapshots().map((snap) => snap.docs.map((doc) => Product.fromFirestore(doc.data(), doc.id)).toList());

  /// Daily specials (isSpecial == true) with stock > 0
  Stream<List<Product>> streamDailySpecials() => _col.where('isSpecial', isEqualTo: true).where('stock', isGreaterThan: 0).snapshots().map((snap) => snap.docs.map((doc) => Product.fromFirestore(doc.data(), doc.id)).toList());

  Future<void> saveOrder({
    required String userId,
    required List<CartItem> items,
    required double totalPrice,
    String? tableNumber,

  }) async {
    final ordersCollection = FirebaseFirestore.instance.collection('orders');

    final orderData = {
      'userId': userId,
      'items': items.map((item) => {
        'productId': item.product.id,
        'productName': item.product.name,
        'quantity': item.quantity,
        'price': item.product.price,
      }).toList(),
      'totalPrice': totalPrice,
      'tableNumber': tableNumber,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'pending',
    };

    await ordersCollection.add(orderData);
  }

  Stream<QuerySnapshot> getUserOrders(String userId) {
    return FirebaseFirestore.instance.collection('orders').where('userId', isEqualTo: userId).where('status', isEqualTo: 'pending').snapshots();
  }

  Stream<QuerySnapshot> getAllUserOrders() {
    return FirebaseFirestore.instance.collection('orders').where('status', isEqualTo: 'pending').orderBy('createdAt', descending: true).snapshots();
  }

  Stream<QuerySnapshot> getUserPastOrders(String userId) {
    return FirebaseFirestore.instance.collection('orders').where('userId', isEqualTo: userId).where('status', isEqualTo: 'completed').snapshots();
  }

  Future<int> getUserPoints(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();

      if (userDoc.exists) {
        return (userDoc.data() as Map<String, dynamic>)['points'] ?? 0;
      } else {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({'points': 0});
        return 0;
      }
    } catch (e) {
      return -1;
    }
  }

  Future<void> updateUserPoints(String userId, int newPoints) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'points': newPoints
      });
    } catch (e) {
      if (e is FirebaseException && e.code == 'not-found') {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'points': newPoints,
        });
      } else {
        print('Error updating user points: $e');
        rethrow;
      }
    }
  }

  Future<void> recordPointsTransaction(String userId, int pointsAdded) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).collection('pointsTransactions').add({
      'pointsAdded': pointsAdded,
      'timestamp': FieldValue.serverTimestamp(),
      'rewardTitle': null,
    });
  }
}

