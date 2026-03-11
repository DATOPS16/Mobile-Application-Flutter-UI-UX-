import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSending = false;

  static const String _restrictedEmail = "admin@gmail.com";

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
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() {
      _isSending = true;
    });

    if (_emailController.text.trim() == _restrictedEmail) {
      errorMessage('This email address is restricted from password reset.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailController.text.trim(),
      );
      setState(() => successMessage('A reset link has sent to your email. Please verify.'));
    } on FirebaseAuthException catch (e) {
      setState(() => errorMessage('$e.message'));
    } catch (_) {
      setState(() => errorMessage('Error sending password reset link to your email.'));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 50),
              Padding(
                padding: const EdgeInsets.all(50.0),
                child: Image.asset('lib/images/sushi.png',
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 130),
              TextFormField(
                controller: _emailController,
                decoration: _inputDeco(Icons.email, 'Email Address'),
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter your email.';
                  if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email.';
                  return null;
                },
              ),
              const SizedBox(height: 40),
              ElevatedButton(
                  onPressed: _sendResetLink,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 80),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                  child: Text('Send Reset Link', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[200]))
              ),
              const SizedBox(height: 5),
              TextButton(
                onPressed: () => Navigator.of(context).pushReplacementNamed('/login'),
                child: Text('Return to login.', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800])),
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