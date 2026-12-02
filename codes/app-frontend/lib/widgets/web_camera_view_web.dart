import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Controller for capturing JPEG frames from a live browser WebRTC camera feed.
class WebCameraController {
  web.HTMLVideoElement? _video;
  web.MediaStream? _stream;
  bool _isReady = false;

  bool get isReady => _isReady;

  void _attach(web.HTMLVideoElement video, web.MediaStream stream) {
    _video = video;
    _stream = stream;
    _isReady = true;
  }

  /// Captures the current video frame onto an offscreen canvas and returns JPEG bytes.
  Future<Uint8List?> captureFrame({double quality = 0.92}) async {
    final video = _video;
    if (video == null || !_isReady) return null;

    final w = video.videoWidth;
    final h = video.videoHeight;
    if (w <= 0 || h <= 0) return null;

    final canvas = web.HTMLCanvasElement()
      ..width = w
      ..height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) return null;

    ctx.drawImage(video, 0, 0, w.toDouble(), h.toDouble());
    final dataUrl = canvas.toDataURL('image/jpeg', quality.toJS);
    final commaIdx = dataUrl.indexOf(',');
    if (commaIdx < 0) return null;
    final base64Str = dataUrl.substring(commaIdx + 1);
    return base64Decode(base64Str);
  }

  /// Stops all active camera MediaStream tracks immediately.
  void stopStream() {
    final stream = _stream;
    if (stream != null) {
      final tracks = stream.getTracks().toDart;
      for (final track in tracks) {
        track.stop();
      }
    }
    _video?.srcObject = null;
    _stream = null;
    _video = null;
    _isReady = false;
  }

  void dispose() {
    stopStream();
  }
}

/// Live HTML5 `<video>` webcam viewfinder for Flutter Web.
class WebCameraView extends StatefulWidget {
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
  State<WebCameraView> createState() => _WebCameraViewState();
}

class _WebCameraViewState extends State<WebCameraView> {
  static int _viewCounter = 0;
  late final String _viewType;
  late final web.HTMLVideoElement _videoElement;
  bool _starting = true;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _viewCounter++;
    _viewType = 'willow-web-camera-$_viewCounter';
    _videoElement = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.borderRadius = '20px';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoElement,
    );

    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final mediaDevices = web.window.navigator.mediaDevices;
      final constraints = web.MediaStreamConstraints(
        video: {
          'facingMode': 'environment',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
        }.jsify()!,
        audio: false.toJS,
      );

      final stream = await mediaDevices.getUserMedia(constraints).toDart;
      if (_disposed || !mounted) {
        for (final t in stream.getTracks().toDart) {
          t.stop();
        }
        return;
      }

      _videoElement.srcObject = stream;
      await _videoElement.play().toDart;

      widget.controller._attach(_videoElement, stream);
      if (mounted) {
        setState(() => _starting = false);
      }
      widget.onReady?.call();
    } catch (e) {
      if (!mounted || _disposed) return;
      setState(() => _starting = false);
      widget.onError?.call(
        'Camera unavailable or permission denied. You can still upload a photo from your device.',
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    widget.controller.stopStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: HtmlElementView(viewType: _viewType),
        ),
        if (_starting)
          const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          ),
      ],
    );
  }
}
