class OrderModel {
  final String id; // transaction_id
  final String serviceId;
  final String service;
  final String package;
  final String note;
  final String deadline;
  final int total;
  final String status; // Menunggu | In Progress | Waiting for Buyer Confirmation | Selesai | Dibatalkan | Disputed
  final String customerEmail; // buyer_id
  final String customerName;
  final String sellerId; // seller_id (wajib unik per pemilik jasa)
  final String sellerName;
  final String paymentMethod;
  final String paymentStatus; // Belum Dibayar | Menunggu Verifikasi | Lunas
  final int adminFee;
  final int sellerAmount;
  final String payoutStatus; // Belum Masuk | Ditahan Admin | Tersedia | Dalam Proses Pencairan | Paid Out | Dibekukan
  final String createdAt;
  final String? confirmedAt;
  final String deliveryNote;

  const OrderModel({
    required this.id,
    this.serviceId = '',
    required this.service,
    required this.package,
    required this.note,
    required this.deadline,
    required this.total,
    this.status = 'Menunggu',
    this.customerEmail = '',
    this.customerName = '',
    this.sellerId = '',
    this.sellerName = 'B-serve Official',
    this.paymentMethod = 'Belum Dipilih',
    this.paymentStatus = 'Belum Dibayar',
    this.adminFee = 0,
    this.sellerAmount = 0,
    this.payoutStatus = 'Belum Masuk',
    this.createdAt = '',
    this.confirmedAt,
    this.deliveryNote = '',
  });

  /// Masa perlindungan buyer 3 x 24 jam setelah konfirmasi selesai.
  bool get isWithinProtectionPeriod {
    if (confirmedAt == null || confirmedAt!.isEmpty) return false;
    final dt = DateTime.tryParse(confirmedAt!);
    if (dt == null) return false;
    return DateTime.now().difference(dt).inHours < 72;
  }

  OrderModel copyWith({
    String? status,
    String? paymentMethod,
    String? paymentStatus,
    int? adminFee,
    int? sellerAmount,
    String? payoutStatus,
    String? confirmedAt,
    String? deliveryNote,
  }) =>
      OrderModel(
        id: id,
        serviceId: serviceId,
        service: service,
        package: package,
        note: note,
        deadline: deadline,
        total: total,
        status: status ?? this.status,
        customerEmail: customerEmail,
        customerName: customerName,
        sellerId: sellerId,
        sellerName: sellerName,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        adminFee: adminFee ?? this.adminFee,
        sellerAmount: sellerAmount ?? this.sellerAmount,
        payoutStatus: payoutStatus ?? this.payoutStatus,
        createdAt: createdAt,
        confirmedAt: confirmedAt ?? this.confirmedAt,
        deliveryNote: deliveryNote ?? this.deliveryNote,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'serviceId': serviceId,
        'service': service,
        'package': package,
        'note': note,
        'deadline': deadline,
        'total': total,
        'status': status,
        'customerEmail': customerEmail,
        'customerName': customerName,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'adminFee': adminFee,
        'sellerAmount': sellerAmount,
        'payoutStatus': payoutStatus,
        'createdAt': createdAt,
        'confirmedAt': confirmedAt,
        'deliveryNote': deliveryNote,
      };

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id']?.toString() ?? '',
        serviceId: j['serviceId']?.toString() ?? '',
        service: j['service']?.toString() ?? '',
        package: j['package']?.toString() ?? 'Basic',
        note: j['note']?.toString() ?? '',
        deadline: j['deadline']?.toString() ?? '',
        total: (j['total'] as num?)?.toInt() ?? 0,
        status: j['status']?.toString() ?? 'Menunggu',
        customerEmail: j['customerEmail']?.toString() ?? '',
        customerName: j['customerName']?.toString() ?? '',
        sellerId: j['sellerId']?.toString() ?? '',
        sellerName: j['sellerName']?.toString() ?? 'B-serve Official',
        paymentMethod: j['paymentMethod']?.toString() ?? 'Belum Dipilih',
        paymentStatus: j['paymentStatus']?.toString() ?? 'Belum Dibayar',
        adminFee: (j['adminFee'] as num?)?.toInt() ?? 0,
        sellerAmount: (j['sellerAmount'] as num?)?.toInt() ?? 0,
        payoutStatus: j['payoutStatus']?.toString() ?? 'Belum Masuk',
        createdAt: j['createdAt']?.toString() ?? '',
        confirmedAt: j['confirmedAt']?.toString(),
        deliveryNote: j['deliveryNote']?.toString() ?? '',
      );
}
