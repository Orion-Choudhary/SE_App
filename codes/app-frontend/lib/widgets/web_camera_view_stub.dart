import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Non-web stub for live browser camera capture.
class WebCameraController {
  bool get isReady => false;

  Future<Uint8List?> captureFrame() async => null;

  void dispose() {}
}

class WebCameraView extends StatelessWidget {
  final WebCameraController controller;
  final ValueChanged<String>? onError;
  final VoidCallback? onReady;

  const WebCameraView({
    super.key,
    required this.controller,
    this.onError,
    this.onReady,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
