class OrderModel {
  final String id;
  final String service;
  final String package;
  final String note;
  final String deadline;
  final int total;
  final String status; // Menunggu | Diproses | Selesai | Dibatalkan
  final String customerEmail;
  final String customerName;
  final String sellerName;
  final String paymentMethod; // Belum Dipilih | DANA | OVO | GoPay | BCA VA | BRI VA | Mandiri VA | QRIS
  final String paymentStatus; // Belum Dibayar | Menunggu Verifikasi | Lunas
  final int adminFee; // Komisi platform (misal 10%)
  final int sellerAmount; // Dana bersih untuk seller (90%)
  final String payoutStatus; // Belum Masuk | Ditahan Admin | Cair ke Seller

  const OrderModel({
    required this.id,
    required this.service,
    required this.package,
    required this.note,
    required this.deadline,
    required this.total,
    this.status = 'Menunggu',
    this.customerEmail = '',
    this.customerName = '',
    this.sellerName = 'B-serve Official',
    this.paymentMethod = 'Belum Dipilih',
    this.paymentStatus = 'Belum Dibayar',
    this.adminFee = 0,
    this.sellerAmount = 0,
    this.payoutStatus = 'Belum Masuk',
  });

  OrderModel copyWith({
    String? status,
    String? paymentMethod,
    String? paymentStatus,
    int? adminFee,
    int? sellerAmount,
    String? payoutStatus,
  }) =>
      OrderModel(
        id: id,
        service: service,
        package: package,
        note: note,
        deadline: deadline,
        total: total,
        status: status ?? this.status,
        customerEmail: customerEmail,
        customerName: customerName,
        sellerName: sellerName,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        adminFee: adminFee ?? this.adminFee,
        sellerAmount: sellerAmount ?? this.sellerAmount,
        payoutStatus: payoutStatus ?? this.payoutStatus,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service,
        'package': package,
        'note': note,
        'deadline': deadline,
        'total': total,
        'status': status,
        'customerEmail': customerEmail,
        'customerName': customerName,
        'sellerName': sellerName,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'adminFee': adminFee,
        'sellerAmount': sellerAmount,
        'payoutStatus': payoutStatus,
      };

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id']?.toString() ?? '',
        service: j['service']?.toString() ?? '',
        package: j['package']?.toString() ?? 'Basic',
        note: j['note']?.toString() ?? '',
        deadline: j['deadline']?.toString() ?? '',
        total: (j['total'] as num?)?.toInt() ?? 0,
        status: j['status']?.toString() ?? 'Menunggu',
        customerEmail: j['customerEmail']?.toString() ?? '',
        customerName: j['customerName']?.toString() ?? '',
        sellerName: j['sellerName']?.toString() ?? 'B-serve Official',
        paymentMethod: j['paymentMethod']?.toString() ?? 'Belum Dipilih',
        paymentStatus: j['paymentStatus']?.toString() ?? 'Belum Dibayar',
        adminFee: (j['adminFee'] as num?)?.toInt() ?? 0,
        sellerAmount: (j['sellerAmount'] as num?)?.toInt() ?? 0,
        payoutStatus: j['payoutStatus']?.toString() ?? 'Belum Masuk',
      );
}
