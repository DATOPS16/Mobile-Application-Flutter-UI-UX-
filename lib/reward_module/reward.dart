import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:yiqimakan/user_app_drawer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:typed_data';
import 'dart:convert';
import '/cart_module/cart.dart';
import 'package:yiqimakan/product.dart';
import 'package:intl/intl.dart';

class Reward extends StatefulWidget {
  const Reward({super.key});

  @override
  State<Reward> createState() => _RewardState();
}

class _RewardState extends State<Reward> {
  final firestore = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;

  Widget base64Image(String base64String) {
    Uint8List bytes = base64Decode(base64String);
    return Image.memory(bytes, width: 60, height: 60, fit: BoxFit.cover);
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

  Future<void> showRewardInfo(String title, String description, String base64Str) {
    Uint8List bytes = base64Decode(base64Str);

    return showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[200],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            if (base64Str.isNotEmpty)
              ClipRRect(borderRadius: BorderRadius.circular(8),
                child: Image.memory(bytes, width: 150, height: 150, fit: BoxFit.cover),
              ),
            const SizedBox(height: 15),
            Text(
              title,
              style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> redeemReward({
    required String rewardDocID,
    required String title,
    required int cost,
  }) async {
    final user = auth.currentUser;
    if (user == null) {
      errorMessage('Please ensure you have already logged in.');
      return;
    }

    final userRef = firestore.collection('users').doc(user.uid);
    final rewardRef = firestore.collection('rewards').doc(rewardDocID);
    final redeemedRef = firestore.collection('redeemed');

    final userSnap = await userRef.get();
    final userPts = (userSnap.data()?['points'] ?? 0) as int;
    if (userPts < cost) {
      errorMessage('You do not have enough points to redeem this reward.');
      return;
    }

    final qr = await redeemedRef.where('userID', isEqualTo: user.uid).where('rewardTitle', isEqualTo: title).get();
    if (qr.docs.isNotEmpty) {
      final firstRedemption = qr.docs.first.data()['redeemDatetime'] as Timestamp;
      final formatter = DateFormat('dd/MM/yyyy HH:mm a');
      final formattedDate = formatter.format(firstRedemption.toDate());
      errorMessage('You redeemed this reward on $formattedDate.');
      return;
    }

    final rewardSnap = await rewardRef.get();
    final qty = (rewardSnap.data()?['quantity'] ?? 0) as int;
    if (qty <= 0) {
      errorMessage('This reward is currently out of stock.');
      return;
    }

    final batch = firestore.batch();
    batch.set(redeemedRef.doc(), {
      'userID': user.uid,
      'rewardTitle': title,
      'redeemDatetime': Timestamp.now(),
    });

    batch.set(userRef.collection('pointsTransactions').doc(), {
      'pointsAdded': cost,
      'timestamp': Timestamp.now(),
      'rewardTitle': title,
    });
    batch.update(userRef, {'points': FieldValue.increment(-cost)});
    batch.update(rewardRef, {'quantity': FieldValue.increment(-1)});
    await batch.commit();

    final rewardSnapAdd = await firestore.collection('rewards').doc(rewardDocID).get();
    final rawImageData = rewardSnapAdd.data()!['imageUrl'];
    final data = rewardSnapAdd.data()!;
    final rewardItem = Product(
        id: rewardDocID,
        name: data['title'] as String,
        image: rawImageData as String,
        description: data['description'] as String,
        ingredients: [],
        category: 'Rewards',
        price: 0.0,
        isSpecial: false,
        stock: 1
    );

    Provider.of<CartProvider>(context, listen: false).addReward(rewardItem, 1);
    successMessage('Reward redeemed and added to cart successfully!');
  }

  Future<void> showPointHistory() async {
    final user = auth.currentUser;
    if (user == null) return;

    final transactions = await firestore.collection('users').doc(user.uid).collection('pointsTransactions').orderBy('timestamp', descending: true).limit(5).get();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[200],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        title: Text(
          'Points History',
          style: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey[800]),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: transactions.docs.isEmpty
              ? Text(
            'No point transactions yet.',
            style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
          )
              : ListView.builder(
            shrinkWrap: true,
            itemCount: transactions.docs.length,
            itemBuilder: (context, index) {
              final data = transactions.docs[index].data();
              final points = data['pointsAdded'] as int;
              final date = (data['timestamp'] as Timestamp).toDate();
              final rewardTitle = data['rewardTitle'] as String?;

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  rewardTitle == null ? Icons.add : Icons.remove,
                  color: rewardTitle == null ? Colors.green : Colors.red,
                  size: 40,
                ),
                title: Text(
                  '$points Points',
                  style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: rewardTitle == null ? Colors.green : Colors.red),
                ),
                subtitle: rewardTitle != null
                    ? Text(
                  'Redeemed: $rewardTitle',
                  style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800]),
                )
                    : Text(
                  'Earned from Order',
                  style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800]),
                ),
                trailing: Text(
                  '${date.day}/${date.month}/${date.year}',
                  style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800]),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;
    if (user == null) {
      errorMessage('Please ensure you have already logged in.');
    }

    return Scaffold(
      backgroundColor: Colors.grey[300],
      drawer: const UserAppDrawer(),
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
        title: Text('Reward',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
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
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    'Reward Points',
                    style: GoogleFonts.roboto(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800]))
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  'Earn more points by making more orders with us.',
                  style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.grey[200],
            elevation: 4,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: firestore.collection('users').doc(user?.uid).snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const CircularProgressIndicator();
                        }
                        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
                          return Text('0', style: GoogleFonts.roboto(fontSize: 40, fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 138, 60, 55)));
                        }
                        final data = snapshot.data!.data()!;
                        final points = data['points'] ?? 0;
                        return Text('$points', style: GoogleFonts.roboto(fontSize: 40, fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 138, 60, 55)));
                      },
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: showPointHistory,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color.fromARGB(255, 138, 60, 55),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40),
                      ),
                    ),
                    icon: Icon(Icons.history, size: 20, color: Colors.grey[300]),
                    label: Text(
                        'History',
                        style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[300])
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'More Rewards',
                style: GoogleFonts.roboto(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800]))
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Explore more rewards and redeem your desired rewards.',
                style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: firestore.collection('rewards').where('isActive', isEqualTo: true).snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError || !snap.hasData || snap.data!.docs.isEmpty) {
                  return Center(
                    child: Text('No rewards available.', style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20))
                  );
                }

                final docs = snap.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data();
                    final title = data['title'] as String? ?? '';
                    final requiredPts = data['pointsRequired'] as int? ?? 0;
                    final description = data['description'] as String? ?? '';
                    final base64Str = data['imageUrl'] as String? ?? '';
                    final docID = docs[i].id;

                    return Card(
                      color: Colors.grey[200],
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => showRewardInfo(title, description, base64Str),
                              child: Icon(Icons.info_outline, color: Colors.blue)
                            ),
                            const SizedBox(width: 12),
                            if (base64Str.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: base64Image(base64Str),
                              )
                            else
                              Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey[200],
                                child:
                                Icon(Icons.image, color: Colors.grey[400]),
                              ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text('$requiredPts points', style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[800])),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => redeemReward(rewardDocID: docID, title: title, cost: requiredPts,),
                              child: Text('Redeem', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.green))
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
    );
  }
}