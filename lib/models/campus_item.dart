import 'package:flutter/material.dart';

class CampusItem {
  final String id;
  final String title;
  final String description;
  final String ownerName;
  final String ownerRollNo;
  final String ownerDepartment;
  final String category;
  final int pricePerDay;
  final int depositAmount;
  final String distance;
  final double distanceMeters;
  final int trustScore;
  final String safeHub;
  final IconData icon;
  final bool zeroDeposit;
  final bool isAvailable;
  final String serialNumber;

  const CampusItem({
    required this.id,
    required this.title,
    this.description = 'Verified academic equipment available for campus peer lending.',
    required this.ownerName,
    this.ownerRollNo = '2451-24-737-xxx',
    this.ownerDepartment = 'MVSR Engineering',
    required this.category,
    required this.pricePerDay,
    this.depositAmount = 0,
    required this.distance,
    this.distanceMeters = 120.0,
    required this.trustScore,
    required this.safeHub,
    required this.icon,
    this.zeroDeposit = false,
    this.isAvailable = true,
    this.serialNumber = 'MVSR-DEV-8921',
  });

  CampusItem copyWith({
    String? id,
    String? title,
    String? description,
    String? ownerName,
    String? ownerRollNo,
    String? ownerDepartment,
    String? category,
    int? pricePerDay,
    int? depositAmount,
    String? distance,
    double? distanceMeters,
    int? trustScore,
    String? safeHub,
    IconData? icon,
    bool? zeroDeposit,
    bool? isAvailable,
    String? serialNumber,
  }) {
    return CampusItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      ownerName: ownerName ?? this.ownerName,
      ownerRollNo: ownerRollNo ?? this.ownerRollNo,
      ownerDepartment: ownerDepartment ?? this.ownerDepartment,
      category: category ?? this.category,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      depositAmount: depositAmount ?? this.depositAmount,
      distance: distance ?? this.distance,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      trustScore: trustScore ?? this.trustScore,
      safeHub: safeHub ?? this.safeHub,
      icon: icon ?? this.icon,
      zeroDeposit: zeroDeposit ?? this.zeroDeposit,
      isAvailable: isAvailable ?? this.isAvailable,
      serialNumber: serialNumber ?? this.serialNumber,
    );
  }
}
