import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_ui.dart';
import 'results_screen.dart';

class ReviewScreen extends StatefulWidget {
  final Uint8List? imageBytes;
  final String initialProductName;
  final List<String> extractedIngredients;
  final String? fssaiNumber;
  final int confidence;
  final String provider;
  final String rawOcrText;

  const ReviewScreen({
    super.key,
    this.imageBytes,
    required this.initialProductName,
    required this.extractedIngredients,
    this.fssaiNumber,
    required this.confidence,
    required this.provider,
    required this.rawOcrText,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _scanner = IngredientScannerService();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ingredientsCtrl;
  late final TextEditingController _fssaiCtrl;

  String _selectedCategory = 'Namkeen / Fried Snacks';
  bool _isAnalyzing = false;

  static const List<String> _categories = [
    'Namkeen / Fried Snacks',
    'Bakery / Biscuits',
    'Sweets / Mithai',
    'Packaged Spices / Masala',
    'Beverages',
    'Instant Foods / Ready-to-Eat',
    'Dairy',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialProductName);
    _ingredientsCtrl = TextEditingController(
      text: widget.extractedIngredients.join(', '),
    );
    _fssaiCtrl = TextEditingController(text: widget.fssaiNumber ?? '');
    _autoDetectCategory();
  }

  void _autoDetectCategory() {
    final combined =
        '${widget.initialProductName} ${widget.rawOcrText}'.toLowerCase();
    if (combined.contains('biscuit') ||
        combined.contains('cookie') ||
        combined.contains('rusk')) {
      _selectedCategory = 'Bakery / Biscuits';
    } else if (combined.contains('sweet') ||
        combined.contains('mithai') ||
        combined.contains('ladoo')) {
      _selectedCategory = 'Sweets / Mithai';
    } else if (combined.contains('masala') ||
        combined.contains('spice') ||
        combined.contains('turmeric')) {
      _selectedCategory = 'Packaged Spices / Masala';
    } else if (combined.contains('drink') ||
        combined.contains('juice') ||
        combined.contains('cola')) {
      _selectedCategory = 'Beverages';
    } else if (combined.contains('noodle') ||
        combined.contains('maggi') ||
        combined.contains('instant')) {
      _selectedCategory = 'Instant Foods / Ready-to-Eat';
    } else if (combined.contains('milk') ||
        combined.contains('curd') ||
        combined.contains('paneer')) {
      _selectedCategory = 'Dairy';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ingredientsCtrl.dispose();
    _fssaiCtrl.dispose();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    if (_isAnalyzing) return;
    final ingText = _ingredientsCtrl.text.trim();
    final nameText = _nameCtrl.text.trim();
    if (ingText.isEmpty && nameText.isEmpty) {
      showWillowToast(
        context,
        'Enter a product name or at least one ingredient.',
        isError: true,
      );
      return;
    }

    final ingredientsList = ingText.isNotEmpty
        ? ingText
            .split(RegExp(r'[,•\n]'))
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList()
        : <String>[];

    setState(() => _isAnalyzing = true);
    try {
      final result = await _scanner.analyze(
        productName: nameText.isNotEmpty ? nameText : 'Scanned Food',
        ingredients: ingredientsList,
        fssaiNumber:
            _fssaiCtrl.text.trim().isNotEmpty ? _fssaiCtrl.text.trim() : null,
        category: _selectedCategory,
      );

      if (!mounted) return;
      if (result != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ResultsScreen(
              analysis: result,
              imageBytes: widget.imageBytes,
            ),
          ),
        );
      } else {
        showWillowToast(
          context,
          'Analysis failed. Please check network connection.',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showWillowToast(context, 'Analysis error: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isUnbranded = widget.extractedIngredients.isEmpty;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.card,
        elevation: 0,
        title: Text(
          'Review & Verify',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: ResponsiveFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.imageBytes != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.memory(
                      widget.imageBytes!,
                      height: 140,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUnbranded ? p.container : p.pillLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isUnbranded
                          ? p.scoreAmber.withValues(alpha: 0.35)
                          : p.brandGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isUnbranded
                            ? Icons.info_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: isUnbranded ? p.scoreAmber : p.brandGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isUnbranded
                              ? 'No label detected. Using category-level risk fallback.'
                              : 'OCR extracted ${widget.extractedIngredients.length} ingredients via ${widget.provider.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isUnbranded ? p.scoreAmber : p.pillText,
                          ),
                        ),
                      ),
                      if (!isUnbranded) ...[
                        const SizedBox(width: 8),
                        WillowStatusPill(
                          label: '${widget.confidence}% conf.',
                          backgroundColor: p.card,
                          foregroundColor: p.brandGreen,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                WillowCard(
                  padding: const EdgeInsets.all(18),
                  borderRadius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Product Name',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameCtrl,
                        textInputAction: TextInputAction.next,
                        style: TextStyle(color: p.textPrimary),
                        decoration: InputDecoration(
                          hintText: "e.g. Haldiram's Bhujia or Loose Jalebi",
                          prefixIcon: Icon(
                            Icons.shopping_bag_outlined,
                            color: p.brandGreen,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        'Food Category',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border, width: 1.5),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCategory,
                            isExpanded: true,
                            dropdownColor: p.card,
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: p.brandGreen,
                            ),
                            items: _categories.map((c) {
                              return DropdownMenuItem(
                                value: c,
                                child: Text(
                                  c,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: p.textPrimary,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'FSSAI License Number',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(Optional)',
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _fssaiCtrl,
                        builder: (context, value, _) {
                          return TextFormField(
                            controller: _fssaiCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 14,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(color: p.textPrimary),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText:
                                  '14-digit FSSAI number (e.g. 10012345006789)',
                              prefixIcon: Icon(
                                Icons.verified_user_outlined,
                                color: p.brandGreen,
                              ),
                              suffixIcon: value.text.length == 14
                                  ? Icon(
                                      Icons.check_circle_rounded,
                                      color: p.brandGreen,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 18),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Ingredients List',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Comma-separated',
                            style: TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _ingredientsCtrl,
                        maxLines: 5,
                        style: TextStyle(color: p.textPrimary),
                        decoration: const InputDecoration(
                          hintText:
                              'Enter or edit ingredients (e.g. Refined Wheat Flour, Palm Oil, Salt)',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _isAnalyzing ? null : _runAnalysis,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.actionGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: _isAnalyzing
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                'Analyzing FSSAI Harm Rules...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.health_and_safety_outlined),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Run Food Safety Analysis',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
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
    );
  }
}
