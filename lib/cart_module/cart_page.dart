import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../cart_module/cart.dart';

/// Helper that picks between network and Base64 image data
Widget buildProductImage(String data) {
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }
  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class Cart extends StatelessWidget {
  const Cart({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.grey[300]),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          'Cart',
          style: GoogleFonts.roboto(
            color: Colors.grey[300],
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Consumer<CartProvider>(
        builder: (context, cart, child) {
          final items = cart.items.values.toList();
          if (items.isEmpty) {
            return Center(
              child: Text(
                'Your cart is empty.',
                style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800]),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    final isReward = item.product.category == 'Rewards';

                    return Card(
                      color: Colors.grey[200],
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 2,
                      child: ListTile(
                        key: ValueKey(item.product.id),
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        leading: SizedBox(
                          width: 55,
                          height: 55,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: buildProductImage(item.product.image),
                          ),
                        ),
                        title: Text(
                          item.product.name,
                          style: GoogleFonts.roboto(
                              color: Colors.grey[800],
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'RM${(item.product.price * item.quantity).toStringAsFixed(2)}',
                          style:
                          GoogleFonts.roboto(color: Colors.grey[800], fontSize: 14),
                        ),
                        trailing: isReward
                          ? null
                          : SizedBox(
                            width: 160,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.remove, color: Colors.grey[800], size: 20),
                                  onPressed: () => cart.decrease(item.product.id),
                                ),
                                Text(
                                  '${item.quantity}',
                                  style: GoogleFonts.roboto(
                                      color: Colors.grey[800], fontSize: 12),
                                ),

                                IconButton(
                                  icon: Icon(Icons.add, color: Colors.grey[800], size: 20),
                                  onPressed: () async {
                                    // fetch current stock
                                    final doc = await FirebaseFirestore.instance
                                        .collection('menuitems')
                                        .doc(item.product.id)
                                        .get();
                                    final stock = (doc.data()?['stock'] as num?)?.toInt() ?? 0;
                                    if (stock > 0) {
                                      await cart.increase(item.product.id);
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Out of stock',
                                            style: GoogleFonts.roboto(),
                                          ),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red, size: 20),
                                  onPressed: () => cart.removeItem(item.product.id),
                                ),
                              ],
                            ),
                          ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Total: RM${cart.totalAmount.toStringAsFixed(2)}',
                  style: GoogleFonts.roboto(
                      color: Colors.grey[800],
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/checkout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 138, 60, 55),
                  padding:
                  const EdgeInsets.symmetric(vertical: 20, horizontal: 90),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(40)),
                ),
                child: Text(
                  'Proceed to Checkout',
                  style: GoogleFonts.roboto(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[300]),
                ),
              ),
              const SizedBox(height: 50),
            ],
          );
        },
      ),
    );
  }
}