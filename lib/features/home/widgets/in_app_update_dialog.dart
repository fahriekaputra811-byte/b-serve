import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/app_config_service.dart';

/// Dialog notice update di dalam aplikasi.
/// Mendukung unduh langsung file `.apk` di dalam aplikasi (dengan progress bar)
/// dan otomatis membuka installer Android begitu selesai diunduh.
Future<void> showInAppUpdateDialog(
  BuildContext context, {
  required AppConfig config,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !config.forceUpdate,
    builder: (_) => _InAppUpdateDialog(config: config),
  );
}

class _InAppUpdateDialog extends StatefulWidget {
  final AppConfig config;
  const _InAppUpdateDialog({required this.config});

  @override
  State<_InAppUpdateDialog> createState() => _InAppUpdateDialogState();
}

class _InAppUpdateDialogState extends State<_InAppUpdateDialog> {
  bool _downloading = false;
  double? _progress; // null = indeterminate
  String _statusText = '';
  String? _error;
  String? _downloadedPath;
  http.Client? _client;

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  bool get _canDownloadInApp =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      widget.config.updateUrl.trim().isNotEmpty;

  Future<void> _downloadAndInstall() async {
    final url = widget.config.updateUrl.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      setState(() => _error = 'Link update tidak valid.');
      return;
    }

    setState(() {
      _downloading = true;
      _progress = 0;
      _statusText = 'Menghubungkan ke server...';
      _error = null;
      _downloadedPath = null;
    });

    final client = http.Client();
    _client = client;
    IOSink? sink;

    try {
      final request = http.Request('GET', uri);
      final response = await client.send(request);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Server merespons HTTP ${response.statusCode}');
      }

      final dir = await getTemporaryDirectory();
      final versionTag =
          widget.config.latestVersion.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
      final file = File('${dir.path}/bserve_update_$versionTag.apk');
      if (await file.exists()) {
        await file.delete();
      }
      sink = file.openWrite();

      final totalBytes = response.contentLength ?? 0;
      var receivedBytes = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (!mounted) {
          await sink.close();
          return;
        }
        setState(() {
          if (totalBytes > 0) {
            _progress = receivedBytes / totalBytes;
            final mbDone = (receivedBytes / (1024 * 1024)).toStringAsFixed(1);
            final mbTotal = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
            _statusText =
                'Mengunduh $mbDone / $mbTotal MB (${(_progress! * 100).round()}%)';
          } else {
            _progress = null;
            final mbDone = (receivedBytes / (1024 * 1024)).toStringAsFixed(1);
            _statusText = 'Mengunduh $mbDone MB...';
          }
        });
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = 1.0;
        _downloadedPath = file.path;
        _statusText = 'Unduhan selesai! Membuka installer...';
      });

      await _openInstaller(file.path);
    } catch (e) {
      await sink?.close();
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _progress = null;
        _error = 'Gagal mengunduh pembaruan: $e';
      });
    } finally {
      client.close();
      if (_client == client) _client = null;
    }
  }

  Future<void> _openInstaller(String path) async {
    final result = await OpenFilex.open(
      path,
      type: 'application/vnd.android.package-archive',
    );
    if (!mounted) return;
    if (result.type != ResultType.done) {
      setState(() {
        _error =
            'Tidak bisa membuka installer otomatis (${result.message}). Pastikan izin "Install unknown apps" diizinkan untuk B-serve.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    return PopScope(
      canPop: !cfg.forceUpdate && !_downloading,
      child: AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.system_update, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text('Update Tersedia v${cfg.latestVersion}')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Versi saat ini: v${AppConfigService.currentAppVersion}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            Text(
              cfg.updateMessage.isNotEmpty
                  ? cfg.updateMessage
                  : 'Versi terbaru B-serve telah tersedia dengan peningkatan performa dan perbaikan bug.',
            ),
            if (_downloading || _downloadedPath != null) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 8,
                  backgroundColor: AppColors.field,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _statusText,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
            if (cfg.updateUrl.isNotEmpty && !_downloading) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      cfg.updateUrl,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin Link',
                    icon: const Icon(Icons.copy, size: 18, color: AppColors.primary),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: cfg.updateUrl));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Link update disalin.')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          if (!cfg.forceUpdate && !_downloading)
            TextButton(
              onPressed: () {
                AppConfigService.instance.dismissUpdateNotice(cfg.latestVersion);
                Navigator.pop(context);
              },
              child: const Text('Nanti Saja'),
            ),
          if (_downloadedPath != null)
            ElevatedButton.icon(
              onPressed: () => _openInstaller(_downloadedPath!),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.install_mobile, size: 16),
              label: const Text('Install Sekarang'),
            )
          else if (_canDownloadInApp)
            ElevatedButton.icon(
              onPressed: _downloading ? null : _downloadAndInstall,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.download, size: 16),
              label: Text(_downloading ? 'Mengunduh...' : 'Unduh & Update'),
            )
          else if (cfg.updateUrl.isNotEmpty)
            ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: cfg.updateUrl));
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Link update disalin. Buka di browser untuk memperbarui.'),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin Link Update'),
            )
          else
            ElevatedButton(
              onPressed: () {
                if (!cfg.forceUpdate) {
                  AppConfigService.instance.dismissUpdateNotice(cfg.latestVersion);
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Mengerti'),
            ),
        ],
      ),
    );
  }
}
