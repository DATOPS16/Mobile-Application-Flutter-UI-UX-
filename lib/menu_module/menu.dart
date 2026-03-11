import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/user_app_drawer.dart';
import 'package:yiqimakan/firestore_service.dart';
import 'package:yiqimakan/product.dart';
import 'dart:convert';

class Menu extends StatefulWidget {
  final String? initialCategory;
  const Menu({super.key, this.initialCategory});

  @override
  State<Menu> createState() => _MenuState();
}

Widget buildProductImage(String data) {
  // If it looks like a URL, use network
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }
  // Otherwise assume it's Base64:
  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class _MenuState extends State<Menu> {
  late String selectedCategory;
  final List<String> categories = ['All', 'RM1.80', 'RM2.80', 'Beverages'];

  @override
  void initState() {
    super.initState();
    // Set initial category or default to 'All'
    selectedCategory = (widget.initialCategory != null && categories.contains(widget.initialCategory)) ? widget.initialCategory! : 'All';
  }

  @override
  Widget build(BuildContext context) {
    final service = FirestoreService();
    // Choose stream based on selectedCategory
    final Stream<List<Product>> productStream = selectedCategory == 'All' ? service.streamAllProducts() : service.streamProductsByCategory(selectedCategory);

    return Scaffold(
      backgroundColor: Colors.grey[300],
      drawer: const UserAppDrawer(),
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder:
              (context) => IconButton(
                icon: Icon(Icons.menu, color: Colors.grey[200]),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
        ),
        centerTitle: true,
        title: Text(
          'Menu',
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16),
            child: SizedBox(
              height: 80,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: categories.map((cat) {
                    final isSelected = cat == selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat, style: GoogleFonts.roboto(color: Colors.grey[800], fontWeight: FontWeight.bold, fontSize: 20)),
                        selected: isSelected,
                        onSelected: (_) => setState(() => selectedCategory = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: productStream,
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snap.hasData || snap.data!.isEmpty) {
                  return Center(
                    child: Text('No products in $selectedCategory category.', style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800]))
                  );
                }
                final products = snap.data!;
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: products.length,
                  itemBuilder: (ctx, i) {
                    final p = products[i];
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
          ),
        ],
      ),
    );
  }
}
