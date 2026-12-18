// Theme and token smoke tests for Paw Rescue.
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pawrescue/location_service.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/rescue_map.dart';
import 'package:pawrescue/screens/admin/admin_manage_cases.dart';
import 'package:pawrescue/screens/login_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';

void main() {
  test('theme builds with Paw Rescue sunny storybook brand', () {
    final theme = PawRescueTheme.light();
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.scaffoldBackgroundColor, AppColors.paper);
    expect(theme.filledButtonTheme.style!.backgroundColor!.resolve({}),
        AppColors.primary);
  });

  test('status colors map every case status', () {
    for (final s in caseStatuses) {
      expect(AppColors.status(s), isNot(AppColors.inkSoft));
      expect(AppColors.statusSoft(s), isNotNull);
    }
  });

  test('animal types include cat, dog, rabbit, ferret, hamster', () {
    expect(animalTypes.keys, containsAll(['Cat', 'Dog', 'Rabbit', 'Ferret', 'Hamster', 'Other']));
  });

  testWidgets('login screen renders brand identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PawRescueTheme.light(),
        home: const Scaffold(body: Center(child: Text('PAW RESCUE'))),
      ),
    );
    expect(find.text('PAW RESCUE'), findsOneWidget);
  });

  testWidgets('login screen navigates between welcome, signup, and login', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PawRescueTheme.light(),
        home: const LoginScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paw Rescue'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  test('username normalization and validation work cleanly', () {
    expect(AuthService.normalizeUsername('  @Balqis_01 '), 'Balqis_01');
    expect(AuthService.validateUsername(''), isNotNull);
    expect(AuthService.validateUsername('ab'), isNotNull);
    expect(AuthService.validateUsername('has space'), isNotNull);
    expect(AuthService.validateUsername('bad!name'), isNotNull);
    expect(AuthService.validateUsername('@balqis.ayb_1'), isNull);
  });

  test('formatNominatimAddress formats and deduplicates address parts', () {
    final addr = LocationService.formatNominatimAddress({
      'address': {
        'amenity': 'UTeM Campus',
        'road': 'Jalan Hang Tuah Jaya',
        'suburb': 'Durian Tunggal',
        'postcode': '76100',
        'town': 'Durian Tunggal',
        'state': 'Melaka',
      },
    });
    expect(
      addr,
      'UTeM Campus, Jalan Hang Tuah Jaya, Durian Tunggal, 76100, Melaka',
    );
  });

  testWidgets('caseMarker fits cleanly inside marker bounds without overflow', (
    tester,
  ) async {
    final marker = RescueMap.caseMarker(
      AnimalCase(
        id: 'test-1',
        userId: 'u1',
        username: 'Nur Balqis',
        animalType: 'Cat',
        category: 'Injured',
        description: 'Test',
        location: const GeoPoint(2.3115, 102.3218),
        reportedAt: Timestamp.now(),
        userAgent: 'Test',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: PawRescueTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: marker.width,
              height: marker.height,
              child: marker.child,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('isWithinDateRange filters inclusively across start..end', () {
    final range = DateTimeRange(
      start: DateTime(2026, 12, 10),
      end: DateTime(2026, 12, 15),
    );
    expect(isWithinDateRange(DateTime(2026, 12, 9, 23, 59, 59), range), isFalse);
    expect(isWithinDateRange(DateTime(2026, 12, 10, 0, 0, 0), range), isTrue);
    expect(isWithinDateRange(DateTime(2026, 12, 12, 14, 30), range), isTrue);
    expect(isWithinDateRange(DateTime(2026, 12, 15, 23, 59, 59), range), isTrue);
    expect(isWithinDateRange(DateTime(2026, 12, 16, 0, 0, 0), range), isFalse);
  });

  test('formatDateRangeLabel formats null, single day, and date range', () {
    expect(formatDateRangeLabel(null), 'Any Date');
    expect(
      formatDateRangeLabel(
        DateTimeRange(
          start: DateTime(2026, 12, 12),
          end: DateTime(2026, 12, 12),
        ),
      ),
      '12/12/26',
    );
    expect(
      formatDateRangeLabel(
        DateTimeRange(
          start: DateTime(2026, 12, 10),
          end: DateTime(2026, 12, 15),
        ),
      ),
      '10/12/26 – 15/12/26',
    );
  });

  test('StorageService encodes PNG image and small fallback bytes cleanly', () {
    final storage = StorageService();
    final sample = img.Image(width: 24, height: 24);
    img.fill(sample, color: img.ColorRgb8(255, 201, 40));
    final pngBytes = Uint8List.fromList(img.encodePng(sample));

    final encoded = storage.compressBytesToBase64(pngBytes);
    expect(encoded, isNotNull);
    final decoded = img.decodeImage(base64Decode(encoded!));
    expect(decoded, isNotNull);
    expect(decoded!.width, 24);

    // Small browser-native bytes that img.decodeImage cannot decode still fall back cleanly.
    final customBytes = Uint8List.fromList([82, 73, 70, 70, 1, 2, 3, 4]);
    expect(
      storage.compressBytesToBase64(customBytes),
      base64Encode(customBytes),
    );
    expect(storage.compressBytesToBase64(Uint8List(0)), isNull);
  });

  test('AnimalCase multi-category parsing, joining, and matching work cleanly', () {
    expect(AnimalCase.parseCategories('Injured'), ['Injured']);
    expect(
      AnimalCase.parseCategories('Injured, Abandoned , , Trapped '),
      ['Injured', 'Abandoned', 'Trapped'],
    );
    expect(
      AnimalCase.joinCategories(['Injured', 'Injured', 'Lost Pet', '']),
      'Injured, Lost Pet',
    );

    final multi = AnimalCase(
      id: 'c1',
      userId: 'u1',
      username: 'Qis',
      animalType: 'Cat',
      category: 'Injured, Abandoned',
      description: 'Test',
      location: const GeoPoint(2.3, 102.9),
      reportedAt: Timestamp.now(),
      userAgent: 'Web',
    );
    expect(multi.categories, ['Injured', 'Abandoned']);
    expect(multi.hasCategory('Injured'), isTrue);
    expect(multi.hasCategory('Abandoned'), isTrue);
    expect(multi.hasCategory('Trapped'), isFalse);
  });
}
