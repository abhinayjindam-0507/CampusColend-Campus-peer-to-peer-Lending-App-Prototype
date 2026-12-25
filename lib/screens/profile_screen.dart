import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../services/api_service.dart';
import '../services/security_service.dart';
import 'network_tree_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onUserUpdated;

  const ProfileScreen({super.key, this.onUserUpdated});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _openVerifyAccountDialog() {
    final user = ApiService.currentUser;
    final nameCtrl = TextEditingController(text: user.fullName);
    final emailCtrl = TextEditingController(text: user.email);
    final rollCtrl = TextEditingController(text: user.rollNumber);
    String dept = user.department;
    int year = user.year;
    String? error;
    bool busy = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppPalette.surfaceWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Verify MVSR Account', style: AppFonts.heading(size: 18)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'MVSR Email (@mvsr.edu.in)'),
                ),
                TextField(
                  controller: rollCtrl,
                  decoration: const InputDecoration(labelText: 'Roll No (2451-XX-XXX-XXX)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: const ['CSE', 'IT', 'ECE', 'EEE', 'MECH', 'CIVIL', 'CSD', 'CSM'].contains(dept)
                            ? dept
                            : 'ECE',
                        decoration: const InputDecoration(labelText: 'Dept'),
                        items: const ['CSE', 'IT', 'ECE', 'EEE', 'MECH', 'CIVIL', 'CSD', 'CSM']
                            .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => dept = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: year,
                        decoration: const InputDecoration(labelText: 'Year'),
                        items: const [1, 2, 3, 4]
                            .map((y) => DropdownMenuItem(value: y, child: Text('Year $y')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => year = v);
                        },
                      ),
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!, style: AppFonts.body(size: 12, color: AppPalette.coralUrgent)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.primaryIndigo,
                foregroundColor: Colors.white,
              ),
              onPressed: busy
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      final roll = rollCtrl.text.trim();
                      final name = nameCtrl.text.trim();

                      if (!SecurityService.verifyCampusDomain(email)) {
                        setDialogState(() => error = 'Must use an @mvsr.edu.in or @mvsrec.edu.in email.');
                        return;
                      }
                      if (!SecurityService.validateRollNumber(roll)) {
                        setDialogState(() => error = 'Invalid roll format. Expected 2451-XX-XXX-XXX.');
                        return;
                      }

                      setDialogState(() {
                        busy = true;
                        error = null;
                      });

                      final res = await ApiService.verifyStudent(
                        email: email,
                        rollNumber: roll,
                        fullName: name.isEmpty ? 'MVSR Student' : name,
                        department: dept,
                        year: year,
                      );

                      if (!ctx.mounted) return;
                      if (res['verified'] == true || res['offline'] == true) {
                        if (res['offline'] == true) {
                          await ApiService.saveUser(
                            AuthSession(
                              fullName: name.isEmpty ? 'MVSR Student' : name,
                              rollNumber: roll,
                              email: email.toLowerCase(),
                              department: dept,
                              year: year,
                              trustScore: 98,
                            ),
                          );
                        }
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (!mounted) return;
                        setState(() {});
                        widget.onUserUpdated?.call();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppPalette.emeraldDark,
                            content: Text(
                              res['offline'] == true
                                  ? 'Verified locally (backend offline).'
                                  : (res['message']?.toString() ?? 'Account verified!'),
                            ),
                          ),
                        );
                      } else {
                        setDialogState(() {
                          busy = false;
                          error = res['error']?.toString() ?? 'Verification failed.';
                        });
                      }
                    },
              child: Text(busy ? 'Verifying...' : 'Verify & Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _openServerConfigDialog() {
    final urlCtrl = TextEditingController(text: ApiService.baseUrl);
    String? statusText;
    bool checking = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppPalette.surfaceWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Backend Server URL', style: AppFonts.heading(size: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Point your Android phone to your Mac LAN IP (e.g. http://192.168.1.5:4000) or deployed HTTPS URL.',
                style: AppFonts.body(size: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'API Base URL',
                  hintText: 'http://192.168.1.5:4000',
                ),
              ),
              if (statusText != null) ...[
                const SizedBox(height: 10),
                Text(
                  statusText!,
                  style: AppFonts.monoBadge(
                    size: 10.5,
                    color: statusText!.startsWith('ONLINE') ? AppPalette.emeraldDark : AppPalette.coralUrgent,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.indigoNavy,
                foregroundColor: Colors.white,
              ),
              onPressed: checking
                  ? null
                  : () async {
                      setDialogState(() {
                        checking = true;
                        statusText = null;
                      });
                      await ApiService.setBaseUrl(urlCtrl.text);
                      final health = await ApiService.checkHealth();
                      if (!ctx.mounted) return;
                      setDialogState(() {
                        checking = false;
                        statusText = health != null
                            ? 'ONLINE • ${health['memberCount']}/${health['maxCapacity']} members'
                            : 'OFFLINE • Could not reach server';
                      });
                      setState(() {});
                      widget.onUserUpdated?.call();
                    },
              child: Text(checking ? 'Testing...' : 'Save & Test'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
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
                            user.initials,
                            style: AppFonts.brandDisplay(size: 28, color: AppPalette.primaryIndigo),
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
                  Text(user.fullName, style: AppFonts.brandDisplay(size: 22)),
                  const SizedBox(height: 4),
                  Text('ROLL NO: ${user.rollNumber}', style: AppFonts.monoBadge(size: 12, color: AppPalette.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    '${user.department} • Year ${user.year} • ${user.email}',
                    style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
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
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openVerifyAccountDialog,
                        icon: const Icon(Icons.switch_account_rounded, size: 16),
                        label: const Text('Switch / Verify ID'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openServerConfigDialog,
                        icon: Icon(
                          ApiService.isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                          size: 16,
                          color: ApiService.isOnline ? AppPalette.emeraldDark : AppPalette.coralUrgent,
                        ),
                        label: Text(ApiService.isOnline ? 'API Online' : 'Server Setup'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Enrolled Students List Quick Card
            InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NetworkTreeScreen()),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppPalette.indigoSoft,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppPalette.primaryIndigo.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.groups_rounded, color: AppPalette.primaryIndigo, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enrolled Students List',
                            style: AppFonts.cardTitle(size: 14.5, color: AppPalette.indigoNavy),
                          ),
                          Text(
                            'Browse verified MVSR students by department and year.',
                            style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppPalette.primaryIndigo),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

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
                          '${user.trustScore}% Verified',
                          style: AppFonts.body(size: 12, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildScoreRow('Timely Return Rate', '100% (${user.totalBorrows}/${user.totalBorrows})', 1.0),
                  const SizedBox(height: 12),
                  _buildScoreRow('Item Condition Audit', '99.4% Flawless', 0.99),
                  const SizedBox(height: 12),
                  _buildScoreRow('Campus Domain Authenticity', '100% (@mvsr.edu.in)', 1.0),
                  const SizedBox(height: 12),
                  _buildScoreRow('Safe Hub Handover Compliance', '98.5% Verified', 0.98),
                ],
              ),
            ),

            const SizedBox(height: 16),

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
          children: [
            Expanded(
              child: Text(
                label,
                style: AppFonts.body(size: 11.5, color: AppPalette.textPrimary, weight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                style: AppFonts.monoBadge(size: 10.5, color: AppPalette.emeraldDark),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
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
