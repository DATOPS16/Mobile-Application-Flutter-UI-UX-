import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dashboard_module/user_dashboard.dart';
import 'auth_service.dart';
import 'authentication_module/login.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.user,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active) {
          final user = snapshot.data;

          if (user == null) {
            return const Login();
          }

          return FutureBuilder<bool>(
            future: authService.isEmailVerified(),
            builder: (context, emailSnapshot) {
              if (emailSnapshot.connectionState == ConnectionState.done) {
                if (emailSnapshot.data == true) {
                  return const UserDashboard();
                }
              }
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            },
          );
        }
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}