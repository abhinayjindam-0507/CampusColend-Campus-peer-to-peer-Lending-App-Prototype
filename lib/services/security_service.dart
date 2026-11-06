import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import '../models/safe_hub.dart';

class HandshakeToken {
  final String rawToken;
  final String shortCode;
  final int timeBucket;
  final int secondsRemaining;
  final String payloadJson;

  const HandshakeToken({
    required this.rawToken,
    required this.shortCode,
    required this.timeBucket,
    required this.secondsRemaining,
    required this.payloadJson,
  });
}

class SafeHubVerificationResult {
  final bool isWithinSafeHub;
  final double distanceMeters;
  final SafeHub safeHub;
  final String statusMessage;

  const SafeHubVerificationResult({
    required this.isWithinSafeHub,
    required this.distanceMeters,
    required this.safeHub,
    required this.statusMessage,
  });
}

class SecurityService {
  // Secret salt for CampusColend MVSR enclave
  static const String _campusHmacSecret =
      'CAMPUS_COLEND_MVSR_HMAC_SECRET_2451_24_737_110';

  /// Generates dynamic HMAC-SHA256 60-second rotating handover token
  static HandshakeToken generateRotatingToken({
    required String rentalId,
    required String itemId,
    required String peerRole, // 'LENDER' or 'BORROWER'
  }) {
    final now = DateTime.now();
    final epochSeconds = now.millisecondsSinceEpoch ~/ 1000;
    final timeBucket = epochSeconds ~/ 60; // 60-second window
    final secondsRemaining = 60 - (epochSeconds % 60);

    final payload = {
      'p': 'CAMPUS_COLEND_V1',
      'rid': rentalId,
      'iid': itemId,
      'role': peerRole,
      'tb': timeBucket,
      'ts': epochSeconds,
      'net': 'MVSR_NETWORK_VERIFIED',
    };

    final payloadJson = jsonEncode(payload);
    final key = utf8.encode(_campusHmacSecret);
    final bytes = utf8.encode('$payloadJson:$timeBucket');
    final hmacSha256 = Hmac(sha256, key);
    final digest = hmacSha256.convert(bytes);
    final rawToken = digest.toString();
    final shortCode = rawToken.substring(0, 10).toUpperCase();

    return HandshakeToken(
      rawToken: rawToken,
      shortCode: shortCode,
      timeBucket: timeBucket,
      secondsRemaining: secondsRemaining,
      payloadJson: payloadJson,
    );
  }

  /// Verifies an incoming QR payload against time window (with +/- 1 step drift tolerance)
  static bool verifyHandshakeToken({
    required String tokenToVerify,
    required String payloadJson,
  }) {
    try {
      final now = DateTime.now();
      final currentBucket = (now.millisecondsSinceEpoch ~/ 1000) ~/ 60;
      final key = utf8.encode(_campusHmacSecret);
      final hmacSha256 = Hmac(sha256, key);

      // Verify for current bucket or previous bucket (grace period)
      for (final bucket in [currentBucket, currentBucket - 1]) {
        final expectedDigest = hmacSha256.convert(
          utf8.encode('$payloadJson:$bucket'),
        );
        if (expectedDigest.toString().toUpperCase().startsWith(
              tokenToVerify.toUpperCase(),
            )) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Calculates Haversine distance in meters between student coordinates & campus Safe Hub
  static double calculateHaversineDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const double earthRadiusMeters = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);

  /// Background GPS Safe Hub Verifier (enforcing <= 75 meters radius)
  static SafeHubVerificationResult verifySafeHubProximity({
    required double userLat,
    required double userLng,
    String? preferredHubId,
  }) {
    SafeHub closestHub = SafeHub.mvsrHubs.first;
    double minDistance = double.infinity;

    for (final hub in SafeHub.mvsrHubs) {
      final distance = calculateHaversineDistance(
        lat1: userLat,
        lon1: userLng,
        lat2: hub.latitude,
        lon2: hub.longitude,
      );

      if (preferredHubId != null && hub.id == preferredHubId) {
        final isInside = distance <= hub.radiusMeters;
        return SafeHubVerificationResult(
          isWithinSafeHub: isInside,
          distanceMeters: distance,
          safeHub: hub,
          statusMessage: isInside
              ? 'Verified inside ${hub.name} (${distance.toStringAsFixed(1)}m <= 75m)'
              : 'Outside ${hub.name} (${distance.toStringAsFixed(1)}m > 75m threshold)',
        );
      }

      if (distance < minDistance) {
        minDistance = distance;
        closestHub = hub;
      }
    }

    final isWithin = minDistance <= closestHub.radiusMeters;
    return SafeHubVerificationResult(
      isWithinSafeHub: isWithin,
      distanceMeters: minDistance,
      safeHub: closestHub,
      statusMessage: isWithin
          ? 'Safe Hub Geofence Passed: ${closestHub.name} (${minDistance.toStringAsFixed(1)}m)'
          : 'Move to nearest Safe Hub: ${closestHub.name} (${minDistance.toStringAsFixed(1)}m away)',
    );
  }

  /// Generates SHA-256 digital custody condition hash for item inspection
  static String generateConditionInspectionHash({
    required String itemId,
    required String serialNumber,
    required String inspectionNotes,
    required int timestamp,
  }) {
    final rawString =
        'CONDITION_AUDIT::$itemId::$serialNumber::$inspectionNotes::$timestamp';
    final bytes = utf8.encode(rawString);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 16).toUpperCase();
  }

  /// Institutional domain verification for MVSR college students
  static bool verifyCampusDomain(String email) {
    final trimmed = email.trim().toLowerCase();
    return trimmed.endsWith('@mvsr.edu.in') ||
        trimmed.endsWith('@mvsrec.edu.in');
  }

  /// Validate student roll number format (e.g. 2451-24-737-110)
  static bool validateRollNumber(String rollNo) {
    final regex = RegExp(r'^2451-\d{2}-\d{3}-\d{3}$');
    return regex.hasMatch(rollNo.trim());
  }
}
