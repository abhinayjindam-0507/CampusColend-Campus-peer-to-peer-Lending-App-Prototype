enum RequestStatus {
  open,
  offerReceived,
  fulfilled,
}

class ItemOffer {
  final String id;
  final String requestId;
  final String offeredByName;
  final String offeredByRollNo;
  final int offeredByTrustScore;
  final int pricePerDay;
  final String itemNotes;
  final String safeHub;
  final DateTime createdAt;

  const ItemOffer({
    required this.id,
    required this.requestId,
    required this.offeredByName,
    required this.offeredByRollNo,
    required this.offeredByTrustScore,
    required this.pricePerDay,
    required this.itemNotes,
    required this.safeHub,
    required this.createdAt,
  });
}

class ItemRequest {
  final String id;
  final String title;
  final String description;
  final String category;
  final int maxBudgetPerDay;
  final String urgency;
  final String requestedByName;
  final String requestedByRollNo;
  final String preferredSafeHub;
  final RequestStatus status;
  final DateTime createdAt;
  final List<ItemOffer> offers;

  const ItemRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.maxBudgetPerDay,
    required this.urgency,
    required this.requestedByName,
    required this.requestedByRollNo,
    required this.preferredSafeHub,
    required this.status,
    required this.createdAt,
    this.offers = const [],
  });

  ItemRequest copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    int? maxBudgetPerDay,
    String? urgency,
    String? requestedByName,
    String? requestedByRollNo,
    String? preferredSafeHub,
    RequestStatus? status,
    DateTime? createdAt,
    List<ItemOffer>? offers,
  }) {
    return ItemRequest(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      maxBudgetPerDay: maxBudgetPerDay ?? this.maxBudgetPerDay,
      urgency: urgency ?? this.urgency,
      requestedByName: requestedByName ?? this.requestedByName,
      requestedByRollNo: requestedByRollNo ?? this.requestedByRollNo,
      preferredSafeHub: preferredSafeHub ?? this.preferredSafeHub,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      offers: offers ?? this.offers,
    );
  }
}
