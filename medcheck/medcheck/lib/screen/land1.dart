import 'package:flutter/material.dart';
import 'package:medcheck/screen/land2.dart';

class Land2 extends StatelessWidget {
  final PageController pageController;

  const Land2({super.key, required this.pageController});
  
  get primaryNavy => null;

  @override
  Widget build(BuildContext context) {
    const Color primaryNavy = Color(0xFF1A1C5D);
    const Color accentTeal = Color(0xFF4DB6AC);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9F9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // --- Back Navigation ---
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          },
        ),
        title: const Text(
          'Med Check',
          style: TextStyle(color: primaryNavy, fontWeight: FontWeight.bold),
        ),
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
            const SizedBox(height: 20),
            
            // --- Main Illustration Card ---
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: accentTeal,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(
                    child: Opacity(
                      opacity: 0.5,
                      child: Icon(Icons.hub_outlined, size: 100, color: Colors.white),
                    ),
                  ),
                ),
                // Floating Notification Icon
                Positioned(
                  top: 20,
                  right: -10,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                        )
                      ],
                    ),
                    child: const Icon(Icons.notifications_active, color: Colors.green, size: 28),
                  ),
                ),
              ],
            ),

            const Spacer(),

            // --- Text Content ---
            const Text(
              'Guardian Sync',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Keep your loved ones in the loop. The app automatically notifies them if you miss your scheduled time.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.blueGrey,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 30),

            // --- Pagination Dots ---
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildDot(isActive: false),
                _buildDot(isActive: true), // Active dot for second page
                _buildDot(isActive: false),
              ],
            ),

            const Spacer(),

            // --- Continue Button (Next Navigation) ---
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromRGBO(26, 28, 93, 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      // We pass a new controller here so Land2 doesn't crash
      builder: (context) => Land3(pageController: PageController()), 
    ),
  );
},
                child: const Text(
                  'Continue',
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDot({required bool isActive}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 6,
      width: isActive ? 20 : 6,
      decoration: BoxDecoration(
        color: isActive ? primaryNavy : Colors.black12,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}