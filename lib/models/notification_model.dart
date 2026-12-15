class AppNotificationModel {
  final String id;
  final String userId; // email atau 'admin'
  final String title;
  final String message;
  final String type; // order | payment | withdrawal | dispute | verification | review
  final String relatedId;
  final bool isRead;
  final String createdAt;

  const AppNotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.relatedId,
    this.isRead = false,
    required this.createdAt,
  });

  AppNotificationModel copyWith({bool? isRead}) => AppNotificationModel(
        id: id,
        userId: userId,
        title: title,
        message: message,
        type: type,
        relatedId: relatedId,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'relatedId': relatedId,
        'isRead': isRead,
        'createdAt': createdAt,
      };

  factory AppNotificationModel.fromJson(Map<String, dynamic> j) =>
      AppNotificationModel(
        id: j['id']?.toString() ?? '',
        userId: j['userId']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        message: j['message']?.toString() ?? '',
        type: j['type']?.toString() ?? 'order',
        relatedId: j['relatedId']?.toString() ?? '',
        isRead: j['isRead'] as bool? ?? false,
        createdAt: j['createdAt']?.toString() ?? '',
      );
}
