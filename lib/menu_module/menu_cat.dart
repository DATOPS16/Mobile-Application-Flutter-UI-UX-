import 'package:flutter/material.dart';
import 'package:yiqimakan/firestore_service.dart';
import 'package:yiqimakan/product.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';

Widget buildProductImage(String data) {
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }
  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class MenuCat extends StatelessWidget {
  final String categoryFilter;
  const MenuCat({required this.categoryFilter, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder:
              (context) => IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.grey[300]),
                onPressed: () => Navigator.pop(context),
              ),
        ),
        centerTitle: true,
        title: Text(
          categoryFilter,
          style: GoogleFonts.roboto(
            color: Colors.grey[300],
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.shopping_cart, color: Colors.grey[200]),
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Product>>(
        stream: FirestoreService().streamProductsByCategory(categoryFilter),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snap.data!;
          if (items.isEmpty) {
            return Center(child: Text('No items in $categoryFilter category.', style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800])));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: items.length,
            itemBuilder: (ctx, i) {
              final p = items[i];
              return GestureDetector(
                onTap: () => Navigator.pushNamed(ctx, '/product_detail', arguments: p),
                child: Card(
                  color: Colors.grey[200],
                  elevation: 3,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: buildProductImage(p.image),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p.name,
                          style: GoogleFonts.roboto(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey[800]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                            'RM${p.price.toStringAsFixed(2)}',
                            style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800])
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
