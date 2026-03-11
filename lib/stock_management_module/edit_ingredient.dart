import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class EditIngredient extends StatefulWidget {
  final String? initialSearchTerm;
  const EditIngredient({super.key, this.initialSearchTerm});

  @override
  State<EditIngredient> createState() => _EditIngredientState();
}

class _EditIngredientState extends State<EditIngredient> {
  final _searchController      = TextEditingController();
  final _nameController        = TextEditingController();
  final _priceController       = TextEditingController();
  final _stockController       = TextEditingController();
  final _addStockController    = TextEditingController();
  final _reduceStockController = TextEditingController();

  Uint8List? _imageBytes;
  String _imageBase64 = '';
  String _image = '';

  bool  _searchAttempted = false;
  bool  _ingredientFound = false;
  String? _docId;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    if (widget.initialSearchTerm != null && widget.initialSearchTerm!.isNotEmpty) {
      _searchController.text = widget.initialSearchTerm!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _searchIngredient());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _addStockController.dispose();
    _reduceStockController.dispose();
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

  bool _validatePrice(String input) {
    if (input.isEmpty) {
      errorMessage('Price cannot be empty.');
      return false;
    }

    // Check for any alphabetic characters
    if (RegExp(r'[a-zA-Z]').hasMatch(input)) {
      errorMessage('Price cannot contain letters.');
      return false;
    }

    // Try to parse as double
    final price = double.tryParse(input);
    if (price == null) {
      errorMessage('Invalid price format.');
      return false;
    }

    // Check for negative numbers
    if (price < 0) {
      errorMessage('Price cannot be negative.');
      return false;
    }

    return true;
  }

  Future<void> _searchIngredient() async {
    final queryName = _searchController.text.trim();
    if (queryName.isEmpty) return;

    setState(() {
      _searchAttempted = false;
      _ingredientFound = false;
    });

    try {
      final query = await _firestore.collection('ingredients').where('name', isEqualTo: queryName).limit(1).get();

      _searchAttempted = true;
      if (query.docs.isNotEmpty) {
        final doc  = query.docs.first;
        final data = doc.data();
        _docId = doc.id;

        _nameController.text  = data['name']  ?? '';
        _priceController.text = (data['price']?.toString() ?? '');
        _stockController.text = (data['stock']?.toString() ?? '');
        _image = data['image'] ?? '';

        setState(() {
          _ingredientFound = true;
        });
      } else {
        setState(() {
          _ingredientFound = false;
        });
      }
    } catch (e) {
      setState(() {
        _searchAttempted = true;
        _ingredientFound = false;
      });
      errorMessage('Error fetching ingredient: $e');
    }
  }

  Future<void> _onSaveChanges() async {
    if (!_ingredientFound || _docId == null) return;

    // Add price validation before saving
    if (!_validatePrice(_priceController.text)) {
      return; // Stop if validation fails
    }

    final docRef = _firestore.collection('ingredients').doc(_docId);

    final addQty    = int.tryParse(_addStockController.text)    ?? 0;
    final reduceQty = int.tryParse(_reduceStockController.text) ?? 0;

    final updates = <String, dynamic>{
      'name':  _nameController.text.trim(),
      'price': double.parse(_priceController.text.trim()), // Now safe to parse
    };

    final netChange = addQty - reduceQty;
    if (netChange != 0) {
      updates['stock'] = FieldValue.increment(netChange);
    }

    try {
      await docRef.update(updates);
      successMessage('Changes saved successfully!');
      await _searchIngredient();
      _addStockController.clear();
      _reduceStockController.clear();
    } catch (e) {
      errorMessage('Save failed: $e');
    }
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
        title: Text('Edit Ingredient',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                hintText: 'Ingredient Name',
                prefixIcon: const Icon(Icons.search)
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _searchIngredient,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color.fromARGB(255, 138, 60, 55),
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 148),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
            ),
            child: Text('Search', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
          ),
          const SizedBox(height: 20),

          if (_searchAttempted && !_ingredientFound)
            Center(child: Text('Ingredient not found.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20))),
          const SizedBox(height: 10),

          if (_ingredientFound == true) ...[
            Divider(color: Colors.grey[500]),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  const SizedBox(height: 20),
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
                    decoration: _decoration(Icons.food_bank, 'Ingredient Name'),
                    style: GoogleFonts.roboto(color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 25),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration(Icons.attach_money, 'Price'),
                    style: GoogleFonts.roboto(color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 25),
                  Divider(color: Colors.grey[500]),
                  const SizedBox(height: 15),
                  Text('Current Stock', style: GoogleFonts.roboto(color: Colors.grey[800])),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _stockController,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[400],
                      prefixIcon: Icon(Icons.inventory, color: Colors.grey[800]),
                      labelText: '',
                      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                    ),
                    style: GoogleFonts.roboto(color: Colors.grey[800]),
                    enabled: false,
                  ),
                  const SizedBox(height: 25),
                  TextFormField(
                    controller: _addStockController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration(Icons.add, 'Enter Add Quantity'),
                    style: GoogleFonts.roboto(color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 25),
                  TextFormField(
                    controller: _reduceStockController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration(Icons.remove, 'Enter Reduce Quantity'),
                    style: GoogleFonts.roboto(color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: _onSaveChanges,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color.fromARGB(255, 138, 60, 55),
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 100),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text('Save Changes', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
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

  InputDecoration _decoration(IconData icon, String label) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.grey[800]),
      labelText: label,
      labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
    );
  }
}