class FirebaseConfig {
  // From Firebase console > Project settings > General > Your apps.
  // Android appId taken from the project's google-services.json; for the
  // web build use your Web app's appId from the console.
  static const String apiKey = 'AIzaSyDWbewd49gCj1bLJMSdPDBAO4CUrt78qv0';
  static const String authDomain = 'pawtracker-602.firebaseapp.com';
  static const String projectId = 'pawtracker-602';
  static const String storageBucket = 'pawtracker-602.firebasestorage.app';
  static const String messagingSenderId = '81207315567';
  static const String appId = '1:81207315567:web:53d73088c1f0c93f62d19a';
  static const String measurementId = 'G-R83R4G18CE';

  static bool get isConfigured =>
      !apiKey.startsWith('YOUR_') && !projectId.startsWith('YOUR_');
}
