import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/campus_item.dart';
import '../models/rental.dart';
import '../services/security_service.dart';

class SecureHandoverSheet extends StatefulWidget {
  final CampusItem item;
  final bool initialSimulateInsideSafeHub;
  final Function(RentalSession)? onHandoverCompleted;

  const SecureHandoverSheet({
    super.key,
    required this.item,
    this.initialSimulateInsideSafeHub = true,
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

  // Viewfinder scan animation for Borrower scanner mode
  late final AnimationController _scanController;
  late final Animation<double> _scanAnimation;

  // Simulated GPS Coordinates for MVSR Campus
  late double _currentLat;
  late double _currentLng;

  String _conditionHash = '';

  @override
  void initState() {
    super.initState();
    // If inside safe hub: 17.30058, 78.53205 (~18m to Central Library Safe Hub)
    // If outside safe hub: 17.30150, 78.53320 (~114m to Central Library Safe Hub)
    if (widget.initialSimulateInsideSafeHub) {
      _currentLat = 17.30058;
      _currentLng = 78.53205;
    } else {
      _currentLat = 17.30150;
      _currentLng = 78.53320;
    }

    _refreshToken();
    _checkSafeHub();
    _generateConditionHash();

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
      preferredHubId: 'HUB-LIB',
    );
  }

  void _generateConditionHash() {
    _conditionHash = SecurityService.generateConditionInspectionHash(
      itemId: widget.item.id,
      serialNumber: widget.item.serialNumber,
      inspectionNotes: 'No physical scuffs, battery 100%, lens clean',
      timestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scanController.dispose();
    super.dispose();
  }

  void _completeHandover() {
    final session = RentalSession(
      rentalId: 'RENT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      itemId: widget.item.id,
      itemTitle: widget.item.title,
      borrowerName: 'M. Anishka',
      borrowerRollNo: '2451-24-737-110',
      lenderName: widget.item.ownerName,
      lenderRollNo: widget.item.ownerRollNo,
      status: RentalStatus.activeCustody,
      startTime: DateTime.now(),
      totalDuration: const Duration(hours: 4, minutes: 12),
      dailyRate: widget.item.pricePerDay,
      depositLocked: widget.item.zeroDeposit ? 0 : widget.item.depositAmount,
      conditionHash: _conditionHash,
      safeHubName: widget.item.safeHub,
      upiTransactionId: 'UPI-MVSR-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
    );

    Navigator.pop(context);

    if (widget.onHandoverCompleted != null) {
      widget.onHandoverCompleted!(session);
    }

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
                'Handover Verified! Custody of "${widget.item.title}" active.',
                style: AppFonts.body(size: 13, color: Colors.white, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.borderLight,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Secure Handover',
              style: AppFonts.brandDisplay(size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              'Campus Safe Hub Micro-Trust Handshake',
              style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
            ),
            const SizedBox(height: 16),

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
                          color: !_isBorrowerScanMode
                              ? AppPalette.surfaceWhite
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: !_isBorrowerScanMode
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 16,
                                color: !_isBorrowerScanMode
                                    ? AppPalette.primaryIndigo
                                    : AppPalette.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Handover QR Code',
                                style: AppFonts.body(
                                  size: 12.5,
                                  weight: FontWeight.w700,
                                  color: !_isBorrowerScanMode
                                      ? AppPalette.textPrimary
                                      : AppPalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isBorrowerScanMode = true;
                          _refreshToken();
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _isBorrowerScanMode
                              ? AppPalette.surfaceWhite
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: _isBorrowerScanMode
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 16,
                                color: _isBorrowerScanMode
                                    ? AppPalette.primaryIndigo
                                    : AppPalette.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Scan Peer’s Phone',
                                style: AppFonts.body(
                                  size: 12.5,
                                  weight: FontWeight.w700,
                                  color: _isBorrowerScanMode
                                      ? AppPalette.textPrimary
                                      : AppPalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Content Panel: Dynamic Rotating QR (Lending) vs Scanner Viewfinder (Borrowing)
            _isBorrowerScanMode
                ? _buildBorrowerScannerView()
                : _buildLenderRotatingQrView(),

            const SizedBox(height: 16),

            // GPS Safe Hub Geofence Verification Pill (<= 75 meters check)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _hubResult.isWithinSafeHub
                    ? AppPalette.emeraldSoft
                    : AppPalette.coralSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _hubResult.isWithinSafeHub
                      ? AppPalette.trustEmerald.withValues(alpha: 0.4)
                      : AppPalette.coralUrgent.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _hubResult.isWithinSafeHub
                        ? Icons.verified_user_rounded
                        : Icons.location_off_rounded,
                    color: _hubResult.isWithinSafeHub
                        ? AppPalette.emeraldDark
                        : AppPalette.coralUrgent,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _hubResult.isWithinSafeHub ? 'GPS Verified Safe Hub • ' : 'Geofence Exceeded • ',
                              style: AppFonts.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: AppPalette.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _hubResult.isWithinSafeHub
                                    ? AppPalette.emeraldDark
                                    : AppPalette.coralUrgent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_hubResult.distanceMeters.toStringAsFixed(0)}m ${_hubResult.isWithinSafeHub ? "≤ 75m" : "> 75m"}',
                                style: AppFonts.monoBadge(
                                  size: 9.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _hubResult.isWithinSafeHub
                              ? widget.item.safeHub
                              : 'Move closer to ${widget.item.safeHub} to unlock handover',
                          style: AppFonts.body(
                            size: 12,
                            color: AppPalette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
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
                  const Icon(
                    Icons.security_rounded,
                    size: 18,
                    color: AppPalette.primaryIndigo,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Condition Audit Hash (SHA-256)',
                          style: AppFonts.body(
                            size: 11,
                            weight: FontWeight.w700,
                            color: AppPalette.textPrimary,
                          ),
                        ),
                        Text(
                          'HASH: $_conditionHash • S/N: ${widget.item.serialNumber}',
                          style: AppFonts.monoBadge(
                            size: 10,
                            color: AppPalette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                    color: AppPalette.emeraldDark,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Primary Handover CTA Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.indigoNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  elevation: 0,
                ),
                onPressed: _completeHandover,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isBorrowerScanMode
                          ? Icons.camera_alt_rounded
                          : Icons.verified_rounded,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isBorrowerScanMode
                          ? 'Scan Peer Code & Unlock Custody'
                          : 'Verify Handover with Peer',
                      style: AppFonts.body(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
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

  /// Dynamic Rotating QR Code Widget (Lender View)
  Widget _buildLenderRotatingQrView() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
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
          // Render real QR Code using qr_flutter
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppPalette.trustEmerald.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: QrImageView(
              data: _currentToken.payloadJson,
              version: QrVersions.auto,
              size: 160,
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
          // Rotating Token Timer and HMAC-SHA256 Token Digest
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
              Text(
                '⏱ ${_secondsLeft}s • HMAC: ${_currentToken.shortCode}',
                style: AppFonts.monoBadge(size: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Dynamic 60s handshake rotates automatically for peer verification',
            textAlign: TextAlign.center,
            style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
          ),
        ],
      ),
    );
  }

  /// Interactive Scanner Viewfinder (Borrower View)
  Widget _buildBorrowerScannerView() {
    return Container(
      width: double.infinity,
      height: 230,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppPalette.primaryIndigo.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: AppPalette.primaryIndigo.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Reticle borders
          Center(
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppPalette.trustEmerald.withValues(alpha: 0.8),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          // Animated laser scanner beam
          AnimatedBuilder(
            animation: _scanAnimation,
            builder: (context, child) {
              return Positioned(
                top: 30 + (_scanAnimation.value * 160),
                left: (MediaQuery.of(context).size.width - 240) / 2,
                right: (MediaQuery.of(context).size.width - 240) / 2,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppPalette.trustEmerald,
                    boxShadow: [
                      BoxShadow(
                        color: AppPalette.trustEmerald.withValues(alpha: 0.8),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Top Viewfinder Label
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Point camera at lender’s 60s dynamic QR',
                  style: AppFonts.body(
                    size: 11,
                    color: Colors.white70,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),

          // Bottom Quick Capture Trigger
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Center(
              child: InkWell(
                onTap: _completeHandover,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.trustEmerald,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.flash_on_rounded, size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        'Simulate Instant QR Lock',
                        style: AppFonts.body(
                          size: 11,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
