import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';

class CreateEditReward extends StatefulWidget {
  final bool isEdit;
  final bool? isActive;
  final String? rewardID;
  final String? title;
  final String? description;
  final String? pointsRequired;
  final String? quantity;
  final String? imageUrl;
  final String? documentID;

  const CreateEditReward({
    super.key,
    this.isEdit = false,
    this.rewardID,
    this.title,
    this.description,
    this.pointsRequired,
    this.quantity,
    this.imageUrl,
    this.documentID,
    this.isActive = true
  });

  @override
  State<CreateEditReward> createState() => _CreateEditRewardState();
}

class _CreateEditRewardState extends State<CreateEditReward> {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final pointCtrl = TextEditingController();
  final imgCtrl = TextEditingController();
  final quantityCtrl = TextEditingController();
  File? img;
  String? base64ImageString;
  bool isActive = true;

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      titleCtrl.text = widget.title ?? '';
      descCtrl.text = widget.description ?? '';
      pointCtrl.text = widget.pointsRequired ?? '';
      quantityCtrl.text = widget.quantity ?? '';
      base64ImageString = widget.imageUrl;
      isActive = widget.isActive ?? true;
    }
  }

  Future<void> selectImage() async {
    final ImagePicker imgPicker = ImagePicker();
    final XFile? image = await imgPicker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        img = File(image.path);
        imgCtrl.text = image.path;
      });
    }
  }

  Future<String> getBase64Image() async {
    if (img != null) {
      List<int> imageBytes = await img!.readAsBytes();
      return base64Encode(imageBytes);
    }
    return base64ImageString ?? '';
  }

  Future<String> generateRewardID() async {
    if (widget.isEdit) return widget.rewardID!;

    DocumentSnapshot counterDoc = await firestore.collection('counter').doc('rewardIDCounter').get();

    int currentId = 0;
    if (counterDoc.exists) {
      currentId = counterDoc['lastID'] ?? 0;
    }

    String newId = 'RW${(currentId + 1).toString().padLeft(3, '0')}';

    await firestore.collection('counter').doc('rewardIDCounter').set({
      'lastID': currentId + 1,
    });

    return newId;
  }

  Future<void> createReward() async {
    String title = titleCtrl.text;
    String description = descCtrl.text;
    String pointsString = pointCtrl.text;
    String quantityString = quantityCtrl.text;

    if (title.isEmpty || description.isEmpty || pointsString.isEmpty || quantityString.isEmpty) {
      errorMessage('Ensure no empty fields.');
      return;
    }

    if (!isNum(pointsString) || !isNum(quantityString)) {
      errorMessage('Points and quantity must be valid numbers.');
      return;
    }

    int pointsRequired = int.parse(pointsString);
    int quantity = int.parse(quantityString);

    if (pointsRequired < 100) {
      errorMessage('Points required must be at least 100.');
      return;
    }

    if (quantity < 10) {
      errorMessage('Reward quantity must be at least 10.');
      return;
    }

    String base64Image = await getBase64Image();
    if (base64Image.isEmpty) {
      errorMessage('Select an image.');
      return;
    }

    var existingReward = await firestore.collection('rewards').where('title', isEqualTo: title).get();
    if (existingReward.docs.isNotEmpty) {
      errorMessage('A reward with this title already exists.');
      return;
    }

    String rewardId = await generateRewardID();

    try {
      await firestore.collection('rewards').add({
        'rewardID': rewardId,
        'title': title,
        'description': description,
        'pointsRequired': pointsRequired,
        'imageUrl': base64Image,
        'quantity': quantity,
        'isActive': isActive,
      });

      clearForm();
      successMessage('Reward created successfully!');
    } catch (e) {
      errorMessage('Error creating reward: $e');
    }
  }

  Future<void> updateReward() async {
    String title = titleCtrl.text;
    String description = descCtrl.text;
    String pointsString = pointCtrl.text;
    String quantityString = quantityCtrl.text;

    if (title.isEmpty || description.isEmpty || pointsString.isEmpty || quantityString.isEmpty) {
      errorMessage('Ensure no empty fields.');
      return;
    }

    if (!isNum(pointsString) || !isNum(quantityString)) {
      errorMessage('Points and quantity must be valid numbers.');
      return;
    }

    int pointsRequired = int.parse(pointsString);
    int quantity = int.parse(quantityString);

    if (pointsRequired < 100) {
      errorMessage('Points required must be at least 100.');
      return;
    }

    if (quantity < 10) {
      errorMessage('Reward quantity must be at least 10.');
      return;
    }

    String base64Image = await getBase64Image();
    if (base64Image.isEmpty && widget.imageUrl == null) {
      errorMessage('Select an image.');
      return;
    }

    try {
      final imageToUse = base64Image.isNotEmpty ? base64Image : widget.imageUrl;

      await firestore.collection('rewards').doc(widget.documentID).update({
        'title': title,
        'description': description,
        'pointsRequired': pointsRequired,
        'imageUrl': imageToUse,
        'quantity': quantity,
        'isActive': isActive,
      });

      successMessage('Reward updated successfully!');
    } catch (e) {
      errorMessage('Error updating reward: $e');
    }
  }

  void clearForm() {
    titleCtrl.clear();
    descCtrl.clear();
    pointCtrl.clear();
    quantityCtrl.clear();
    setState(() {
      img = null;
      base64ImageString = null;
    });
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

  bool isNum(String input) {
    final RegExp regExp = RegExp(r'^[0-9]+$');
    return regExp.hasMatch(input);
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
        title: Text(
          widget.isEdit ? 'Edit Reward' : 'Create Reward',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.title, color: Colors.grey[800]),
                labelText: 'Reward Title',
                labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
              ),
              style: GoogleFonts.roboto(color: Colors.grey[800]),
            ),
            SizedBox(height: 20),
            TextField(
              controller: descCtrl,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.description, color: Colors.grey[800]),
                labelText: 'Description',
                labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                alignLabelWithHint: false,
                contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              ),
              style: GoogleFonts.roboto(color: Colors.grey[800]),
              maxLines: 4,
              minLines: 3,
            ),
            SizedBox(height: 20),
            TextField(
              controller: pointCtrl,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.star, color: Colors.grey[800]),
                labelText: 'Points Required',
                labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
              ),
              style: GoogleFonts.roboto(color: Colors.grey[800]),
              keyboardType: TextInputType.number
            ),
            SizedBox(height: 20),
            TextField(
              controller: quantityCtrl,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.production_quantity_limits, color: Colors.grey[800]),
                labelText: 'Quantity Available',
                labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
              ),
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                keyboardType: TextInputType.number
            ),
            SizedBox(height: 20),
            GestureDetector(
              onTap: selectImage,
              child: Container(
                width: double.infinity,
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[200],
                ),
                child: img == null && base64ImageString == null
                    ? Center(child: Text('Select an Image',style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800])))
                    : ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: img != null
                      ? Image.file(img!, fit: BoxFit.cover)
                      : Image.memory(base64Decode(base64ImageString!), fit: BoxFit.cover),
                ),
              ),
            ),
            SizedBox(height: 20),
            Card(
              color: Colors.grey[200],
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Radio<bool>(
                              value: true,
                              groupValue: isActive,
                              onChanged: (value) => setState(() => isActive = value!),
                              activeColor: Colors.green,
                            ),
                            title: Text('Active', style: GoogleFonts.roboto(color: Colors.grey[800])),
                            onTap: () => setState(() => isActive = true),
                          ),
                        ),
                        SizedBox(width: 30),
                        Expanded(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Radio<bool>(
                              value: false,
                              groupValue: isActive,
                              onChanged: (value) => setState(() => isActive = value!),
                              activeColor: Colors.red,
                            ),
                            title: Text('Inactive', style: GoogleFonts.roboto(color: Colors.grey[800])),
                            onTap: () => setState(() => isActive = false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 70),
            ElevatedButton(
              onPressed: widget.isEdit ? updateReward : createReward,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color.fromARGB(255, 138, 60, 55),
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 120),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
              ),
              child: Text(
                widget.isEdit ? 'Save Changes' : 'Create Reward',
                style: GoogleFonts.roboto(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[300]
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}