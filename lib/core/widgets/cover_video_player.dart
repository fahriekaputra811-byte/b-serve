import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Memutar video background profil berdurasi 10 detik (loop otomatis, muted).
class CoverVideoPlayer extends StatefulWidget {
  /// Dipicu setelah dialog preview video ditutup agar pemutar background tetap berjalan.
  static final ValueNotifier<int> resumeNotifier = ValueNotifier<int>(0);

  final String videoSource; // URL https:// atau path lokal
  final Widget fallback;

  const CoverVideoPlayer({
    super.key,
    required this.videoSource,
    required this.fallback,
  });

  @override
  State<CoverVideoPlayer> createState() => _CoverVideoPlayerState();
}

class _CoverVideoPlayerState extends State<CoverVideoPlayer> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    CoverVideoPlayer.resumeNotifier.addListener(_onResumeSignal);
    _init();
  }

  void _onResumeSignal() {
    final c = _controller;
    if (mounted && c != null && c.value.isInitialized && !c.value.isPlaying) {
      c.play();
    }
  }

  @override
  void didUpdateWidget(covariant CoverVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoSource != widget.videoSource) {
      _disposeController();
      _init();
    }
  }

  Future<void> _init() async {
    if (widget.videoSource.isEmpty) return;
    try {
      final ctrl = widget.videoSource.startsWith('http')
          ? VideoPlayerController.networkUrl(Uri.parse(widget.videoSource))
          : (!kIsWeb
              ? VideoPlayerController.file(File(widget.videoSource))
              : VideoPlayerController.networkUrl(Uri.parse(widget.videoSource)));
      _controller = ctrl;
      await ctrl.initialize();
      await ctrl.setVolume(0);
      await ctrl.setLooping(true);
      await ctrl.play();
      ctrl.addListener(_enforceTenSecondsLimit);
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _ready = false);
    }
  }

  void _enforceTenSecondsLimit() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.position >= const Duration(seconds: 10)) {
      c.seekTo(Duration.zero);
    }
  }

  void _disposeController() {
    _controller?.removeListener(_enforceTenSecondsLimit);
    _controller?.dispose();
    _controller = null;
    _ready = false;
  }

  @override
  void dispose() {
    CoverVideoPlayer.resumeNotifier.removeListener(_onResumeSignal);
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (!_ready || c == null || !c.value.isInitialized) {
      return widget.fallback;
    }
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: c.value.size.width,
        height: c.value.size.height,
        child: VideoPlayer(c),
      ),
    );
  }
}
