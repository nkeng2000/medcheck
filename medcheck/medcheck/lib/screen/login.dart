import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medcheck/screen/signup.dart';

const Color kPrimaryNavy = Color(0xFF1A1C5D);
const Color kAccentBlue = Color(0xFF5A9CF0);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

 Future<void> _handleSignIn() async {
  if (_formKey.currentState!.validate()) {
    setState(() => _isLoading = true);
    try {
      // Sign out first to clear any "stale" sessions
      await FirebaseAuth.instance.signOut(); 

      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Add a small delay to ensure the Auth token is recognized by Firestore
      await Future.delayed(const Duration(milliseconds: 500));

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        throw "No profile found for this account. Try signing up again.";
      }

      String role = userDoc.get('role');
      if (!mounted) return;

      if (role == "Guardian") {
        Navigator.pushReplacementNamed(context, '/guardian_home');
      } else {
        Navigator.pushReplacementNamed(context, '/patient_home');
      }
    } on FirebaseAuthException catch (e) {
      // This catches the 'incorrect auth' or 'wrong password' specifically
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Login failed"))
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()))
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 60),
                const Icon(Icons.medical_services, size: 50, color: kAccentBlue),
                const SizedBox(height: 40),
                const Text('Welcome Back', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kPrimaryNavy)),
                const SizedBox(height: 40),
                _buildTextField(_emailController, "Email Address", false),
                const SizedBox(height: 20),
                _buildTextField(_passwordController, "Password", true),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: kPrimaryNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    onPressed: _isLoading ? null : _handleSignIn,
                    child: _isLoading ? const CircularProgressIndicator() : const Text('Sign In', style: TextStyle(color: Colors.white)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SignupPage(pageController: PageController()))),
                  child: const Text("Don't have an account? Create one"),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, bool isPassword) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword && _obscurePassword,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: isPassword ? IconButton(icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}