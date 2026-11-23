class OrderModel {
  final String id;
  final String service;
  final String package;
  final String note;
  final String deadline;
  final int total;
  final String status; // Menunggu | Diproses | Selesai | Dibatalkan

  const OrderModel({
    required this.id,
    required this.service,
    required this.package,
    required this.note,
    required this.deadline,
    required this.total,
    this.status = 'Menunggu',
  });

  OrderModel copyWith({String? status}) => OrderModel(
        id: id,
        service: service,
        package: package,
        note: note,
        deadline: deadline,
        total: total,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'service': service,
        'package': package,
        'note': note,
        'deadline': deadline,
        'total': total,
        'status': status,
      };

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id'],
        service: j['service'],
        package: j['package'],
        note: j['note'],
        deadline: j['deadline'],
        total: j['total'],
        status: j['status'],
      );
}
