import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../interpreter/disclosure_status.dart';
import '../models/fat_models.dart';
import '../interpreter/foreign_establishment.dart';
import '../interpreter/label_interpreter.dart';
import '../interpreter/prepared_food.dart';
import '../interpreter/seafood_interpreter.dart';
import '../menu/menu_screens.dart';
import '../theme/fat_theme.dart';
import '../services/lost_photo_recovery.dart';
import '../services/camera_error.dart';
import '../services/review_prompt.dart';
import '../services/scan_store.dart';
import 'results_screen.dart';
import 'seafood_results_screen.dart';
import 'service_case_capture_screen.dart';
import '../widgets/label_evidence_cards.dart';

/// Every camera-based scan the app offers. The Scan tab lists all of them;
/// keep in step with the iOS `ScanOption` in ScanView.swift.
enum ScanOption {
  label(
    'Scan Label',
    'Point at the label on packaged meat, poultry, seafood or prepared food, '
        'or choose label photos you already took. Add more panels if needed, '
        'then see what the label discloses.',
    Icons.camera_alt_outlined,
  ),
  looseSeafood(
    'Loose Seafood at a Counter',
    'Point at the sign on a full-service seafood case. See the country of '
        'origin and whether the fish is wild or farmed.',
    Icons.storefront_outlined,
  ),
  menu(
    'Restaurant Menu',
    'Point at a restaurant menu. See what claims like grass-fed or '
        'wild-caught mean, plus questions to ask your server.',
    Icons.restaurant_menu,
  );

  const ScanOption(this.title, this.description, this.icon);
  final String title;
  final String description;
  final IconData icon;
}

class ScanScreen extends StatefulWidget {
  final bool autoLaunch;
  final VoidCallback onAutoLaunchConsumed;
  // A label photo recovered after Android restarted the app mid-capture
  // (LostPhotoRecovery); scanned as if it had just come back from the camera.
  final String? recoveredPhotoPath;
  final VoidCallback? onRecoveredPhotoConsumed;

  const ScanScreen({
    super.key,
    required this.autoLaunch,
    required this.onAutoLaunchConsumed,
    this.recoveredPhotoPath,
    this.onRecoveredPhotoConsumed,
  });

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _isProcessing = false;
  String? _errorMessage;
  // "Found the EST — add another scan" flow: the results screen pops back with
  // a sentinel; the previous evaluation's text and photos are kept as the base,
  // the camera reopens for the extra panel, and the combined re-evaluation is
  // marked Revised.
  String _pendingBaseText = '';
  List<String> _pendingBasePaths = const [];
  // Off by default: unless the shopper says the photos show the whole label,
  // anything FAT cannot find is "Not visible in submitted image". Android
  // evaluates as soon as a photo is taken, so the switch is set before
  // scanning; it is carried through an "add another scan" revision and reset
  // once the evaluation is closed.
  bool _wholeLabelPhotographed = false;
  // "Choose Photos": label photos already on the phone, staged with any
  // camera panels, removable one by one, then evaluated together. Photos are
  // read on device like camera photos.
  final List<String> _staged = [];

