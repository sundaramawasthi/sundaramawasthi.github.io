import 'package:firebase_core/firebase_core.dart';

// Web API keys are not secrets; access is controlled by the Firestore and Storage rules.
const adminEmail = 'sundramjob@gmail.com';

const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyBaJucfLUPpiH6eofu5cQL6ri8pBrPTRoo',
  appId: '1:1025734609513:web:98d579364fb7ce356ef0f8',
  messagingSenderId: '1025734609513',
  projectId: 'portfolio-a82e1',
  authDomain: 'portfolio-a82e1.firebaseapp.com',
  storageBucket: 'portfolio-a82e1.firebasestorage.app',
  measurementId: 'G-7WMDFJPK5E',
);

bool get firebaseConfigured => firebaseOptions.apiKey != 'YOUR_API_KEY';
