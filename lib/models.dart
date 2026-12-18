import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String username;
  final String email;
  final String role; // 'user' | 'admin'
  final int totalReports;
  final int animalsRescued;
  final Timestamp createdAt;

  AppUser({
    required this.uid,
    required this.name,
    required this.username,
    required this.email,
    this.role = 'user',
    this.totalReports = 0,
    this.animalsRescued = 0,
    required this.createdAt,
  });

  factory AppUser.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AppUser(
      uid: doc.id,
      name: d['name'] ?? '',
      username: d['username'] ?? '',
      email: d['email'] ?? '',
      role: d['role'] ?? 'user',
      totalReports: (d['totalReports'] ?? 0) as int,
      animalsRescued: (d['animalsRescued'] ?? 0) as int,
      createdAt: d['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'username': username,
    'email': email,
    'role': role,
    'totalReports': totalReports,
    'animalsRescued': animalsRescued,
    'createdAt': createdAt,
  };

  bool get isAdmin => role == 'admin';
}

/// One stray / distressed animal case.
class AnimalCase {
  final String id;
  final String userId;
  final String username; // reporter's username (shown in admin list)
  final String animalType; // Dog | Cat | Bird | Wildlife | Other
  final String
  category; // Injured | Abandoned | Trapped | Lost Pet | Suspected Cruelty
  final String description;
  final String?
  photoBase64; // compressed JPEG, stored inline (no Storage billing)
  final GeoPoint location;
  final String? address; // one-line reverse-geocoded address
  final Timestamp reportedAt;
  final String userAgent; // platform info captured at submission
  final String status; // New | Rescue in Progress | Rescued

  AnimalCase({
    required this.id,
    required this.userId,
    required this.username,
    required this.animalType,
    required this.category,
    required this.description,
    this.photoBase64,
    required this.location,
    this.address,
    required this.reportedAt,
    required this.userAgent,
    this.status = 'New',
  });

  factory AnimalCase.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AnimalCase(
      id: doc.id,
      userId: d['userId'] ?? '',
      username: d['username'] ?? '',
      animalType: d['animalType'] ?? 'Other',
      category: d['category'] ?? 'Injured',
      description: d['description'] ?? '',
      photoBase64: d['photoBase64'],
      location: d['location'] ?? const GeoPoint(0, 0),
      address: d['address'],
      reportedAt: d['reportedAt'] ?? Timestamp.now(),
      userAgent: d['userAgent'] ?? '',
      status: d['status'] ?? 'New',
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'username': username,
    'animalType': animalType,
    'category': category,
    'description': description,
    'photoBase64': photoBase64,
    'location': location,
    'address': address,
    'reportedAt': reportedAt,
    'userAgent': userAgent,
    'status': status,
  };

  bool get isOpen => status != 'Rescued';

  List<String> get categories => parseCategories(category);

  bool hasCategory(String targetCategory) =>
      categories.contains(targetCategory);

  static List<String> parseCategories(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  static String joinCategories(Iterable<String> selected) {
    final seen = <String>{};
    final out = <String>[];
    for (final item in selected) {
      final clean = item.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        out.add(clean);
      }
    }
    return out.join(', ');
  }
}

/// Shelter / rescue partner shown in the admin panel.
class Shelter {
  final String id;
  final String name;
  final String phone;
  final GeoPoint? location;
  final String address;
  final Timestamp createdAt;

  Shelter({
    required this.id,
    required this.name,
    required this.phone,
    this.location,
    this.address = '',
    required this.createdAt,
  });

  factory Shelter.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return Shelter(
      id: doc.id,
      name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      location: d['location'] as GeoPoint?,
      address: d['address'] ?? '',
      createdAt: d['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'location': location,
    'address': address,
    'createdAt': createdAt,
  };
}
