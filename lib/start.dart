import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Start extends StatefulWidget {
  const Start({super.key});

  @override
  State<Start> createState() => _StartState();
}

class _StartState extends State<Start> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 138, 60, 55),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(height: 25),
            Text("YIQIMAKAN", style: GoogleFonts.roboto(fontSize: 25, color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 25),
            Padding(
              padding: const EdgeInsets.all(50.0),
              child: Image.asset('lib/images/sushi.png', width: 250, height: 250, fit: BoxFit.contain)
            ),
            const SizedBox(height: 25),
            Text("THE TASTE OF JAPANESE SUSHI", style: GoogleFonts.roboto(fontSize: 38, color: Colors.white)),
            const SizedBox(height: 10),
            Text("Feel the taste of the most popular Japanese sushi from anywhere and anytime here with us.",
              style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey[200], height: 2)
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(212, 135, 81, 77),
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 140),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40),),
              ),
              child: Text('Get Started', style: GoogleFonts.roboto(fontSize: 14, color: Colors.white))
            ),
          ],
        ),
      ),
    );
  }
}
