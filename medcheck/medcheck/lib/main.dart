import 'package:flutter/material.dart';
import 'package:medcheck/screen/guardian/guardian.dart';
import 'package:medcheck/screen/land.dart';
import 'package:medcheck/screen/login.dart';
import 'package:medcheck/screen/patient/dasboard.dart';
import 'package:medcheck/screen/signup.dart';
import 'package:firebase_core/firebase_core.dart';

 // Import your patient file

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // If you set up Android/iOS manually with json/plist files, 
  // you can just call initializeApp() without options:
  await Firebase.initializeApp(); 
  
  runApp(const MyApp());
}
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Med Check',
      initialRoute: '/',
      routes: {
        '/': (context) => const MedCheckSplash(),
        '/signup': (context) => SignupPage(pageController: PageController()),
        '/guardian_home': (context) => const GuardianDashboard(),
        // ADD THIS LINE BELOW:
        '/patient_home': (context) => const MedDashboard(), 
      },
    );
  }
}