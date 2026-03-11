import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/user_app_drawer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:yiqimakan/product.dart';
import 'package:yiqimakan/firestore_service.dart';
import '/cart_module/cart.dart';

class PastOrder extends StatefulWidget {
  const PastOrder({super.key});

  @override
  State<PastOrder> createState() => _PastOrderState();
}

class _PastOrderState extends State<PastOrder> {
  void successMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, style: GoogleFonts.roboto()), backgroundColor: Colors.green));
  }

  void errorMessage(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Error', style: GoogleFonts.roboto(color: Colors.red, fontWeight: FontWeight.bold),),
          content: Text(message, style: GoogleFonts.roboto(color: Colors.grey[800])),
          actions: [
            TextButton(
              child: Text('OK', style: GoogleFonts.roboto(color: Colors.grey[800])),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildPastOrderCard(Map<String, dynamic> data, String orderId) {
    final total = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final createdAt = data['createdAt'] != null
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();
    final items = (data['items'] as List?) ?? [];

    return Card(
      color: Colors.grey[200],
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order#${orderId.substring(0, 6)}',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(
                  'RM${total.toStringAsFixed(2)}',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${createdAt.day}-${createdAt.month}-${createdAt.year}, ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}',
              style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
            ),
            Divider(height: 16, color: Colors.grey[800]),
            ...items.take(2).map((item) {
              final qty = (item['quantity'] as num?)?.toInt() ?? 0;
              final name = item['productName'] as String? ?? '';
              final price = (item['price'] as num?)?.toDouble() ?? 0.0;
              final subtotal = price * qty;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '$qty',
                        style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[800], fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Text(
                          name,
                          style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[800]),
                        ),
                      ),
                      Text(
                        'RM${subtotal.toStringAsFixed(2)}',
                        style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                      ),
                    ],
                  ),
                ],
              );
            }),
            if (items.length > 2)
              Text(
                'and ${items.length - 2} more...',
                style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
              ),
            const SizedBox(height: 15),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _reorderItems(items),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 138, 60, 55),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 30),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                ),
                icon: Icon(Icons.replay, size: 20, color: Colors.grey[300]),
                label: Text('Reorder', style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[300])),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorderItems(List items) async {
    Widget buildItemList() {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: items.map((item) {
          final name = item['productName'] as String? ?? '';
          final qty = (item['quantity'] as num?)?.toInt() ?? 0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  name,
                  style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
                ),
                Text(
                  'x$qty',
                  style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800], fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }).toList(),
      );
    }

    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[200],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        title: Text(
          'Reorder Confirmation',
          style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Do you want to reorder these items ?',
              style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800], fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            buildItemList(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Reorder',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.green),
            ),
          ),
        ],
      ),
    );

    if (!confirm) return;

    final cart = Provider.of<CartProvider>(context, listen: false);
    final firestore = FirebaseFirestore.instance;

    for (var item in items) {
      final prodId = item['productId'] as String;
      final qty = (item['quantity'] as num).toInt();
      final doc = await firestore.collection('menuitems').doc(prodId).get();
      final stock = (doc.data()?['stock'] as num?)?.toInt() ?? 0;
      if (stock < qty) {
        errorMessage('Insufficient stock for "${item['productName']}".');
        return;
      }
    }

    for (var item in items) {
      final prodId = item['productId'] as String;
      final qty = (item['quantity'] as num).toInt();

      final prodDoc = await firestore.collection('menuitems').doc(prodId).get();
      final prodData = prodDoc.data()!;

      final product = Product.fromFirestore(prodData, prodId);
      cart.addItem(product, qty);
    }

    successMessage('All items added into cart successfully!');
    Navigator.pushNamed(context, '/cart');
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: Colors.grey[300],
      drawer: const UserAppDrawer(),
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.grey[200]),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        centerTitle: true,
        title: Text('Past Order',
          style: GoogleFonts.roboto(color: Colors.grey[300], fontSize: 20, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.shopping_cart, color: Colors.grey[200]),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: userId == null
          ? const Center(child: Text('Ensure you are logged in.'))
          : Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirestoreService()
              .getUserPastOrders(userId),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Text('Error loading past orders:\n${snap.error}',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                  textAlign: TextAlign.center
                )
              );
            }
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return Center(
                child: Text('No past orders found.',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                  textAlign: TextAlign.center
                )
              );
            }
            return ListView(
              children: docs.map((doc) {
                final data = doc.data()! as Map<String, dynamic>;
                return _buildPastOrderCard(data, doc.id);
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}
