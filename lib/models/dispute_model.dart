class DisputeModel {
  final String id;
  final String orderId;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String reason;
  final String description;
  final String? evidenceBase64;
  final String sellerResponse;
  final String resolution; // Ditolak | Perbaikan Pekerjaan | Refund Sebagian | Refund Penuh | Kesepakatan Kedua Pihak
  final String adminNote;
  final String status; // Submitted | Under Review | Waiting for Seller Response | Waiting for Buyer Response | Resolved | Rejected
  final String createdAt;
  final List<String> history;

  const DisputeModel({
    required this.id,
    required this.orderId,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.reason,
    required this.description,
    this.evidenceBase64,
    this.sellerResponse = '',
    this.resolution = '',
    this.adminNote = '',
    this.status = 'Submitted',
    required this.createdAt,
    this.history = const [],
  });

  DisputeModel copyWith({
    String? sellerResponse,
    String? resolution,
    String? adminNote,
    String? status,
    List<String>? history,
  }) =>
      DisputeModel(
        id: id,
        orderId: orderId,
        buyerId: buyerId,
        buyerName: buyerName,
        sellerId: sellerId,
        sellerName: sellerName,
        reason: reason,
        description: description,
        evidenceBase64: evidenceBase64,
        sellerResponse: sellerResponse ?? this.sellerResponse,
        resolution: resolution ?? this.resolution,
        adminNote: adminNote ?? this.adminNote,
        status: status ?? this.status,
        createdAt: createdAt,
        history: history ?? this.history,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'reason': reason,
        'description': description,
        'evidenceBase64': evidenceBase64,
        'sellerResponse': sellerResponse,
        'resolution': resolution,
        'adminNote': adminNote,
        'status': status,
        'createdAt': createdAt,
        'history': history,
      };

  factory DisputeModel.fromJson(Map<String, dynamic> j) => DisputeModel(
        id: j['id']?.toString() ?? '',
        orderId: j['orderId']?.toString() ?? '',
        buyerId: j['buyerId']?.toString() ?? '',
        buyerName: j['buyerName']?.toString() ?? '',
        sellerId: j['sellerId']?.toString() ?? '',
        sellerName: j['sellerName']?.toString() ?? '',
        reason: j['reason']?.toString() ?? '',
        description: j['description']?.toString() ?? '',
        evidenceBase64: j['evidenceBase64']?.toString(),
        sellerResponse: j['sellerResponse']?.toString() ?? '',
        resolution: j['resolution']?.toString() ?? '',
        adminNote: j['adminNote']?.toString() ?? '',
        status: j['status']?.toString() ?? 'Submitted',
        createdAt: j['createdAt']?.toString() ?? '',
        history: (j['history'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}
