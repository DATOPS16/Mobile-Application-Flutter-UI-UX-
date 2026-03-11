import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:yiqimakan/dashboard_module/admin_dashboard.dart';
import 'package:yiqimakan/dashboard_module/user_dashboard.dart';
import 'package:yiqimakan/cart_module/cart_page.dart';
import '../cart_module/cart.dart';
import 'sign_up.dart';
import 'forgot_password.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _storage = const FlutterSecureStorage();

  bool _isLoading = false;
  bool _obscurePassword = true;

  static const _adminEmail = 'admin@gmail.com';
  static const _adminPass  = 'admin123';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final pass  = _passwordController.text;

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: pass);
      final uid = cred.user!.uid;

      if (email != _adminEmail || pass != _adminPass) {
        final docSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = docSnap.data();
        final locked = data?['isLocked'] as bool? ?? false;

        if (locked) {
          await FirebaseAuth.instance.signOut();
          setState(() {
            errorMessage('Unfortunately, your account has been locked. Please contact support.');
          });
          return;
        }

        await _storage.write(key: 'userID', value: uid);
        await _storage.write(key: 'email', value: data!['email'] as String);
        await _storage.write(key: 'name', value: data['name']  as String);
        await _storage.write(key: 'icNumber', value: data['icNumber'] as String);
        await _storage.write(key: 'gender', value: data['gender']  as String);
        await _storage.write(key: 'points', value: (data['points'] as int).toString());

        final imgUrl = data['imageUrl'] as String? ?? '';
        if (imgUrl.isNotEmpty) {
          await _storage.write(key: 'imageUrl', value: imgUrl);
        }
      }

      if (email == _adminEmail && pass == _adminPass) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        await Provider.of<CartProvider>(context, listen: false).initCart();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const UserDashboard()),
        );
      }
    }
    on FirebaseAuthException catch (e) {
      setState(() {
        switch (e.code) {
          case 'invalid-email':
            errorMessage('Enter a valid email address.');
            break;
          case 'user-not-found':
            errorMessage('This email address is not registered.');
            break;
          case 'wrong-password':
            errorMessage('Incorrect password entered.');
            break;
          default:
            errorMessage('$e.message');
        }
      });
    }
    catch (e) {
      setState(() => errorMessage('Unexpected error: $e'));
    }
    finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[300],
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(50.0),
                  child: Image.asset('lib/images/sushi.png',
                    width: 250,
                    height: 250,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 130),
                TextFormField(
                  controller: _emailController,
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
                  },
                ),
                const SizedBox(height: 15),
                TextFormField(
                  controller: _passwordController,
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotPassword())),
                    child: Text('Forgot password ?', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800]))),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 150),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                  child: Text('Sign In', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[200]))
                ),
                const SizedBox(height: 5),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SignUp())),
                  child: Text('Do not have an account ? Sign up here.', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[800])),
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

