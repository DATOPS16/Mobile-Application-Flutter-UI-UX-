import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class CreateIngredient extends StatefulWidget {
  const CreateIngredient({super.key});

  @override
  State<CreateIngredient> createState() => _CreateIngredientState();
}

class _CreateIngredientState extends State<CreateIngredient> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  Uint8List? _imageBytes;
  String _imageBase64 = '';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _priceController = TextEditingController();
    _stockController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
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
      errorMessage('Image pick failed: $e');
    }
  }

  Future<void> _createIngredient() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_imageBase64.isEmpty) {
      errorMessage('Please pick an image.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final ingredientName = _nameController.text.trim();

      final querySnapshot = await FirebaseFirestore.instance.collection('ingredients').where('name', isEqualTo: ingredientName).limit(1).get();

      if (querySnapshot.docs.isNotEmpty) {
        errorMessage('$ingredientName is already exists.');
        return;
      }

      final doc = {
        'name': ingredientName,
        'price': double.parse(_priceController.text.trim()),
        'stock': int.parse(_stockController.text.trim()),
        'image': _imageBase64,
        'created_at': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('ingredients').add(doc);

      _nameController.clear();
      _priceController.clear();
      _stockController.clear();
      setState(() {
        _imageBytes = null;
        _imageBase64 = '';
      });

      successMessage('Ingredient created successfully!');
    } on FirebaseException catch (e) {
      errorMessage('Firestore error: ${e.message}');
    } catch (e) {
      errorMessage('Failed to create ingredient: ${e.toString()}');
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
        title: Text('Create Ingredient',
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
                onTap: _pickImage,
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
              const SizedBox(height: 25),
              TextFormField(
                controller: _nameController,
                decoration: _inputDeco(Icons.fastfood, 'Ingredient Name'),
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                validator: (v) {
                  if (v == null) {
                    return 'Enter an ingredient name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: _priceController,
                decoration: _inputDeco(Icons.attach_money, 'Price (RM)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Enter a price.';
                  }

                  final n = double.tryParse(v);
                  if (n == null || n <= 0) {
                    return 'Price entered must be more than 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: _stockController,
                decoration: _inputDeco(Icons.inventory, 'Stock Quantity'),
                keyboardType: TextInputType.number,
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                validator: (v) {
                  if (v == null) {
                    return 'Enter ingredient stock quantity.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 230),
              ElevatedButton(
                onPressed: _isSaving ? null : _createIngredient,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 138, 60, 55),
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 100),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                ),
                child: Text('Create Ingredient', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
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
