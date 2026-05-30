import 'package:flutter/material.dart';
import 'package:medcheck/screen/land.dart';
import 'package:medcheck/screen/login.dart';
import 'package:medcheck/screen/signup.dart';

class Land3 extends StatelessWidget {
  final PageController pageController;

  const Land3({super.key, required this.pageController});

  @override
  Widget build(BuildContext context) {
    const Color primaryNavy = Color(0xFF1A1C5D);
    const Color accentBlue = Color(0xFF5A9CF0); // The bright blue from the image
    const Color bgGrey = Color(0xFFF8F9F9);

    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryNavy),
          onPressed: () {
            pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          },
        ),
        title: const Text(
          'Onboarding',
          style: TextStyle(color: primaryNavy, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          children: [
            const Spacer(),

            // --- Calendar/Streak Illustration ---
            Container(
              height: 280,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0).withOpacity(0.5),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // White Task List Card
                  Container(
                    width: 200,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 15,
                        )
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildTaskRow(accentBlue, true),
                        const SizedBox(height: 12),
                        _buildTaskRow(accentBlue, true),
                        const SizedBox(height: 12),
                        _buildTaskRow(Colors.grey.shade200, false),
                      ],
                    ),
                  ),
                  // Streak Badge (Bottom Pill)
                  Positioned(
                    bottom: 30,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6E7FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accentBlue.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 14, color: accentBlue),
                          const SizedBox(width: 8),
                          Text(
                            'Perfect Streak: 7 Days',
                            style: TextStyle(
                              color: accentBlue.withOpacity(0.9),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // --- Text Content ---
            const Text(
              'Track Progress',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: primaryNavy,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Easily monitor your adherence history and celebrate milestones.',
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
                _buildDot(isActive: false),
                _buildDot(isActive: true, color: accentBlue), // Final page active
              ],
            ),

            const Spacer(),

            // --- "Get Started" Button ---
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromRGBO(26, 28, 93, 1),
                  elevation: 8,
                  shadowColor: accentBlue.withOpacity(0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
               onPressed: () {
  // Use pushReplacement so they can't go back to Onboarding
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (context) => const LoginPage(),
    ),
  );
},
                child: const Text(
                  'Get Started',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskRow(Color color, bool checked) {
    return Row(
      children: [
        Icon(checked ? Icons.check_circle : Icons.circle_outlined, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 6, width: 80, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 4),
              Container(height: 6, width: 40, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(3))),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildDot({required bool isActive, Color color = Colors.black12}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 6,
      width: isActive ? 22 : 6,
      decoration: BoxDecoration(
        color: isActive ? color : Colors.black12,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}