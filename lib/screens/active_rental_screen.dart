import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/rental.dart';
import '../services/api_service.dart';

class ActiveRentalScreen extends StatefulWidget {
  final RentalSession session;
  final VoidCallback onReturnCompleted;

  const ActiveRentalScreen({
    super.key,
    required this.session,
    required this.onReturnCompleted,
  });

  @override
  State<ActiveRentalScreen> createState() => _ActiveRentalScreenState();
}

class _ActiveRentalScreenState extends State<ActiveRentalScreen> {
  Timer? _ticker;
  late Duration _remaining;
  bool _releasing = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.session.remainingTime;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _remaining = widget.session.remainingTime;
        });
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  void _triggerReturn() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.security_update_good_rounded, color: AppPalette.emeraldDark),
            const SizedBox(width: 8),
            Text('Complete Return', style: AppFonts.heading(size: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hand gear back to peer at ${widget.session.safeHubName}.',
              style: AppFonts.body(size: 13, color: AppPalette.textPrimary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Condition Hash Audit (${widget.session.inspectionPhotoPaths.length} photos):',
                    style: AppFonts.body(size: 11, weight: FontWeight.w700, color: AppPalette.textPrimary),
                  ),
                  Text(
                    widget.session.conditionHash,
                    style: AppFonts.monoBadge(size: 11, color: AppPalette.emeraldDark),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'UPI Escrow Hold: ₹${widget.session.depositLocked} -> Instant Refund to Borrower',
                    style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: AppFonts.body(size: 13, color: AppPalette.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.emeraldDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _releasing = true);
              final resp = await ApiService.releaseEscrow(widget.session.rentalId);
              if (!mounted) return;
              Navigator.pop(context);
              widget.onReturnCompleted();
              final refundTxn = resp?['upiRefundTxnId']?.toString();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppPalette.emeraldDark,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  content: Text(
                    refundTxn != null
                        ? 'Returned & synced! ₹${widget.session.depositLocked} released (Tx: $refundTxn).'
                        : 'Item returned! Security deposit ₹${widget.session.depositLocked} released.',
                    style: AppFonts.body(size: 13, color: Colors.white, weight: FontWeight.w600),
                  ),
                ),
              );
            },
            child: Text(
              'Confirm & Release Escrow',
              style: AppFonts.body(size: 13, color: Colors.white, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.background,
      appBar: AppBar(
        backgroundColor: AppPalette.surfaceWhite,
        elevation: 0,
        title: Text('Digital Custody Trail', style: AppFonts.heading(size: 18)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppPalette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppPalette.indigoNavy,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppPalette.primaryIndigo.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'ACTIVE BORROW',
                          style: AppFonts.monoBadge(size: 10, color: const Color(0xFF6EE7B7)),
                        ),
                      ),
                      Text(
                        'ID: ${widget.session.rentalId}',
                        style: AppFonts.monoBadge(size: 10, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _formatDuration(_remaining),
                    style: AppFonts.brandDisplay(size: 44, color: Colors.white, letterSpacing: 2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Time remaining before expected Safe Hub return',
                    style: AppFonts.body(size: 12, color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_rounded, color: Color(0xFF6EE7B7), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          widget.session.safeHubName,
                          style: AppFonts.body(size: 12, color: Colors.white, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppPalette.surfaceWhite,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Item in Custody', style: AppFonts.cardTitle(size: 16)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppPalette.indigoSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.camera_alt_rounded, color: AppPalette.primaryIndigo),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.session.itemTitle, style: AppFonts.cardTitle(size: 15)),
                            const SizedBox(height: 2),
                            Text(
                              'Lent by ${widget.session.lenderName}',
                              style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppPalette.emeraldSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '₹${widget.session.dailyRate}/day',
                          style: AppFonts.cardTitle(size: 13, color: AppPalette.emeraldDark),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppPalette.surfaceWhite,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cryptographic Custody Trail', style: AppFonts.cardTitle(size: 16)),
                  const SizedBox(height: 16),
                  _buildTrailStep(
                    icon: Icons.domain_verification_rounded,
                    title: 'Institutional Domain Verified',
                    subtitle: 'Borrower: ${widget.session.borrowerName} (${widget.session.borrowerRollNo})',
                    isDone: true,
                  ),
                  _buildTrailStep(
                    icon: Icons.pin_drop_rounded,
                    title: 'Safe Hub GPS Handover Check',
                    subtitle: '${widget.session.safeHubName} (Haversine ≤ 75m validated)',
                    isDone: true,
                  ),
                  _buildTrailStep(
                    icon: Icons.qr_code_2_rounded,
                    title: '60s Rotating Dynamic Token Handshake',
                    subtitle: 'HMAC-SHA256 multi-signature session established',
                    isDone: true,
                  ),
                  _buildTrailStep(
                    icon: Icons.camera_enhance_rounded,
                    title: 'Physical Condition Hash Lock',
                    subtitle: 'SHA-256: ${widget.session.conditionHash} (${widget.session.inspectionPhotoPaths.length} photos)',
                    isDone: true,
                  ),
                  _buildTrailStep(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'UPI Escrow Deposit Lock',
                    subtitle: 'Tx: ${widget.session.upiTransactionId} (₹${widget.session.depositLocked} held)',
                    isDone: true,
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.emeraldDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  elevation: 0,
                ),
                onPressed: _releasing ? null : _triggerReturn,
                child: _releasing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.assignment_turned_in_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Initiate Return at Safe Hub',
                            style: AppFonts.body(size: 14.5, weight: FontWeight.w700, color: Colors.white),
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

  Widget _buildTrailStep({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDone,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isDone ? AppPalette.emeraldSoft : AppPalette.background,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDone ? AppPalette.trustEmerald : AppPalette.borderLight,
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 16, color: isDone ? AppPalette.emeraldDark : AppPalette.textSecondary),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 34,
                color: isDone ? AppPalette.trustEmerald.withValues(alpha: 0.4) : AppPalette.borderLight,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.body(size: 13, weight: FontWeight.w700, color: AppPalette.textPrimary)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
