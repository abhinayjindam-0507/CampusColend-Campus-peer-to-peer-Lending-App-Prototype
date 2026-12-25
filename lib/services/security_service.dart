import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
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

class QrVerificationResult {
  final bool isValid;
  final String message;
  final Map<String, dynamic>? payload;

  const QrVerificationResult({
    required this.isValid,
    required this.message,
    this.payload,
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
  // Override via --dart-define=HMAC_SECRET=... for custom deployments.
  // In production, perform QR signing and verification exclusively server-side.
  static const String _campusHmacSecret = String.fromEnvironment(
    'HMAC_SECRET',
    defaultValue: 'CAMPUS_COLEND_MVSR_HMAC_SECRET_2451_24_735_070',
  );

  /// Canonical string signed by HMAC-SHA256 (identical in Dart & Node.js)
  static String canonicalSigningString({
    required String rentalId,
    required String itemId,
    required String role,
    required int timeBucket,
  }) {
    return 'CAMPUS_COLEND_V1|$rentalId|$itemId|$role|$timeBucket|MVSR_NETWORK_VERIFIED';
  }

  /// Generates dynamic HMAC-SHA256 60-second rotating handover token embedded inside QR JSON
  static HandshakeToken generateRotatingToken({
    required String rentalId,
    required String itemId,
    required String peerRole, // 'LENDER' or 'BORROWER'
    int? overrideEpochSeconds,
  }) {
    final epochSeconds = overrideEpochSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final timeBucket = epochSeconds ~/ 60;
    final secondsRemaining = 60 - (epochSeconds % 60);

    final signingInput = canonicalSigningString(
      rentalId: rentalId,
      itemId: itemId,
      role: peerRole,
      timeBucket: timeBucket,
    );
    final key = utf8.encode(_campusHmacSecret);
    final digest = Hmac(sha256, key).convert(utf8.encode(signingInput));
    final rawToken = digest.toString();
    final shortCode = rawToken.substring(0, 10).toUpperCase();

    final payload = {
      'p': 'CAMPUS_COLEND_V1',
      'rid': rentalId,
      'iid': itemId,
      'role': peerRole,
      'tb': timeBucket,
      'ts': epochSeconds,
      'net': 'MVSR_NETWORK_VERIFIED',
      'sig': shortCode,
    };

    return HandshakeToken(
      rawToken: rawToken,
      shortCode: shortCode,
      timeBucket: timeBucket,
      secondsRemaining: secondsRemaining,
      payloadJson: jsonEncode(payload),
    );
  }

  /// Verifies an actual scanned QR payload JSON string (rejects invalid, wrong-item, expired, or tampered QRs)
  static QrVerificationResult verifyScannedQrPayload(
    String rawQrValue, {
    String? expectedItemId,
    int? overrideEpochSeconds,
  }) {
    try {
      final decoded = jsonDecode(rawQrValue);
      if (decoded is! Map<String, dynamic>) {
        return const QrVerificationResult(
          isValid: false,
          message: 'Unrecognized QR format. Please scan a CampusColend handover QR.',
        );
      }

      if (decoded['p'] != 'CAMPUS_COLEND_V1' || decoded['net'] != 'MVSR_NETWORK_VERIFIED') {
        return const QrVerificationResult(
          isValid: false,
          message: 'QR is not a verified MVSR CampusColend token.',
        );
      }

      final rid = decoded['rid']?.toString() ?? '';
      final iid = decoded['iid']?.toString() ?? '';
      final role = decoded['role']?.toString() ?? '';
      final sig = (decoded['sig']?.toString() ?? '').toUpperCase();
      final tb = (decoded['tb'] as num?)?.toInt();

      if (rid.isEmpty || iid.isEmpty || role.isEmpty || sig.length < 10 || tb == null) {
        return const QrVerificationResult(
          isValid: false,
          message: 'QR payload is incomplete or corrupted.',
        );
      }

      if (expectedItemId != null && iid != expectedItemId) {
        return QrVerificationResult(
          isValid: false,
          message: 'QR mismatch: scanned code is for item $iid, expected $expectedItemId.',
        );
      }

      final epochSeconds = overrideEpochSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
      final currentBucket = epochSeconds ~/ 60;
      if ((currentBucket - tb).abs() > 1) {
        return const QrVerificationResult(
          isValid: false,
          message: 'QR code expired (> 60s window). Ask the peer to refresh.',
        );
      }

      final signingInput = canonicalSigningString(
        rentalId: rid,
        itemId: iid,
        role: role,
        timeBucket: tb,
      );
      final expectedSig = Hmac(sha256, utf8.encode(_campusHmacSecret))
          .convert(utf8.encode(signingInput))
          .toString()
          .substring(0, 10)
          .toUpperCase();

      if (expectedSig != sig) {
        return const QrVerificationResult(
          isValid: false,
          message: 'Invalid cryptographic signature — possible tampered QR code.',
        );
      }

      return QrVerificationResult(
        isValid: true,
        message: 'Verified HMAC-SHA256 handshake for $iid ($role).',
        payload: decoded,
      );
    } catch (_) {
      return const QrVerificationResult(
        isValid: false,
        message: 'Could not decode QR code. Ensure you are scanning a valid handover QR.',
      );
    }
  }

  /// Verifies a short code against current or previous 60s bucket
  static bool verifyHandshakeToken({
    required String tokenToVerify,
    required String rentalId,
    required String itemId,
    required String peerRole,
    int? overrideEpochSeconds,
  }) {
    final epochSeconds = overrideEpochSeconds ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000);
    final currentBucket = epochSeconds ~/ 60;
    final key = utf8.encode(_campusHmacSecret);
    final hmacSha256 = Hmac(sha256, key);

    for (final bucket in [currentBucket, currentBucket - 1]) {
      final signingInput = canonicalSigningString(
        rentalId: rentalId,
        itemId: itemId,
        role: peerRole,
        timeBucket: bucket,
      );
      final expectedDigest = hmacSha256.convert(utf8.encode(signingInput));
      if (expectedDigest.toString().toUpperCase().startsWith(tokenToVerify.toUpperCase())) {
        return true;
      }
    }
    return false;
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
    String? preferredHubName,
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

      final isPreferred = (preferredHubId != null && hub.id == preferredHubId) ||
          (preferredHubName != null && hub.name == preferredHubName);
      if (isPreferred) {
        final isInside = distance <= hub.radiusMeters;
        return SafeHubVerificationResult(
          isWithinSafeHub: isInside,
          distanceMeters: distance,
          safeHub: hub,
          statusMessage: isInside
              ? 'Verified inside ${hub.name} (${distance.toStringAsFixed(1)}m ≤ ${hub.radiusMeters}m)'
              : 'Outside ${hub.name} (${distance.toStringAsFixed(1)}m > ${hub.radiusMeters}m threshold)',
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
          : 'Move to nearest Safe Hub: ${closestHub.name} (${minDistance.toStringAsFixed(0)}m away)',
    );
  }

  /// Hashes raw bytes (e.g., inspection photo contents) with SHA-256
  static String hashBytes(Uint8List bytes) {
    return sha256.convert(bytes).toString().substring(0, 12).toUpperCase();
  }

  /// Generates SHA-256 digital custody condition hash for item inspection
  static String generateConditionInspectionHash({
    required String itemId,
    required String serialNumber,
    required String inspectionNotes,
    required int timestamp,
    List<String>? photoPaths,
    List<String>? photoDigests,
  }) {
    final digestsOrNames = (photoDigests != null && photoDigests.isNotEmpty)
        ? photoDigests.join(',')
        : (photoPaths != null && photoPaths.isNotEmpty)
            ? photoPaths.map((p) => p.split(RegExp(r'[/\\]')).last).join(',')
            : 'NO_PHOTO';
    final count = (photoDigests != null && photoDigests.isNotEmpty)
        ? photoDigests.length
        : (photoPaths?.length ?? 0);
    final rawString =
        'CONDITION_AUDIT::$itemId::$serialNumber::$inspectionNotes::$count::$digestsOrNames::$timestamp';
    final digest = sha256.convert(utf8.encode(rawString));
    return digest.toString().substring(0, 16).toUpperCase();
  }

  /// Institutional domain verification for MVSR college students
  static bool verifyCampusDomain(String email) {
    final trimmed = email.trim().toLowerCase();
    return trimmed.endsWith('@mvsr.edu.in') ||
        trimmed.endsWith('@mvsrec.edu.in');
  }

  /// Validate student roll number format (e.g. 2451-24-735-070)
  static bool validateRollNumber(String rollNo) {
    final regex = RegExp(r'^2451-\d{2}-\d{3}-\d{3}$');
    return regex.hasMatch(rollNo.trim());
  }
}
