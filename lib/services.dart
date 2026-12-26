import 'dart:convert' show base64Encode;
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show Uint8List, ValueNotifier, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:pawrescue/firebase_config.dart';
import 'package:pawrescue/models.dart';

import 'user_agent.dart' as ua;

/// Runs the app with the manual FirebaseOptions built from
/// [FirebaseConfig]. On web the Android-style appId can be rejected —
/// in that case fall back to the JS-side config in web/index.html (if
/// the user pasted the web config there) and otherwise let the app run
/// with sign-in errors surfaced in the UI.
Future<void> initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: FirebaseConfig.apiKey,
        authDomain: FirebaseConfig.authDomain,
        projectId: FirebaseConfig.projectId,
        storageBucket: FirebaseConfig.storageBucket,
        messagingSenderId: FirebaseConfig.messagingSenderId,
        appId: FirebaseConfig.appId,
      ),
    );
  } catch (_) {
    try {
      await Firebase.initializeApp();
    } catch (_) {
      // No Firebase config available on this platform; the app still
      // starts and auth errors surface in the login screen.
    }
  }
}

class UsernameTakenException implements Exception {
  final String message;
  const UsernameTakenException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Keeps AuthGate on LoginScreen while signUp validates username uniqueness.
  static final ValueNotifier<bool> isSigningUp = ValueNotifier<bool>(false);

  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9._]{3,20}$');

  static String normalizeUsername(String raw) =>
      raw.trim().replaceFirst(RegExp(r'^@+'), '');

  static String? validateUsername(String? raw) {
    final clean = normalizeUsername(raw ?? '');
    if (clean.isEmpty) return 'Enter a username';
    if (!_usernamePattern.hasMatch(clean)) {
      return 'Username must be 3–20 characters (letters, numbers, . or _)';
    }
    return null;
  }

  Stream<User?> get authState => _auth.authStateChanges();

  bool get isLoggedIn => _auth.currentUser != null;

  Future<bool> _isUsernameTaken(String lower, {String? excludeUid}) async {
    // Query the lower-case index field directly — handles demo users that
    // predate usernameLower (falls back to scanning username).
    final snap = await _db
        .collection('users')
        .where('usernameLower', isEqualTo: lower)
        .get();
    if (snap.docs.any((d) => d.id != excludeUid)) return true;
    final legacy = await _db.collection('users').get();
    for (final doc in legacy.docs) {
      if (doc.id == excludeUid) continue;
      final d = doc.data();
      final existing = normalizeUsername(
        (d['usernameLower'] as String?) ?? (d['username'] as String?) ?? '',
      ).toLowerCase();
      if (existing == lower) return true;
    }
    return false;
  }

  /// Email + password sign up; creates the /users/{uid} profile document.
  /// Username uniqueness is checked BEFORE the Auth account is created, so
  /// a rejected username never leaves behind a half-registered account.
  Future<User?> signUp({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final clean = normalizeUsername(username);
    final lower = clean.toLowerCase();
    isSigningUp.value = true;
    try {
      // Reject taken usernames before creating anything.
      if (await _isUsernameTaken(lower)) {
        throw UsernameTakenException(
          'Username "@$clean" is already taken. Please choose another one.',
        );
      }
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user != null) {
        await _db.collection('users').doc(user.uid).set({
          'name': name.trim(),
          'username': clean,
          'usernameLower': lower,
          'email': email.trim(),
          'role': 'user',
          'totalReports': 0,
          'animalsRescued': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
        try {
          await _db.collection('usernames').doc(lower).set({
            'uid': user.uid,
            'username': clean,
          });
        } catch (_) {
          // Optional index collection; safe if older Firestore rules are live.
        }
      }
      return user;
    } finally {
      isSigningUp.value = false;
    }
  }

  Future<User?> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return cred.user;
  }

  Future<String> _pickUniqueGoogleUsername(User user) async {
    var base = (user.email ?? 'user')
        .split('@')
        .first
        .replaceAll(RegExp(r'[^a-zA-Z0-9._]'), '');
    if (base.length < 3) base = 'user_$base';
    if (base.length > 16) base = base.substring(0, 16);

    var candidate = base;
    var suffix = 2;
    while (await _isUsernameTaken(
      candidate.toLowerCase(),
      excludeUid: user.uid,
    )) {
      final tag = '$suffix';
      final maxBaseLen = 20 - tag.length;
      final prefix = base.length > maxBaseLen
          ? base.substring(0, maxBaseLen)
          : base;
      candidate = '$prefix$tag';
      suffix++;
    }
    return candidate;
  }

  Future<void> _ensureGoogleProfile(User user) async {
    final doc = _db.collection('users').doc(user.uid);
    if (!(await doc.get()).exists) {
      final clean = await _pickUniqueGoogleUsername(user);
      final lower = clean.toLowerCase();
      await doc.set({
        'name': user.displayName ?? user.email?.split('@').first ?? 'User',
        'username': clean,
        'usernameLower': lower,
        'email': user.email ?? '',
        'role': 'user',
        'totalReports': 0,
        'animalsRescued': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      try {
        await _db.collection('usernames').doc(lower).set({
          'uid': user.uid,
          'username': clean,
        });
      } catch (_) {}
    }
  }

  Future<User?> signInWithGoogle() async {
    User? user;
    if (kIsWeb) {
      final googleProvider = GoogleAuthProvider();
      googleProvider.addScope('email');
      user = (await _auth.signInWithPopup(googleProvider)).user;
    } else {
      final google = GoogleSignIn.instance;
      await google.initialize();
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'No ID token returned by Google.',
        );
      }
      final cred = GoogleAuthProvider.credential(idToken: idToken);
      user = (await _auth.signInWithCredential(cred)).user;
    }
    if (user != null) {
      await _ensureGoogleProfile(user);
    }
    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // GoogleSignIn not configured on this platform — safe to ignore.
      }
    }
  }

  String _fallbackUsername(String email) => email.split('@').first;

  Stream<AppUser?> userProfile() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _db
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  Future<AppUser?> fetchUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Fallback profile used when the users doc is still propagating.
  AppUser? localProfile() {
    final user = _auth.currentUser;
    if (user == null) return null;
    final email = user.email ?? '';
    return AppUser(
      uid: user.uid,
      name: user.displayName ?? _fallbackUsername(email),
      username: _fallbackUsername(email),
      email: email,
      createdAt: Timestamp.now(),
    );
  }
}

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser!.uid;

  static final Map<String, String> _userNameCache = {};

  static String? cachedUserName(String uid) => _userNameCache[uid];

  /// Resolves a reporter's full name from /users/{uid} (with in-memory cache)
  /// so both new and older cases display the user's real full name.
  Future<String> resolveReporterName(String uid, String fallback) async {
    if (uid.isEmpty || uid == 'demo') return fallback;
    final cached = _userNameCache[uid];
    if (cached != null) return cached;
    try {
      final doc = await _db.collection('users').doc(uid).get();
      final name = (doc.data()?['name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) {
        _userNameCache[uid] = name;
        return name;
      }
    } catch (_) {}
    return fallback;
  }

  /// Reporter full name from their profile doc (falls back to displayName,
  /// username, or email prefix while the doc is still propagating).
  Future<String> _reporterFullName() async {
    final doc = await _db.collection('users').doc(_uid).get();
    final data = doc.data();
    final name = (data?['name'] as String?)?.trim() ?? '';
    if (name.isNotEmpty) {
      _userNameCache[_uid] = name;
      return name;
    }
    final display = _auth.currentUser?.displayName?.trim() ?? '';
    if (display.isNotEmpty) return display;
    final uname = AuthService.normalizeUsername(
      (data?['username'] as String?) ?? '',
    );
    if (uname.isNotEmpty) return uname;
    final email = _auth.currentUser?.email ?? 'user';
    return email.split('@').first;
  }

  /// All cases, newest first — used by maps and the admin table.
  Stream<List<AnimalCase>> casesStream() => _db
      .collection('cases')
      .orderBy('reportedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AnimalCase.fromDoc).toList());

  /// The user's own reports. Sorted client-side to avoid needing a
  /// composite (userId + reportedAt) index in Firestore.
  Stream<List<AnimalCase>> myReportsStream() => _db
      .collection('cases')
      .where('userId', isEqualTo: _uid)
      .snapshots()
      .map((s) {
        final cases = s.docs.map(AnimalCase.fromDoc).toList()
          ..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
        return cases;
      });

  Stream<DocumentSnapshot> caseDoc(String id) =>
      _db.collection('cases').doc(id).snapshots();

  Future<void> addCase({
    required String animalType,
    required String category,
    required String description,
    required GeoPoint location,
    required DateTime reportedAt,
    String? photoBase64,
    String? address,
  }) async {
    final reportedBy = await _reporterFullName();
    await _db.collection('cases').add({
      'userId': _uid,
      'username': reportedBy,
      'animalType': animalType,
      'category': category,
      'description': description.trim(),
      'photoBase64': photoBase64,
      'location': location,
      'address': address,
      'reportedAt': Timestamp.fromDate(reportedAt),
      'userAgent': ua.userAgentString(),
      'status': 'New',
    });
    await syncUserReportCounts(_uid);
  }

  Future<void> _ensureUsernameAvailable(
    String cleanUsername, {
    String? excludeUid,
  }) async {
    final lower = cleanUsername.toLowerCase();
    final snap = await _db.collection('users').get();
    for (final doc in snap.docs) {
      if (excludeUid != null && doc.id == excludeUid) continue;
      final d = doc.data();
      final existing = AuthService.normalizeUsername(
        (d['usernameLower'] as String?) ?? (d['username'] as String?) ?? '',
      ).toLowerCase();
      if (existing == lower) {
        throw UsernameTakenException(
          'Username "@$cleanUsername" is already taken. Please choose another one.',
        );
      }
    }
  }

  /// Profile edits (full name / username) — enforces case-insensitive username
  /// uniqueness across all users before saving.
  Future<void> updateProfile({
    required String name,
    required String username,
  }) async {
    final clean = AuthService.normalizeUsername(username);
    final lower = clean.toLowerCase();
    await _ensureUsernameAvailable(clean, excludeUid: _uid);
    await _db.collection('users').doc(_uid).update({
      'name': name.trim(),
      'username': clean,
      'usernameLower': lower,
    });
    _userNameCache[_uid] = name.trim();
    try {
      await _db.collection('usernames').doc(lower).set({
        'uid': _uid,
        'username': clean,
      });
    } catch (_) {}
  }

  // ---- Admin CRUD ----

  Future<void> updateCase(String id, Map<String, dynamic> fields) async {
    await _db.collection('cases').doc(id).update(fields);
  }

  Future<void> deleteCase(String id, {String? userId}) async {
    var uid = userId ?? '';
    if (uid.isEmpty) {
      final doc = await _db.collection('cases').doc(id).get();
      uid = (doc.data()?['userId'] as String?) ?? '';
    }
    await _db.collection('cases').doc(id).delete();
    if (uid.isNotEmpty) {
      await syncUserReportCounts(uid);
    }
  }

  /// Recomputes and stores [totalReports] and [animalsRescued] on /users/{uid}
  /// from the user's remaining documents in /cases.
  Future<void> syncUserReportCounts(String uid) async {
    if (uid.isEmpty || uid == 'demo') return;
    final snap = await _db
        .collection('cases')
        .where('userId', isEqualTo: uid)
        .get();
    final total = snap.docs.length;
    final rescued = snap.docs
        .where((d) => d.data()['status'] == 'Rescued')
        .length;
    try {
      await _db.collection('users').doc(uid).update({
        'totalReports': total,
        'animalsRescued': rescued,
      });
    } catch (_) {
      // Ignore if the user doc is missing (e.g. demo or deleted accounts).
    }
  }

  Future<void> setRescuedUserCredit(String uid) async {
    await _db.collection('users').doc(uid).update({
      'animalsRescued': FieldValue.increment(1),
    });
  }

  // ---- Shelters ----

  Stream<List<Shelter>> sheltersStream() => _db
      .collection('shelters')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Shelter.fromDoc).toList());

  Future<void> addShelter(Shelter shelter) =>
      _db.collection('shelters').add(shelter.toMap());

  Future<void> updateShelter(Shelter shelter) =>
      _db.collection('shelters').doc(shelter.id).set(shelter.toMap());

  Future<void> deleteShelter(String id) =>
      _db.collection('shelters').doc(id).delete();

  // ---- Users (admin) ----

  Stream<List<AppUser>> usersStream() => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  Future<void> setUserRole(String uid, String role) =>
      _db.collection('users').doc(uid).update({'role': role});

  /// Admin creates a new Firebase Auth account + /users/{uid} doc using a
  /// temporary secondary FirebaseApp so the signed-in admin stays logged in.
  Future<void> adminCreateUser({
    required String name,
    required String username,
    required String email,
    required String password,
    String role = 'user',
  }) async {
    final clean = AuthService.normalizeUsername(username);
    final lower = clean.toLowerCase();
    await _ensureUsernameAvailable(clean);

    final appName =
        'admin_create_user_${DateTime.now().millisecondsSinceEpoch}';
    final secondaryApp = await Firebase.initializeApp(
      name: appName,
      options: Firebase.app().options,
    );
    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    try {
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final newUid = cred.user?.uid;
      if (newUid == null) {
        throw StateError('Could not create user account.');
      }
      await _db.collection('users').doc(newUid).set({
        'name': name.trim(),
        'username': clean,
        'usernameLower': lower,
        'email': email.trim(),
        'role': role,
        'totalReports': 0,
        'animalsRescued': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      try {
        await _db.collection('usernames').doc(lower).set({
          'uid': newUid,
          'username': clean,
        });
      } catch (_) {}
    } finally {
      try {
        await secondaryAuth.signOut();
      } catch (_) {}
      try {
        await secondaryApp.delete();
      } catch (_) {}
    }
  }

  /// Admin deletes a user's Firestore profile and username index entry.
  Future<void> deleteUser(AppUser user) async {
    if (user.uid == _auth.currentUser?.uid) {
      throw StateError('Cannot delete your own account.');
    }
    await _db.collection('users').doc(user.uid).delete();
    final lower = AuthService.normalizeUsername(user.username).toLowerCase();
    if (lower.isNotEmpty) {
      try {
        await _db.collection('usernames').doc(lower).delete();
      } catch (_) {}
    }
  }

  /// Seeds demo cases + shelters for the demo video. Uses fixed doc IDs so
  /// clicking twice never duplicates — it just overwrites the same docs.
  Future<void> loadDemoData() async {
    const demoCases = [
      {
        'id': 'demo-case-1',
        'username': 'Aisyah Rahman',
        'animalType': 'Cat',
        'category': 'Injured',
        'description': 'Kucing oren kaki belakang cedera dekat pasar. Masih boleh bergerak perlahan.',
        'location': GeoPoint(2.1960, 102.2405),
        'address': 'Jalan Hang Tuah, 75300 Melaka City, Melaka',
        'status': 'New',
      },
      {
        'id': 'demo-case-2',
        'username': 'Muhammad Danial',
        'animalType': 'Dog',
        'category': 'Abandoned',
        'description': 'Anjing kecil ditinggalkan di kawasan parkir. Nampak lapar dan takut.',
        'location': GeoPoint(2.2266, 102.2548),
        'address': 'Jalan Merdeka, 75000 Melaka City, Melaka',
        'status': 'New',
      },
      {
        'id': 'demo-case-3',
        'username': 'Nurul Hidayah',
        'animalType': 'Rabbit',
        'category': 'Lost Pet',
        'description': 'Arnab putih lepas dari kandang, last nampak dekat taman perumahan.',
        'location': GeoPoint(2.2450, 102.2710),
        'address': 'Taman Semabok Dalam, 75050 Melaka',
        'status': 'Rescue in Progress',
      },
      {
        'id': 'demo-case-4',
        'username': 'Amir Hakim',
        'animalType': 'Hamster',
        'category': 'Trapped',
        'description':
            'Hamster terperangkap dalam longkang dekat kedai runcit.',
        'location': GeoPoint(2.2000, 102.2530),
        'address': 'Jalan Bachang, 75300 Melaka',
        'status': 'Rescue in Progress',
      },
      {
        'id': 'demo-case-5',
        'username': 'Sofia Zainal',
        'animalType': 'Ferret',
        'category': 'Injured',
        'description':
            'Ferret nampak letih dan mengigil di bawah kereta yang park lama.',
        'location': GeoPoint(2.1800, 102.2430),
        'address': 'Jalan Tengkera, 75200 Melaka',
        'status': 'Rescued',
      },
      {
        'id': 'demo-case-6',
        'username': 'Liang Wei',
        'animalType': 'Cat',
        'category': 'Suspected Cruelty',
        'description': 'Kucing kurus kering dikurung dalam sangkar kecil. Perlu tindakan segera.',
        'location': GeoPoint(2.1600, 102.2200),
        'address': 'Jalan Ujong Pasir, 75000 Melaka',
        'status': 'Rescued',
      },
      {
        'id': 'demo-case-7',
        'username': 'Fatimah Zahra',
        'animalType': 'Dog',
        'category': 'Lost Pet',
        'description': 'Anjing dalmatian hilang dari rumah, ada collar merah. Pemilik sedang mencari.',
        'location': GeoPoint(2.2900, 102.3000),
        'address': 'Ayer Keroh, 75450 Melaka',
        'status': 'Rescued',
      },
      {
        'id': 'demo-case-8',
        'username': 'Hafiz Ismail',
        'animalType': 'Other',
        'category': 'Injured',
        'description': 'Burung gereja sayap patah dekat padang sekolah.',
        'location': GeoPoint(2.2100, 102.2900),
        'address': 'Bukit Beruang, 75450 Melaka',
        'status': 'New',
      },
    ];

    final batch = _db.batch();
    final now = DateTime.now();
    for (final (i, c) in demoCases.indexed) {
      final data = Map<String, dynamic>.from(c);
      data.remove('id');
      data['userId'] = 'demo-user-${i + 1}';
      data['photoBase64'] = null;
      data['reportedAt'] = Timestamp.fromDate(
        now.subtract(Duration(hours: i * 7 + 2)),
      );
      data['userAgent'] = 'Android (demo)';
      batch.set(_db.collection('cases').doc(c['id'] as String), data);
    }

    batch.set(_db.collection('shelters').doc('demo-shelter-1'), {
      'name': 'SPCA Melaka',
      'phone': '06-288 0000',
      'address': 'Jalan Semabok Dalam, 75050 Melaka',
      'location': const GeoPoint(2.1890, 102.2490),
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 5))),
    });
    batch.set(_db.collection('shelters').doc('demo-shelter-2'), {
      'name': 'Paws Animal Aid Melaka',
      'phone': '012-345 6789',
      'address': 'Ayer Keroh, 75450 Melaka',
      'location': const GeoPoint(2.2900, 102.3100),
      'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
    });

    // Dummy user profiles matching the demo case reporters, so the admin
    // Users page and per-user stats look realistic. Fixed doc IDs —
    // reloading just refreshes the same records.
    const demoUsers = [
      (
        'demo-user-1',
        'Aisyah Rahman',
        'aisyah',
        'aisyah.rahman@example.com',
        1,
        0,
      ),
      (
        'demo-user-2',
        'Muhammad Danial',
        'danial',
        'm.danial@example.com',
        1,
        0,
      ),
      (
        'demo-user-3',
        'Nurul Hidayah',
        'hidayah',
        'nurul.hidayah@example.com',
        1,
        0,
      ),
      (
        'demo-user-4',
        'Amir Hakim',
        'amirhakim',
        'amir.hakim@example.com',
        1,
        1,
      ),
      (
        'demo-user-5',
        'Sofia Zainal',
        'sofia',
        'sofia.zainal@example.com',
        1,
        1,
      ),
      ('demo-user-6', 'Liang Wei', 'liangwei', 'liang.wei@example.com', 1, 1),
      (
        'demo-user-7',
        'Fatimah Zahra',
        'fatimah',
        'fatimah.z@example.com',
        1,
        0,
      ),
      (
        'demo-user-8',
        'Hafiz Ismail',
        'hafiz',
        'hafiz.ismail@example.com',
        1,
        0,
      ),
    ];
    for (final (i, u) in demoUsers.indexed) {
      batch.set(_db.collection('users').doc(u.$1), {
        'name': u.$2,
        'username': u.$3,
        'email': u.$4,
        'role': 'user',
        'totalReports': u.$5,
        'animalsRescued': u.$6,
        'createdAt': Timestamp.fromDate(now.subtract(Duration(days: 12 - i))),
      });
    }

    await batch.commit();
  }
}

