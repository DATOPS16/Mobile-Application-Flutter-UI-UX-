import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/admin_app_drawer.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'create_menu.dart';
import 'edit_menu.dart';

class MenuList extends StatefulWidget {
  const MenuList({super.key});

  @override
  State<MenuList> createState() => _MenuListState();
}

class _MenuListState extends State<MenuList> {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  bool _showLowStock = false;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void successMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, style: GoogleFonts.roboto()), backgroundColor: Colors.green));
    Navigator.pop(context);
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

  void _navigateToEditPage(BuildContext context, String? itemName) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EditMenu(initialItemName: itemName)));
  }

  void _navigateToCreatePage(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateMenu()));
  }

  Future<void> _deleteMenuItem(String itemId, String itemName) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Confirm Delete', style: GoogleFonts.roboto(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to delete $itemName ? This action cannot be undone.', style: GoogleFonts.roboto(color: Colors.grey[800])),
          actions: [
            TextButton(
              child: Text('Cancel', style: GoogleFonts.roboto(color: Colors.grey[800])),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text('Delete', style: GoogleFonts.roboto(color: Colors.red)),
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await _firestore.collection('menuitems').doc(itemId).delete();
                  successMessage('$itemName deleted successfully!');
                } catch (e) {
                  errorMessage('Error deleting $itemName: $e');
                }
              },
            ),
          ],
        );
      },
    );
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
        title: Text('Menu List',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(25, 25, 25, 0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade800),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade800),
                ),
                hintText: 'Enter Menu Item Name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _isSearching = false);
                  },
                ),
              ),
              onChanged: (v) => setState(() => _isSearching = v.isNotEmpty)
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Switch(
                  value: _showLowStock,
                  onChanged: (v) => setState(() => _showLowStock = v),
                  activeColor: Colors.green,
                ),
                const SizedBox(width: 10),
                Text(
                  'Only display low stock menu item (< 30).',
                   style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('menuitems').snapshots(),
                builder: (ctx, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snap.error}',
                        style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
                      ),
                    );
                  }
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  var docs = snap.data!.docs;
                  if (_isSearching) {
                    docs = docs.where((d) => (d['name'] as String).toLowerCase().contains(_searchController.text.toLowerCase())).toList();
                  }

                  if (_showLowStock) {
                    docs = docs.where((d) => (d['stock'] as int) < 30).toList();
                  }

                  if (docs.isEmpty) {
                    return Center(
                      child: Text('No menu items found.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20)),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (c, i) {
                      final data = docs[i].data() as Map<String, dynamic>;
                      return Card(
                        color: data['isSpecial'] ? Colors.amberAccent : Colors.grey[200],
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.grey[200],
                            backgroundImage:
                            (data['image'] != null &&
                                (data['image'] as String).isNotEmpty)
                                ? MemoryImage(
                              base64Decode(data['image'] as String),
                            )
                                : null,
                            child: (data['image'] == null ||
                                (data['image'] as String).isEmpty)
                                ? Icon(Icons.fastfood, color: Colors.grey[800])
                                : null,
                          ),
                          title: Text(
                            data['name'] as String,
                            style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.grey[800]),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['description'] as String,
                                style: GoogleFonts.roboto(color: Colors.grey[800]),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Stock: ${data['stock'] ?? 0}',
                                style: GoogleFonts.roboto(color: Colors.grey[800]),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                color: const Color.fromARGB(255, 138, 60, 55),
                                onPressed: () => _navigateToEditPage(context, data['name'] as String),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                color: Colors.red,
                                onPressed: () => _deleteMenuItem(docs[i].id, data['name'] as String),
                              ),
                            ],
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
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'edit',
            onPressed: () => _navigateToEditPage(context, null),
            backgroundColor: const Color.fromARGB(255, 138, 60, 55),
            child: Icon(Icons.edit, color: Colors.grey[300]),
          ),
          const SizedBox(height: 15),
          FloatingActionButton(
            heroTag: 'create',
            onPressed: () => _navigateToCreatePage(context),
            backgroundColor: const Color.fromARGB(255, 138, 60, 55),
            child: Icon(Icons.add, color: Colors.grey[300]),
          ),
        ],
      ),
    );
  }
}
