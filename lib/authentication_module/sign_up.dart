import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignUp extends StatefulWidget {
  const SignUp({super.key});

  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _icCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  String? _gender;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      final uid = cred.user!.uid;

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'role':        'customer',
        'createdAt':   FieldValue.serverTimestamp(),
        'email':       _emailCtrl.text.trim(),
        'name':        _nameCtrl.text.trim(),
        'icNumber':    _icCtrl.text.trim(),
        'gender':      _gender,
        'points':      0,
        'isLocked':    false,
      });

      if (mounted) Navigator.of(context).pop();

      successMessage('Account created successfully! Proceed to login.');
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          errorMessage('This email address has already been registered.');
          break;
        case 'invalid-email':
          errorMessage('Enter a valid email address.');
          break;
        case 'weak-password':
          errorMessage('Ensure your password contains at least 6 characters.');
          break;
        default:
          errorMessage('$e.message');
      }
    } catch (e) {
      errorMessage('Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _icCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Image.asset('lib/images/sushi.png',
                    width: 150,
                    height: 150,
                    fit: BoxFit.contain,
                  ),
                ),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: _inputDeco(Icons.person, 'Username'),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Enter your name.';
                    }
                    return null;
                  }
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _icCtrl,
                  decoration: _inputDeco(Icons.credit_card, 'IC Number (12 digits)'),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Enter your identity card number.';
                    }
                    if (!RegExp(r'^\d{12}$').hasMatch(v)) {
                      return 'Identity card number must be 12 digits.';
                    }
                    return null;
                  }
                ),
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: _inputDeco(Icons.person_2_outlined, 'Gender'),
                  items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                  onChanged: (v) => setState(() => _gender = v),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Select your gender.';
                    }
                    return null;
                  }
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: _inputDeco(Icons.email, 'Email Address'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Enter your email address.';
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
                      return 'Enter a valid email address.';
                    }
                    return null;
                  }
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _passwordCtrl,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                    labelText: 'Password',
                    labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                    border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                    suffixIcon: IconButton(
                        color: Colors.grey[800],
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword)),
                  ),
                  obscureText: _obscurePassword,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Enter your password.';
                    }
                    if (v.length < 6) {
                      return 'Ensure your password contains at least 6 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _confirmCtrl,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                    labelText: 'Confirm Password',
                    labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                    border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                    suffixIcon: IconButton(
                        color: Colors.grey[800],
                        icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword)),
                  ),
                  obscureText: _obscureConfirmPassword,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Reconfirm your password.';
                    }
                    if (v.length < 6) {
                      return 'Ensure your password contains at least 6 characters.';
                    }
                    if (v != _passwordCtrl.text) {
                      return 'Both of your password fields does not match.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                    onPressed: _signUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color.fromARGB(255, 138, 60, 55),
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 110),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                    ),
                    child: Text('Create Account', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[200]))
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Return to login.', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                ),
              ],
            ),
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
