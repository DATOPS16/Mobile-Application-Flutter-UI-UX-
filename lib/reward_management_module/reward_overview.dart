import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'create_edit_reward.dart';
import 'package:yiqimakan/admin_app_drawer.dart';

class RewardOverview extends StatefulWidget {
  const RewardOverview({super.key});

  @override
  State<RewardOverview> createState() => _RewardOverviewState();
}

class _RewardOverviewState extends State<RewardOverview> {
  final searchCtrl = TextEditingController();
  late Stream<QuerySnapshot> rewardStream;

  bool onlyActive = false;

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  void searchRewards(String query) {
    setState(() {
      if (query.isEmpty) {
        rewardStream = firestore.collection('rewards').snapshots();
      } else {
        final searchQuery = query.toLowerCase();

        rewardStream = firestore.collection('rewards').snapshots().map((snapshot) {
          final filteredDocs = snapshot.docs.where((doc) {
            final title = doc['title'].toString().toLowerCase();
            return title.contains(searchQuery);
          }).toList();

          return snapshot;
        });
      }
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

  Widget base64Image(String base64String) {
    Uint8List bytes = base64Decode(base64String);
    return Image.memory(bytes, width: 60, height: 60, fit: BoxFit.cover);
  }

  Future<void> editReward(String rewardID) async {
    final doc = await firestore.collection('rewards').where('rewardID', isEqualTo: rewardID).get();
    if (doc.docs.isNotEmpty) {
      final rewardData = doc.docs.first.data();
      Navigator.push(context, MaterialPageRoute(
          builder: (context) => CreateEditReward(
            isEdit: true,
            rewardID: rewardID,
            title: rewardData['title'],
            description: rewardData['description'],
            pointsRequired: rewardData['pointsRequired'].toString(),
            quantity: rewardData['quantity'].toString(),
            imageUrl: rewardData['imageUrl'],
            documentID: doc.docs.first.id,
          ),
        ),
      );
    }
  }

  Future<void> deleteReward(String rewardID, String documentID) async {
    bool confirmDelete = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Delete Confirmation', style: GoogleFonts.roboto(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to delete this reward ?',
            style: GoogleFonts.roboto(color: Colors.grey[800]),
          ),
          actions: [
            TextButton(
              child: Text('Cancel', style: GoogleFonts.roboto(color: Colors.grey[800])),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: Text('Delete', style: GoogleFonts.roboto(color: Colors.red)),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );

    if (confirmDelete == true) {
      try {
        await firestore.collection('rewards').doc(documentID).delete();
        successMessage('Reward deleted successfully!');
      } catch (e) {
        errorMessage('$e');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    rewardStream = firestore.collection('rewards').snapshots();
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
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
        title: Text('Reward Overview',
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
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                labelText: 'Search Reward',
                labelStyle: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800)),
                prefixIcon: Icon(Icons.search, color: Colors.grey[800]),
              ),
              style: GoogleFonts.roboto(color: Colors.grey[800]),
              onChanged: (query) => searchRewards(query),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Switch(
                  value: onlyActive,
                  onChanged: (v) => setState(() => onlyActive = v),
                  activeColor: Colors.green,
                ),
                const SizedBox(width: 10),
                Text(
                  'Only display available rewards.',
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: rewardStream,
                builder: (ctx, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(child: Text('No rewards found.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20)));
                  }

                  final docs = snapshot.data!.docs;
                  final searchLower = searchCtrl.text.toLowerCase();

                  final filteredRewards = docs.where((doc) {
                    final title = doc['title'].toString().toLowerCase();
                    final active = doc['isActive'] as bool? ?? true;

                    final matchesSearch = searchLower.isEmpty
                        ? true
                        : title.contains(searchLower);

                    final matchesActive = !onlyActive ? true : active;

                    return matchesSearch && matchesActive;
                  }).toList();

                  if (filteredRewards.isEmpty) {
                    return Center(child: Text('No matching rewards found.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20)));
                  }

                  return ListView.builder(
                    itemCount: filteredRewards.length,
                    itemBuilder: (ctx, i) {
                      final reward = filteredRewards[i];
                      final rewardID = reward['rewardID'];
                      final title = reward['title'];
                      final pointsRequired = reward['pointsRequired'];
                      final quantity = reward['quantity'];
                      final imageUrl = reward['imageUrl'];
                      final documentID = reward.id;
                      final isActive = reward['isActive'] ?? true;

                      return Card(
                        color: isActive ? Colors.grey[200] : Colors.grey[400],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl == null
                                  ? Icon(Icons.image, size: 50, color: Colors.grey[800])
                                  : base64Image(imageUrl),
                            ),
                          ),
                          title: Text(title, style: GoogleFonts.roboto(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey[800])),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              Text('Points: $pointsRequired', style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
                              Text('Quantity: $quantity', style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit, color: Colors.grey[800]),
                                onPressed: () => editReward(rewardID),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () => deleteReward(rewardID, documentID),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CreateEditReward()),
          );
        },
        backgroundColor: Color.fromARGB(255, 138, 60, 55),
        child: Icon(Icons.add, color: Colors.grey[300]),
      ),
    );
  }
}