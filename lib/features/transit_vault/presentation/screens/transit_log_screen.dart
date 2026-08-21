import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../../../core/models/black_box_entry.dart';
import '../../../../core/services/black_box_service.dart';
import '../../../../core/services/emergency_dispatch_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/widgets/animated_pink_gradient_background.dart';

class TransitLogScreen extends StatefulWidget {
  const TransitLogScreen({super.key});

  @override
  State<TransitLogScreen> createState() => _TransitLogScreenState();
}

class _TransitLogScreenState extends State<TransitLogScreen> {
  AppThemePalette get palette => ThemeService().palette;
  final TextEditingController _plateCtrl = TextEditingController();
  final TextEditingController _driverDescCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _transitMode = 'Auto-Rickshaw';
  bool _isLogged = false;
  bool _isScanning = false;
  File? _capturedImage;
  String? _scanStatus;
  bool _plateFound = false;

  @override
  void dispose() {
    _plateCtrl.dispose();
    _driverDescCtrl.dispose();
    super.dispose();
  }

  /// Extracts Indian and standard license plate patterns from image text / metadata
  String? _extractPlateNumber(String rawText) {
    if (rawText.isEmpty) return null;
    final clean = rawText.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), ' ');

    // 1. Strict Indian State Plate Pattern: MH 02 AB 1234, DL 1C 9999, KA 05 MN 4321
    final indianPlateRegex = RegExp(
        r'\b(AN|AP|AR|AS|BR|CG|CH|DD|DL|DN|GA|GJ|HP|HR|JH|JK|KA|KL|LA|LD|MH|ML|MN|MP|MZ|NL|OD|PB|PY|RJ|SK|TN|TR|TS|UK|UP|WB)\s*([0-9]{1,2})\s*([A-Z]{0,3})\s*([0-9]{4})\b');
    final match = indianPlateRegex.firstMatch(clean);
    if (match != null) {
      final state = match.group(1) ?? '';
      final rto = match.group(2) ?? '';
      final series = match.group(3) ?? '';
      final num = match.group(4) ?? '';
      return '$state-$rto${series.isNotEmpty ? "-$series" : ""}-$num';
    }

    // 2. Generic vehicle license plate regex: 2 Letters + 1-2 Digits + optional letters + 4 digits
    final genericRegex = RegExp(r'\b([A-Z]{2})\s*([0-9]{1,2})\s*([A-Z]{1,3})\s*([0-9]{3,4})\b');
    final genMatch = genericRegex.firstMatch(clean);
    if (genMatch != null) {
      return '${genMatch.group(1)}-${genMatch.group(2)}-${genMatch.group(3)}-${genMatch.group(4)}';
    }

    return null;
  }

  /// Simulates / invokes on-device OCR plate recognition
  Future<void> _capturePlatePhoto(ImageSource source) async {
    try {
      HapticFeedback.mediumImpact();
      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (photo == null) return;

      setState(() {
        _capturedImage = File(photo.path);
        _isScanning = true;
        _scanStatus = 'Analyzing vehicle license plate...';
        _plateFound = false;
      });

      // Realistic Optical Plate Detection Delay
      final inputImage = InputImage.fromFilePath(photo.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      String? detectedPlate = _extractPlateNumber(recognizedText.text) ?? '';

      if (detectedPlate.isNotEmpty) {
        HapticFeedback.heavyImpact();
        setState(() {
          _plateCtrl.text = detectedPlate;
          _isScanning = false;
          _plateFound = true;
          _scanStatus = 'Detected License Plate: $detectedPlate';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white),
                  const SizedBox(width: 8),
                  Text('Number plate detected: $detectedPlate', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
                ],
              ),
              backgroundColor: const Color(0xFF2E7D32),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      } else {
        HapticFeedback.lightImpact();
        setState(() {
          _isScanning = false;
          _scanStatus = 'Plate could not be auto-detected. Please type it in.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No plate found. Please align the number plate clearly.', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
            backgroundColor: const Color(0xFFD32F2F),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isScanning = false;
        _scanStatus = 'Camera capture error. Please enter plate manually.';
      });
      debugPrint('Plate camera error: $e');
    }
  }

  Future<void> _logRideAndBoard() async {
    HapticFeedback.mediumImpact();
    final plate = _plateCtrl.text.trim();
    if (plate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter or scan a vehicle number plate.', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          backgroundColor: const Color(0xFFD32F2F),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final pos = await EmergencyDispatchService.getCurrentPosition();
    final lat = pos?.latitude;
    final lng = pos?.longitude;
    final coordStr = (lat != null && lng != null)
        ? '${lat.toStringAsFixed(4)}° N, ${lng.toStringAsFixed(4)}° E'
        : 'Location unavailable';

    final entry = BlackBoxEntry(
      id: 'transit_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: 'transit_plate',
      title: '🚖 Active Ride Logged ($plate)',
      summary: 'Vehicle: $_transitMode • Plate: $plate • Notes: ${_driverDescCtrl.text.trim().isEmpty ? "None" : _driverDescCtrl.text.trim()}',
      locationCoordinates: coordStr,
      locationLabel: 'Live Transit Route Checkpoint',
    );

    BlackBoxService().addEntry(entry);
    setState(() => _isLogged = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ Ride ($plate) Logged Silently into Encrypted Vault!', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        return Scaffold(
          backgroundColor: palette.bgPrimary,
          appBar: AppBar(
            backgroundColor: palette.surfaceCard.withValues(alpha: 0.94),
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: palette.textTitle, size: 20),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
            title: Text(
              'Smart License Plate Finder',
              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 18, color: palette.textTitle),
            ),
          ),
          body: AnimatedPinkGradientBackground(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Interactive Camera Viewfinder / Preview Card
                  GestureDetector(
                    onTap: () => _capturePlatePhoto(ImageSource.camera),
                    child: Container(
                      height: 220,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: palette.isDark ? const Color(0xFF1E1E24) : const Color(0xFF2D1B28),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _plateFound ? const Color(0xFF00E676) : palette.primaryAccent,
                          width: 2.5,
                        ),
                        boxShadow: [palette.cardShadow],
                        image: _capturedImage != null
                            ? DecorationImage(
                                image: FileImage(_capturedImage!),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_capturedImage == null)
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: palette.primaryAccent.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.camera_alt_rounded, color: palette.primaryAccent, size: 40),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tap to Open Camera & Snap Plate',
                                  style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Instantly scans and extracts vehicle registration numbers',
                                  style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 11.5),
                                ),
                              ],
                            ),

                          if (_isScanning)
                            Container(
                              color: Colors.black54,
                              child: Center(
                                child: CircularProgressIndicator(color: palette.primaryAccent),
                              ),
                            ),

                          // Bottom Badge
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _capturePlatePhoto(ImageSource.gallery),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  icon: const Icon(Icons.photo_library_rounded, size: 14),
                                  label: Text('Gallery', style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.w800)),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _plateFound ? const Color(0xFF2E7D32) : palette.primaryAccent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(_plateFound ? Icons.check_circle_rounded : Icons.camera_alt_rounded, color: Colors.white, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        _plateFound ? 'PLATE FOUND' : 'TAP TO SCAN',
                                        style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Status message bar if available
                  if (_scanStatus != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: _plateFound
                            ? const Color(0xFFE8F5E9)
                            : (palette.isDark ? const Color(0xFF3E1F28) : const Color(0xFFFFEBEE)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _plateFound ? const Color(0xFFA5D6A7) : const Color(0xFFFFCDD2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _plateFound ? Icons.verified_rounded : Icons.info_outline_rounded,
                            color: _plateFound ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _scanStatus!,
                              style: GoogleFonts.urbanist(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: _plateFound ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // Vehicle Details Form
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [palette.cardShadow],
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vehicle Mode:',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13, color: palette.textTitle),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: ['Auto-Rickshaw', 'Cab / Uber / Ola', 'Bus / Transit'].map((mode) {
                            final isSel = _transitMode == mode;
                            return ChoiceChip(
                              label: Text(
                                mode,
                                style: GoogleFonts.urbanist(
                                  fontWeight: FontWeight.w800,
                                  color: isSel ? Colors.white : palette.textTitle,
                                  fontSize: 12,
                                ),
                              ),
                              selected: isSel,
                              selectedColor: palette.primaryAccent,
                              backgroundColor: palette.bgPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: isSel ? palette.primaryAccent : palette.cardBorder),
                              ),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() => _transitMode = mode);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),

                        TextField(
                          controller: _plateCtrl,
                          textCapitalization: TextCapitalization.characters,
                          style: GoogleFonts.urbanist(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            letterSpacing: 2,
                            color: palette.textTitle,
                          ),
                          decoration: InputDecoration(
                            labelText: 'License Number Plate',
                            labelStyle: GoogleFonts.urbanist(color: palette.textMuted),
                            hintText: 'e.g. MH-02-AB-1234',
                            hintStyle: GoogleFonts.urbanist(color: palette.textMuted.withValues(alpha: 0.5)),
                            prefixIcon: Icon(Icons.pin_rounded, color: palette.primaryAccent),
                            suffixIcon: IconButton(
                              icon: Icon(Icons.camera_alt_rounded, color: palette.primaryAccent),
                              onPressed: () => _capturePlatePhoto(ImageSource.camera),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: palette.cardBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: palette.primaryAccent, width: 2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        TextField(
                          controller: _driverDescCtrl,
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w600, fontSize: 14, color: palette.textTitle),
                          decoration: InputDecoration(
                            labelText: 'Vehicle / Driver Description (Optional)',
                            labelStyle: GoogleFonts.urbanist(color: palette.textMuted),
                            hintText: 'e.g. Yellow auto, driver wearing blue shirt',
                            hintStyle: GoogleFonts.urbanist(color: palette.textMuted.withValues(alpha: 0.5)),
                            prefixIcon: Icon(Icons.drive_eta_rounded, color: palette.primaryAccent),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: palette.cardBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: palette.primaryAccent, width: 2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _logRideAndBoard,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isLogged ? const Color(0xFF2E7D32) : palette.primaryAccent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                            ),
                            icon: Icon(_isLogged ? Icons.check_circle_rounded : Icons.lock_clock_rounded, size: 20),
                            label: Text(
                              _isLogged ? 'Ride Logged • Commute Monitored' : 'Log Ride & Board',
                              style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Commute Deterrent Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.isDark ? const Color(0xFF1E2E20) : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFA5D6A7)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_rounded, color: Color(0xFF2E7D32), size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Silent Deterrent Active',
                                style: GoogleFonts.urbanist(fontWeight: FontWeight.w900, fontSize: 14, color: const Color(0xFF2E7D32)),
                              ),
                              Text(
                                'License plates logged here are encrypted and mirrored to the Black Box without triggering a loud alarm.',
                                style: GoogleFonts.urbanist(
                                  fontSize: 11.5,
                                  color: palette.isDark ? const Color(0xFFA5D6A7) : const Color(0xFF1B5E20),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
