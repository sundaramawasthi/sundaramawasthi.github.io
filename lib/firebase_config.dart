import 'package:firebase_core/firebase_core.dart';

// Paste the values from Firebase console > Project settings > Your apps > Web app.
// Web API keys are not secrets; access is controlled by the Firestore and Storage rules.
const adminEmail = 'sundramjob@gmail.com';

const firebaseOptions = FirebaseOptions(
  apiKey: 'YOUR_API_KEY',
  appId: 'YOUR_APP_ID',
  messagingSenderId: 'YOUR_SENDER_ID',
  projectId: 'YOUR_PROJECT_ID',
  authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
  storageBucket: 'YOUR_PROJECT_ID.firebasestorage.app',
);

bool get firebaseConfigured => firebaseOptions.apiKey != 'YOUR_API_KEY';
