import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yiqimakan/admin_app_drawer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserList extends StatefulWidget {
  const UserList({super.key});

  @override
  State<UserList> createState() => _UserListState();
}

class _UserListState extends State<UserList> {
  void successMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.roboto()),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showUserDetailsDialog(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  'User Card Information',
                  style: GoogleFonts.roboto(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey[800])),
              ),
              const SizedBox(height: 20),
              _buildDetailRow('Name', data['name'] ?? ''),
              _buildDetailRow('Email', data['email'] ?? data['email1'] ?? '—'),
              _buildDetailRow('IC', data['icNumber'] ?? '—'),
              _buildDetailRow('Gender', data['gender'] ?? '—'),
              _buildDetailRow(
                'Joined Date',
                data['createdAt'] is Timestamp
                    ? (data['createdAt'] as Timestamp).toDate().toLocal().toString().split(' ')[0]
                    : '—',
              ),
              _buildDetailRow('Points', (data['points'] ?? 0).toString()),
              _buildDetailRow('Status', (data['isLocked'] ?? false) ? 'Locked' : 'Active'),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(255, 138, 60, 55),
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  ),
                  child: Text('Close', style: GoogleFonts.roboto(color: Colors.grey[200], fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: RichText(
        text: TextSpan(
          style: GoogleFonts.roboto(color: Colors.grey[800]),
          children: [
            TextSpan(
              text: '$label: ',
              style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value, style: GoogleFonts.roboto(fontSize: 16)),
          ],
        ),
      ),
    );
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
        title: Text(
          'User List',
          style: GoogleFonts.roboto(
            color: Colors.grey[300],
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No users found.',
                style: GoogleFonts.roboto(color: Colors.grey[800], fontSize: 20),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.only(top: 20),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data()! as Map<String, dynamic>;
              final name = data['name'] ?? '';
              final icNumber = data['icNumber'] ?? '—';
              final isLocked = data['isLocked'] as bool? ?? false;

              return Card(
                color: Colors.grey[100],
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 25,
                        child: Icon(Icons.person, size: 25),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[800]),
                            ),
                            const SizedBox(height: 4),
                            RichText(
                              text: TextSpan(
                                style: GoogleFonts.roboto(color: Colors.grey[800]),
                                children: [
                                  TextSpan(
                                    text: 'IC: ',
                                    style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  TextSpan(text: '$icNumber', style: GoogleFonts.roboto(fontSize: 16)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline),
                        color: Colors.blue,
                        onPressed: () => _showUserDetailsDialog(data),
                        tooltip: 'View details',
                      ),
                      IconButton(
                        icon: Icon(
                          isLocked ? Icons.lock : Icons.lock_open,
                          color: isLocked ? Colors.red : Colors.green,
                        ),
                        tooltip: isLocked ? 'Unlock Account' : 'Lock Account',
                        onPressed: () async {
                          await doc.reference.update({'isLocked': !isLocked});
                          final msg = !isLocked
                              ? '$name account is locked.'
                              : '$name account is unlocked.';
                          successMessage(msg);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}