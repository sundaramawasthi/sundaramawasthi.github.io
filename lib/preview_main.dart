import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'autobiography.dart';
import 'store.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: const FirebaseOptions(apiKey: 'fake', appId: '1:1:web:1', messagingSenderId: '1', projectId: 'demo-test'));
  await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
  final other = Uri.base.queryParameters['who'] == 'other';
  await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(
      idToken: other ? '{"sub":"2","email":"other@example.com","email_verified":true}' : '{"sub":"1","email":"sundramjob@gmail.com","email_verified":true}'));
  if (other) {
    try { await FirebaseFirestore.instance.collection('autobiography').get(); print('OTHER CAN READ'); } catch (e) { print('OTHER BLOCKED $e'); }
  }
  fbReady = true;
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: AutobiographyPage()));
}
