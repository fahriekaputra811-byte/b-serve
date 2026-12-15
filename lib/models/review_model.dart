class ReviewModel {
  final String id;
  final String orderId;
  final String serviceId;
  final String sellerId;
  final String buyerId;
  final String buyerName;
  final int rating; // 1..5
  final String comment;
  final String createdAt;
  final bool isModerated;

  const ReviewModel({
    required this.id,
    required this.orderId,
    required this.serviceId,
    required this.sellerId,
    required this.buyerId,
    required this.buyerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.isModerated = false,
  });

  ReviewModel copyWith({bool? isModerated}) => ReviewModel(
        id: id,
        orderId: orderId,
        serviceId: serviceId,
        sellerId: sellerId,
        buyerId: buyerId,
        buyerName: buyerName,
        rating: rating,
        comment: comment,
        createdAt: createdAt,
        isModerated: isModerated ?? this.isModerated,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'serviceId': serviceId,
        'sellerId': sellerId,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt,
        'isModerated': isModerated,
      };

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id: j['id']?.toString() ?? '',
        orderId: j['orderId']?.toString() ?? '',
        serviceId: j['serviceId']?.toString() ?? '',
        sellerId: j['sellerId']?.toString() ?? '',
        buyerId: j['buyerId']?.toString() ?? '',
        buyerName: j['buyerName']?.toString() ?? '',
        rating: (j['rating'] as num?)?.toInt() ?? 5,
        comment: j['comment']?.toString() ?? '',
        createdAt: j['createdAt']?.toString() ?? '',
        isModerated: j['isModerated'] as bool? ?? false,
      );
}
