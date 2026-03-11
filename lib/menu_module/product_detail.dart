import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/product.dart';
import '../cart_module/cart.dart';

/// Helper that picks between network and Base64 image data
Widget buildProductImage(String data) {
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }
  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class ProductDetail extends StatefulWidget {
  final Product product;
  const ProductDetail({super.key, required this.product});

  @override
  State<ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<ProductDetail> {
  int _quantity = 1;

  void successMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.roboto()),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();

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
          widget.product.name,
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
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('menuitems')
            .doc(widget.product.id)
            .snapshots(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.hasData || !snap.data!.exists) {
            return const Center(child: Text('Product not found'));
          }
          final data = snap.data!.data()!;
          final prod = Product.fromFirestore(data, snap.data!.id);
          final stock = prod.stock;


          final maxQty = stock > 0 ? stock : 1;
          if (_quantity > maxQty) _quantity = maxQty;
          if (_quantity < 1) _quantity = 1;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [

                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 300,
                    width: double.infinity,
                    child: buildProductImage(prod.image),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    prod.name,
                    style: GoogleFonts.roboto(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'RM${prod.price.toStringAsFixed(2)}',
                    style: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ingredients',
                    style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    children: prod.ingredients
                        .map((ing) => Chip(
                      backgroundColor: Colors.grey[100],
                      label: Text(ing, style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 16)),
                    ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Description',
                    style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  ),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: SingleChildScrollView(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        prod.description,
                        style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800])),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.remove_circle_outline, color: Colors.grey[800], size: 40),
                      onPressed: _quantity > 1
                          ? () =>
                          setState(() => _quantity--)
                          : null,
                    ),
                    Text(
                      '$_quantity',
                      style: GoogleFonts.roboto(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                    ),
                    IconButton(
                      icon: Icon(Icons.add_circle_outline, color: Colors.grey[800], size: 40),
                      onPressed: _quantity < stock
                          ? () =>
                          setState(() => _quantity++)

                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                ElevatedButton.icon(
                  onPressed: stock > 0
                      ? () {
                    cart.addItem(prod, _quantity);
                    Navigator.of(context).pop();
                    successMessage('Added $_quantity ${prod.name} into your cart.');
                    setState(() => _quantity = 1);
                  }
                      : null,
                  icon: Icon(Icons.shopping_cart, color: Colors.grey[300], size: 30),
                  label: Text('Add to Cart', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 110),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                ),
                const SizedBox(height: 25),
              ],
            ),
          );
        },
      ),
    );
  }
}