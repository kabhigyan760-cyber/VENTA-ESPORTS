import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Email/password authentication screen.
/// Firebase must be initialized in main.dart after running FlutterFire CLI.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool createAccount = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    setState(() { busy = true; error = null; });
    try {
      if (createAccount) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.text.trim(), password: password.text,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(), password: password.text,
        );
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? 'Authentication failed.');
    } catch (_) {
      setState(() => error = 'Firebase setup missing or connection failed.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('VENTA ESPORTS ACCOUNT')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.bolt, size: 64, color: Color(0xFF8B5CF6)),
      const SizedBox(height: 20),
      Text(createAccount ? 'Create Account' : 'Welcome Back', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('Sign in to manage your player profile.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 24),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
      const SizedBox(height: 14),
      TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder())),
      if (error != null) ...[const SizedBox(height: 12), Text(error!, style: const TextStyle(color: Colors.redAccent))],
      const SizedBox(height: 20),
      FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'PLEASE WAIT…' : createAccount ? 'CREATE ACCOUNT' : 'SIGN IN')),
      TextButton(onPressed: () => setState(() { createAccount = !createAccount; error = null; }), child: Text(createAccount ? 'Already registered? Sign in' : 'New player? Create account')),
    ]),
  );
}
