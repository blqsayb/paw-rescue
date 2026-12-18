import 'dart:async';
import 'dart:convert' show jsonDecode;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class CurrentLocation {
  final double latitude;
  final double longitude;
  CurrentLocation(this.latitude, this.longitude);
}

class LocationResult {
  final CurrentLocation location;
  final bool isRealFix;
  final String? message;

  const LocationResult({
    required this.location,
    required this.isRealFix,
    this.message,
  });
}

/// GPS access with an emulator-friendly fallback: when no real fix is
/// available (or permissions are denied on the emulator), returns a
/// deterministic mock position near Melaka so the app stays demoable.
class LocationService {
  static final CurrentLocation mock = CurrentLocation(2.3115, 102.3218);
  static final Map<String, String> _addressCache = {};

  static List<String> _dedupeParts(Iterable<String?> raw) {
    final seen = <String>{};
    final out = <String>[];
    for (final item in raw) {
      final clean = item?.trim() ?? '';
      if (clean.isEmpty) continue;
      final key = clean.toLowerCase();
      if (seen.add(key)) out.add(clean);
    }
    return out;
  }

  /// Formats an OpenStreetMap Nominatim `/reverse` JSON response into a
  /// concise, deduplicated human-readable address line.
  static String? formatNominatimAddress(Map<String, dynamic> json) {
    final addr = json['address'];
    if (addr is Map<String, dynamic>) {
      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = addr[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
        return null;
      }

      final parts = _dedupeParts([
        pick(['amenity', 'building', 'attraction', 'shop', 'university']),
        pick(['road', 'pedestrian', 'footway', 'residential']),
        pick(['neighbourhood', 'suburb', 'village', 'quarter']),
        pick(['postcode']),
        pick(['town', 'city', 'municipality', 'county']),
        pick(['state']),
      ]);
      if (parts.isNotEmpty) return parts.join(', ');
    }

    final displayName = json['display_name'];
    if (displayName is String && displayName.trim().isNotEmpty) {
      final parts = _dedupeParts(displayName.split(','));
      if (parts.isNotEmpty) return parts.take(4).join(', ');
    }
    return null;
  }

  /// Reverse-geocodes coordinates to a one-line address (native geocoder on
  /// mobile, with OpenStreetMap Nominatim HTTP fallback across all platforms).
  /// Returns null when offline — callers fall back to coordinates only.
  Future<String?> addressFrom(double lat, double lon) async {
    if (lat == 0 && lon == 0) return null;
    final key = '${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)}';
    final cached = _addressCache[key];
    if (cached != null) return cached;

    if (!kIsWeb) {
      try {
        final places = await placemarkFromCoordinates(
          lat,
          lon,
        ).timeout(const Duration(seconds: 6));
        if (places.isNotEmpty) {
          final p = places.first;
          final parts = _dedupeParts([
            p.name,
            p.street,
            p.subLocality,
            p.postalCode,
            p.locality,
            p.administrativeArea,
          ]);
          if (parts.isNotEmpty) {
            final address = parts.join(', ');
            _addressCache[key] = address;
            return address;
          }
        }
      } catch (_) {
        // Fall through to Nominatim HTTP lookup.
      }
    }

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=jsonv2&lat=$lat&lon=$lon&zoom=18&addressdetails=1',
      );
      final resp = await http
          .get(
            uri,
            headers: const {
              'User-Agent': 'PawRescueApp/1.0 (ICT602)',
              'Accept-Language': 'en,ms',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) {
          final address = formatNominatimAddress(decoded);
          if (address != null) {
            _addressCache[key] = address;
            return address;
          }
        }
      }
    } catch (_) {
      // Offline or rate-limited — caller handles null cleanly.
    }
    return null;
  }

  Future<bool> ensurePermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  Future<LocationResult> detectCurrent() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResult(
          location: mock,
          isRealFix: false,
          message: 'Location services (GPS) are turned off. Please enable GPS.',
        );
      }
    } catch (_) {
      // Some web/desktop contexts throw on isLocationServiceEnabled — proceed.
    }

    final granted = await ensurePermission();
    if (!granted) {
      return LocationResult(
        location: mock,
        isRealFix: false,
        message: 'Location permission denied. Allow location access in settings.',
      );
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 10));
      return LocationResult(
        location: CurrentLocation(pos.latitude, pos.longitude),
        isRealFix: true,
      );
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return LocationResult(
            location: CurrentLocation(last.latitude, last.longitude),
            isRealFix: true,
          );
        }
      } catch (_) {
        // getLastKnownPosition unsupported on web.
      }
      return LocationResult(
        location: mock,
        isRealFix: false,
        message: 'Could not get a GPS fix right now. Showing default location.',
      );
    }
  }

  Future<CurrentLocation> current() async => (await detectCurrent()).location;

  /// Continuously emits the device position while the stream is listened to.
  Stream<CurrentLocation> positionStream() async* {
    final granted = await ensurePermission();
    if (!granted) {
      yield mock;
      return;
    }
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 5,
      ),
    ).map((p) => CurrentLocation(p.latitude, p.longitude));
  }

  /// Distance between two coordinates in meters.
  double distanceMeters(double lat1, double lon1, double lat2, double lon2) =>
      Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
}
