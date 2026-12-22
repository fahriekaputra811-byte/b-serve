import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message_model.dart';
import 'firestore_sync.dart';
import 'notification_service.dart';

/// Filter anti-transaksi di luar aplikasi:
/// Memblokir nomor WA/HP, info rekening bank/e-wallet, dan tautan eksternal.
class ChatFilter {
  static final _phoneRegex = RegExp(
    r'(\+?62|0)[\s.\-]?8[\d\s.\-]{7,13}|\b\d{9,15}\b',
    caseSensitive: false,
  );
  static final _waKeywordRegex = RegExp(
    r'\b(wa|whatsapp|w\.a|no\s*hp|nomor\s*hp|nomor\s*wa|no\s*wa|telepon|telp|hubungi\s*di)\b',
    caseSensitive: false,
  );
  static final _bankKeywordRegex = RegExp(
    r'\b(bca|bri|bni|mandiri|bsi|cimb|permata|danamon|seabank|jago|dana|ovo|gopay|shopeepay|linkaja|norek|no\s*rek|rekening|transfer\s*ke|tf\s*ke|qris\s*pribadi)\b',
    caseSensitive: false,
  );
  static final _linkRegex = RegExp(
    r'(https?:\/\/|www\.|wa\.me|t\.me|bit\.ly|linktr\.ee|[a-z0-9\-]+\.(com|id|net|org|co|io|me|xyz|site|online)\b)',
    caseSensitive: false,
  );

  /// Mengembalikan null jika pesan aman, atau pesan alasan jika terdeteksi pelanggaran.
  static String? validateMessage(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Pesan tidak boleh kosong';
    if (_linkRegex.hasMatch(text)) {
      return 'Pesan diblokir: Dilarang mengirim tautan atau link eksternal.';
    }
    if (_phoneRegex.hasMatch(text) || _waKeywordRegex.hasMatch(text)) {
      return 'Pesan diblokir: Dilarang mengirim nomor HP / WhatsApp.';
    }
    if (_bankKeywordRegex.hasMatch(text)) {
      return 'Pesan diblokir: Dilarang mengirim informasi rekening bank / e-wallet. Gunakan pembayaran resmi B-serve.';
    }
    return null;
  }
}

class ChatService extends ChangeNotifier {
  ChatService._();
  static final instance = ChatService._();

  static const _key = 'chats_v1';
  List<ChatMessageModel> _messages = [];
  StreamSubscription? _sub;
  String? _activeUserEmail;

  /// Mengaktifkan sinkronisasi pesan chat secara real-time khusus milik pengguna
  /// yang sedang login agar lolos Firestore Rules (tidak terkena `permission-denied`).
  void startRealtimeSync({String? userEmail}) {
    if (!FirestoreSync.instance.isAvailable) return;
    final cleanEmail = (userEmail ?? '').trim().toLowerCase();
    if (cleanEmail.isEmpty) return;

    if (_sub != null && _activeUserEmail == cleanEmail) return;
    _sub?.cancel();
    _activeUserEmail = cleanEmail;

    _sub = FirestoreSync.instance.watchUserChats(cleanEmail, (docs) async {
      final cloudMsgs = docs.map((e) => ChatMessageModel.fromJson(e)).toList();
      final byId = <String, ChatMessageModel>{
        for (final m in _messages) m.id: m,
      };
      for (final m in cloudMsgs) {
        byId[m.id] = m;
      }
      _messages = byId.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final p = await SharedPreferences.getInstance();
      await p.setString(
        _key,
        jsonEncode(_messages.map((e) => e.toJson()).toList()),
      );
      notifyListeners();
    });
  }

  void stopRealtimeSync() {
    _sub?.cancel();
    _sub = null;
    _activeUserEmail = null;
  }

  List<ChatMessageModel> get allMessages => List.unmodifiable(_messages);

  static String roomIdFor(String a, String b) {
    final list = [a.trim().toLowerCase(), b.trim().toLowerCase()]..sort();
    return '${list[0]}__${list[1]}';
  }

