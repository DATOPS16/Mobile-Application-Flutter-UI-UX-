import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class CreateMenu extends StatefulWidget {
  const CreateMenu({super.key});

  @override
  State<CreateMenu> createState() => _CreateMenuState();
}

class _CreateMenuState extends State<CreateMenu> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _ingredientsController;

  String _selectedCategory = 'RM1.80';

  Uint8List? _imageBytes;
  String _imageBase64 = '';
  bool _isSaving = false;
  bool _isSpecial = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _priceController = TextEditingController();
    _ingredientsController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final bytes = await File(picked.path).readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageBase64 = base64Encode(bytes);
      });
    } catch (e) {
      errorMessage('Image pick failed: $e.');
    }
  }

  bool _validateIngredients(String input) {
    final numberRegex = RegExp(r'[0-9]');
    final ingredients = input.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);

    for (final ingredient in ingredients) {
      if (numberRegex.hasMatch(ingredient)) {
        errorMessage('Ingredients cannot contain numbers: "$ingredient"');
        return false;
      }
    }
    return true;
  }

  Future<void> _createMenuItem() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_imageBase64.isEmpty) {
      errorMessage('Select an image.');
      return;
    }

    // Add this validation check
    if (!_validateIngredients(_ingredientsController.text)) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final itemName = _nameController.text.trim();
      final querySnapshot = await FirebaseFirestore.instance
          .collection('menuitems')
          .where('name', isEqualTo: itemName)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        errorMessage('$itemName already exists!');
        return;
      }

      final doc = {
        'name': itemName,
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'category': _selectedCategory,
        'ingredients': _ingredientsController.text.trim()
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        'image': _imageBase64,
        'isSpecial': _isSpecial,
        'stock': 0,
        'created_at': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('menuitems').add(doc);

      _nameController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _ingredientsController.clear();
      setState(() {
        _imageBytes = null;
        _imageBase64 = '';
        _isSpecial = false;
      });

      successMessage('Menu item created successfully!');
    } on FirebaseException catch (e) {
      errorMessage('Firestore error: ${e.message}.');
    } catch (e) {
      errorMessage('Failed to create menu item: ${e.toString()}.');
    } finally {
      setState(() => _isSaving = false);
    }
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
        title: Text('Create Menu',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              GestureDetector(
                onTap: _imageBase64.isEmpty ? _pickImage : null,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _imageBytes != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                  )
                      : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                      Text('Select an Image',style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]))
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nameController,
                decoration: _inputDeco(Icons.fastfood, 'Item Name'),
                validator: (v) {
                  if (v == null || v.trim().length < 3) {
                    return 'Name must be at least 3 characters.';
                  }
                  return null;
                },
                style: GoogleFonts.roboto(color: Colors.grey[800])
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                decoration: _inputDeco(Icons.description, 'Description'),
                maxLines: 3,
                validator: (v) {
                  if (v == null || v.trim().length < 10) {
                    return 'Description must be at least 10 characters.';
                  }
                  return null;
                },
                style: GoogleFonts.roboto(color: Colors.grey[800])
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _priceController,
                decoration: _inputDeco(Icons.attach_money, 'Price (RM)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Enter a price.';
                  }

                  final n = double.tryParse(v);
                  if (n == null || n <= 0) {
                    return 'Price must be more than 0.';
                  }
                  return null;
                },
                style: GoogleFonts.roboto(color: Colors.grey[800])
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: _inputDeco(Icons.category, 'Category'),
                items: [
                  DropdownMenuItem(value: 'RM1.80', child: Text('RM1.80', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                  DropdownMenuItem(value: 'RM2.80', child: Text('RM2.80', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                  DropdownMenuItem(value: 'Beverages', child: Text('Beverages', style: GoogleFonts.roboto(color: Colors.grey[800]))),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategory = val);
                }
              ),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _ingredientsController,
                  decoration: _inputDeco(Icons.list, 'Ingredients (comma to separate)'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Enter the ingredients needed.';
                    }

                    final items = v.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);
                    if (items.isEmpty) {
                      return 'Please enter at least 1 ingredient.';
                    }

                    // Add this check
                    if (RegExp(r'[0-9]').hasMatch(v)) {
                      return 'Ingredients cannot contain numbers';
                    }
                    return null;
                  },
                  style: GoogleFonts.roboto(color: Colors.grey[800])
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber),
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
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSaving ? null : _createMenuItem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 138, 60, 55),
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                ),
                child: Text('Create Menu Item', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(IconData icon, String label) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.grey[800]),
      labelText: label,
      labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
    );
  }
}
