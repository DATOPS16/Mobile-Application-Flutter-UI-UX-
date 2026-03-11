import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/user_app_drawer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:yiqimakan/authentication_module/login.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final _auth = FirebaseAuth.instance;
  final _fs = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _icCtrl = TextEditingController();
  final TextEditingController _passwordForDeleteCtrl = TextEditingController();

  String? _gender;
  String? _email;

  bool _loading = true;
  bool _saving  = false;
  bool _obscurePassword = true;

  static const _genders = ['Male', 'Female', 'Other'];

  @override
  void dispose() {
    _passwordForDeleteCtrl.dispose();
    _emailCtrl.dispose();
    _nameCtrl.dispose();
    _icCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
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

  Future<void> _loadProfile() async {
    final user = _auth.currentUser!;
    final doc  = await _fs.collection('users').doc(user.uid).get();

    setState(() {
      _emailCtrl.text   = user.email ?? '';
      _nameCtrl.text = doc.data()?['name'] ?? '';
      _icCtrl.text = doc.data()?['icNumber'] ?? '';
      _gender = doc.data()?['gender'] ?? _genders.first;
      _loading = false;
    });
  }

  Future<void> _deleteAccount(String password) async {
    setState(() => _saving = true);
    final user = _auth.currentUser!;
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);
      await _fs.collection('users').doc(user.uid).delete();
      await user.delete();

      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Login()), (route) => false);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        errorMessage('Password entered is incorrect.');
      } else if (e.code == 'requires-recent-login') {
        errorMessage('Please sign in again before deleting your account.');
      } else {
        errorMessage('Deletion failed: $e.message');
      }
    } catch (e) {
      errorMessage('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final passwordCtrl = TextEditingController();
    final shouldDelete = await showDialog<bool>(context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[200],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 15),
            Text(
              'Account Deletion Confirmation',
              style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Please enter your password to permanent delete your account.',
              style: GoogleFonts.roboto(fontSize: 16, color: Colors.grey[800]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: passwordCtrl,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                labelText: 'Password',
                labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12))
              ),
              style: GoogleFonts.roboto(),
            ),
            const SizedBox(height: 15),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.grey[800])),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
          ),
        ],
      ),
    );
    if (shouldDelete == true) {
      await _deleteAccount(passwordCtrl.text.trim());
    }
    passwordCtrl.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final user = _auth.currentUser!;
    final updates = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'icNumber': _icCtrl.text.trim(),
      'gender': _gender,
    };

    try {
      await _fs.collection('users').doc(user.uid).set(updates, SetOptions(merge: true));
      successMessage('Profile saved successfully!');
    } catch (e) {
      errorMessage('Failed: ${e.toString()}');
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final shouldChange = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.grey[200],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        content: SizedBox(
          width: double.maxFinite,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 15),
                Text(
                  'Change Password',
                  style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: oldCtrl,
                  decoration: InputDecoration(
                      prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                      labelText: 'Old Password',
                      labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                      border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12))
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your current password.' : null,
                  style: GoogleFonts.roboto(),
                ),
                const SizedBox(height: 8),
                TextFormField(
                    controller: newCtrl,
                    decoration: InputDecoration(
                        prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                        labelText: 'New Password',
                        labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                        border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12))
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Enter a new password.';
                      if (v.length < 6) return 'Ensure new password contains at least 6 characters.';
                      return null;
                    },
                    style: GoogleFonts.roboto()
                ),
                const SizedBox(height: 8),
                TextFormField(
                    controller: confirmCtrl,
                    decoration: InputDecoration(
                        prefixIcon: Icon(Icons.lock, color: Colors.grey[800]),
                        labelText: 'Confirm New Password',
                        labelStyle: GoogleFonts.roboto(color: Colors.grey[800]),
                        border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12))
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Please reconfirm your password.';
                      if (v.length < 6) return 'Please ensure your password contains at least 6 characters.';
                      if (v != newCtrl.text) return 'Both of your password fields does not match.';
                      return null;
                    },
                    style: GoogleFonts.roboto()
                ),
                const SizedBox(height: 15),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.grey[800])),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: Text('Update', style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: Colors.red)),
          ),
        ],
      ),
    );
    if (shouldChange == true) {
      await _changePassword(oldCtrl.text.trim(), newCtrl.text.trim());
    }
    oldCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _changePassword(String oldPwd, String newPwd) async {
    setState(() => _saving = true);
    try {
      final user = _auth.currentUser!;
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPwd,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPwd);
      successMessage('Password updated successfully');
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'wrong-password':
          errorMessage('Old password entered is incorrect.');
          break;
        case 'weak-password':
          errorMessage('New password entered is too weak.');
          break;
        case 'requires-recent-login':
          errorMessage('Please log in again to change password.');
          break;
        default:
          errorMessage('Password change failed: $e.message');
      }
    } catch (e) {
      errorMessage('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: Text('Profile',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),
              TextFormField(
                controller: _emailCtrl,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[400],
                  prefixIcon: Icon(Icons.email, color: Colors.grey[800]),
                  border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                ),
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                enabled: false,
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: _icCtrl,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[400],
                  prefixIcon: Icon(Icons.credit_card, color: Colors.grey[800]),
                  border: OutlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade800), borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.number,
                style: GoogleFonts.roboto(color: Colors.grey[800]),
                enabled: false,
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: _nameCtrl,
                decoration: _inputDeco(Icons.person, 'Username'),
                validator: (v) => v == null || v.isEmpty ? 'Enter your username.' : null,
              ),
              const SizedBox(height: 25),
              DropdownButtonFormField<String>(
                value: _gender,
                decoration: _inputDeco(Icons.person_2_outlined, 'Gender'),
                items: _genders.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                onChanged: (v) => setState(() => _gender = v),
                validator: (v) => v == null ? 'Select a gender' : null,
              ),
              const SizedBox(height: 320),
              ElevatedButton(
                  onPressed: _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 110),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                  ),
                  child: Text('Save Changes', style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[200]))
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _showChangePasswordDialog,
                    child: Text('Change password ?', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 138, 60, 55))),
                  ),
                  TextButton(
                    onPressed: _confirmDelete,
                    child: Text('Delete account ?', style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 138, 60, 55))),
                  ),
                ],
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
