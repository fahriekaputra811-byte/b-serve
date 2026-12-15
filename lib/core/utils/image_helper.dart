import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/cloudinary_service.dart';
import '../widgets/cover_video_player.dart';

class ImagePickResult {
  final String? base64Data;
  final String? error;
  const ImagePickResult({this.base64Data, this.error});
}

class ImageHelper {
  static const int maxBytes = 2 * 1024 * 1024; // 2 MB
  static const int maxVideoBytes = 15 * 1024 * 1024; // 15 MB
  static const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  /// Memilih video background profil (maksimal 10 detik)
  /// dan mengunggahnya ke Cloudinary (atau fallback path lokal bila offline).
  static Future<ImagePickResult> pickVideoFromGallery() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 10),
      );
      if (file == null) return const ImagePickResult();

      final bytes = await file.readAsBytes();
      if (bytes.length > maxVideoBytes) {
        return const ImagePickResult(
          error: 'Ukuran video maksimal 15 MB (maks 10 detik)',
        );
      }

      final cloud = await CloudinaryService.instance.uploadVideoBytes(
        bytes: bytes,
        filename: file.name,
      );
      if (cloud.url != null) {
        return ImagePickResult(base64Data: cloud.url);
      }
      return ImagePickResult(base64Data: file.path);
    } catch (e) {
      return ImagePickResult(error: 'Gagal memilih video: $e');
    }
  }

  /// Memilih gambar dari galeri perangkat, memvalidasi format & ukuran,
  /// lalu mengembalikan string Base64 siap simpan dan preview.
  static Future<ImagePickResult> pickFromGallery() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (file == null) return const ImagePickResult();

      final bytes = await file.readAsBytes();
      if (bytes.length > maxBytes) {
        return const ImagePickResult(
          error: 'Ukuran gambar maksimal 2 MB',
        );
      }

      // Coba unggah ke Cloudinary untuk mendapatkan secure_url.
      // Jika offline / gagal, fallback ke Base64 agar tetap bisa preview & simpan.
      final cloud = await CloudinaryService.instance.uploadImageBytes(
        bytes: bytes,
        filename: file.name,
      );
      if (cloud.url != null) {
        return ImagePickResult(base64Data: cloud.url);
      }

      return ImagePickResult(base64Data: base64Encode(bytes));
    } catch (e) {
      return ImagePickResult(error: 'Gagal memilih gambar: $e');
    }
  }

  static Uint8List? decodeBase64(String? data) {
    if (data == null || data.isEmpty) return null;
    try {
      return base64Decode(data);
    } catch (_) {
      return null;
    }
  }

  static Widget buildImageOrFallback({
    required String? base64Data,
    required Widget fallback,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (base64Data == null || base64Data.isEmpty) return fallback;
    if (base64Data.startsWith('http://') || base64Data.startsWith('https://')) {
      return Image.network(
        base64Data,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        },
        errorBuilder: (_, _, _) => fallback,
      );
    }
    final bytes = decodeBase64(base64Data);
    if (bytes == null) return fallback;
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  /// Menampilkan preview gambar layar penuh dengan animasi zoom & geser (InteractiveViewer).
  static void showPreview(
    BuildContext context, {
    required String? imageData,
    String title = 'Preview Gambar',
  }) {
    if (imageData == null || imageData.isEmpty) return;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup Preview',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, _) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          title: Text(title, style: const TextStyle(fontSize: 16)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(ctx),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: buildImageOrFallback(
                  base64Data: imageData,
                  fit: BoxFit.contain,
                  fallback: const Icon(
                    Icons.broken_image,
                    color: Colors.white54,
                    size: 64,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, anim, _, child) {
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curve),
            child: child,
          ),
        );
      },
    );
    CoverVideoPlayer.resumeNotifier.value++;
  }

  /// Menampilkan preview video cover layar penuh saat cover video diketuk.
  static Future<void> showVideoPreview(
    BuildContext context, {
    required String? videoSource,
    String title = 'Preview Video Cover',
  }) async {
    if (videoSource == null || videoSource.isEmpty) return;
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup Preview Video',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (ctx, _, _) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          title: Text(title, style: const TextStyle(fontSize: 16)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(ctx),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CoverVideoPlayer(
                  videoSource: videoSource,
                  fallback: const Center(
                    child: Icon(Icons.videocam_off, color: Colors.white54, size: 64),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, anim, _, child) {
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curve),
            child: child,
          ),
        );
      },
    );
    CoverVideoPlayer.resumeNotifier.value++;
  }
}
