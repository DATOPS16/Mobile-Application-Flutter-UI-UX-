import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '/firestore_service.dart';
import '/cart_module/cart.dart';
import 'dart:convert';

Widget buildProductImage(String data) {
  if (data.startsWith('http')) {
    return Image.network(data, fit: BoxFit.cover, width: double.infinity);
  }
  final bytes = base64Decode(data);
  return Image.memory(bytes, fit: BoxFit.cover, width: double.infinity);
}

class Summary extends StatelessWidget  {
  const Summary({super.key});

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)!.settings.arguments as Map).cast<String, dynamic>();
    final cart = Provider.of<CartProvider>(context, listen: false);

    final String orderType = args['orderType'] as String;
    final String? tableNumber = args['tableNumber'] as String?;
    final String paymentMethod = args['paymentMethod'] as String;
    final String? cardNumber = args['cardNumber'] as String?;
    final String? cardHolder = args['cardHolder'] as String?;
    final String? expiryDate = args['expiryDate'] as String?;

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

    Future<void> _updateUserPoints(BuildContext context, double totalAmount) async {
      try {
        final userId = FirebaseAuth.instance.currentUser!.uid;
        final firestoreService = FirestoreService();
        final currentPoints = await firestoreService.getUserPoints(userId);

        final pointsToAdd = (totalAmount.truncate()) * 10;
        final newPoints = currentPoints + pointsToAdd;

        await firestoreService.updateUserPoints(userId, newPoints);

        await firestoreService.recordPointsTransaction(userId, pointsToAdd);

      } catch (e) {
        errorMessage('Error updating user points: $e.');
      }
    }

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
        title: Text('Summary',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: cart.items.values.map((item) {
                  final price = (item.product.price * item.quantity).toStringAsFixed(2);
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: buildProductImage(item.product.image),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'X${item.quantity}',
                            style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 14, fontWeight: FontWeight.bold)
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.product.name,
                              style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[800], fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'RM$price',
                            style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(color: Colors.grey[500]),
            Text.rich(
              TextSpan(
                style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 18),
                children: [
                  TextSpan(
                    text: 'Order Type: ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: orderType,
                    style: const TextStyle(fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
            if (orderType == 'Dine In' && tableNumber != null) ...[
              Text.rich(
                TextSpan(
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 18),
                  children: [
                    TextSpan(
                      text: 'Table Number: ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: tableNumber,
                      style: const TextStyle(fontWeight: FontWeight.normal),
                    ),
                  ],
                ),
              ),
            ],
            Text.rich(
              TextSpan(
                style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 18),
                children: [
                  TextSpan(
                    text: 'Payment Method: ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: paymentMethod,
                    style: const TextStyle(fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
            if (paymentMethod == 'Credit Card' && cardNumber != null) ...[
              Text.rich(
                TextSpan(
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 18),
                  children: [
                    TextSpan(
                      text: 'Card: ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: '•••• ${cardNumber.substring(cardNumber.length - 4)}',
                      style: const TextStyle(fontWeight: FontWeight.normal),
                    ),
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 18),
                  children: [
                    TextSpan(
                      text: 'Name: ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: cardHolder,
                      style: const TextStyle(fontWeight: FontWeight.normal),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Grandtotal: RM${cart.totalAmount.toStringAsFixed(2)}',
              style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 22, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async{
                final userId = FirebaseAuth.instance.currentUser!.uid;
                final cart = Provider.of<CartProvider>(context, listen: false);

                String text = '';
                String decisionNumber = '';

                if (tableNumber == null) {
                  decisionNumber = 'Take Away';
                } else {
                  decisionNumber = tableNumber;
                }

                await FirestoreService().saveOrder(
                  userId: userId,
                  items: cart.items.values.toList(),
                  totalPrice: cart.totalAmount,
                  tableNumber: decisionNumber
                );

                if (paymentMethod != '-') {
                  await _updateUserPoints(context, cart.totalAmount);
                }

                if (paymentMethod == 'Cash') {
                  text = 'Your order has been placed. Remember to pay at the counter later. Kindly wait for your meal to arrived.';
                } else if (paymentMethod == '-') {
                  text = 'Your reward redemption is preparing. Kindly wait and collect your reward at the counter.';
                } else {
                  text = 'Thank you for your payment. Your order has been placed. Kindly wait for your meal to arrived.';
                }

                cart.clear();
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    backgroundColor: Colors.grey[200],
                    contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 10),
                        Text(
                          'Order Placed',
                          style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          text,
                          style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    actionsAlignment: MainAxisAlignment.center,
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/user_dashboard', (r) => false),
                        child: Text('OK', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color.fromARGB(255, 138, 60, 55),
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 110),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
              ),
              child: Text('Confirm & Finish', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
