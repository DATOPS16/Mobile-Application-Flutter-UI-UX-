import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class EditMenu extends StatefulWidget {
  final String? initialItemName;

  const EditMenu({
    super.key,
    this.initialItemName,
  });

  @override
  State<EditMenu> createState() => _EditMenuState();
}

class _EditMenuState extends State<EditMenu> {
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockToAddController = TextEditingController();

  String _selectedCategory = 'RM1.80';
  Uint8List? _imageBytes;
  String _imageBase64 = '';

  bool? _itemFound;
  String? _documentId;
  String _image = '';
  List<String> _ingredients = [];
  int _currentStock = 0;
  bool _isLoading = false;
  bool _isSpecial = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();

    if (widget.initialItemName != null &&
        widget.initialItemName!.trim().isNotEmpty) {
      _searchController.text = widget.initialItemName!.trim();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchItem();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockToAddController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageBase64 = base64Encode(bytes);
    });
  }

  Future<void> _searchItem() async {
    final itemName = _searchController.text.trim();
    if (itemName.isEmpty) return;

    setState(() {
      _isLoading = true;
      _itemFound = null;
    });

    try {
      final query = await _firestore.collection('menuitems').where('name', isEqualTo: itemName).limit(1).get();

      if (query.docs.isNotEmpty) {
        final doc = query.docs.first;
        final data = doc.data();

        setState(() {
          _documentId = doc.id;
          _itemFound = true;
          _nameController.text = data['name'] ?? '';
          _descriptionController.text = data['description'] ?? '';
          _priceController.text = data['price']?.toString() ?? '0.0';
          _image = data['image'] ?? '';
          _selectedCategory = data['category'] as String? ?? 'RM1.80';
          _ingredients = List<String>.from(data['ingredients'] ?? []);
          _currentStock = data['stock'] ?? 0;
          _isSpecial = data['isSpecial'] ?? false;
        });

        successMessage('Menu item is found!');
      } else {
        setState(() => _itemFound = false);
        errorMessage('Menu item not found.');
      }
    } catch (e) {
      setState(() => _itemFound = false);
      errorMessage('Error searching: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateMenuItem() async {
    if (_documentId == null) return;

    setState(() => _isLoading = true);

    try {
      await _firestore.collection('menuitems').doc(_documentId).update({
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'category': _selectedCategory,
        'ingredients': _ingredients,
        'isSpecial': _isSpecial,
      });

      successMessage('Menu item updated successfully!');
    } catch (e) {
      errorMessage('Error updating item: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _makeSushi() async {
    if (_documentId == null) return;

    final quantity = int.tryParse(_stockToAddController.text) ?? 0;
    if (quantity <= 0) {
      errorMessage('Enter a valid quantity.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final insufficient = await _checkIngredientStock(quantity);
      if (insufficient.isNotEmpty) {
        errorMessage('Insufficient stock: ${insufficient.join('\n')}.');
        return;
      }

      for (var ingredient in _ingredients) {
        await _deductIngredient(ingredient, quantity);
      }

      await _firestore.collection('menuitems').doc(_documentId).update({
        'stock': FieldValue.increment(quantity),
      });

      setState(() {
        _currentStock += quantity;
        _stockToAddController.clear();
      });

      successMessage('Successfully made $quantity sushi!');
    } catch (e) {
      errorMessage(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<List<String>> _checkIngredientStock(int quantity) async {
    final insufficient = <String>[];
    for (var ingredient in _ingredients) {
      try {
        final query = await _firestore.collection('ingredients').where('name', isEqualTo: ingredient).limit(1).get();

        if (query.docs.isEmpty) {
          insufficient.add('• $ingredient is not found.');
          continue;
        }

        final currentStock = query.docs.first['stock'] ?? 0;
        if (currentStock < quantity) {
          insufficient.add(
              '• $ingredient available is $currentStock but $quantity needed.');
        }
      } catch (e) {
        insufficient.add('• $ingredient ${e.toString()}.');
      }
    }
    return insufficient;
  }

  Future<void> _deductIngredient(String ingredient, int quantity) async {
    final query = await _firestore.collection('ingredients').where('name', isEqualTo: ingredient).limit(1).get();

    if (query.docs.isEmpty) {
      errorMessage('$ingredient is not found.');
    }

    await query.docs.first.reference.update({
      'stock': FieldValue.increment(-quantity),
    });
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.grey[300]),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        centerTitle: true,
        title: Text('Edit Menu',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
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
                  onPressed: () => _searchController.clear(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4.0, left: 12.0),
              child: Text(
                  'Note: Capitalize first letters (eg. "Egg Sushi").',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 12, fontStyle: FontStyle.italic, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: _isLoading ? null : _searchItem,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color.fromARGB(255, 138, 60, 55),
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 148),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text('Search', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
            ),
            const SizedBox(height: 20),

            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: Colors.white)),

            if (_itemFound == true) ...[
              Divider(color: Colors.grey[500]),
              const SizedBox(height: 20),

              Expanded(
                child: ListView(
                  children: [
                    const SizedBox(height: 15),
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[200],
                          image: DecorationImage(
                            fit: BoxFit.cover,
                            image: _imageBytes != null
                                ? MemoryImage(_imageBytes!)
                                : (_image.isNotEmpty
                                ? MemoryImage(base64Decode(_image))
                                : AssetImage('assets/placeholder.png') as ImageProvider),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    TextFormField(
                        controller: _nameController,
                        decoration: _inputDecoration('Item Name', Icons.fastfood),
                        style: GoogleFonts.roboto(color: Colors.grey[800])
                    ),
                    const SizedBox(height: 25),
                    TextFormField(
                        controller: _descriptionController,
                        decoration: _inputDecoration('Description', Icons.description),
                        maxLines: 3,
                        style: GoogleFonts.roboto(color: Colors.grey[800])
                    ),
                    const SizedBox(height: 25),
                    TextFormField(
                        controller: _priceController,
                        decoration: _inputDecoration('Price (RM)', Icons.attach_money),
                        keyboardType: TextInputType.number,
                        style: GoogleFonts.roboto(color: Colors.grey[800])
                    ),
                    const SizedBox(height: 25),
                    DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: _inputDecoration('Category', Icons.category),
                        items: [
                          DropdownMenuItem(value: 'RM1.80', child: Text('RM1.80', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                          DropdownMenuItem(value: 'RM2.80', child: Text('RM2.80', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                          DropdownMenuItem(value: 'Beverages', child: Text('Beverages', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedCategory = val);
                        }
                    ),
                    const SizedBox(height: 25),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber),
                          const SizedBox(width: 10),
                          Text('Special Sushi Item', style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800])),
                          const Spacer(),
                          Switch(
                            value: _isSpecial,
                            onChanged: (value) => setState(() => _isSpecial = value),
                            activeColor: Colors.green,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[800]),
                        children: [
                          TextSpan(
                            text: 'Ingredients: ',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: _ingredients.join(', '),
                            style: const TextStyle(fontWeight: FontWeight.normal),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[800]),
                        children: [
                          TextSpan(
                            text: 'Current Stock: ',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: _currentStock.toString(),
                            style: const TextStyle(fontWeight: FontWeight.normal),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Divider(color: Colors.grey[500]),
                    const SizedBox(height: 20),
                    Card(
                      color: Colors.grey[200],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Add ${_nameController.text} Stock', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.grey[800])),
                            const SizedBox(height: 15),
                            TextFormField(
                                controller: _stockToAddController,
                                decoration: _inputDecoration('Enter Quantity to Make', Icons.production_quantity_limits),
                                keyboardType: TextInputType.number,
                                style: GoogleFonts.roboto(color: Colors.grey[800])
                            ),
                            const SizedBox(height: 25),
                            ElevatedButton(
                              onPressed: _isLoading ? null : _makeSushi,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color.fromARGB(255, 138, 60, 55),
                                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 100),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                                minimumSize: const Size(double.infinity, 50),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : Text('Make Now', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
                            ),
                            const SizedBox(height: 15),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateMenuItem,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color.fromARGB(255, 138, 60, 55),
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 60),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                      ),
                      child: Text('Update Menu Item', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.grey[800]),
      labelText: label,
      labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
    );
  }
}