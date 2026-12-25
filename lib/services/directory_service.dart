import 'dart:math';
import '../models/member.dart';

/// Deterministic offline 5,000-member campus tree generator.
/// Ensures the MVSR Network Tree works even when running standalone on an Android phone
/// without a reachable backend server, matching the exact backend schema.
class LocalDirectoryService {
  static const int maxCapacity = 5000;

  static const List<Map<String, String>> _departments = [
    {'code': 'CSE', 'name': 'Computer Science & Engineering', 'rollCode': '733'},
    {'code': 'IT', 'name': 'Information Technology', 'rollCode': '737'},
    {'code': 'ECE', 'name': 'Electronics & Communication Engg.', 'rollCode': '735'},
    {'code': 'EEE', 'name': 'Electrical & Electronics Engg.', 'rollCode': '734'},
    {'code': 'MECH', 'name': 'Mechanical Engineering', 'rollCode': '736'},
    {'code': 'CIVIL', 'name': 'Civil Engineering', 'rollCode': '732'},
    {'code': 'CSD', 'name': 'CSE (Data Science)', 'rollCode': '749'},
    {'code': 'CSM', 'name': 'CSE (AI & Machine Learning)', 'rollCode': '748'},
  ];

  static const List<String> _firstNames = [
    'Aarav', 'Aditi', 'Akhil', 'Ananya', 'Arjun', 'Bhavana', 'Chaitanya', 'Deepika',
    'Divya', 'Gautam', 'Harika', 'Harsha', 'Ishaan', 'Karthik', 'Kavya', 'Keerthi',
    'Lakshmi', 'Manasa', 'Nikhil', 'Nitya', 'Pooja', 'Pranav', 'Priya', 'Rahul',
    'Rohan', 'Sai', 'Sandeep', 'Sanjana', 'Shashank', 'Shivani', 'Siddharth', 'Sneha',
    'Sravani', 'Srikar', 'Srinivas', 'Sushma', 'Tanvi', 'Tejas', 'Varun', 'Vikram',
  ];

  static const List<String> _lastNames = [
    'Reddy', 'Rao', 'Sharma', 'Verma', 'Nair', 'Patel', 'Kumar', 'Goud',
    'Murthy', 'Kulkarni', 'Choudhary', 'Desai', 'Iyer', 'Joshi', 'Menon', 'Naidu',
    'Prasad', 'Raju', 'Sastry', 'Singh', 'Varma', 'Babu', 'Gupta', 'Mittal',
  ];

  static List<CampusMember>? _cache;
  static CampusTreeSummary? _treeCache;

  static double _rand(int seed) {
    final x = sin(seed * 12.9898 + 78.233) * 43758.5453;
    return x - x.floor();
  }

  static List<CampusMember> get allMembers {
    if (_cache != null) return _cache!;

    final anchors = <CampusMember>[
      const CampusMember(
        rollNumber: '2451-24-735-070',
        fullName: 'Jindam Abhinay',
        email: 'jindam.abhinay@mvsr.edu.in',
        department: 'ECE',
        year: 3,
        trustScore: 99,
        totalBorrows: 28,
        totalLends: 14,
        latitude: 17.30058,
        longitude: 78.53205,
      ),
      const CampusMember(
        rollNumber: '2451-23-733-042',
        fullName: 'Rohan K.',
        email: 'rohan.k@mvsr.edu.in',
        department: 'CSE',
        year: 3,
        trustScore: 99,
        totalBorrows: 19,
        totalLends: 31,
        latitude: 17.30055,
        longitude: 78.53210,
      ),
      const CampusMember(
        rollNumber: '2451-24-737-018',
        fullName: 'Ananya S.',
        email: 'ananya.s@mvsr.edu.in',
        department: 'IT',
        year: 2,
        trustScore: 99,
        totalBorrows: 12,
        totalLends: 24,
        latitude: 17.30125,
        longitude: 78.53245,
      ),
      const CampusMember(
        rollNumber: '2451-22-735-089',
        fullName: 'Karthik V.',
        email: 'karthik.v@mvsr.edu.in',
        department: 'ECE',
        year: 4,
        trustScore: 98,
        totalBorrows: 22,
        totalLends: 18,
        latitude: 17.30082,
        longitude: 78.53152,
      ),
      const CampusMember(
        rollNumber: '2451-23-737-055',
        fullName: 'Sneha M.',
        email: 'sneha.m@mvsr.edu.in',
        department: 'IT',
        year: 3,
        trustScore: 99,
        totalBorrows: 16,
        totalLends: 20,
        latitude: 17.30178,
        longitude: 78.53218,
      ),
      const CampusMember(
        rollNumber: '2451-23-734-031',
        fullName: 'Vikram P.',
        email: 'vikram.p@mvsr.edu.in',
        department: 'EEE',
        year: 3,
        trustScore: 97,
        totalBorrows: 14,
        totalLends: 11,
        latitude: 17.30068,
        longitude: 78.53195,
      ),
      const CampusMember(
        rollNumber: '2451-23-735-021',
        fullName: 'Pooja R.',
        email: 'pooja.r@mvsr.edu.in',
        department: 'ECE',
        year: 3,
        trustScore: 98,
        totalBorrows: 9,
        totalLends: 7,
        latitude: 17.30115,
        longitude: 78.53260,
      ),
      const CampusMember(
        rollNumber: '2451-23-733-108',
        fullName: 'Siddharth M.',
        email: 'siddharth.m@mvsr.edu.in',
        department: 'CSE',
        year: 3,
        trustScore: 99,
        totalBorrows: 15,
        totalLends: 22,
        latitude: 17.30130,
        longitude: 78.53240,
      ),
    ];

    final list = List<CampusMember>.from(anchors);
    final used = anchors.map((e) => e.rollNumber).toSet();
    const yearMap = {1: '26', 2: '25', 3: '24', 4: '23'};

    int idx = 1;
    while (list.length < maxCapacity && idx < 20000) {
      final dept = _departments[idx % _departments.length];
      final year = ((idx ~/ _departments.length) % 4) + 1;
      final seq = 100 + (idx ~/ (_departments.length * 4));
      final seqStr = ((seq % 900) + 100).toString().padLeft(3, '0');
      final roll = '2451-${yearMap[year]}-${dept['rollCode']}-$seqStr';

      if (used.add(roll)) {
        final f = _firstNames[(idx * 7) % _firstNames.length];
        final l = _lastNames[(idx * 11 + year) % _lastNames.length];
        final trust = 88 + (_rand(idx) * 12).floor();
        list.add(
          CampusMember(
            rollNumber: roll,
            fullName: '$f $l',
            email: '${f.toLowerCase()}.${l.toLowerCase()}.${dept['code']!.toLowerCase()}$seq@mvsr.edu.in',
            department: dept['code']!,
            year: year,
            trustScore: trust,
            totalBorrows: (_rand(idx + 3) * 15).floor(),
            totalLends: (_rand(idx + 9) * 12).floor(),
            isVerified: idx % 25 != 0,
            latitude: 17.2980 + _rand(idx + 17) * 0.0062,
            longitude: 78.5290 + _rand(idx + 29) * 0.0062,
          ),
        );
      }
      idx++;
    }

    _cache = list;
    return list;
  }

