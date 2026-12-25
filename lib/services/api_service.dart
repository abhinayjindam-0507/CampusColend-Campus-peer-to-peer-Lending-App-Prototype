import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/campus_item.dart';
import '../models/item_request.dart';
import '../models/member.dart';
import 'package:flutter/material.dart';

class SosBroadcastResult {
  final bool fromServer;
  final int peersNotified;
  final int totalMembersScanned;
  final int radiusMeters;
  final bool usedLiveCoords;
  final String message;

  const SosBroadcastResult({
    required this.fromServer,
    required this.peersNotified,
    required this.totalMembersScanned,
    required this.radiusMeters,
    required this.usedLiveCoords,
    required this.message,
  });
}

class AuthSession {
  final String fullName;
  final String rollNumber;
  final String email;
  final String department;
  final int year;
  final int trustScore;
  final int totalBorrows;
  final int totalLends;

  const AuthSession({
    required this.fullName,
    required this.rollNumber,
    required this.email,
    required this.department,
    this.year = 3,
    this.trustScore = 99,
    this.totalBorrows = 28,
    this.totalLends = 14,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'JA';
    if (parts.length == 1) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static const AuthSession defaultStudent = AuthSession(
    fullName: 'Jindam Abhinay',
    rollNumber: '2451-24-735-070',
    email: 'jindam.abhinay@mvsr.edu.in',
    department: 'ECE',
    year: 3,
    trustScore: 99,
    totalBorrows: 28,
    totalLends: 14,
  );
}

class ApiService {
  static const String _prefBaseUrlKey = 'cc_api_base_url';
  static const String _prefUserNameKey = 'cc_user_name';
  static const String _prefUserRollKey = 'cc_user_roll';
  static const String _prefUserEmailKey = 'cc_user_email';
  static const String _prefUserDeptKey = 'cc_user_dept';
  static const String _prefUserYearKey = 'cc_user_year';
  static const String _prefUserTrustKey = 'cc_user_trust';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String _baseUrl = _defaultBaseUrl();
  static bool isOnline = false;
  static int? lastMemberCount;
  static AuthSession currentUser = AuthSession.defaultStudent;

  static String _defaultBaseUrl() {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://localhost:4000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000'; // Android emulator host loopback
    }
    return 'http://127.0.0.1:4000';
  }

  static String get baseUrl => _baseUrl;

  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_prefBaseUrlKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _baseUrl = savedUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
      final savedRoll = prefs.getString(_prefUserRollKey);
      final savedName = prefs.getString(_prefUserNameKey);
      if (savedRoll != null && savedName != null) {
        currentUser = AuthSession(
          fullName: savedName,
          rollNumber: savedRoll,
          email: prefs.getString(_prefUserEmailKey) ?? '',
          department: prefs.getString(_prefUserDeptKey) ?? 'ECE',
          year: prefs.getInt(_prefUserYearKey) ?? 3,
          trustScore: prefs.getInt(_prefUserTrustKey) ?? 99,
        );
      }
    } catch (_) {
      // SharedPreferences unavailable in certain headless test environments
    }
  }

  static Future<void> setBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return;
    _baseUrl = cleaned;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefBaseUrlKey, _baseUrl);
    } catch (_) {}
  }

  static Future<void> saveUser(AuthSession user) async {
    currentUser = user;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefUserNameKey, user.fullName);
      await prefs.setString(_prefUserRollKey, user.rollNumber);
      await prefs.setString(_prefUserEmailKey, user.email);
      await prefs.setString(_prefUserDeptKey, user.department);
      await prefs.setInt(_prefUserYearKey, user.year);
      await prefs.setInt(_prefUserTrustKey, user.trustScore);
    } catch (_) {}
  }

  static Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$_baseUrl$path').replace(queryParameters: query);
  }

  static Future<Map<String, dynamic>?> checkHealth() async {
    try {
      final res = await http.get(_uri('/api/health')).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
        isOnline = true;
        lastMemberCount = (data['memberCount'] as num?)?.toInt();
        return data;
      }
    } catch (_) {}
    isOnline = false;
    return null;
  }

  static IconData _iconForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('calc')) return Icons.calculate_rounded;
    if (lower.contains('cam')) return Icons.camera_alt_rounded;
    if (lower.contains('lab') || lower.contains('iot')) return Icons.developer_board_rounded;
    if (lower.contains('adapt') || lower.contains('zero')) return Icons.electrical_services_rounded;
    if (lower.contains('phone')) return Icons.phone_iphone_rounded;
    return Icons.devices_other_rounded;
  }

  static Future<List<CampusItem>?> fetchItems() async {
    try {
      final res = await http
          .get(_uri('/api/items', {'limit': '100'}))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawItems = (data['items'] as List<dynamic>? ?? const []);
        isOnline = true;
        return rawItems.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          final cat = (m['category'] ?? 'Other').toString();
          return CampusItem(
            id: (m['id'] ?? '').toString(),
            title: (m['title'] ?? '').toString(),
            description: (m['description'] ?? '').toString(),
            ownerName: (m['ownerName'] ?? 'Verified Peer').toString(),
            ownerRollNo: (m['ownerRollNo'] ?? '').toString(),
            ownerDepartment: (m['ownerDepartment'] ?? 'MVSR Engineering').toString(),
            category: cat,
            pricePerDay: (m['pricePerDay'] as num?)?.toInt() ?? 0,
            depositAmount: (m['depositAmount'] as num?)?.toInt() ?? 0,
            distance: (m['distance'] ?? '120m away').toString(),
            distanceMeters: (m['distanceMeters'] as num?)?.toDouble() ?? 120.0,
            trustScore: (m['trustScore'] as num?)?.toInt() ?? 98,
            safeHub: (m['safeHub'] ?? 'Central Library Safe Hub').toString(),
            icon: _iconForCategory(cat),
            zeroDeposit: m['zeroDeposit'] == true,
            serialNumber: (m['serialNumber'] ?? 'MVSR-DEV').toString(),
          );
        }).toList();
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<CampusItem?> createItem(CampusItem item) async {
    try {
      final res = await http
          .post(
            _uri('/api/items'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': item.title,
              'description': item.description,
              'category': item.category,
              'pricePerDay': item.pricePerDay,
              'depositAmount': item.depositAmount,
              'zeroDeposit': item.zeroDeposit,
              'safeHub': item.safeHub,
              'ownerName': item.ownerName,
              'ownerRollNo': item.ownerRollNo,
              'ownerDepartment': item.ownerDepartment,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final m = Map<String, dynamic>.from(data['item'] as Map);
        isOnline = true;
        return item.copyWith(
          id: m['id'].toString(),
          serialNumber: m['serialNumber'].toString(),
        );
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<List<ItemRequest>?> fetchRequests() async {
    try {
      final res = await http
          .get(_uri('/api/items/requests'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (data['requests'] as List<dynamic>? ?? const []);
        isOnline = true;
        return raw.map((e) {
          final r = Map<String, dynamic>.from(e as Map);
          final offersRaw = (r['offers'] as List<dynamic>? ?? const []);
          final statusStr = (r['status'] ?? 'OPEN').toString().toUpperCase();
          final status = statusStr == 'OFFER_RECEIVED'
              ? RequestStatus.offerReceived
              : statusStr == 'FULFILLED'
                  ? RequestStatus.fulfilled
                  : RequestStatus.open;
          return ItemRequest(
            id: (r['id'] ?? '').toString(),
            title: (r['title'] ?? '').toString(),
            description: (r['description'] ?? '').toString(),
            category: (r['category'] ?? 'Other').toString(),
            maxBudgetPerDay: (r['maxBudgetPerDay'] as num?)?.toInt() ?? 100,
            urgency: (r['urgency'] ?? 'Urgent (Today)').toString(),
            requestedByName: (r['requestedByName'] ?? '').toString(),
            requestedByRollNo: (r['requestedByRollNo'] ?? '').toString(),
            preferredSafeHub: (r['preferredSafeHub'] ?? 'Central Library Safe Hub').toString(),
            status: status,
            createdAt: DateTime.tryParse((r['createdAt'] ?? '').toString()) ?? DateTime.now(),
            offers: offersRaw.map((o) {
              final om = Map<String, dynamic>.from(o as Map);
              return ItemOffer(
                id: (om['id'] ?? '').toString(),
                requestId: (om['requestId'] ?? '').toString(),
                offeredByName: (om['offeredByName'] ?? '').toString(),
                offeredByRollNo: (om['offeredByRollNo'] ?? '').toString(),
                offeredByTrustScore: (om['offeredByTrustScore'] as num?)?.toInt() ?? 98,
                pricePerDay: (om['pricePerDay'] as num?)?.toInt() ?? 50,
                itemNotes: (om['itemNotes'] ?? '').toString(),
                safeHub: (om['safeHub'] ?? 'Central Library Safe Hub').toString(),
                createdAt: DateTime.tryParse((om['createdAt'] ?? '').toString()) ?? DateTime.now(),
              );
            }).toList(),
          );
        }).toList();
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<bool> createRequest(ItemRequest request) async {
    try {
      final res = await http
          .post(
            _uri('/api/items/requests'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': request.title,
              'description': request.description,
              'category': request.category,
              'maxBudgetPerDay': request.maxBudgetPerDay,
              'urgency': request.urgency,
              'preferredSafeHub': request.preferredSafeHub,
              'requestedByName': request.requestedByName,
              'requestedByRollNo': request.requestedByRollNo,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201) {
        isOnline = true;
        return true;
      }
    } catch (_) {
      isOnline = false;
    }
    return false;
  }

  static Future<bool> submitOffer(ItemOffer offer) async {
    try {
      final res = await http
          .post(
            _uri('/api/items/requests/${offer.requestId}/offers'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'pricePerDay': offer.pricePerDay,
              'itemNotes': offer.itemNotes,
              'safeHub': offer.safeHub,
              'offeredByName': offer.offeredByName,
              'offeredByRollNo': offer.offeredByRollNo,
              'offeredByTrustScore': offer.offeredByTrustScore,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201) {
        isOnline = true;
        return true;
      }
    } catch (_) {
      isOnline = false;
    }
    return false;
  }

  static Future<SosBroadcastResult?> sendUrgentSos({
    required String itemRequirement,
    double? latitude,
    double? longitude,
    int radiusMeters = 500,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/items/urgent-sos'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'itemRequirement': itemRequirement,
              'latitude': latitude,
              'longitude': longitude,
              'requesterRollNo': currentUser.rollNumber,
              'radiusMeters': radiusMeters,
            }),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        isOnline = true;
        return SosBroadcastResult(
          fromServer: true,
          peersNotified: (data['peersNotified'] as num?)?.toInt() ?? 0,
          totalMembersScanned: (data['totalMembersScanned'] as num?)?.toInt() ?? 5000,
          radiusMeters: (data['radiusMeters'] as num?)?.toInt() ?? radiusMeters,
          usedLiveCoords: data['usedLiveCoords'] == true,
          message: (data['message'] ?? '').toString(),
        );
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<CampusTreeSummary?> fetchMembersTree() async {
    try {
      final res = await http
          .get(_uri('/api/members/tree'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        isOnline = true;
        final data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
        lastMemberCount = (data['totalMembers'] as num?)?.toInt();
        return CampusTreeSummary.fromJson(data);
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<PaginatedMembersResult?> fetchMembers({
    int page = 1,
    int limit = 30,
    String query = '',
    String department = '',
    int? year,
  }) async {
    try {
      final params = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };
      if (query.trim().isNotEmpty) params['q'] = query.trim();
      if (department.isNotEmpty && department != 'ALL') params['department'] = department;
      if (year != null && year >= 1 && year <= 4) params['year'] = year.toString();

      final res = await http
          .get(_uri('/api/members', params))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        isOnline = true;
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final raw = (data['members'] as List<dynamic>? ?? const []);
        return PaginatedMembersResult(
          members: raw
              .map((m) => CampusMember.fromJson(Map<String, dynamic>.from(m as Map)))
              .toList(),
          total: (data['total'] as num?)?.toInt() ?? 0,
          page: (data['page'] as num?)?.toInt() ?? page,
          limit: (data['limit'] as num?)?.toInt() ?? limit,
          totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
        );
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<Map<String, dynamic>> verifyStudent({
    required String email,
    required String rollNumber,
    required String fullName,
    required String department,
    required int year,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/auth/verify-student'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'rollNumber': rollNumber,
              'fullName': fullName,
              'department': department,
              'year': year,
            }),
          )
          .timeout(const Duration(seconds: 4));
      final data = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
      if (res.statusCode == 200 && data['verified'] == true) {
        isOnline = true;
        final u = Map<String, dynamic>.from(data['user'] as Map);
        await saveUser(
          AuthSession(
            fullName: (u['fullName'] ?? fullName).toString(),
            rollNumber: (u['rollNumber'] ?? rollNumber).toString(),
            email: (u['email'] ?? email).toString(),
            department: (u['department'] ?? department).toString(),
            year: (u['year'] as num?)?.toInt() ?? year,
            trustScore: (u['trustScore'] as num?)?.toInt() ?? 95,
            totalBorrows: (u['totalBorrows'] as num?)?.toInt() ?? 0,
            totalLends: (u['totalLends'] as num?)?.toInt() ?? 0,
          ),
        );
      }
      return data;
    } catch (_) {
      isOnline = false;
      return {
        'verified': false,
        'offline': true,
        'error': 'Server unreachable at $_baseUrl',
      };
    }
  }

  static Future<Map<String, dynamic>?> completeHandshake({
    required String rentalId,
    required String itemId,
    required String itemTitle,
    required String borrowerName,
    required String borrowerRollNo,
    required String lenderName,
    required String lenderRollNo,
    required int dailyRate,
    required int depositLocked,
    required String conditionHash,
    required String safeHubName,
    required int photoCount,
  }) async {
    try {
      final res = await http
          .post(
            _uri('/api/handshake/complete'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'rentalId': rentalId,
              'itemId': itemId,
              'itemTitle': itemTitle,
              'borrowerName': borrowerName,
              'borrowerRollNo': borrowerRollNo,
              'lenderName': lenderName,
              'lenderRollNo': lenderRollNo,
              'dailyRate': dailyRate,
              'depositLocked': depositLocked,
              'conditionHash': conditionHash,
              'safeHubName': safeHubName,
              'photoCount': photoCount,
            }),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 201) {
        isOnline = true;
        return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> releaseEscrow(String rentalId) async {
    try {
      final res = await http
          .post(
            _uri('/api/escrow/release'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'rentalId': rentalId}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        isOnline = true;
        return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
      }
    } catch (_) {
      isOnline = false;
    }
    return null;
  }
}
