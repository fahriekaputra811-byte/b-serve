class SellerServiceModel {
  final String id;
  final String sellerEmail;
  final String sellerName;
  final String title;
  final String categoryName;
  final int price;
  final String description;
  final String rating;

  const SellerServiceModel({
    required this.id,
    required this.sellerEmail,
    required this.sellerName,
    required this.title,
    required this.categoryName,
    required this.price,
    required this.description,
    this.rating = '⭐ 4.9 (Baru)',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sellerEmail': sellerEmail,
        'sellerName': sellerName,
        'title': title,
        'categoryName': categoryName,
        'price': price,
        'description': description,
        'rating': rating,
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
        rating: j['rating']?.toString() ?? '⭐ 4.9 (Baru)',
      );
}