  static CampusTreeSummary getTreeSummary() {
    if (_treeCache != null) return _treeCache!;
    final members = allMembers;

    int verifiedTotal = 0;
    int trustSumAll = 0;

    final deptNodes = <DepartmentNode>[];
    for (final d in _departments) {
      final code = d['code']!;
      final deptMembers = members.where((m) => m.department == code).toList();
      final yearNodes = <YearNode>[];
      int dVerified = 0;
      int dTrust = 0;

      for (int y = 1; y <= 4; y++) {
        final ym = deptMembers.where((m) => m.year == y).toList();
        final yVerified = ym.where((m) => m.isVerified).length;
        final yTrust = ym.fold<int>(0, (s, m) => s + m.trustScore);
        dVerified += yVerified;
        dTrust += yTrust;
        yearNodes.add(
          YearNode(
            year: y,
            count: ym.length,
            verifiedCount: yVerified,
            avgTrustScore: ym.isEmpty ? 0 : ((yTrust / ym.length) * 10).round() / 10,
          ),
        );
      }

      verifiedTotal += dVerified;
      trustSumAll += dTrust;
      deptNodes.add(
        DepartmentNode(
          code: code,
          name: d['name']!,
          count: deptMembers.length,
          verifiedCount: dVerified,
          avgTrustScore: deptMembers.isEmpty ? 0 : ((dTrust / deptMembers.length) * 10).round() / 10,
          years: yearNodes,
        ),
      );
    }

    _treeCache = CampusTreeSummary(
      campusName: 'MVSR Engineering College',
      maxCapacity: maxCapacity,
      totalMembers: members.length,
      verifiedMembers: verifiedTotal,
      remainingSlots: (maxCapacity - members.length).clamp(0, maxCapacity),
      avgTrustScore: members.isEmpty ? 0 : ((trustSumAll / members.length) * 10).round() / 10,
      departments: deptNodes,
    );
    return _treeCache!;
  }

  static PaginatedMembersResult queryMembers({
    int page = 1,
    int limit = 30,
    String query = '',
    String department = '',
    int? year,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = allMembers.where((m) {
      if (department.isNotEmpty && department != 'ALL' && m.department != department) return false;
      if (year != null && year >= 1 && year <= 4 && m.year != year) return false;
      if (q.isNotEmpty) {
        final match = m.fullName.toLowerCase().contains(q) ||
            m.rollNumber.toLowerCase().contains(q) ||
            m.email.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    final start = ((page - 1) * limit).clamp(0, filtered.length);
    final end = (start + limit).clamp(0, filtered.length);
    final totalPages = max(1, (filtered.length / limit).ceil());

    return PaginatedMembersResult(
      members: filtered.sublist(start, end),
      total: filtered.length,
      page: page,
      limit: limit,
      totalPages: totalPages,
    );
  }
}
