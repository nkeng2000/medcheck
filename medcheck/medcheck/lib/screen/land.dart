import 'dart:async';
import 'package:flutter/material.dart';
import 'package:medcheck/screen/land1.dart';

// --- Main Colors ---
const Color kPrimaryNavy = Color(0xFF1A1C5D);
const Color kBackground = Color(0xFFF8F9F9);
const Color kAccentTeal = Color(0xFF4DB6AC);

void main() => runApp(const MaterialApp(home: MedCheckSplash()));

// 1. SPLASH SCREEN (image_129c93.png)
class MedCheckSplash extends StatefulWidget {
  const MedCheckSplash({super.key});

  @override
  State<MedCheckSplash> createState() => _MedCheckSplashState();
}

class _MedCheckSplashState extends State<MedCheckSplash> {
  @override
  void initState() {
    super.initState();
    // Transition to Landing Page after 3 seconds
    Timer(const Duration(seconds: 4), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const Land1()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo Container
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20),
                ],
              ),
              child: const Icon(Icons.favorite, size: 50, color: kPrimaryNavy),
            ),
            const SizedBox(height: 24),
            const Text(
              'Med Check',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kPrimaryNavy),
            ),
            const Text(
              'HEALTH SIMPLIFIED',
              style: TextStyle(fontSize: 12, letterSpacing: 1.5, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// 2. LANDING PAGE (image_1297dc.jpg)
class Land1 extends StatelessWidget {
  const Land1({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Med Check', style: TextStyle(color: kPrimaryNavy, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {},
            child: const Text('Skip', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          children: [
            const Spacer(),
            
            // Illustration Circle
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(
                  radius: 140,
                  backgroundColor: kAccentTeal.withOpacity(0.7),
                  child: const Icon(Icons.person, size: 100, color: Colors.white), // Replace with your Image.asset
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.check_circle, color: Colors.green, size: 40),
                )
              ],
            ),

            const Spacer(),

            // Text Content
            const Text(
              'Never Miss a Dose',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kPrimaryNavy),
            ),
            const SizedBox(height: 16),
            const Text(
              'Simple scheduling and loud reminders keep your medication on track.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey, height: 1.5),
            ),

            const SizedBox(height: 30),

            // Pagination Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 24, height: 8, decoration: BoxDecoration(color: kAccentTeal, borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 8),
                const CircleAvatar(radius: 4, backgroundColor: Colors.black12),
                const SizedBox(width: 8),
                const CircleAvatar(radius: 4, backgroundColor: Colors.black12),
              ],
            ),

            const Spacer(),

            // Continue Button
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
       onPressed: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      // We pass a new controller here so Land2 doesn't crash
      builder: (context) => Land2(pageController: PageController()), 
    ),
  );
},
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Continue', style: TextStyle(fontSize: 18, color: Colors.white)),
                    SizedBox(width: 10),
                    Icon(Icons.arrow_forward, color: Colors.white),
                  ],
                ),
              ),
            ),

            // Sign In Link
            TextButton(
              onPressed: () {},
              child: const Text.rich(
                TextSpan(
                  text: 'Already have an account? ',
                  style: TextStyle(color: Colors.grey),
                  children: [
                    TextSpan(text: 'Sign in', style: TextStyle(color: kPrimaryNavy, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}