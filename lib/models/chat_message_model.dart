class ChatMessageModel {
  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String text;
  final String type; // text | image | sticker
  final String? mediaData;
  final String createdAt;
  final bool isEdited;

  const ChatMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.text,
    this.type = 'text',
    this.mediaData,
    required this.createdAt,
    this.isEdited = false,
  });

  ChatMessageModel copyWith({String? text, bool? isEdited}) => ChatMessageModel(
        id: id,
        roomId: roomId,
        senderId: senderId,
        senderName: senderName,
        receiverId: receiverId,
        text: text ?? this.text,
        type: type,
        mediaData: mediaData,
        createdAt: createdAt,
        isEdited: isEdited ?? this.isEdited,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'roomId': roomId,
        'senderId': senderId,
        'senderName': senderName,
        'receiverId': receiverId,
        'text': text,
        'type': type,
        'mediaData': mediaData,
        'createdAt': createdAt,
        'isEdited': isEdited,
      };

  factory ChatMessageModel.fromJson(Map<String, dynamic> j) => ChatMessageModel(
        id: j['id']?.toString() ?? '',
        roomId: j['roomId']?.toString() ?? '',
        senderId: j['senderId']?.toString() ?? '',
        senderName: j['senderName']?.toString() ?? '',
        receiverId: j['receiverId']?.toString() ?? '',
        text: j['text']?.toString() ?? '',
        type: j['type']?.toString() ?? 'text',
        mediaData: j['mediaData']?.toString(),
        createdAt: j['createdAt']?.toString() ?? '',
        isEdited: j['isEdited'] as bool? ?? false,
      );
}