  Future<void> load({String? userEmail}) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _messages = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _messages = list
            .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      } catch (_) {
        _messages = [];
      }
    }

    final cleanEmail = (userEmail ?? _activeUserEmail ?? '').trim().toLowerCase();
    if (cleanEmail.isNotEmpty) {
      startRealtimeSync(userEmail: cleanEmail);
    }
    notifyListeners();
  }

  List<ChatMessageModel> messagesInRoom(String userA, String userB) {
    final room = roomIdFor(userA, userB);
    return List.unmodifiable(_messages.where((m) => m.roomId == room));
  }

  /// Daftar lawan bicara terakhir untuk halaman Inbox Chat.
  List<ChatMessageModel> inboxForUser(String userEmail) {
    final clean = userEmail.trim().toLowerCase();
    final seenRooms = <String>{};
    final latest = <ChatMessageModel>[];
    for (final m in _messages.reversed) {
      if (m.senderId.toLowerCase() != clean &&
          m.receiverId.toLowerCase() != clean) {
        continue;
      }
      if (seenRooms.add(m.roomId)) {
        latest.add(m);
      }
    }
    return latest;
  }

  Future<String?> sendMessage({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String text,
    String type = 'text',
    String? mediaData,
  }) async {
    if (type == 'text') {
      final filterError = ChatFilter.validateMessage(text);
      if (filterError != null) return filterError;
    }

    final cleanSender = senderId.trim().toLowerCase();
    final cleanReceiver = receiverId.trim().toLowerCase();

    final msg = ChatMessageModel(
      id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
      roomId: roomIdFor(cleanSender, cleanReceiver),
      senderId: cleanSender,
      senderName: senderName,
      receiverId: cleanReceiver,
      text: text.trim(),
      type: type,
      mediaData: mediaData,
      createdAt: DateTime.now().toIso8601String(),
    );
    _messages.add(msg);
    await _save(msg);

    await NotificationService.instance.push(
      userId: cleanReceiver,
      title: 'Pesan Baru dari $senderName',
      message: type == 'image'
          ? '📷 Mengirim foto'
          : (type == 'sticker' ? '✨ Mengirim stiker' : msg.text),
      type: 'order',
      relatedId: cleanSender,
    );
    return null;
  }

  /// Update pesan milik pengirim sendiri (tetap melewati ChatFilter).
  Future<String?> editMessage({
    required String messageId,
    required String senderId,
    required String newText,
  }) async {
    final filterError = ChatFilter.validateMessage(newText);
    if (filterError != null) return filterError;

    ChatMessageModel? updated;
    _messages = _messages.map((m) {
      if (m.id == messageId && m.senderId == senderId) {
        updated = m.copyWith(text: newText.trim(), isEdited: true);
        return updated!;
      }
      return m;
    }).toList();

    if (updated != null) {
      await _save(updated!);
    }
    return null;
  }

  /// Hapus pesan milik pengirim sendiri.
  Future<void> deleteMessage({
    required String messageId,
    required String senderId,
  }) async {
    _messages.removeWhere((m) => m.id == messageId && m.senderId == senderId);
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_messages.map((e) => e.toJson()).toList()),
    );
    await FirestoreSync.instance.deleteDoc('chats', messageId);
    notifyListeners();
  }

  /// Hapus seluruh percakapan dalam satu room.
  Future<void> deleteRoom(String userA, String userB) async {
    final room = roomIdFor(userA, userB);
    final toDelete = _messages.where((m) => m.roomId == room).toList();
    _messages.removeWhere((m) => m.roomId == room);
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_messages.map((e) => e.toJson()).toList()),
    );
    for (final m in toDelete) {
      await FirestoreSync.instance.deleteDoc('chats', m.id);
    }
    notifyListeners();
  }

  Future<void> _save(ChatMessageModel latest) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_messages.map((e) => e.toJson()).toList()),
    );
    await FirestoreSync.instance.setDoc('chats', latest.id, latest.toJson());
    notifyListeners();
  }
}
