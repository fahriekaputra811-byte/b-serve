import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Kolom pencarian dengan animasi ketik sendiri (typewriter) pada hintText.
class TypewriterSearchField extends StatefulWidget {
  final TextEditingController controller;
  final List<String> hints;
  final IconData prefixIcon;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const TypewriterSearchField({
    super.key,
    required this.controller,
    required this.hints,
    required this.onChanged,
    required this.onClear,
    this.prefixIcon = Icons.search,
  });

  @override
  State<TypewriterSearchField> createState() => _TypewriterSearchFieldState();
}

class _TypewriterSearchFieldState extends State<TypewriterSearchField> {
  Timer? _timer;
  int _hintIndex = 0;
  int _charIndex = 0;
  bool _deleting = false;
  int _pauseTicks = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 75), (_) => _tick());
  }

  void _tick() {
    if (!mounted || widget.controller.text.isNotEmpty || widget.hints.isEmpty) {
      return;
    }
    final current = widget.hints[_hintIndex % widget.hints.length];
    if (_pauseTicks > 0) {
      _pauseTicks--;
      return;
    }
    setState(() {
      if (!_deleting) {
        if (_charIndex < current.length) {
          _charIndex++;
        } else {
          _deleting = true;
          _pauseTicks = 18; // jeda sebelum menghapus
        }
      } else {
        if (_charIndex > 0) {
          _charIndex--;
        } else {
          _deleting = false;
          _hintIndex = (_hintIndex + 1) % widget.hints.length;
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = widget.hints.isEmpty ? 'Cari...' : widget.hints[_hintIndex];
    final shown = full.substring(0, _charIndex.clamp(0, full.length));
    final showCursor = _charIndex < full.length && (_charIndex % 2 == 0);

    return TextField(
      controller: widget.controller,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: '$shown${showCursor ? '|' : ''}',
        prefixIcon: Icon(widget.prefixIcon, color: AppColors.primary),
        suffixIcon: widget.controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: AppColors.primary),
                onPressed: widget.onClear,
              )
            : null,
        filled: true,
        fillColor: AppColors.field,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
