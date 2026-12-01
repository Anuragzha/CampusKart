import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Renders either a Firestore-stored Base64 Data URL (`data:image/...;base64,...`)
/// or an `http(s)` image URL seamlessly with graceful fallback UI.
class SmartListingImage extends StatefulWidget {
  const SmartListingImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.errorWidget,
  });

  final String source;
  final BoxFit fit;
  final Widget? errorWidget;

  @override
  State<SmartListingImage> createState() => _SmartListingImageState();
}

class _SmartListingImageState extends State<SmartListingImage> {
  Uint8List? _decodedBytes;
  bool _decodeFailed = false;

  @override
  void initState() {
    super.initState();
    _prepareSource();
  }

  @override
  void didUpdateWidget(covariant SmartListingImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _prepareSource();
    }
  }

  void _prepareSource() {
    _decodedBytes = null;
    _decodeFailed = false;

    final src = widget.source.trim();
    if (!src.startsWith('data:image')) return;

    final commaIndex = src.indexOf(',');
    if (commaIndex == -1 || commaIndex >= src.length - 1) {
      _decodeFailed = true;
      return;
    }

    try {
      _decodedBytes = base64Decode(src.substring(commaIndex + 1));
    } catch (_) {
      _decodeFailed = true;
    }
  }

  Widget _fallback() {
    return widget.errorWidget ??
        Container(
          color: const Color(0xFFF1F5F9),
          child: const Center(
            child: Icon(
              Icons.image_outlined,
              color: Color(0xFF94A3B8),
              size: 28,
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.source.trim();
    if (src.isEmpty || _decodeFailed) {
      return _fallback();
    }

    if (_decodedBytes != null) {
      return Image.memory(
        _decodedBytes!,
        fit: widget.fit,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      );
    }

    return Image.network(
      src,
      fit: widget.fit,
      errorBuilder: (context, error, stackTrace) => _fallback(),
    );
  }
}
