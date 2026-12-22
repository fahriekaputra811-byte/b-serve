import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import 'chat_screen.dart';

/// Daftar percakapan (Inbox Chat) untuk Pembeli maupun Penjual.
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  String _myEmail = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final email = (await AuthService.instance.currentEmail() ?? '').trim().toLowerCase();
    await ChatService.instance.load(userEmail: email);
    if (!mounted) return;
    setState(() => _myEmail = email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Pesan / Chat'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: ChatService.instance,
        builder: (context, _) {
          final inbox = _myEmail.isEmpty
              ? const []
              : ChatService.instance.inboxForUser(_myEmail);
          if (inbox.isEmpty) {
            return const Center(child: Text('Belum ada percakapan'));
          }
          return ListView.separated(
            itemCount: inbox.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final m = inbox[i];
              final isMe = m.senderId.toLowerCase() == _myEmail.toLowerCase();
              final peerEmail = isMe ? m.receiverId : m.senderId;
              final peerName = isMe ? peerEmail : m.senderName;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Text(
                    peerName.isNotEmpty ? peerName[0].toUpperCase() : 'C',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(peerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(m.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  tooltip: 'Hapus Percakapan',
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: () => ChatService.instance.deleteRoom(_myEmail, peerEmail),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      peerEmail: peerEmail,
                      peerName: peerName,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
