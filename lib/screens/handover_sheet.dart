import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/campus_item.dart';
import '../models/rental.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/security_service.dart';

class SecureHandoverSheet extends StatefulWidget {
  final CampusItem item;
  final bool initialSimulateInsideSafeHub;
  final bool initialUseLiveGps;
  final double? initialLatitude;
  final double? initialLongitude;
  final Function(RentalSession)? onHandoverCompleted;

  const SecureHandoverSheet({
    super.key,
    required this.item,
    this.initialSimulateInsideSafeHub = true,
    this.initialUseLiveGps = true,
    this.initialLatitude,
    this.initialLongitude,
    this.onHandoverCompleted,
  });

  @override
  State<SecureHandoverSheet> createState() => _SecureHandoverSheetState();
}

class _SecureHandoverSheetState extends State<SecureHandoverSheet>
    with SingleTickerProviderStateMixin {
  bool _isBorrowerScanMode = false;
  int _secondsLeft = 60;
  Timer? _timer;
  late HandshakeToken _currentToken;
  late SafeHubVerificationResult _hubResult;

  late final AnimationController _scanController;
  late final Animation<double> _scanAnimation;

  MobileScannerController? _mobileScannerController;
  bool _isTorchOn = false;
  bool _qrLockBusy = false;
  bool _isSubmitting = false;

  // Inspection photos + real SHA-256 content digests
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _capturedPhotos = [];
  final List<String> _photoDigests = [];

  // Live GPS state
  late bool _useLiveGps;
  bool _gpsLoading = false;
  double? _accuracyMeters;
  GpsFetchStatus? _gpsErrorStatus;
  String? _gpsMessage;
  late double _currentLat;
  late double _currentLng;

  String _conditionHash = '';

  @override
  void initState() {
    super.initState();
    _useLiveGps = widget.initialUseLiveGps;

    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _currentLat = widget.initialLatitude!;
      _currentLng = widget.initialLongitude!;
    } else if (widget.initialSimulateInsideSafeHub) {
      _currentLat = 17.30058;
      _currentLng = 78.53205;
    } else {
      _currentLat = 17.30150;
      _currentLng = 78.53320;
    }

    _refreshToken();
    _checkSafeHub();
    _recalculateConditionHash();

    if (_useLiveGps) {
      _fetchLiveGps();
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          if (_secondsLeft > 1) {
            _secondsLeft--;
          } else {
            _refreshToken();
          }
        });
      }
    });

    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scanAnimation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(parent: _scanController, curve: Curves.easeInOut),
    );
  }

  Future<void> _fetchLiveGps() async {
    setState(() {
      _gpsLoading = true;
      _gpsErrorStatus = null;
    });

    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;

    setState(() {
      _gpsLoading = false;
      _gpsMessage = result.message;
      if (result.hasCoordinates) {
        _currentLat = result.latitude!;
        _currentLng = result.longitude!;
        _accuracyMeters = result.accuracyMeters;
        _gpsErrorStatus = null;
        _checkSafeHub();
      } else {
        _gpsErrorStatus = result.status;
      }
    });
  }

  void _initScannerController() {
    _mobileScannerController?.dispose();
    _mobileScannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  void _refreshToken() {
    _currentToken = SecurityService.generateRotatingToken(
      rentalId: 'RENT-${widget.item.id}',
      itemId: widget.item.id,
      peerRole: _isBorrowerScanMode ? 'BORROWER' : 'LENDER',
    );
    _secondsLeft = _currentToken.secondsRemaining;
  }

  void _checkSafeHub() {
    _hubResult = SecurityService.verifySafeHubProximity(
      userLat: _currentLat,
      userLng: _currentLng,
      preferredHubName: widget.item.safeHub,
    );
  }

  void _recalculateConditionHash() {
    _conditionHash = SecurityService.generateConditionInspectionHash(
      itemId: widget.item.id,
      serialNumber: widget.item.serialNumber,
      inspectionNotes: 'No physical scuffs, battery 100%, lens clean',
      timestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      photoPaths: _capturedPhotos.map((e) => e.path).toList(),
      photoDigests: _photoDigests,
    );
  }

  Future<void> _captureConditionPhoto(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        final digest = SecurityService.hashBytes(bytes);
        if (mounted) {
          setState(() {
            _capturedPhotos.add(photo);
            _photoDigests.add(digest);
            _recalculateConditionHash();
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open camera/gallery: $e'),
            backgroundColor: AppPalette.coralUrgent,
          ),
        );
      }
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _capturedPhotos.removeAt(index);
      _photoDigests.removeAt(index);
      _recalculateConditionHash();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scanController.dispose();
    _mobileScannerController?.dispose();
    super.dispose();
  }

  bool get _canCompleteHandover {
    if (_isSubmitting) return false;
    // Strict geofence check when inside live GPS mode (or simulated outside mode)
    if (_useLiveGps && _gpsErrorStatus != null) return false;
    return _hubResult.isWithinSafeHub;
  }

  void _onQrDetected(BarcodeCapture capture) {
    if (_qrLockBusy) return;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue == null || rawValue.isEmpty) continue;

      _qrLockBusy = true;
      final verification = SecurityService.verifyScannedQrPayload(
        rawValue,
        expectedItemId: widget.item.id,
      );

      if (verification.isValid) {
        if (!_canCompleteHandover) {
          _showErrorSnack(
            'QR valid, but Safe Hub geofence not satisfied (${_hubResult.distanceMeters.toStringAsFixed(0)}m > 75m).',
          );
          Future.delayed(const Duration(seconds: 2), () => _qrLockBusy = false);
          return;
        }
        _completeHandover(verifiedPayload: verification.payload);
        break;
      } else {
        _showErrorSnack(verification.message);
        Future.delayed(const Duration(seconds: 2), () => _qrLockBusy = false);
      }
    }
  }

  void _showErrorSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppPalette.coralUrgent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(msg, style: AppFonts.body(size: 12.5, color: Colors.white, weight: FontWeight.w600)),
      ),
    );
  }

  Future<void> _completeHandover({Map<String, dynamic>? verifiedPayload}) async {
    if (!_canCompleteHandover) {
      _showErrorSnack(
        _gpsErrorStatus != null
            ? 'Enable GPS or explicitly switch to Demo GPS Override to continue.'
            : 'Move within 75m of ${widget.item.safeHub} to complete handover.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final user = ApiService.currentUser;
    final rentalId = (verifiedPayload?['rid']?.toString().isNotEmpty == true)
        ? verifiedPayload!['rid'].toString()
        : 'RENT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final deposit = widget.item.zeroDeposit ? 0 : widget.item.depositAmount;

    // Persist on backend API if reachable
    final serverResp = await ApiService.completeHandshake(
      rentalId: rentalId,
      itemId: widget.item.id,
      itemTitle: widget.item.title,
      borrowerName: user.fullName,
      borrowerRollNo: user.rollNumber,
      lenderName: widget.item.ownerName,
      lenderRollNo: widget.item.ownerRollNo,
      dailyRate: widget.item.pricePerDay,
      depositLocked: deposit,
      conditionHash: _conditionHash,
      safeHubName: widget.item.safeHub,
      photoCount: _capturedPhotos.length,
    );

    final session = RentalSession(
      rentalId: (serverResp?['rentalId'] ?? rentalId).toString(),
      itemId: widget.item.id,
      itemTitle: widget.item.title,
      borrowerName: user.fullName,
      borrowerRollNo: user.rollNumber,
      lenderName: widget.item.ownerName,
      lenderRollNo: widget.item.ownerRollNo,
      status: RentalStatus.activeCustody,
      startTime: DateTime.now(),
      totalDuration: const Duration(hours: 4, minutes: 12),
      dailyRate: widget.item.pricePerDay,
      depositLocked: deposit,
      conditionHash: _conditionHash,
      safeHubName: widget.item.safeHub,
      upiTransactionId: (serverResp?['upiTxnId'] ??
              'UPI-MVSR-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}')
          .toString(),
      inspectionPhotoPaths: _capturedPhotos.map((e) => e.path).toList(),
    );

    if (!mounted) return;
    Navigator.pop(context);
    widget.onHandoverCompleted?.call(session);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppPalette.emeraldDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Handover Verified${serverResp != null ? " & Synced" : " (Local)"}! "${widget.item.title}" active (${_capturedPhotos.length} photos hashed).',
                style: AppFonts.body(size: 12.5, color: Colors.white, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gpsOk = _hubResult.isWithinSafeHub && (!_useLiveGps || _gpsErrorStatus == null);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.borderLight,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text('Secure Handover', style: AppFonts.brandDisplay(size: 24)),
            const SizedBox(height: 4),
            Text(
              'Campus Safe Hub Micro-Trust Handshake',
              style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
            ),
            const SizedBox(height: 14),

            // 2-Role Switcher Tab
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isBorrowerScanMode = false;
                          _refreshToken();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: !_isBorrowerScanMode ? AppPalette.surfaceWhite : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.qr_code_2_rounded,
                              size: 16,
                              color: !_isBorrowerScanMode ? AppPalette.primaryIndigo : AppPalette.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Handover QR Code',
                              style: AppFonts.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: !_isBorrowerScanMode ? AppPalette.textPrimary : AppPalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isBorrowerScanMode = true;
                          _qrLockBusy = false;
                          _refreshToken();
                          _initScannerController();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _isBorrowerScanMode ? AppPalette.surfaceWhite : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 16,
                              color: _isBorrowerScanMode ? AppPalette.primaryIndigo : AppPalette.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Scan Peer’s Phone',
                              style: AppFonts.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: _isBorrowerScanMode ? AppPalette.textPrimary : AppPalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _isBorrowerScanMode ? _buildBorrowerScannerView() : _buildLenderRotatingQrView(),
            const SizedBox(height: 14),

            _buildConditionPhotoCaptureSection(),
            const SizedBox(height: 14),

            // Live GPS Safe Hub Verification Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: gpsOk ? AppPalette.emeraldSoft : AppPalette.coralSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: (gpsOk ? AppPalette.trustEmerald : AppPalette.coralUrgent).withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (_gpsLoading)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Icon(
                          gpsOk ? Icons.verified_user_rounded : Icons.location_off_rounded,
                          color: gpsOk ? AppPalette.emeraldDark : AppPalette.coralUrgent,
                          size: 20,
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _useLiveGps ? 'Live GPS Safe Hub' : 'Demo Campus GPS',
                                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: gpsOk ? AppPalette.emeraldDark : AppPalette.coralUrgent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _gpsErrorStatus != null
                                        ? 'NO GPS FIX'
                                        : '${_hubResult.distanceMeters.toStringAsFixed(0)}m ${_hubResult.isWithinSafeHub ? "≤ 75m" : "> 75m"}',
                                    style: AppFonts.monoBadge(size: 9.5, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _gpsErrorStatus != null
                                  ? (_gpsMessage ?? 'Enable GPS permission to verify Safe Hub')
                                  : '${widget.item.safeHub}${_accuracyMeters != null && _useLiveGps ? " • ±${_accuracyMeters!.toStringAsFixed(0)}m" : ""}',
                              style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh Live GPS',
                        onPressed: _gpsLoading ? null : () {
                          setState(() => _useLiveGps = true);
                          _fetchLiveGps();
                        },
                        icon: const Icon(Icons.my_location_rounded, size: 19, color: AppPalette.primaryIndigo),
                      ),
                    ],
                  ),
                  if (_gpsErrorStatus != null || !gpsOk) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (_gpsErrorStatus == GpsFetchStatus.serviceDisabled)
                          _smallActionChip('Open GPS Settings', () => LocationService.openLocationSettings()),
                        if (_gpsErrorStatus == GpsFetchStatus.permissionDeniedForever)
                          _smallActionChip('Open App Settings', () => LocationService.openAppSettings()),
                        _smallActionChip(
                          _useLiveGps ? 'Use Demo Override (At Hub)' : 'Switch to Live GPS',
                          () {
                            setState(() {
                              _useLiveGps = !_useLiveGps;
                              if (!_useLiveGps) {
                                _gpsErrorStatus = null;
                                _currentLat = 17.30058;
                                _currentLng = 78.53205;
                                _checkSafeHub();
                              } else {
                                _fetchLiveGps();
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Condition Inspection SHA-256 Hash Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security_rounded, size: 18, color: AppPalette.primaryIndigo),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Condition Audit Hash (SHA-256)',
                          style: AppFonts.body(size: 11, weight: FontWeight.w700, color: AppPalette.textPrimary),
                        ),
                        Text(
                          'HASH: $_conditionHash • Photos: ${_capturedPhotos.length}',
                          style: AppFonts.monoBadge(size: 10, color: AppPalette.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle_outline_rounded, size: 18, color: AppPalette.emeraldDark),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Primary Handover CTA Button (enforces geofence!)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _canCompleteHandover ? AppPalette.indigoNavy : AppPalette.borderFocus,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 0,
                ),
                onPressed: _canCompleteHandover ? () => _completeHandover() : null,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _canCompleteHandover
                                ? (_isBorrowerScanMode ? Icons.camera_alt_rounded : Icons.verified_rounded)
                                : Icons.lock_outline_rounded,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _canCompleteHandover
                                  ? (_isBorrowerScanMode
                                      ? 'Confirm Handover & Unlock Custody'
                                      : 'Verify Handover with Peer')
                                  : 'Safe Hub Lock (> 75m or GPS Off)',
                              style: AppFonts.body(size: 13.5, weight: FontWeight.w700, color: Colors.white),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallActionChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppPalette.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppPalette.borderLight),
        ),
        child: Text(
          label,
          style: AppFonts.body(size: 11, weight: FontWeight.w700, color: AppPalette.primaryIndigo),
        ),
      ),
    );
  }

  Widget _buildConditionPhotoCaptureSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.add_a_photo_rounded, size: 17, color: AppPalette.primaryIndigo),
              const SizedBox(width: 8),
              Text(
                'Handshake Inspection Photos',
                style: AppFonts.body(size: 12.5, weight: FontWeight.w700, color: AppPalette.textPrimary),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.indigoSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_capturedPhotos.length} Hashed',
                  style: AppFonts.monoBadge(size: 10, color: AppPalette.primaryIndigo),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Image bytes are SHA-256 hashed to prevent condition disputes on return.',
            style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 76,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _photoActionTile(Icons.camera_alt_rounded, 'Camera', () => _captureConditionPhoto(ImageSource.camera), true),
                _photoActionTile(Icons.photo_library_rounded, 'Gallery', () => _captureConditionPhoto(ImageSource.gallery), false),
                ...List.generate(_capturedPhotos.length, (index) {
                  final xfile = _capturedPhotos[index];
                  final ImageProvider provider = kIsWeb
                      ? NetworkImage(xfile.path) as ImageProvider
                      : FileImage(File(xfile.path));
                  return Stack(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppPalette.trustEmerald),
                          image: DecorationImage(image: provider, fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 12,
                        child: GestureDetector(
                          onTap: () => _removePhoto(index),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoActionTile(IconData icon, String label, VoidCallback onTap, bool primary) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: primary ? AppPalette.indigoSoft : AppPalette.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: primary ? AppPalette.primaryIndigo.withValues(alpha: 0.3) : AppPalette.borderLight,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: primary ? AppPalette.primaryIndigo : AppPalette.textSecondary, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppFonts.body(
                size: 10,
                weight: FontWeight.w700,
                color: primary ? AppPalette.primaryIndigo : AppPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLenderRotatingQrView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppPalette.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppPalette.trustEmerald.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppPalette.trustEmerald.withValues(alpha: 0.3), width: 2),
            ),
            child: QrImageView(
              data: _currentToken.payloadJson,
              version: QrVersions.auto,
              size: 158,
              gapless: true,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: AppPalette.emeraldDark,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: AppPalette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  value: _secondsLeft / 60.0,
                  strokeWidth: 2.5,
                  valueColor: const AlwaysStoppedAnimation(AppPalette.emeraldDark),
                  backgroundColor: AppPalette.borderLight,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${_secondsLeft}s • HMAC: ${_currentToken.shortCode}',
                  style: AppFonts.monoBadge(size: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Signed QR embeds HMAC-SHA256 signature & rotates every 60s',
            textAlign: TextAlign.center,
            style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBorrowerScannerView() {
    return Container(
      width: double.infinity,
      height: 240,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppPalette.primaryIndigo.withValues(alpha: 0.5)),
      ),
      child: Stack(
        children: [
          if (_mobileScannerController != null)
            MobileScanner(
              controller: _mobileScannerController!,
              onDetect: _onQrDetected,
              errorBuilder: (context, error) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 36),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Camera unavailable (${error.errorCode.name}). Use a physical Android/iOS device to scan.',
                          textAlign: TextAlign.center,
                          style: AppFonts.body(size: 11.5, color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          Center(
            child: Container(
              width: 164,
              height: 164,
              decoration: BoxDecoration(
                border: Border.all(color: AppPalette.trustEmerald.withValues(alpha: 0.8), width: 2.5),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _scanAnimation,
            builder: (context, child) => Positioned(
              top: 38 + (_scanAnimation.value * 156),
              left: 40,
              right: 40,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AppPalette.trustEmerald,
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.trustEmerald.withValues(alpha: 0.9),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () async {
                    await _mobileScannerController?.toggleTorch();
                    if (mounted) setState(() => _isTorchOn = !_isTorchOn);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                          size: 16,
                          color: _isTorchOn ? Colors.amber : Colors.white70,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isTorchOn ? 'Flash On' : 'Flash Off',
                          style: AppFonts.body(size: 10, color: Colors.white, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => _mobileScannerController?.switchCamera(),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.flip_camera_ios_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
