import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const Color kPrimaryNavy = Color(0xFF1A1C5D);
const Color kAccentBlue = Color(0xFF5A9CF0);
const Color kInputFill = Color(0xFFF8F9FB);

class SignupPage extends StatefulWidget {
  const SignupPage({super.key, required PageController pageController});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  
  bool _isPatient = true; 
  bool _obscurePassword = true;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        // 1. Create user in Firebase Auth
        UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        // 2. Save role and profile to Firestore
        await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
          "uid": userCredential.user!.uid,
          "full_name": _nameController.text.trim(),
          "email": _emailController.text.trim(),
          "role": _isPatient ? "Patient" : "Guardian",
          "createdAt": FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        Navigator.pop(context); // Go back to login
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account Created! Please Sign In.')),
        );
      } on FirebaseAuthException catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "Error")));
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, iconTheme: const IconThemeData(color: Colors.black)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Create Your Account', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kPrimaryNavy)),
              const SizedBox(height: 30),
              const Text('Are you a...', style: TextStyle(fontWeight: FontWeight.bold, color: kPrimaryNavy)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: kInputFill, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    _buildToggleBtn("Patient (I take med)", _isPatient),
                    _buildToggleBtn("Guardian (I monitor)", !_isPatient),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildLabel("Full Name"),
              _buildTextField(_nameController, "e.g. John Doe", Icons.person_outline),
              const SizedBox(height: 20),
              _buildLabel("Email"),
              _buildTextField(_emailController, "name@email.com", Icons.email_outlined),
              const SizedBox(height: 20),
              _buildLabel("Password"),
              _buildPasswordField(),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: kPrimaryNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                  onPressed: _isLoading ? null : _handleSignUp,
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text('Sign Up', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleBtn(String label, bool isActive) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _isPatient = label.contains("Patient")),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: isActive ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(label, style: TextStyle(color: isActive ? kPrimaryNavy : Colors.grey, fontWeight: isActive ? FontWeight.bold : FontWeight.normal))),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, color: kPrimaryNavy)));

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon) {
    return TextFormField(
      controller: controller,
      validator: (val) => val!.isEmpty ? "Required" : null,
      decoration: InputDecoration(hintText: hint, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: Colors.black12))),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      validator: (val) => val!.length < 6 ? "Minimum 6 chars" : null,
      decoration: InputDecoration(
        hintText: "Create a password",
        suffixIcon: IconButton(icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscurePassword = !_obscurePassword)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}