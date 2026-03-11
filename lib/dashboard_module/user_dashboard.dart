import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/user_app_drawer.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:yiqimakan/firestore_service.dart';
import 'package:intl/intl.dart';
import 'package:yiqimakan/product.dart';
import 'dart:convert';

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

Widget buildProductImage(String data) {
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }

  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class _UserDashboardState extends State<UserDashboard> {
  final Map<String, String> categoryImages = {
    'RM1.80': 'lib/images/sushi1.jpg',
    'RM2.80': 'lib/images/sushi2.jpg',
    'Beverages': 'lib/images/greentea.jpeg',
  };

  Widget _buildOrdersSection() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return const SizedBox();

    return StreamBuilder<QuerySnapshot>(
      stream: FirestoreService().getUserOrders(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              children: [
                Text('Error loading orders. $snapshot.error.toString()', style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800])),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: Text('Retry', style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800]))
                ),
              ],
            ),
          );
        }

        final orders = snapshot.data?.docs ?? [];

        if (orders.isEmpty) {
          return Center(child: Text('No pending orders.', style: TextStyle(fontSize: 20, color: Colors.grey[800])));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...orders.map((order) {
              final data = order.data() as Map<String, dynamic>;
              return _buildOrderCard(data, order.id);
            }),
          ],
        );
      },
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> data, String orderId) {
    final total = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final createdAt = data['createdAt'] != null
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();

    return Card(
      color: Colors.grey[100],
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text('Order#${orderId.substring(0, 6)}', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20, fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text(DateFormat('dd/MM/yyyy - hh:mm a').format(createdAt), style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 16)),
            Text('Ongoing', style: GoogleFonts.roboto(color: Colors.orange, fontSize: 14))
          ],
        ),
        trailing: Text('RM${total.toStringAsFixed(2)}', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 16, fontWeight: FontWeight.bold)),
        onTap: () => _showOrderDetails(context ,data),
      ),
    );
  }

  void _showOrderDetails(BuildContext context, Map<String, dynamic> data) {
    final total = (data['totalPrice'] as num?)?.toDouble() ?? 0.0;
    final items = (data['items'] as List?) ?? [];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Order Details',
          style: GoogleFonts.roboto(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800]),
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...items.map((item) {
                final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                final name = item['productName'] as String? ?? 'Unknown Item';
                final subtotal = ((item['price'] as num?) ?? 0) * qty;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text('$qty', style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(name, style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]), overflow: TextOverflow.ellipsis)
                            ),
                          ],
                        ),
                      ),
                      Text('RM${subtotal.toStringAsFixed(2)}', style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800]))
                    ],
                  ),
                );
              }),
              Divider(color: Colors.grey[500]),
              Text('Grandtotal: RM${total.toStringAsFixed(2)}', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20, fontWeight: FontWeight.bold))
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        title: Image.asset(
          'lib/images/sushi.png',
          height: 36,
          fit: BoxFit.contain,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.shopping_cart, color: Colors.grey[200]),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Our Special Products',
                    style: GoogleFonts.roboto(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800]))
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Special sushi to make you feel special.',
                    style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
              ),
            ),
            const SizedBox(height: 15),
            StreamBuilder<List<Product>>(
              stream: FirestoreService().streamDailySpecials(),
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final specials = snap.data!;
                return CarouselSlider(
                  options: CarouselOptions(
                    autoPlay: true,
                    enlargeCenterPage: true,
                    aspectRatio: 16 / 9,
                  ),
                  items: specials.map((p) =>
                      GestureDetector(onTap: () => Navigator.pushNamed(context, '/product_detail', arguments: p),
                      child: ClipRRect(borderRadius: BorderRadius.circular(8), child: buildProductImage(p.image)),
                    ),
                  ).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Menu Category',
                    style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800])),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Browse and search for your desired sushi.',
                    style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: categoryImages.length,
                itemBuilder: (context, index) {
                  final cat = categoryImages.keys.elementAt(index);
                  final imgPath = categoryImages.values.elementAt(index);
                  return Container(
                    width: 150,
                    margin: const EdgeInsets.only(right: 16),
                    child: GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/menu_cat', arguments: cat),
                      child: Card(
                        color: Colors.grey[200],
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                              child: Image.asset(imgPath, height: 120, width: double.infinity, fit: BoxFit.cover),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(cat, style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800]))
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Your Current Order',
                    style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800])),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'View your current order here.',
                    style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
              ),
            ),
            const SizedBox(height: 15),
            _buildOrdersSection(),
          ],
        ),
      ),
    );
  }
}


