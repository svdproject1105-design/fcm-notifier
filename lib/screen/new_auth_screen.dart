import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AuthenticationScreen extends StatefulWidget {
  @override
  _AuthenticationScreenState createState() => _AuthenticationScreenState();
}

class _AuthenticationScreenState extends State<AuthenticationScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _name = TextEditingController();
  String _errorMessage = '';

  Future<void> _signUpWithEmailAndPassword() async {
    try {
      final UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      // User signed up successfully
      print('User signed up: ${userCredential.user?.uid}');
      setState(() {
        _errorMessage = 'Sign up successful!';
      });
      _signInWithEmailAndPassword();
      // Navigate to your main app screen
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = 'Error signing up: ${e.message}';
      });
      print('Firebase Auth Exception (Sign Up): ${e.code} - ${e.message}');
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred.';
      });
      print('Unexpected error (Sign Up): $e');
    }
  }

  Future<void> _signInWithEmailAndPassword() async {
    try {
      final UserCredential userCredential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        // email: "jj@gmail.com",
        password: _passwordController.text.trim(),
        // password: "123456",
      );

      // User signed in successfully
      print('User signed in: ${userCredential.user?.uid}');
      setState(() {
        _errorMessage = 'Sign in successful!';
      });
      // Navigate to your main app screen
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = 'Error signing in: ${e.message}';
      });
      print('Firebase Auth Exception (Sign In): ${e.code} - ${e.message}');
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred.';
      });
      print('Unexpected error (Sign In): $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Authentication'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: 'Email'),
            ),
            SizedBox(height: 16.0),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: 'Password'),
            ),
            SizedBox(height: 24.0),
            ElevatedButton(
              onPressed: _signUpWithEmailAndPassword,
              child: Text('Sign Up'),
            ),
            SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: _signInWithEmailAndPassword,
              child: Text('Sign In'),
            ),
            SizedBox(height: 16.0),
            Text(
              _errorMessage,
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }
}