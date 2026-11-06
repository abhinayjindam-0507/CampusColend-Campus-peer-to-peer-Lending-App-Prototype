import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.background,
      appBar: AppBar(
        backgroundColor: AppPalette.surfaceWhite,
        elevation: 0,
        title: Text('Student Micro-Trust Profile', style: AppFonts.heading(size: 18)),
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
            // Student Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppPalette.surfaceWhite,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppPalette.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppPalette.indigoSoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppPalette.primaryIndigo, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            'MA',
                            style: AppFonts.brandDisplay(
                              size: 28,
                              color: AppPalette.primaryIndigo,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppPalette.emeraldDark,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.verified_rounded, size: 16, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('M. Anishka', style: AppFonts.brandDisplay(size: 22)),
                  const SizedBox(height: 4),
                  Text('ROLL NO: 2451-24-737-110', style: AppFonts.monoBadge(size: 12, color: AppPalette.textSecondary)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppPalette.emeraldSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppPalette.trustEmerald.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.school_rounded, size: 14, color: AppPalette.emeraldDark),
                        const SizedBox(width: 6),
                        Text(
                          'MVSR Campus Network Verified',
                          style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.emeraldDark),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Algorithmic TrustScore Breakdown
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppPalette.surfaceWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Algorithmic TrustScore', style: AppFonts.cardTitle(size: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppPalette.trustEmerald,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '99% Verified',
                          style: AppFonts.body(size: 12, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildScoreRow('Timely Return Rate', '100% (28/28 returns)', 1.0),
                  const SizedBox(height: 12),
                  _buildScoreRow('Item Condition Audit Match', '99.4% flawless', 0.99),
                  const SizedBox(height: 12),
                  _buildScoreRow('Campus Domain Authenticity', '100% verified (@mvsr.edu.in)', 1.0),
                  const SizedBox(height: 12),
                  _buildScoreRow('Safe Hub Handover Compliance', '98.5% compliance', 0.98),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Peer Reviews / Endorsements
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppPalette.surfaceWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Campus Endorsements', style: AppFonts.cardTitle(size: 16)),
                  const SizedBox(height: 14),
                  _buildReviewCard(
                    peer: 'Rohan K. (CSE 3rd Yr)',
                    comment: 'Returned Sony DSLR right on time at Central Library Safe Hub. Perfectly maintained!',
                    rating: 5,
                  ),
                  const SizedBox(height: 10),
                  _buildReviewCard(
                    peer: 'Sneha M. (IT 3rd Yr)',
                    comment: 'Super fast handshake using the 60s dynamic QR code. Highly trusted peer.',
                    rating: 5,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreRow(String label, String value, double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppFonts.body(size: 12, color: AppPalette.textPrimary, weight: FontWeight.w600)),
            Text(value, style: AppFonts.monoBadge(size: 11, color: AppPalette.emeraldDark)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: AppPalette.borderLight,
            valueColor: const AlwaysStoppedAnimation(AppPalette.trustEmerald),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewCard({
    required String peer,
    required String comment,
    required int rating,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(peer, style: AppFonts.body(size: 12.5, weight: FontWeight.w700, color: AppPalette.textPrimary)),
              Row(
                children: List.generate(
                  rating,
                  (_) => const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(comment, style: AppFonts.body(size: 12, color: AppPalette.textSecondary)),
        ],
      ),
    );
  }
}
