import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:yiqimakan/cart_module/cart.dart';

class Checkout extends StatefulWidget {
  const Checkout({super.key});

  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  final _formKey = GlobalKey<FormState>();

  String? _orderType;
  String? _tableNumber;
  String? _paymentMethod;

  final _orderTypes = ['Dine In', 'Take Away'];
  final _paymentMethods = ['Cash', 'Credit Card'];

  @override
  Widget build(BuildContext context) {
    final isRewardOnly = Provider.of<CartProvider>(context, listen: false).isRewardOnlyCart;

    return Scaffold(
      backgroundColor: Colors.grey[300],
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 138, 60, 55),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.grey[300]),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          'Checkout',
          style: GoogleFonts.roboto(color: Colors.grey[300], fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isRewardOnly) ...[
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Type',
                          style: GoogleFonts.roboto(fontSize: 24, color: Colors.grey[800], fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: _orderTypes.map((t) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 24),
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: t,
                                    groupValue: _orderType,
                                    onChanged: (v) => setState(() {
                                      _orderType = v;
                                      _tableNumber = null;
                                    }),
                                  ),
                                  Text(
                                    t,
                                    style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800]),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        if (_orderType == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              'Please select your order type.',
                              style: GoogleFonts.roboto(fontSize: 14, color: Colors.red, fontWeight: FontWeight.bold),
                            ),
                          ),
                        if (_orderType == 'Dine In') ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            decoration: _inputDecoration('Table Number (1-20)'),
                            keyboardType: TextInputType.number,
                            onChanged: (v) => _tableNumber = v,
                            validator: (v) {
                              if (_orderType == 'Dine In') {
                                final n = int.tryParse(v ?? '');
                                if (n == null) return 'Enter a table number.';
                                if (n < 1 || n > 20) return 'Table number must be 1–20';
                              }
                              return null;
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Payment Method',
                          style: GoogleFonts.roboto(fontSize: 24, color: Colors.grey[800], fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: _paymentMethods.map((m) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 24),
                              child: Row(
                                children: [
                                  Radio<String>(
                                    value: m,
                                    groupValue: _paymentMethod,
                                    onChanged: (v) => setState(() => _paymentMethod = v),
                                  ),
                                  Text(
                                    m,
                                    style: GoogleFonts.roboto(fontSize: 20, color: Colors.grey[800],),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                        if (_paymentMethod == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              'Please select a payment method.',
                              style: GoogleFonts.roboto(fontSize: 14, color: Colors.red, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    final radiosOk = _orderType != null && _paymentMethod != null;
                    final formOk = _formKey.currentState?.validate() ?? false;
                    if (!radiosOk || !formOk) {
                      setState(() {});
                      return;
                    }

                    final args = <String, dynamic>{
                      'orderType': _orderType,
                      'tableNumber': _orderType == 'Dine In' ? _tableNumber : null,
                      'paymentMethod': _paymentMethod,
                    };

                    if (_paymentMethod == 'Cash') {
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
                    } else {
                      Navigator.pushNamed(context, '/payment', arguments: args);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 160),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                  child: Text('Next', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
                ),
                const SizedBox(height: 20),
              ] else ...[
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          textAlign: TextAlign.center,
                          'No payment needed for your reward-only cart.\nPlease proceed...',
                          style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800], fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    final args = <String, dynamic>{
                      'orderType': 'Reward Redemption',
                      'tableNumber': '-',
                      'paymentMethod': '-'
                    };
                    Navigator.pushReplacementNamed(context, '/summary', arguments: args);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 160),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                  child: Text('Next', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[300])),
                ),
                const SizedBox(height: 20),
              ]
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
    );
  }
}
