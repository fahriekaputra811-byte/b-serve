class WithdrawalModel {
  final String id;
  final String sellerId;
  final String sellerName;
  final int amount;
  final int adminFee;
  final int netAmount;
  final String bankName;
  final String accountNumber;
  final String accountHolder;
  final String status; // Requested | Approved | Processing | Paid | Rejected | Failed
  final String rejectionReason;
  final String transferProof;
  final String createdAt;
  final String updatedAt;

  const WithdrawalModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.amount,
    this.adminFee = 0,
    required this.netAmount,
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
    this.status = 'Requested',
    this.rejectionReason = '',
    this.transferProof = '',
    required this.createdAt,
    required this.updatedAt,
  });

  WithdrawalModel copyWith({
    String? status,
    String? rejectionReason,
    String? transferProof,
    String? updatedAt,
  }) =>
      WithdrawalModel(
        id: id,
        sellerId: sellerId,
        sellerName: sellerName,
        amount: amount,
        adminFee: adminFee,
        netAmount: netAmount,
        bankName: bankName,
        accountNumber: accountNumber,
        accountHolder: accountHolder,
        status: status ?? this.status,
        rejectionReason: rejectionReason ?? this.rejectionReason,
        transferProof: transferProof ?? this.transferProof,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'amount': amount,
        'adminFee': adminFee,
        'netAmount': netAmount,
        'bankName': bankName,
        'accountNumber': accountNumber,
        'accountHolder': accountHolder,
        'status': status,
        'rejectionReason': rejectionReason,
        'transferProof': transferProof,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory WithdrawalModel.fromJson(Map<String, dynamic> j) => WithdrawalModel(
        id: j['id']?.toString() ?? '',
        sellerId: j['sellerId']?.toString() ?? '',
        sellerName: j['sellerName']?.toString() ?? '',
        amount: (j['amount'] as num?)?.toInt() ?? 0,
        adminFee: (j['adminFee'] as num?)?.toInt() ?? 0,
        netAmount: (j['netAmount'] as num?)?.toInt() ?? 0,
        bankName: j['bankName']?.toString() ?? '',
        accountNumber: j['accountNumber']?.toString() ?? '',
        accountHolder: j['accountHolder']?.toString() ?? '',
        status: j['status']?.toString() ?? 'Requested',
        rejectionReason: j['rejectionReason']?.toString() ?? '',
        transferProof: j['transferProof']?.toString() ?? '',
        createdAt: j['createdAt']?.toString() ?? '',
        updatedAt: j['updatedAt']?.toString() ?? '',
      );
}
