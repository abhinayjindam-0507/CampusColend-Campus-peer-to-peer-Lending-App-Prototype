import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_colend/services/directory_service.dart';
import 'package:campus_colend/services/security_service.dart';

void main() {
  group('SecurityService & Cryptographic QR Handshake', () {
    test('validates MVSR institutional email domains and roll numbers', () {
      expect(SecurityService.verifyCampusDomain('jindam.abhinay@mvsr.edu.in'), isTrue);
      expect(SecurityService.verifyCampusDomain('student@mvsrec.edu.in'), isTrue);
      expect(SecurityService.verifyCampusDomain('outsider@gmail.com'), isFalse);

      expect(SecurityService.validateRollNumber('2451-24-735-070'), isTrue);
      expect(SecurityService.validateRollNumber('2451-23-733-042'), isTrue);
      expect(SecurityService.validateRollNumber('INVALID-123'), isFalse);
    });

    test('generates and verifies HMAC-SHA256 rotating QR payload', () {
      const epoch = 1766700000;
      final token = SecurityService.generateRotatingToken(
        rentalId: 'RENT-CC-101',
        itemId: 'CC-101',
        peerRole: 'LENDER',
        overrideEpochSeconds: epoch,
      );

      final ok = SecurityService.verifyScannedQrPayload(
        token.payloadJson,
        expectedItemId: 'CC-101',
        overrideEpochSeconds: epoch + 30,
      );
      expect(ok.isValid, isTrue);

      // Tampered signature must fail
      final tamperedMap = Map<String, dynamic>.from(jsonDecode(token.payloadJson) as Map);
      tamperedMap['sig'] = 'DEADBEEF00';
      final tampered = SecurityService.verifyScannedQrPayload(
        jsonEncode(tamperedMap),
        expectedItemId: 'CC-101',
        overrideEpochSeconds: epoch + 10,
      );
      expect(tampered.isValid, isFalse);

      // Wrong item must fail
      final wrongItem = SecurityService.verifyScannedQrPayload(
        token.payloadJson,
        expectedItemId: 'CC-999',
        overrideEpochSeconds: epoch + 10,
      );
      expect(wrongItem.isValid, isFalse);

      // Expired (> 1 bucket drift) must fail
      final expired = SecurityService.verifyScannedQrPayload(
        token.payloadJson,
        expectedItemId: 'CC-101',
        overrideEpochSeconds: epoch + 180,
      );
      expect(expired.isValid, isFalse);
    });

    test('hashes image bytes with SHA-256 and detects content differences', () {
      final h1 = SecurityService.hashBytes(Uint8List.fromList([1, 2, 3, 4]));
      final h2 = SecurityService.hashBytes(Uint8List.fromList([1, 2, 3, 4]));
      final h3 = SecurityService.hashBytes(Uint8List.fromList([1, 2, 3, 5]));
      expect(h1, equals(h2));
      expect(h1, isNot(equals(h3)));
      expect(h1.length, equals(12));
    });

    test('verifies Haversine Safe Hub proximity <= 75m threshold', () {
      final inside = SecurityService.verifySafeHubProximity(
        userLat: 17.30058,
        userLng: 78.53205,
        preferredHubId: 'HUB-LIB',
      );
      expect(inside.isWithinSafeHub, isTrue);
      expect(inside.distanceMeters, lessThanOrEqualTo(75.0));

      final outside = SecurityService.verifySafeHubProximity(
        userLat: 17.3050,
        userLng: 78.5380,
        preferredHubId: 'HUB-LIB',
      );
      expect(outside.isWithinSafeHub, isFalse);
      expect(outside.distanceMeters, greaterThan(75.0));
    });
  });

  group('5,000-Member Working Tree Directory', () {
    test('generates 5,000 members across 8 departments and 4 years', () {
      final summary = LocalDirectoryService.getTreeSummary();
      expect(summary.maxCapacity, equals(5000));
      expect(summary.totalMembers, equals(5000));
      expect(summary.departments.length, equals(8));
      expect(summary.remainingSlots, equals(0));

      final totalFromDepts = summary.departments.fold<int>(0, (s, d) => s + d.count);
      expect(totalFromDepts, equals(5000));
    });

    test('paginates and searches Jindam Abhinay cleanly', () {
      final result = LocalDirectoryService.queryMembers(
        page: 1,
        limit: 25,
        query: '2451-24-735-070',
      );
      expect(result.total, equals(1));
      expect(result.members.first.fullName, equals('Jindam Abhinay'));
      expect(result.members.first.department, equals('ECE'));

      final ecePage = LocalDirectoryService.queryMembers(
        page: 1,
        limit: 25,
        department: 'ECE',
      );
      expect(ecePage.members.length, equals(25));
      expect(ecePage.total, greaterThan(500));
    });
  });
}
