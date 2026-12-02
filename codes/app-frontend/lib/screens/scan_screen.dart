import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../model/scan_model.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/web_camera_view.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_progress.dart';
import '../widgets/willow_ui.dart';
import 'results_screen.dart';
import 'review_screen.dart';

class ScanScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;
  final bool isActive;

  const ScanScreen({
    super.key,
    this.onBackToHome,
    this.isActive = true,
  });

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen>
    with SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  final _scanner = IngredientScannerService();
  final _manualCtrl = TextEditingController();
  final _productNameCtrl = TextEditingController();
  final _webCameraCtrl = WebCameraController();

  Uint8List? _imageBytes;
  bool _isScanning = false;
  bool _isWebCameraActive = false;
  bool _isLoadingProfiles = false;
  bool _showManualEntry = false;
  String _statusText = '';
  int _scanStepIndex = 0;
  Timer? _stepTimer;
  ProductAnalysis? _detectedProduct;

  late AnimationController _scanAnimCtrl;
  late Animation<double> _scanLineAnim;

  bool get _isDesktopWithoutCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  void initState() {
    super.initState();
    _scanAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _scanLineAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanAnimCtrl, curve: Curves.easeInOut),
    );
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant ScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive && _isWebCameraActive) {
        _webCameraCtrl.dispose();
        setState(() => _isWebCameraActive = false);
      }
      _syncAnimationState();
    }
  }

  void _syncAnimationState() {
    final shouldAnimate =
        widget.isActive && !_isScanning && _detectedProduct == null;
    if (shouldAnimate && !_scanAnimCtrl.isAnimating) {
      _scanAnimCtrl.repeat(reverse: true);
    } else if (!shouldAnimate && _scanAnimCtrl.isAnimating) {
      _scanAnimCtrl.stop();
    }
  }

  void _startPipelineSteps() {
    _stepTimer?.cancel();
    _scanStepIndex = 0;
    _stepTimer = Timer.periodic(const Duration(milliseconds: 1100), (timer) {
      if (!mounted || !_isScanning) {
        timer.cancel();
        return;
      }
      if (_scanStepIndex < 2) {
        setState(() => _scanStepIndex++);
      } else {
        timer.cancel();
      }
    });
  }

  void _stopPipelineSteps() {
    _stepTimer?.cancel();
    _stepTimer = null;
  }

  @override
  void dispose() {
    _stopPipelineSteps();
    _webCameraCtrl.dispose();
    _scanAnimCtrl.dispose();
    _manualCtrl.dispose();
    _productNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCameraTap() async {
    if (_isScanning) return;

    if (kIsWeb) {
      if (!_isWebCameraActive) {
        setState(() {
          _isWebCameraActive = true;
          _imageBytes = null;
          _detectedProduct = null;
          _showManualEntry = false;
        });
        _syncAnimationState();
        return;
      }

      // Camera is already live: snap frame from webcam and analyze
      final frameBytes = await _webCameraCtrl.captureFrame();
      if (!mounted) return;
      if (frameBytes == null || frameBytes.isEmpty) {
        _showError('Camera is still warming up. Please try again in a moment.');
        return;
      }

      _webCameraCtrl.dispose();
      setState(() {
        _isWebCameraActive = false;
        _imageBytes = frameBytes;
        _isScanning = true;
        _detectedProduct = null;
        _statusText = 'Analyzing captured label...';
      });
      _startPipelineSteps();
      _syncAnimationState();

      try {
        final analysis = await _scanner.scanBytesAndAnalyze(frameBytes);
        if (!mounted) return;
        _stopPipelineSteps();
        setState(() => _isScanning = false);

        if (analysis != null) {
          setState(() => _detectedProduct = analysis);
        } else {
          _showError(
            'No ingredients could be detected. Hold the label closer or upload a clearer photo.',
          );
        }
        _syncAnimationState();
      } on ScanRetakeException catch (e) {
        _stopPipelineSteps();
        if (!mounted) return;
        setState(() => _isScanning = false);
        _syncAnimationState();
        _showError(e.message);
      } catch (_) {
        _stopPipelineSteps();
        if (!mounted) return;
        setState(() => _isScanning = false);
        _syncAnimationState();
        _showError('Could not scan captured image. Please try again.');
      }
      return;
    }

    await _pickImage(ImageSource.camera);
  }

  void _closeWebCamera() {
    if (!_isWebCameraActive) return;
    _webCameraCtrl.dispose();
    setState(() => _isWebCameraActive = false);
    _syncAnimationState();
  }

  Future<void> _showBarcodeLookupSheet() async {
    final inputCtrl = TextEditingController();
    final p = AppTheme.palette(context);

    final query = await showWillowAdaptiveSheet<String>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded, color: p.brandGreen, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Instant Barcode / Product Lookup',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Enter a barcode number (EAN-13) or packaged food name to fetch Open Food Facts nutrition & FSSAI rating instantly.',
            style: TextStyle(fontSize: 12, color: p.textMuted, height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: inputCtrl,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: (val) => Navigator.pop(ctx, val.trim()),
            style: TextStyle(fontSize: 14, color: p.textPrimary),
            decoration: InputDecoration(
              hintText: 'e.g. 8901058851397 or Maggi Masala',
              hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: p.textMuted, size: 18),
              filled: true,
              fillColor: p.container,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, inputCtrl.text.trim()),
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: const Text('Lookup & Rate Product'),
          ),
        ],
      ),
    );
    inputCtrl.dispose();

    if (query == null || query.isEmpty || !mounted) return;
    _closeWebCamera();

    final isDigitsOnly = RegExp(r'^\d{8,14}$').hasMatch(query);
    setState(() {
      _isScanning = true;
      _detectedProduct = null;
      _statusText = isDigitsOnly
          ? 'Looking up barcode $query...'
          : 'Searching Open Food Facts for "$query"...';
    });
    _startPipelineSteps();
    _syncAnimationState();

    final analysis = await _scanner.lookupOpenFoodFacts(
      barcode: isDigitsOnly ? query : null,
      productName: isDigitsOnly ? null : query,
    );

    _stopPipelineSteps();
    if (!mounted) return;
    setState(() => _isScanning = false);
    _syncAnimationState();

    if (analysis != null) {
      setState(() => _detectedProduct = analysis);
    } else {
      _showError('Product not found on Open Food Facts. Try scanning the label photo.');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isScanning) return;
    final resolvedSource =
        (source == ImageSource.camera && _isDesktopWithoutCamera)
            ? ImageSource.gallery
            : source;

    try {
      final picked = await _picker.pickImage(
        source: resolvedSource,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 92,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() {
        _imageBytes = bytes;
        _isScanning = true;
        _detectedProduct = null;
        _statusText = 'Analyzing ingredient label...';
      });
      _startPipelineSteps();
      _syncAnimationState();

      final analysis = await _scanner.scanAndAnalyze(picked);

      if (!mounted) return;
      _stopPipelineSteps();
      setState(() => _isScanning = false);

      if (analysis != null) {
        setState(() => _detectedProduct = analysis);
      } else {
        _showError(
          'No ingredients could be detected. Try a clearer photo or enter manually.',
        );
      }
      _syncAnimationState();
    } on ScanRetakeException catch (e) {
      _stopPipelineSteps();
      if (!mounted) return;
      setState(() => _isScanning = false);
      _syncAnimationState();
      _showRetakeDialog(e);
    } catch (e) {
      _stopPipelineSteps();
      if (!mounted) return;
      setState(() => _isScanning = false);
      _syncAnimationState();
      _showError('Could not process image: $e');
    }
  }

  void _showRetakeDialog(ScanRetakeException e) {
    final p = AppTheme.palette(context);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.camera_enhance_rounded, color: p.scoreTerracotta),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Photo Needs Retake',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quality score: ${(e.confidence * 100).round()}%',
                style: AppTheme.tabularStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.scoreTerracotta,
                ),
              ),
              const SizedBox(height: 8),
              if (e.qualityIssues.isNotEmpty) ...[
                Text(
                  'Issues detected:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                ...e.qualityIssues.map(
                  (i) => Text(
                    '• $i',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (e.suggestions.isNotEmpty) ...[
                Text(
                  'Capture tips:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.brandGreen,
                  ),
                ),
                const SizedBox(height: 4),
                ...e.suggestions.map(
                  (s) => Text(
                    '✓ $s',
                    style: TextStyle(fontSize: 12, color: p.textPrimary),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _showManualEntry = true);
            },
            child: Text(
              'Enter Manually',
              style: TextStyle(color: p.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: p.actionGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _pickImage(
                _isDesktopWithoutCamera
                    ? ImageSource.gallery
                    : ImageSource.camera,
              );
            },
            child: const Text(
              'Retake',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showUnbrandedCategoriesSheet() async {
    if (_isScanning || _isLoadingProfiles) return;
    setState(() => _isLoadingProfiles = true);
    final profiles = await _scanner.getCategoryRiskProfiles();
    if (!mounted) return;
    setState(() => _isLoadingProfiles = false);

    final p = AppTheme.palette(context);

    showWillowAdaptiveSheet<void>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Unbranded / Loose Food Risk Profiles',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No ingredient label? Pick a food category for an estimated risk profile.',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          const SizedBox(height: 12),
          if (profiles.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Connect to backend to load category risk profiles.',
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: profiles.length,
                separatorBuilder: (_, __) => Divider(color: p.border, height: 1),
                itemBuilder: (_, idx) {
                  final item = profiles[idx];
                  final name = (item['name'] ?? 'Food Item').toString();
                  final rawRisk = item['generic_risk'];
                  final risk = rawRisk is int
                      ? rawRisk
                      : (rawRisk is num
                          ? rawRisk.round()
                          : int.tryParse('$rawRisk') ?? 50);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      (item['note'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                    trailing: WillowScorePill(score: risk),
                    onTap: () async {
                      Navigator.pop(ctx);
                      if (_isScanning) return;
                      setState(() {
                        _isScanning = true;
                        _statusText = 'Loading estimated profile for $name...';
                      });
                      _startPipelineSteps();
                      _syncAnimationState();
                      final analysis = await _scanner.analyze(
                        productName: name,
                        ingredients: const [],
                        category: name,
                      );
                      _stopPipelineSteps();
                      if (!mounted) return;
                      setState(() => _isScanning = false);
                      _syncAnimationState();
                      if (analysis != null) {
                        _navigateToResults(analysis);
                      } else {
                        _showError('Could not load category profile.');
                      }
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _handleManualAnalyze() async {
    if (_isScanning) return;
    final text = _manualCtrl.text.trim();
    if (text.isEmpty) {
      _showError('Please enter at least one ingredient');
      return;
    }

    final pName = _productNameCtrl.text.trim().isNotEmpty
        ? _productNameCtrl.text.trim()
        : 'Food Product';

    final ingredients = text
        .split(RegExp(r'[,;\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    setState(() {
      _isScanning = true;
      _statusText = 'Analyzing ingredients against database...';
    });
    _startPipelineSteps();
    _syncAnimationState();

    final analysis = await _scanner.analyze(
      productName: pName,
      ingredients: ingredients,
    );

    _stopPipelineSteps();
    if (!mounted) return;
    setState(() {
      _isScanning = false;
      if (analysis != null) {
        _showManualEntry = false;
        _detectedProduct = analysis;
      }
    });
    _syncAnimationState();

    if (analysis == null) {
      _showError('Could not analyze product. Check backend connection.');
    }
  }

  void _navigateToResults(ProductAnalysis analysis) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          analysis: analysis,
          imageBytes: _imageBytes,
        ),
      ),
    );
  }

  void _openReviewScreen(ProductAnalysis product) {
    final extracted = product.allIngredients;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewScreen(
          imageBytes: _imageBytes,
          initialProductName: product.productName,
          extractedIngredients: extracted,
          fssaiNumber: product.fssaiNumber,
          confidence: product.confidence,
          provider: product.provider ?? 'gemini',
          rawOcrText: product.rawText ?? extracted.join(', '),
        ),
      ),
    );
  }

  void _showError(String msg) {
    showWillowToast(context, msg, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Scaffold(
      backgroundColor: AppTheme.cameraBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_imageBytes != null)
            Positioned.fill(
              child: Image.memory(_imageBytes!, fit: BoxFit.cover),
            ),

          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppTheme.cameraOverlayGradient),
            ),
          ),

          SafeArea(
            child: ResponsiveFrame(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        WillowCircleIconButton(
                          size: 38,
                          backgroundColor:
                              AppTheme.cardCream.withValues(alpha: 0.15),
                          boxShadow: null,
                          onTap: () {
                            if (widget.onBackToHome != null) {
                              widget.onBackToHome!.call();
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                          child: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.cardCream,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Scan a product',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.cardCream,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        WillowCircleIconButton(
                          size: 38,
                          backgroundColor:
                              AppTheme.cardCream.withValues(alpha: 0.15),
                          boxShadow: null,
                          onTap: _isScanning
                              ? null
                              : () => _pickImage(ImageSource.gallery),
                          child: const Icon(
                            Icons.image_outlined,
                            color: AppTheme.cardCream,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          const Text(
                            'Scan the product',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: AppTheme.cardCream,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _imageBytes == null
                                ? 'Upload a photo of the ingredient list or enter it manually.\nWillow will analyze it right away.'
                                : 'Place the ingredient list inside the frame.\nWillow will take it from here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppTheme.cardCream.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Viewfinder with 21st.dev BorderBeam (#1268) & Step Pipeline (#46712)
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: WillowBorderBeam(
                                enabled: _isScanning ||
                                    _isDesktopWithoutCamera ||
                                    kIsWeb,
                                borderRadius: 20,
                                strokeWidth: _isScanning ? 2.4 : 1.6,
                                beamColor: AppTheme.actionSageGreen,
                                duration: Duration(
                                  milliseconds: _isScanning ? 1600 : 3400,
                                ),
                                child: Container(
                                  width: double.infinity,
                                  height: _isWebCameraActive
                                      ? 224
                                      : (_isScanning ? 210 : 168),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Stack(
                                    children: [
                                      if (_isWebCameraActive && !_isScanning)
                                        Positioned.fill(
                                          child: WebCameraView(
                                            controller: _webCameraCtrl,
                                            onError: (msg) {
                                              _closeWebCamera();
                                              _showError(msg);
                                            },
                                          ),
                                        ),
                                      if (!_isScanning)
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: CustomPaint(
                                              painter: ViewfinderPainter(),
                                            ),
                                          ),
                                        ),
                                      if (!_isScanning && !_isWebCameraActive)
                                        AnimatedBuilder(
                                          animation: _scanLineAnim,
                                          child: Container(
                                            height: 2,
                                            decoration: BoxDecoration(
                                              color: AppTheme.actionSageGreen,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppTheme.actionSageGreen
                                                      .withValues(alpha: 0.8),
                                                  blurRadius: 6,
                                                  spreadRadius: 1,
                                                ),
                                              ],
                                            ),
                                          ),
                                          builder: (context, child) {
                                            return Positioned(
                                              top: _scanLineAnim.value * 160,
                                              left: 12,
                                              right: 12,
                                              child: child!,
                                            );
                                          },
                                        ),
                                      if (_isWebCameraActive && !_isScanning)
                                        Positioned(
                                          top: 10,
                                          right: 10,
                                          child: InkWell(
                                            onTap: _closeWebCamera,
                                            borderRadius:
                                                BorderRadius.circular(100),
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.65),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (_isScanning)
                                        Center(
                                          child: Container(
                                            margin: const EdgeInsets.all(14),
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: AppTheme.textForestObsidian
                                                  .withValues(alpha: 0.92),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: AppTheme.actionSageGreen
                                                    .withValues(alpha: 0.4),
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                WillowThinkingShimmer(
                                                  label: _statusText,
                                                  isThinking: true,
                                                  baseColor: AppTheme.containerSand,
                                                  highlightColor: Colors.white,
                                                ),
                                                const SizedBox(height: 12),
                                                WillowStepPipeline(
                                                  currentStep: _scanStepIndex,
                                                  activeColor:
                                                      AppTheme.actionSageGreen,
                                                  surfaceColor: AppTheme
                                                      .textForestObsidian,
                                                  textColor: AppTheme.cardCream,
                                                  mutedColor: AppTheme
                                                      .containerSand
                                                      .withValues(alpha: 0.72),
                                                  steps: const [
                                                    WillowPipelineStep(
                                                      label: 'Reading label',
                                                    ),
                                                    WillowPipelineStep(
                                                      label: 'FSSAI check',
                                                    ),
                                                    WillowPipelineStep(
                                                      label: 'Nutrition score',
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        )
                                      else if (!_isWebCameraActive &&
                                          _imageBytes == null &&
                                          (kIsWeb || _isDesktopWithoutCamera))
                                        Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                kIsWeb
                                                    ? Icons.videocam_outlined
                                                    : Icons.cloud_upload_outlined,
                                                color: AppTheme.cardCream
                                                    .withValues(alpha: 0.8),
                                                size: 34,
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                kIsWeb
                                                    ? 'Tap camera to start live scanner'
                                                    : 'Select a label photo below',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppTheme.cardCream
                                                      .withValues(alpha: 0.85),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.textForestObsidian
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color:
                                    AppTheme.borderLinen.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Text(
                              'Good lighting · Keep label flat · Avoid glare',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.cardCream,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Capture / Manual / Gallery Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildSideActionButton(
                                tooltip: 'Manual ingredient entry',
                                icon: Icons.edit_note_rounded,
                                iconSize: 22,
                                backgroundColor: _showManualEntry
                                    ? AppTheme.brandForestGreen
                                    : AppTheme.actionSageGreen,
                                onTap: _isScanning
                                    ? null
                                    : () => setState(
                                          () => _showManualEntry =
                                              !_showManualEntry,
                                        ),
                              ),
                              const SizedBox(width: 20),
                              Tooltip(
                                message: _isWebCameraActive
                                    ? 'Snap photo from live camera'
                                    : (_isDesktopWithoutCamera
                                        ? 'Upload product label photo'
                                        : 'Start camera scanner'),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(100),
                                  onTap: _isScanning ? null : _handleCameraTap,
                                  child: Container(
                                    width: 70,
                                    height: 70,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _isWebCameraActive
                                            ? AppTheme.actionSageGreen
                                            : AppTheme.cardCream,
                                        width: 3,
                                      ),
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _isWebCameraActive
                                            ? AppTheme.cardCream
                                            : AppTheme.actionSageGreen,
                                      ),
                                      child: Icon(
                                        _isWebCameraActive
                                            ? Icons.camera_rounded
                                            : (_isDesktopWithoutCamera
                                                ? Icons.upload_file_rounded
                                                : Icons.camera_alt_rounded),
                                        color: _isWebCameraActive
                                            ? AppTheme.brandForestGreen
                                            : AppTheme.cardCream,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              _buildSideActionButton(
                                tooltip: 'Choose from gallery',
                                icon: Icons.photo_library_outlined,
                                iconSize: 21,
                                backgroundColor: AppTheme.actionSageGreen,
                                onTap: _isScanning
                                    ? null
                                    : () {
                                        _closeWebCamera();
                                        _pickImage(ImageSource.gallery);
                                      },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed:
                                _isScanning ? null : _showBarcodeLookupSheet,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.cardCream,
                              side: BorderSide(
                                color: AppTheme.cardCream.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Instant Barcode / Product Lookup',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (_detectedProduct != null) ...[
                            _buildDetectedProductCard(_detectedProduct!, p),
                            const SizedBox(height: 16),
                          ],

                          TextButton(
                            onPressed: _isScanning
                                ? null
                                : () => setState(
                                      () => _showManualEntry = !_showManualEntry,
                                    ),
                            child: Text(
                              _showManualEntry
                                  ? 'Hide manual entry'
                                  : "Can't scan? Enter product & ingredients manually",
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.containerSand,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: (_isScanning || _isLoadingProfiles)
                                ? null
                                : _showUnbrandedCategoriesSheet,
                            child: _isLoadingProfiles
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.pillSageLight,
                                    ),
                                  )
                                : const Text(
                                    'Unbranded / No label? Check category risk profile',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.pillSageLight,
                                      decoration: TextDecoration.underline,
                                      decorationColor: AppTheme.pillSageLight,
                                    ),
                                  ),
                          ),

                          if (_showManualEntry) ...[
                            const SizedBox(height: 12),
                            WillowCard(
                              padding: const EdgeInsets.all(16),
                              borderRadius: 20,
                              boxShadow: AppTheme.cardShadow,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Manual Ingredient Analysis',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _productNameCtrl,
                                    textInputAction: TextInputAction.next,
                                    style: TextStyle(color: p.textPrimary),
                                    decoration: InputDecoration(
                                      hintText: 'Product Name (e.g. Masala Oats)',
                                      fillColor: p.container,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _manualCtrl,
                                    maxLines: 3,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _handleManualAnalyze(),
                                    style: TextStyle(color: p.textPrimary),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Paste ingredients list separated by commas...',
                                      fillColor: p.container,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: _isScanning
                                        ? null
                                        : _handleManualAnalyze,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: p.actionGreen,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 46),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text(
                                      'Analyze Ingredients',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 24),
                        ],
                      ),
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

  Widget _buildDetectedProductCard(ProductAnalysis product, WillowPalette p) {
    return WillowBorderBeam(
      enabled: true,
      borderRadius: 24,
      strokeWidth: 1.6,
      beamColor: p.actionGreen,
      duration: const Duration(milliseconds: 3200),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.border, width: 1),
          boxShadow: p.cardShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: p.actionGreen),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 72,
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.border, width: 1.5),
                          ),
                          child: _imageBytes != null
                              ? Image.memory(
                                  _imageBytes!,
                                  width: 58,
                                  height: 72,
                                  fit: BoxFit.cover,
                                )
                              : Icon(
                                  Icons.inventory_2_rounded,
                                  color: p.brandGreen,
                                  size: 32,
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.productName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                product.category.isNotEmpty
                                    ? product.category
                                    : 'Scanned Food Product',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.brandGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    ElevatedButton(
                      onPressed: () => _navigateToResults(product),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.actionGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: const StadiumBorder(),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'See product rating',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    TextButton.icon(
                      onPressed: () => _openReviewScreen(product),
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: p.brandGreen,
                      ),
                      label: Text(
                        'Review or edit extracted ingredients',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.brandGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Flexible(
                          child: WillowStatusPill(
                            label: 'Powered by Willow',
                            icon: Icons.eco_rounded,
                          ),
                        ),
                        const SizedBox(width: 8),
                        WillowScorePill(score: product.displayScore),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSideActionButton({
    required String tooltip,
    required IconData icon,
    required double iconSize,
    required Color backgroundColor,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: WillowCircleIconButton(
        size: 48,
        backgroundColor: backgroundColor,
        border: Border.all(
          color: AppTheme.borderLinen.withValues(alpha: 0.2),
        ),
        onTap: onTap,
        child: Icon(icon, color: AppTheme.cardCream, size: iconSize),
      ),
    );
  }
}

class ViewfinderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.cardCream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const inset = 1.5;
    const r = 18.5; // matches 20px outer radius minus 1.5px stroke inset
    const arm = 10.0;
    const left = inset;
    const top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    final path = Path()
      // Top-left corner
      ..moveTo(left, top + r + arm)
      ..lineTo(left, top + r)
      ..arcToPoint(
        Offset(left + r, top),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(left + r + arm, top)
      // Top-right corner
      ..moveTo(right - r - arm, top)
      ..lineTo(right - r, top)
      ..arcToPoint(
        Offset(right, top + r),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(right, top + r + arm)
      // Bottom-right corner
      ..moveTo(right, bottom - r - arm)
      ..lineTo(right, bottom - r)
      ..arcToPoint(
        Offset(right - r, bottom),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(right - r - arm, bottom)
      // Bottom-left corner
      ..moveTo(left + r + arm, bottom)
      ..lineTo(left + r, bottom)
      ..arcToPoint(
        Offset(left, bottom - r),
        radius: const Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(left, bottom - r - arm);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
