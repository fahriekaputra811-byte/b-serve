import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

/// Service untuk mengunggah gambar ke Cloudinary (Unsigned Upload).
class CloudinaryService {
  CloudinaryService._();
  static final instance = CloudinaryService._();

  static const String cloudName = 'bfu10hmf';
  static const String uploadPreset = 'B-serve';
  static const String uploadEndpoint =
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload';
  static const String videoUploadEndpoint =
      'https://api.cloudinary.com/v1_1/$cloudName/video/upload';

  /// Mengunggah bytes gambar ke Cloudinary dan mengembalikan `secure_url`.
  Future<({String? url, String? error})> uploadImageBytes({
    required Uint8List bytes,
    required String filename,
  }) =>
      _upload(endpoint: uploadEndpoint, bytes: bytes, filename: filename);

  /// Mengunggah bytes video (maks 10 detik untuk cover profil) ke Cloudinary.
  Future<({String? url, String? error})> uploadVideoBytes({
    required Uint8List bytes,
    required String filename,
  }) =>
      _upload(endpoint: videoUploadEndpoint, bytes: bytes, filename: filename);

  Future<({String? url, String? error})> _upload({
    required String endpoint,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(endpoint))
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          http.MultipartFile.fromBytes('file', bytes, filename: filename),
        );

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final secureUrl = data['secure_url']?.toString();
        if (secureUrl != null && secureUrl.isNotEmpty) {
          return (url: secureUrl, error: null);
        }
        return (url: null, error: 'Respons Cloudinary tidak memiliki secure_url');
      }

      return (
        url: null,
        error: 'Gagal upload ke Cloudinary (${response.statusCode})',
      );
    } catch (e) {
      return (url: null, error: 'Error upload Cloudinary: $e');
    }
  }
}
