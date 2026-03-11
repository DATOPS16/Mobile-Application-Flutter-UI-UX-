import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/admin_app_drawer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:yiqimakan/product.dart';
import 'package:yiqimakan/firestore_service.dart';
import '/cart_module/cart.dart';
import 'package:flutter/services.dart';

class Orders extends StatefulWidget {
  const Orders({super.key});

  @override
  State<Orders> createState() => _OrdersState();
}

class _OrdersState extends State<Orders> {
  String searchQuery = '';
  bool showTakeAwayOnly = false;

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

  Widget _buildAllOrdersCard(Map<String, dynamic> data, String orderId) {
    final total = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final createdAt = data['createdAt'] != null
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();
    final items = (data['items'] as List?) ?? [];
    final tableNumber = (data['tableNumber']);

    String decision = '';

    if (tableNumber.contains(RegExp(r'[0-9]'))) {
      decision = 'Table $tableNumber';
    } else {
      decision = tableNumber;
    }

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
            Text(
              decision,
              style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
            ),
            Divider(height: 16, color: Colors.grey[800]),
            ...items.map((item) {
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
            const SizedBox(height: 15),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _orderCompleted(orderId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 138, 60, 55),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 30),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                ),
                icon: Icon(Icons.thumb_up_alt, size: 20, color: Colors.grey[300]),
                label: Text('Mark Complete', style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[300])),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _orderCompleted(String orderId) async {
    try {
      bool confirm = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.grey[200],
          contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 15),
              Text(
                'Order Complete Confirmation',
                style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to mark "Order#${orderId.substring(0, 6)}" as completed ?',
                style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Complete', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.green)),
            ),
          ],
        ),
      );
      if (!confirm) return;

      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp()
      });

      successMessage('Order marked as completed successfully!');
    } catch (e) {
      errorMessage('Failed to complete order: ${e.toString()}.');
    }
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          hintText: 'Search Table Number',
          prefixIcon: Icon(Icons.search, color: Colors.grey[800]),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade800),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade800),
          ),
        ),
        onChanged: (value) {
          setState(() {
            searchQuery = value.toLowerCase();
          });
        },
      ),
    );
  }

  Widget _buildTakeawayToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Switch(
            value: showTakeAwayOnly,
            onChanged: (value) {
              setState(() {
                showTakeAwayOnly = value;
              });
            },
            activeColor: Colors.green,
          ),
          const SizedBox(width: 10),
          Text(
            'Only display take away orders.',
            style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  bool _shouldShowOrder(Map<String, dynamic> data) {
    final tableNumber = data['tableNumber']?.toString().toLowerCase() ?? '';
    final orderType = data['orderType']?.toString().toLowerCase() ?? '';

    if (searchQuery.isNotEmpty && !tableNumber.contains(searchQuery)) {
      return false;
    }

    if (showTakeAwayOnly) {
      return orderType == 'take away' || tableNumber == 'take away';
    }

    return true;
  }

  List<QueryDocumentSnapshot> filterAndSortOrders(List<QueryDocumentSnapshot> docs) {
    final filtered = docs.where((doc) {
      final data = doc.data()! as Map<String, dynamic>;
      return _shouldShowOrder(data);
    }).toList();

    filtered.sort((a, b) {
      final aData = a.data()! as Map<String, dynamic>;
      final bData = b.data()! as Map<String, dynamic>;
      final aDate = aData['createdAt'] as Timestamp;
      final bDate = bData['createdAt'] as Timestamp;
      return bDate.compareTo(aDate);
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      drawer: const AdminAppDrawer(),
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
        title: Text('Orders',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          _buildSearchBar(),
          const SizedBox(height: 5),
          _buildTakeawayToggle(),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirestoreService().getAllUserOrders(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                        child: Text('Error loading all orders:\n${snap.error}.',
                            style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                            textAlign: TextAlign.center
                        )
                    );
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Center(
                        child: Text('No active orders yet.',
                            style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                            textAlign: TextAlign.center
                        )
                    );
                  }

                  final filteredDocs = filterAndSortOrders(docs);

                  if (filteredDocs.isEmpty) {
                    return Center(
                        child: Text('No matching orders found.',
                            style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                            textAlign: TextAlign.center
                        )
                    );
                  }

                  return ListView(
                    children: filteredDocs.map((doc) {
                      final data = doc.data()! as Map<String, dynamic>;
                      return _buildAllOrdersCard(data, doc.id);
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}