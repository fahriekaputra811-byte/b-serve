import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/image_helper.dart';
import '../../models/chat_message_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';

/// Halaman chat ala WhatsApp antara Pembeli & Penjual:
/// Mendukung CRUD (Kirim teks/foto/stiker, Edit teks, Hapus pesan)
/// serta filter otomatis pemblokiran nomor WA/HP, rekening bank/e-wallet, dan link.
class ChatScreen extends StatefulWidget {
  final String peerEmail;
  final String peerName;

  const ChatScreen({
    super.key,
    required this.peerEmail,
    required this.peerName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  String _myEmail = '';
  String _myName = 'Pengguna';
  String? _filterWarning;
  bool _showStickers = false;
  bool _uploadingPhoto = false;

  static const _stickers = [
    ('👍', 'Mantap!'),
    ('🔥', 'Keren Banget'),
    ('🤝', 'Deal!'),
    ('🎨', 'Siap Desain'),
    ('⏳', 'Sebentar Ya'),
    ('🎉', 'Selesai!'),
    ('🙏', 'Terima Kasih'),
    ('⭐', 'Bintang 5'),
    ('👋', 'Halo Kak'),
    ('🚀', 'Langsung Gas'),
    ('💡', 'Ada Ide'),
    ('📦', 'Hasil Dikirim'),
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final p = await AuthService.instance.currentProfile();
    final email = (p?['email'] ?? '').trim().toLowerCase();
    await ChatService.instance.load(userEmail: email);
    if (!mounted) return;
    setState(() {
      _myEmail = email;
      _myName = (p?['storeName']?.isNotEmpty == true)
          ? p!['storeName']!
          : (p?['name'] ?? 'Pengguna');
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    if (_myEmail.isEmpty) return;
    final err = await ChatService.instance.sendMessage(
      senderId: _myEmail,
      senderName: _myName,
      receiverId: widget.peerEmail,
      text: _ctrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _filterWarning = err);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.red.shade700),
      );
      return;
    }
    setState(() {
      _filterWarning = null;
      _ctrl.clear();
    });
  }

  Future<void> _sendPhoto() async {
    if (_myEmail.isEmpty || _uploadingPhoto) return;
    setState(() => _uploadingPhoto = true);
    final res = await ImageHelper.pickFromGallery();
    if (!mounted) return;
    setState(() => _uploadingPhoto = false);
    if (res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error!), backgroundColor: Colors.red.shade700),
      );
      return;
    }
    if (res.base64Data != null) {
      await ChatService.instance.sendMessage(
        senderId: _myEmail,
        senderName: _myName,
        receiverId: widget.peerEmail,
        text: '📷 Foto',
        type: 'image',
        mediaData: res.base64Data,
      );
    }
  }

  Future<void> _sendSticker(String emoji, String label) async {
    if (_myEmail.isEmpty) return;
    setState(() => _showStickers = false);
    await ChatService.instance.sendMessage(
      senderId: _myEmail,
      senderName: _myName,
      receiverId: widget.peerEmail,
      text: label,
      type: 'sticker',
      mediaData: '$emoji|$label',
    );
  }

  Future<void> _showMessageActions(ChatMessageModel m) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.type == 'text')
              ListTile(
                leading: const Icon(Icons.edit, color: AppColors.primary),
                title: const Text('Edit Pesan'),
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Hapus Pesan', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    if (action == 'delete') {
      await ChatService.instance.deleteMessage(
        messageId: m.id,
        senderId: _myEmail,
      );
      return;
    }

    if (action == 'edit') {
      final editCtrl = TextEditingController(text: m.text);
      final newText = await showDialog<String?>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Edit Pesan'),
          content: TextField(
            controller: editCtrl,
            maxLines: 3,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, editCtrl.text),
              child: const Text('Simpan'),
            ),
          ],
        ),
      );
      if (newText != null && mounted) {
        final err = await ChatService.instance.editMessage(
          messageId: m.id,
          senderId: _myEmail,
          newText: newText,
        );
        if (err != null && mounted) {
          setState(() => _filterWarning = err);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err), backgroundColor: Colors.red.shade700),
          );
        }
      }
    }
  }

  Widget _buildMessageContent(ChatMessageModel m, bool isMe) {
    if (m.type == 'image') {
      return GestureDetector(
        onTap: () => ImageHelper.showPreview(
          context,
          imageData: m.mediaData,
          title: 'Foto dari ${m.senderName}',
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ImageHelper.buildImageOrFallback(
            base64Data: m.mediaData,
            width: 190,
            height: 190,
            fallback: const Icon(Icons.broken_image, size: 48),
          ),
        ),
      );
    }

    if (m.type == 'sticker') {
      final parts = (m.mediaData ?? '👍|Mantap!').split('|');
      final emoji = parts.first;
      final label = parts.length > 1 ? parts[1] : m.text;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.field.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 42)),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            m.text,
            style: TextStyle(
              color: isMe ? Colors.white : AppColors.dark,
            ),
          ),
          if (m.isEdited)
            Text(
              'diedit',
              style: TextStyle(
                fontSize: 10,
                color: isMe ? Colors.white70 : Colors.grey,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FC),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.peerName, style: const TextStyle(fontSize: 16)),
            const Text(
              'Chat Aman B-serve',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: Colors.amber.shade50,
            child: Row(
              children: [
                Icon(Icons.security, size: 16, color: Colors.amber.shade900),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Demi keamanan, dilarang mengirim nomor WA/HP, rekening bank/e-wallet, atau tautan eksternal.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          if (_uploadingPhoto) const LinearProgressIndicator(),
          Expanded(
            child: ListenableBuilder(
              listenable: ChatService.instance,
              builder: (context, _) {
                final msgs = _myEmail.isEmpty
                    ? const <ChatMessageModel>[]
                    : ChatService.instance.messagesInRoom(_myEmail, widget.peerEmail);
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text('Mulai percakapan dengan aman di sini.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[i];
                    final isMe = m.senderId.toLowerCase() == _myEmail.toLowerCase();
                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onLongPress: isMe ? () => _showMessageActions(m) : null,
                          child: _buildMessageContent(m, isMe),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_filterWarning != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: Colors.red.shade50,
              child: Text(
                _filterWarning!,
                style: TextStyle(color: Colors.red.shade800, fontSize: 12),
              ),
            ),
          if (_showStickers)
            Container(
              height: 170,
              color: Colors.white,
              padding: const EdgeInsets.all(10),
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15,
                ),
                itemCount: _stickers.length,
                itemBuilder: (_, i) {
                  final (emoji, label) = _stickers[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _sendSticker(emoji, label),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.field.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(emoji, style: const TextStyle(fontSize: 24)),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 10, 10),
              color: Colors.white,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Stiker',
                    icon: Icon(
                      _showStickers
                          ? Icons.keyboard
                          : Icons.emoji_emotions_outlined,
                      color: AppColors.primary,
                    ),
                    onPressed: () => setState(() => _showStickers = !_showStickers),
                  ),
                  IconButton(
                    tooltip: 'Kirim Foto',
                    icon: const Icon(Icons.photo_library_outlined,
                        color: AppColors.primary),
                    onPressed: _sendPhoto,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendText(),
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan...',
                        filled: true,
                        fillColor: AppColors.field.withValues(alpha: 0.5),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 18),
                      onPressed: _sendText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