  @override
  void didUpdateWidget(ScanScreen old) {
    super.didUpdateWidget(old);
    if (widget.autoLaunch && !old.autoLaunch) {
      widget.onAutoLaunchConsumed();
      _launchCamera();
    }
    if (widget.recoveredPhotoPath != null && old.recoveredPhotoPath == null) {
      // Post-frame: consuming it calls the parent's setState, not allowed
      // mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) => _scanRecovered());
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.autoLaunch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onAutoLaunchConsumed();
        _launchCamera();
      });
    }
    if (widget.recoveredPhotoPath != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scanRecovered());
    }
  }

  void _scanRecovered() {
    final path = widget.recoveredPhotoPath;
    if (path == null || !mounted) return;
    widget.onRecoveredPhotoConsumed?.call();
    _pickAndScan(ImageSource.camera, recoveredPath: path);
  }

  Future<void> _launchCamera() async {
    await _pickAndScan(ImageSource.camera);
  }

  Future<void> _pickAndScan(ImageSource source, {String? recoveredPath}) async {
    // Photos are being staged: a camera shot joins the tray instead of
    // evaluating on its own.
    if (_staged.isNotEmpty && recoveredPath == null) {
      final XFile? xFile;
      try {
        xFile = await LostPhotoRecovery.pickImage(
          PhotoScan.label,
          source: source,
        );
      } catch (e) {
        if (mounted) {
          setState(() => _errorMessage = CameraError.message(e,
              otherwise: 'Error processing image: $e', canChoosePhotos: true));
        }
        return;
      }
      if (xFile == null) return;
      final path = await _persistImage(xFile.path);
      if (mounted) setState(() => _staged.add(path));
      return;
    }
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });
    try {
      final xFile = recoveredPath != null
          ? XFile(recoveredPath)
          : await LostPhotoRecovery.pickImage(PhotoScan.label, source: source);
      if (xFile == null) {
        setState(() => _isProcessing = false);
        return;
      }
      final imgPath = await _persistImage(xFile.path);
      await _evaluate([imgPath]);
    } catch (e) {
      setState(() => _errorMessage = CameraError.message(e,
          otherwise: 'Error processing image: $e', canChoosePhotos: true));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// "Choose Photos": add label photos from the phone's library to the tray.
  Future<void> _choosePhotos() async {
    setState(() => _errorMessage = null);
    try {
      final files = await ImagePicker().pickMultiImage(
        imageQuality: 90,
        limit: 10,
      );
      if (files.isEmpty) return;
      final paths = <String>[];
      for (final f in files) {
        paths.add(await _persistImage(f.path));
      }
      if (mounted) setState(() => _staged.addAll(paths));
    } catch (e) {
      if (mounted)
        setState(() => _errorMessage = 'Couldn’t open your photos: $e');
    }
  }

  Future<void> _evaluateStaged() async {
    if (_staged.isEmpty) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });
    try {
      final paths = List<String>.from(_staged);
      await _evaluate(paths);
      if (mounted) setState(() => _staged.clear());
    } catch (e) {
      setState(() => _errorMessage = CameraError.message(e,
          otherwise: 'Error processing image: $e', canChoosePhotos: true));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// Read every panel on device, combine the text, route and score.
  Future<void> _evaluate(List<String> panelPaths) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final buf = StringBuffer();
    try {
      for (final path in panelPaths) {
        final result = await recognizer.processImage(
          InputImage.fromFilePath(path),
        );
        if (result.text.trim().isNotEmpty) buf.writeln(result.text);
      }
    } finally {
      await recognizer.close();
    }
    final newText = buf.toString();
    if (newText.trim().isEmpty) {
      setState(() {
        _isProcessing = false;
        _errorMessage = 'No text detected. Try again with better lighting.';
      });
      return;
    }

    // Revision: combine the kept base evaluation's text/photos with the new
    // panel so the re-evaluation sees everything, including the found EST.
    final isRevision = _pendingBaseText.isNotEmpty;
    final scannedText = isRevision ? '$_pendingBaseText\n$newText' : newText;
    final imagePaths = [..._pendingBasePaths, ...panelPaths];
    _pendingBaseText = '';
    _pendingBasePaths = const [];

      // Route: an ingredient list naming no meat, poultry or seafood (a
      // cheese pizza) is not scored as meat. Otherwise seafood labels go to
      // the seafood pipeline, everything else to the meat pipeline.
      final lane = LabelLaneRouter.lane(scannedText);
      if (lane == LabelLane.plantBased) {
        // Plant-based / alternative protein: not scored against the animal
        // categories (and not saved to History, like a no-animal label).
        setState(() => _isProcessing = false);
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlantBasedResultScreen(
                scannedText: scannedText, imagePaths: imagePaths),
          ),
        );
        return;
      }
      if (lane == LabelLane.noAnimalIngredient) {
        setState(() {
          _isProcessing = false;
          _errorMessage = LabelLaneRouter.noAnimalIngredientMessage;
        });
        return;
      }
      final bool isSeafood = lane == LabelLane.seafood;
      final FATResult fatResult;
      if (isSeafood) {
        final si = SeafoodInterpreter.interpret(scannedText);
        // Prepared / Multi-Ingredient lane, seafood side: a chowder, crab
        // cake or fish stick — the single-fish categories go `.notRequired`.
        final prepared = SeafoodPreparedDetector.detect(scannedText);
        final seafoodCategories = prepared.isPrepared
            ? SeafoodPreparedDetector.apply(si.categories, prepared,
                processedOriginNote: SeafoodInterpreter.coolNotRequiredProcessed)
            : si.categories;
        fatResult = FATResult(
          scannedText: scannedText,
          categories: const {},
          productType: ProductType.seafood,
          seafoodCategories: seafoodCategories,
          isPreparedFood: prepared.isPrepared,
          isSiluriformes: si.isSiluriformes,
          productionMethod: si.productionMethod,
          productionSystem: si.productionSystem,
          detectedEstablishmentNumber: si.detectedEstablishmentNumber,
          isRevised: isRevision,
          wholeLabelPhotographed: _wholeLabelPhotographed,
          imagePaths: imagePaths,
        );
      } else {
        var categories = LabelInterpreter.interpret(scannedText);
        final estNumber = LabelInterpreter.extractEstablishmentNumber(
          scannedText.toLowerCase(),
        );
        // Prepared / Multi-Ingredient lane: a stew, pizza, or soup is not a
        // single-animal product — per-animal categories go `.notRequired`,
        // Species becomes a multi-species list, and an FDA-jurisdiction
        // product (below the FSIS meat-content thresholds) legally carries no
        // USDA legend or EST, so the red missing-EST banner must not fire.
        final prepared = PreparedFoodDetector.detect(scannedText);
        final preparedFsis = prepared.isPrepared &&
            (estNumber != null ||
                PreparedFoodDetector.hasFsisLegend(scannedText));
        if (prepared.isPrepared) {
          categories = PreparedFoodDetector.apply(
            categories,
            prepared,
            fsisJurisdiction: preparedFsis,
          );
        }
        final isMeat =
            categories[FATCategory.species]?.status == DisclosureStatus.known;
        // USDA retail-store exemption (9 CFR 303.1(d)): a store-cut/ground item
        // legitimately carries no establishment number, so it is NOT a compliance
        // concern — estMissing stays false when the exemption applies.
        // Imported product: the label carries the producing country's
        // establishment mark (e.g. "IT 1937 L CE") instead of a USDA
        // establishment number. Only consult it when no domestic EST was read,
        // so a US label that merely mentions a country is unaffected.
        final foreign = estNumber == null
            ? ForeignEstablishmentDetector.detect(scannedText)
            : null;
        if (foreign != null) {
          // The mark DOES disclose the producing establishment — credit the
          // Processor category and say plainly that FAT's domestic lookup
          // cannot resolve a foreign number.
          categories[FATCategory.processor] = FATCategoryResult(
            status: DisclosureStatus.known,
            value: 'Foreign establishment ${foreign.display} '
                '(${foreign.countryName})',
            credibilityNote: ForeignEstablishmentDetector.processorNote(foreign),
          );
          // An establishment mark names the country the product was produced
          // or packed in — not necessarily where the animal was raised — so it
          // is partial origin information, not a "Product of" origin claim.
          if (categories[FATCategory.countryOrigin]?.status ==
              DisclosureStatus.missing) {
            categories[FATCategory.countryOrigin] = FATCategoryResult(
              status: DisclosureStatus.partial,
              value: 'Establishment mark indicates ${foreign.countryName}',
              credibilityNote:
                  'Taken from the inspection mark, which identifies the country '
                  'of the approved establishment that produced or packed the '
                  'product. It is not a country-of-origin claim and does not '
                  'state where the animal was raised or slaughtered.',
            );
          }
        }
        final exemption = LabelInterpreter.detectRetailExemption(scannedText);
        // OCR-misread guard: a known poultry-only EST on a red-meat label (or
        // vice versa) flags the card instead of reporting the wrong plant.
        final mismatch = LabelInterpreter.checkEstSpeciesMismatch(
          estNumber: estNumber,
          speciesResult: categories[FATCategory.species],
        );
        fatResult = FATResult(
          scannedText: scannedText,
          categories: categories,
          detectedEstablishmentNumber: estNumber,
          // An imported product legally carries no USDA establishment number —
          // flagging its absence would be a false compliance accusation.
          estMissing: isMeat &&
              estNumber == null &&
              !exemption.isExempt &&
              !prepared.isPrepared &&
              foreign == null,
          retailExempt: exemption.isExempt,
          retailExemptStoreName: exemption.storeName,
          estSpeciesMismatch: mismatch.$1,
          estSpeciesMismatchNote: mismatch.$2,
          foreignEstablishment: foreign?.display,
          foreignEstablishmentToken: foreign?.token,
          foreignCountry: foreign?.countryName,
          foreignLookupKeys: foreign?.lookupKeys ?? const [],
          isPreparedFood: prepared.isPrepared,
          preparedFsisJurisdiction: preparedFsis,
          isRevised: isRevision,
          wholeLabelPhotographed: _wholeLabelPhotographed,
          imagePaths: imagePaths,
        );
      }

      await ScanStore.instance.saveResult(fatResult);
      await ReviewPrompt(await SharedPreferences.getInstance())
          .recordScan(fatResult);

      if (!mounted) return;
      final ret = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => isSeafood
              ? SeafoodResultsScreen(result: fatResult)
              : ResultsScreen(result: fatResult, canAddScan: true),
        ),
      );
      // The missing-EST card's "add another scan" link: keep this evaluation
      // as the base and reopen the camera for the panel carrying the EST.
      if (ret == 'fat_add_scan' && mounted) {
        _pendingBaseText = fatResult.scannedText;
        _pendingBasePaths = fatResult.imagePaths;
        await _pickAndScan(ImageSource.camera);
      } else if (mounted) {
        setState(() => _wholeLabelPhotographed = false);
        // Any way out of the results counts: Done, or the system Back.
        unawaited(ReviewPrompt.askIfAppropriate(fatResult,
            stillIdle: () =>
                mounted &&
                !_isProcessing &&
                (ModalRoute.of(context)?.isCurrent ?? false)));
      }
  }

  /// Copy a picker temp file into the app's documents dir (scans/) so the
  /// thumbnail survives after the OS clears the image cache. Returns the new
  /// path, or the original temp path if the copy fails (still works in-session).
  Future<String> _persistImage(String tempPath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final scans = Directory('${dir.path}/scans');
      if (!await scans.exists()) await scans.create(recursive: true);
      final ext = tempPath.contains('.') ? tempPath.split('.').last : 'jpg';
      final dest =
          '${scans.path}/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await File(tempPath).copy(dest);
      return dest;
    } catch (_) {
      return tempPath;
    }
  }

  /// Photos waiting to be evaluated: remove any one, add a camera panel,
  /// then evaluate them together.
  Widget _stagedTray() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Label Photos',
                  style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: () => setState(_staged.clear),
                child: const Text(
                  'Clear',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _staged.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                    child: Image.file(
                      File(_staged[i]),
                      height: 180,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      child: IconButton(
                        key: Key('scanPanel.remove.$i'),
                        tooltip: 'Remove photo ${i + 1}',
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _staged.removeAt(i)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _launchCamera,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Add a Camera Photo'),
            style: OutlinedButton.styleFrom(
              foregroundColor: FATTheme.actionBlue,
              side: const BorderSide(color: FATTheme.actionBlue),
              minimumSize: const Size.fromHeight(46),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            key: const Key('scan.evaluateStaged'),
            onPressed: _evaluateStaged,
            icon: const Icon(Icons.check_circle),
            label: const Text(
              'Evaluate Label',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: FATTheme.actionBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionRow(ScanOption option, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: FATTheme.cardFill,
        borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
        child: InkWell(
          key: Key('scanOption.${option.name}'),
          borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(option.icon, color: FATTheme.actionBlue, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.title,
                        style: const TextStyle(
                          fontFamily: FATTheme.headingFont, fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        option.description,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.chevron_right, color: FATTheme.actionBlue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// "These photos show the whole label" — Appendix F, Rule 3. Off unless the
  /// shopper turns it on.
  Widget _wholeLabelSwitch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                DisclosureWording.wholeLabelToggle,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black),
              ),
            ),
            Switch(
              key: const Key('scan.wholeLabelToggle'),
              value: _wholeLabelPhotographed,
              activeTrackColor: FATTheme.actionBlue,
              onChanged: (v) => setState(() => _wholeLabelPhotographed = v),
            ),
          ],
        ),
        Text(
          DisclosureWording.wholeLabelHelp,
          style: TextStyle(
              fontSize: 13,
              height: 1.3,
              color: Colors.black.withValues(alpha: 0.7)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              const Text(
                'Scan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FATTheme.headingFont, fontSize: 44,
                  fontWeight: FontWeight.w700,
                  color: FATTheme.navy,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Choose what you are pointing the camera at.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                  height: 1.18,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              if (_isProcessing) ...[
                const Center(
                  child: CircularProgressIndicator(color: FATTheme.actionBlue),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'Analyzing label…',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ] else ...[
                // PRIMARY — packaged label scan (meat, poultry, seafood,
                // prepared food; auto-routed after OCR).
                ElevatedButton.icon(
                  key: Key('scanOption.${ScanOption.label.name}'),
                  onPressed: _launchCamera,
                  icon: Icon(ScanOption.label.icon, size: 26),
                  label: Text(
                    ScanOption.label.title,
                    style: const TextStyle(
                        fontFamily: FATTheme.headingFont, fontSize: 23, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FATTheme.actionBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(66),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('scanOption.choosePhotos'),
                  onPressed: _choosePhotos,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text(
                    'Choose Photos',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FATTheme.actionBlue,
                    side: const BorderSide(color: FATTheme.actionBlue, width: 2),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ScanOption.label.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, height: 1.3, color: Colors.black),
                ),
                const SizedBox(height: 14),
                _wholeLabelSwitch(),
                if (_staged.isNotEmpty) _stagedTray(),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(FATTheme.cornerRadius),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // SECONDARY — every other camera-based scan in the app, reusing
              // the same entries Home uses.
              const SizedBox(height: 24),
              const Text(
                'Other scans',
                style: TextStyle(fontFamily: FATTheme.headingFont, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _optionRow(
                ScanOption.looseSeafood,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ServiceCaseCaptureScreen(),
                  ),
                ),
              ),
              _optionRow(
                ScanOption.menu,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MenuScanScreen()),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
