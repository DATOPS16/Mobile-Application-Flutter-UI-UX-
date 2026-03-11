import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';

class Payment extends StatefulWidget {
  const Payment({super.key});

  @override
  State<Payment> createState() => _PaymentState();
}

class _PaymentState extends State<Payment> {
  final _formKey = GlobalKey<FormState>();
  String? _cardNumber;
  String? _cardHolder;
  String? _expiryDate;
  String? _cvv;

  bool _dialogShown = false;

  @override
  Widget build(BuildContext context) {
    final args = (ModalRoute.of(context)!.settings.arguments as Map).cast<String, dynamic>();
    final paymentMethod = args['paymentMethod'] as String;

    if (paymentMethod == 'Cash' && !_dialogShown) {
      _dialogShown = true;
      Timer.run(() {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            backgroundColor: Colors.grey[200],
            contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Text(
                  'Cash Payment',
                  style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Please make your payment at the counter after having your meal by displaying your current order details.',
                  style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacementNamed(context, '/summary', arguments: args);
                },
                child: Text('OK', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
              ),
            ],
          ),
        );
      });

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
          title: Text('Credit Card Payment',
            style: GoogleFonts.roboto(
                color: Colors.grey[300],
                fontSize: 20,
                fontWeight: FontWeight.bold
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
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
        title: Text('Credit Card Payment',
          style: GoogleFonts.roboto(
              color: Colors.grey[300],
              fontSize: 20,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              TextFormField(
                decoration: _inputDecoration('Credit Card Number', Icons.credit_card),
                keyboardType: TextInputType.number,
                maxLength: 16,
                onChanged: (v) => _cardNumber = v,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter your card number.';
                  if (v.trim().length != 16 || int.tryParse(v) == null) {
                    return 'Credit card number must be 16 digits.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                decoration: _inputDecoration('Cardholder Name', Icons.person),
                maxLength: 30,
                onChanged: (v) => _cardHolder = v,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter your name.';
                  if (!RegExp(r'^[A-Za-z\s]+$').hasMatch(v.trim())) {
                    return 'Only letters and spaces allowed.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                decoration: _inputDecoration('Expiry Date (MM/YY)', Icons.calendar_today),
                keyboardType: TextInputType.datetime,
                maxLength: 5,
                onChanged: (v) => _expiryDate = v,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter your card expiry date.';
                  final parts = v.trim().split('/');
                  if (parts.length != 2) return 'Ensure you follow the format (MM/YY).';
                  final mm = int.tryParse(parts[0]);
                  final yy = int.tryParse(parts[1]);
                  if (mm == null || mm < 1 || mm > 12) return 'Invalid expiry month.';
                  if (yy == null) {
                    return 'Invalid year';
                  }
                  final now = DateTime.now();
                  final inputYear = 2000 + yy;
                  // First day of input month
                  final inputDate = DateTime(inputYear, mm, 1);
                  // First day of current month
                  final currentDate = DateTime(now.year, now.month, 1);
                  if (inputDate.isBefore(currentDate)) {
                    return 'Expiry date cannot be in the past';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                decoration: _inputDecoration('CVV', Icons.numbers),
                keyboardType: TextInputType.number,
                maxLength: 3,
                onChanged: (v) => _cvv = v,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter your card CVV number.';
                  if (v.trim().length != 3 || int.tryParse(v) == null) {
                    return 'Card CVV number must be 3 digits.';
                  }
                  return null;
                },
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState?.validate() ?? false) {
                    Navigator.pushReplacementNamed(
                      context,
                      '/summary',
                      arguments: {
                        ...args,
                        'cardNumber': _cardNumber,
                        'cardHolder': _cardHolder,
                        'expiryDate': _expiryDate,
                      },
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color.fromARGB(255, 138, 60, 55),
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 110),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                ),
                child: Text('Pay Now', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
              ),
              const SizedBox(height: 20),
            ],
          ),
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