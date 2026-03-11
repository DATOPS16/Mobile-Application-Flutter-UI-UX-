import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'cart_module/cart.dart';

class UserAppDrawer extends StatelessWidget {
  const UserAppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Color.fromARGB(255, 138, 60, 55),
            ),
            child: Text('Welcome to YIQIMAKAN', style: GoogleFonts.roboto(color: Colors.grey[200], fontSize: 20, fontWeight: FontWeight.bold))
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Home', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.home),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/user_dashboard');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Profile', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.person),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/profile');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Menu', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.book),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/menu');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Order History', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.history),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/past_order');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Reward', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.star),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/reward');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Logout', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.logout),
            onTap: () async {
              await Provider.of<CartProvider>(context, listen: false).onLogout();
              Navigator.pop(context);
              Navigator.pushNamedAndRemoveUntil(context, '/login', (Route<dynamic> route) => false);
            },
          ),
        ],
      ),
    );
  }
}