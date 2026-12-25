class CampusMember {
  final String rollNumber;
  final String fullName;
  final String email;
  final String department;
  final int year;
  final int trustScore;
  final int totalBorrows;
  final int totalLends;
  final bool isVerified;
  final double? latitude;
  final double? longitude;
  final String? distanceLabel;

  const CampusMember({
    required this.rollNumber,
    required this.fullName,
    required this.email,
    required this.department,
    required this.year,
    required this.trustScore,
    this.totalBorrows = 0,
    this.totalLends = 0,
    this.isVerified = true,
    this.latitude,
    this.longitude,
    this.distanceLabel,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'CC';
    if (parts.length == 1) return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory CampusMember.fromJson(Map<String, dynamic> json) {
    return CampusMember(
      rollNumber: (json['rollNumber'] ?? json['roll_number'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['full_name'] ?? 'Student').toString(),
      email: (json['email'] ?? '').toString(),
      department: (json['department'] ?? 'ECE').toString(),
      year: (json['year'] as num?)?.toInt() ?? 3,
      trustScore: (json['trustScore'] as num? ?? json['trust_score'] as num?)?.toInt() ?? 95,
      totalBorrows: (json['totalBorrows'] as num? ?? json['total_borrows'] as num?)?.toInt() ?? 0,
      totalLends: (json['totalLends'] as num? ?? json['total_lends'] as num?)?.toInt() ?? 0,
      isVerified: json['isVerified'] == true || json['is_verified'] == 1 || json['isVerified'] == null,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      distanceLabel: json['distanceLabel']?.toString(),
    );
  }
}

class YearNode {
  final int year;
  final int count;
  final int verifiedCount;
  final double avgTrustScore;

  const YearNode({
    required this.year,
    required this.count,
    required this.verifiedCount,
    required this.avgTrustScore,
  });

  factory YearNode.fromJson(Map<String, dynamic> json) {
    return YearNode(
      year: (json['year'] as num?)?.toInt() ?? 1,
      count: (json['count'] as num?)?.toInt() ?? 0,
      verifiedCount: (json['verifiedCount'] as num?)?.toInt() ?? 0,
      avgTrustScore: (json['avgTrustScore'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DepartmentNode {
  final String code;
  final String name;
  final int count;
  final int verifiedCount;
  final double avgTrustScore;
  final List<YearNode> years;

  const DepartmentNode({
    required this.code,
    required this.name,
    required this.count,
    required this.verifiedCount,
    required this.avgTrustScore,
    required this.years,
  });

  factory DepartmentNode.fromJson(Map<String, dynamic> json) {
    final yearsRaw = (json['years'] as List<dynamic>? ?? const []);
    return DepartmentNode(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? json['code'] ?? '').toString(),
      count: (json['count'] as num?)?.toInt() ?? 0,
      verifiedCount: (json['verifiedCount'] as num?)?.toInt() ?? 0,
      avgTrustScore: (json['avgTrustScore'] as num?)?.toDouble() ?? 0,
      years: yearsRaw.map((y) => YearNode.fromJson(Map<String, dynamic>.from(y as Map))).toList(),
    );
  }
}

class CampusTreeSummary {
  final String campusName;
  final int maxCapacity;
  final int totalMembers;
  final int verifiedMembers;
  final int remainingSlots;
  final double avgTrustScore;
  final List<DepartmentNode> departments;

  const CampusTreeSummary({
    required this.campusName,
    required this.maxCapacity,
    required this.totalMembers,
    required this.verifiedMembers,
    required this.remainingSlots,
    required this.avgTrustScore,
    required this.departments,
  });

  double get utilization => maxCapacity == 0 ? 0 : (totalMembers / maxCapacity).clamp(0.0, 1.0);

  factory CampusTreeSummary.fromJson(Map<String, dynamic> json) {
    final deptsRaw = (json['departments'] as List<dynamic>? ?? const []);
    return CampusTreeSummary(
      campusName: (json['campusName'] ?? 'MVSR Engineering College').toString(),
      maxCapacity: (json['maxCapacity'] as num?)?.toInt() ?? 5000,
      totalMembers: (json['totalMembers'] as num?)?.toInt() ?? 0,
      verifiedMembers: (json['verifiedMembers'] as num?)?.toInt() ?? 0,
      remainingSlots: (json['remainingSlots'] as num?)?.toInt() ?? 0,
      avgTrustScore: (json['avgTrustScore'] as num?)?.toDouble() ?? 0,
      departments: deptsRaw
          .map((d) => DepartmentNode.fromJson(Map<String, dynamic>.from(d as Map)))
          .toList(),
    );
  }
}

class PaginatedMembersResult {
  final List<CampusMember> members;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const PaginatedMembersResult({
    required this.members,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });
}
