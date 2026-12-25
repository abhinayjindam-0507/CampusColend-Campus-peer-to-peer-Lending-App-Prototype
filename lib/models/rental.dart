enum RentalStatus {
  requested,
  escrowLocked,
  handshakeReady,
  activeCustody,
  returnPending,
  completed,
}

class RentalSession {
  final String rentalId;
  final String itemId;
  final String itemTitle;
  final String borrowerName;
  final String borrowerRollNo;
  final String lenderName;
  final String lenderRollNo;
  final RentalStatus status;
  final DateTime startTime;
  final Duration totalDuration;
  final int dailyRate;
  final int depositLocked;
  final String conditionHash;
  final String safeHubName;
  final String upiTransactionId;
  final List<String> inspectionPhotoPaths;

  const RentalSession({
    required this.rentalId,
    required this.itemId,
    required this.itemTitle,
    required this.borrowerName,
    required this.borrowerRollNo,
    required this.lenderName,
    required this.lenderRollNo,
    required this.status,
    required this.startTime,
    required this.totalDuration,
    required this.dailyRate,
    required this.depositLocked,
    required this.conditionHash,
    required this.safeHubName,
    required this.upiTransactionId,
    this.inspectionPhotoPaths = const [],
  });

  Duration get remainingTime {
    final elapsed = DateTime.now().difference(startTime);
    final remaining = totalDuration - elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  String get formattedRemaining {
    final rem = remainingTime;
    final hours = rem.inHours.toString().padLeft(2, '0');
    final minutes = (rem.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (rem.inSeconds % 60).toString().padLeft(2, '0');
    return '${hours}h ${minutes}m ${seconds}s';
  }

  RentalSession copyWith({
    String? rentalId,
    String? itemId,
    String? itemTitle,
    String? borrowerName,
    String? borrowerRollNo,
    String? lenderName,
    String? lenderRollNo,
    RentalStatus? status,
    DateTime? startTime,
    Duration? totalDuration,
    int? dailyRate,
    int? depositLocked,
    String? conditionHash,
    String? safeHubName,
    String? upiTransactionId,
    List<String>? inspectionPhotoPaths,
  }) {
    return RentalSession(
      rentalId: rentalId ?? this.rentalId,
      itemId: itemId ?? this.itemId,
      itemTitle: itemTitle ?? this.itemTitle,
      borrowerName: borrowerName ?? this.borrowerName,
      borrowerRollNo: borrowerRollNo ?? this.borrowerRollNo,
      lenderName: lenderName ?? this.lenderName,
      lenderRollNo: lenderRollNo ?? this.lenderRollNo,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      totalDuration: totalDuration ?? this.totalDuration,
      dailyRate: dailyRate ?? this.dailyRate,
      depositLocked: depositLocked ?? this.depositLocked,
      conditionHash: conditionHash ?? this.conditionHash,
      safeHubName: safeHubName ?? this.safeHubName,
      upiTransactionId: upiTransactionId ?? this.upiTransactionId,
      inspectionPhotoPaths: inspectionPhotoPaths ?? this.inspectionPhotoPaths,
    );
  }
}