/// Photos are compressed to small JPEGs and stored inline in Firestore as
/// base64 (Spark/free plan friendly — no Firebase Storage billing needed).
class StorageService {
  static const int maxDim = 800;
  static const int jpegQuality = 65;

  /// Encodes raw image [bytes] to a compact Firestore-safe base64 string.
  /// Decodes and resizes large images to JPEG; falls back to raw base64 for
  /// small browser-native formats (e.g. WebP/AVIF on Chrome) that `package:image`
  /// may not decode.
  String? compressBytesToBase64(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded != null) {
        final needsResize = decoded.width > maxDim || decoded.height > maxDim;
        var image = needsResize
            ? img.copyResize(
                decoded,
                width: decoded.width >= decoded.height ? maxDim : null,
                height: decoded.height > decoded.width ? maxDim : null,
              )
            : decoded;
        var jpeg = img.encodeJpg(image, quality: jpegQuality);
        if (jpeg.length > 450 * 1024) {
          image = img.copyResize(
            image,
            width: image.width >= image.height ? 640 : null,
            height: image.height > image.width ? 640 : null,
          );
          jpeg = img.encodeJpg(image, quality: 45);
        }
        return base64Encode(jpeg);
      }
    } catch (_) {}
    if (bytes.length <= 650 * 1024) {
      return base64Encode(bytes);
    }
    return null;
  }

  /// Reads bytes from an [XFile] (Web or mobile) and compresses to base64.
  Future<String?> compressToBase64(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      return compressBytesToBase64(bytes);
    } catch (_) {
      return null;
    }
  }
}

/// True when running the wide-screen (admin web) layout.
bool isWideScreen(double width) => width >= 900;

/// platform label used for the admin "user agent" column.
String platformLabel() => kIsWeb ? 'Web' : Platform.operatingSystem;
