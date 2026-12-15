class SellerServiceModel {
  final String id;
  final String sellerEmail;
  final String sellerName;
  final String title;
  final String categoryName;
  final int price;
  final String description;
  final int estimatedDays;
  final String? mainImageBase64;
  final List<String> extraImagesBase64;
  final String portfolioNote;
  final bool isActive;

  const SellerServiceModel({
    required this.id,
    required this.sellerEmail,
    required this.sellerName,
    required this.title,
    required this.categoryName,
    required this.price,
    required this.description,
    this.estimatedDays = 3,
    this.mainImageBase64,
    this.extraImagesBase64 = const [],
    this.portfolioNote = '',
    this.isActive = true,
  });

  SellerServiceModel copyWith({
    String? title,
    String? categoryName,
    int? price,
    String? description,
    int? estimatedDays,
    String? mainImageBase64,
    List<String>? extraImagesBase64,
    String? portfolioNote,
    bool? isActive,
  }) =>
      SellerServiceModel(
        id: id,
        sellerEmail: sellerEmail,
        sellerName: sellerName,
        title: title ?? this.title,
        categoryName: categoryName ?? this.categoryName,
        price: price ?? this.price,
        description: description ?? this.description,
        estimatedDays: estimatedDays ?? this.estimatedDays,
        mainImageBase64: mainImageBase64 ?? this.mainImageBase64,
        extraImagesBase64: extraImagesBase64 ?? this.extraImagesBase64,
        portfolioNote: portfolioNote ?? this.portfolioNote,
        isActive: isActive ?? this.isActive,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sellerEmail': sellerEmail,
        'sellerName': sellerName,
        'title': title,
        'categoryName': categoryName,
        'price': price,
        'description': description,
        'estimatedDays': estimatedDays,
        'mainImageBase64': mainImageBase64,
        'extraImagesBase64': extraImagesBase64,
        'portfolioNote': portfolioNote,
        'isActive': isActive,
      };

  factory SellerServiceModel.fromJson(Map<String, dynamic> j) =>
      SellerServiceModel(
        id: j['id']?.toString() ?? '',
        sellerEmail: j['sellerEmail']?.toString() ?? '',
        sellerName: j['sellerName']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        categoryName: j['categoryName']?.toString() ?? 'Desain Grafis',
        price: (j['price'] as num?)?.toInt() ?? 25000,
        description: j['description']?.toString() ?? '',
        estimatedDays: (j['estimatedDays'] as num?)?.toInt() ?? 3,
        mainImageBase64: j['mainImageBase64']?.toString(),
        extraImagesBase64: (j['extraImagesBase64'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        portfolioNote: j['portfolioNote']?.toString() ?? '',
        isActive: j['isActive'] as bool? ?? true,
      );
}
