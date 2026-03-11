import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminAppDrawer extends StatelessWidget {
  const AdminAppDrawer({super.key});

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
            child: Text(
              'Administrator',
              style: GoogleFonts.roboto(
                  color: Colors.grey[200],
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Home', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.home),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/admin_dashboard');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Manage Order', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.pin),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/orders');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Manage User', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.person),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/user_list');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Manage Menu', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.book),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/menu_list');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Manage Ingredient', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.food_bank),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/ingredient_list');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Manage Reward', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.star),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/reward_overview');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20.0),
            title: Text('Logout', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            trailing: Icon(Icons.logout),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamedAndRemoveUntil(context, '/login', (Route<dynamic> route) => false);
            },
          ),
        ],
      ),
    );
  }
}