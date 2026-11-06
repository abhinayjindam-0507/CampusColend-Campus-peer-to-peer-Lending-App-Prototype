import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/campus_item.dart';
import '../models/rental.dart';
import '../models/safe_hub.dart';
import 'active_rental_screen.dart';
import 'add_item_dialog.dart';
import 'handover_sheet.dart';
import 'profile_screen.dart';

class CleanHomeScreen extends StatefulWidget {
  const CleanHomeScreen({super.key});

  @override
  State<CleanHomeScreen> createState() => _CleanHomeScreenState();
}

class _CleanHomeScreenState extends State<CleanHomeScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  int _selectedHubIndex = 0;
  bool _simulateInsideSafeHub = true;

  // Active borrow session (starts with default demo session matching the approved UI)
  RentalSession? _activeSession = RentalSession(
    rentalId: 'RENT-MVSR-9821',
    itemId: 'CC-101',
    itemTitle: 'Sony Alpha DSLR Kit',
    borrowerName: 'M. Anishka',
    borrowerRollNo: '2451-24-737-110',
    lenderName: 'Rohan K. (CSE 3rd Yr)',
    lenderRollNo: '2451-23-733-042',
    status: RentalStatus.activeCustody,
    startTime: DateTime.now().subtract(const Duration(minutes: 48)),
    totalDuration: const Duration(hours: 5),
    dailyRate: 150,
    depositLocked: 200,
    conditionHash: 'A8B2C4E9F10398D2',
    safeHubName: 'Central Library Safe Hub',
    upiTransactionId: 'UPI-MVSR-998231',
  );

  Timer? _activePillTimer;

  final List<String> _categories = [
    'All',
    'Calculators',
    'Cameras',
    'Lab Kits',
    'Zero Deposit',
    'Adapters & Cables',
  ];

  late List<CampusItem> _items;

  @override
  void initState() {
    super.initState();
    _items = [
      const CampusItem(
        id: 'CC-101',
        title: 'Sony Alpha DSLR Kit',
        description:
            'Includes 18-55mm lens, 64GB Extreme SD card, and battery charger. Ideal for college tech fest & media club.',
        ownerName: 'Rohan K. (CSE 3rd Yr)',
        ownerRollNo: '2451-23-733-042',
        ownerDepartment: 'Computer Science',
        category: 'Cameras',
        pricePerDay: 150,
        depositAmount: 200,
        distance: '120m away',
        distanceMeters: 120.0,
        trustScore: 99,
        safeHub: 'Central Library Safe Hub',
        icon: Icons.camera_alt_rounded,
        serialNumber: 'SNY-A6400-8812',
      ),
      const CampusItem(
        id: 'CC-102',
        title: 'Casio Scientific Calc',
        description:
            'Casio fx-991EX ClassWiz with 552 functions. Permitted for semester exams and lab evaluations.',
        ownerName: 'Ananya S. (IT 2nd Yr)',
        ownerRollNo: '2451-24-737-018',
        ownerDepartment: 'Information Technology',
        category: 'Calculators',
        pricePerDay: 40,
        depositAmount: 0,
        distance: '120m away',
        distanceMeters: 120.0,
        trustScore: 99,
        safeHub: 'IT Block Lobby Hub',
        icon: Icons.calculate_rounded,
        zeroDeposit: true,
        serialNumber: 'CAS-FX991-0941',
      ),
      const CampusItem(
        id: 'CC-103',
        title: 'Raspberry Pi 5 IoT Kit',
        description:
            '8GB RAM model with camera module v3, breadboard, jumpers, and 64GB pre-flashed Raspbian OS.',
        ownerName: 'Karthik V. (ECE 4th Yr)',
        ownerRollNo: '2451-22-735-089',
        ownerDepartment: 'ECE Department',
        category: 'Lab Kits',
        pricePerDay: 120,
        depositAmount: 150,
        distance: '190m away',
        distanceMeters: 190.0,
        trustScore: 98,
        safeHub: 'Innovation Lab Desk',
        icon: Icons.developer_board_rounded,
        serialNumber: 'RPI5-8GB-9024',
      ),
      const CampusItem(
        id: 'CC-104',
        title: 'Apple USB-C 70W Adapter',
        description:
            'Original Apple 70W fast charging power adapter with braided 2m USB-C cable for laptops & tablets.',
        ownerName: 'Sneha M. (IT 3rd Yr)',
        ownerRollNo: '2451-23-737-055',
        ownerDepartment: 'Information Technology',
        category: 'Zero Deposit',
        pricePerDay: 30,
        depositAmount: 0,
        distance: '60m away',
        distanceMeters: 60.0,
        trustScore: 99,
        safeHub: 'Student Center Hub',
        icon: Icons.electrical_services_rounded,
        zeroDeposit: true,
        serialNumber: 'APL-70W-6621',
      ),
      const CampusItem(
        id: 'CC-105',
        title: 'Arduino Sensor Mega Kit',
        description:
            'Complete 37 sensor modules including ultrasonic, DHT22, gyro, OLED display, and relay boards.',
        ownerName: 'Vikram P. (EEE 3rd Yr)',
        ownerRollNo: '2451-23-734-031',
        ownerDepartment: 'Electrical Engineering',
        category: 'Lab Kits',
        pricePerDay: 80,
        depositAmount: 50,
        distance: '140m away',
        distanceMeters: 140.0,
        trustScore: 97,
        safeHub: 'Central Library Safe Hub',
        icon: Icons.memory_rounded,
        serialNumber: 'ARD-MEGA-4412',
      ),
    ];

    _activePillTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeSession != null) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _activePillTimer?.cancel();
    super.dispose();
  }

  void _triggerUrgentSOS() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _UrgentSOSBroadcastSheet(
        onBroadcastSent: (gear) {
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppPalette.coralUrgent,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              content: Row(
                children: [
                  const Icon(Icons.bolt_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '500m Urgent Broadcast active for "$gear"! Scanning 47 MVSR peers.',
                      style: AppFonts.body(size: 13, color: Colors.white, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAddItemModal() {
    showDialog(
      context: context,
      builder: (_) => AddItemDialog(
        onItemAdded: (newItem) {
          setState(() {
            _items.insert(0, newItem);
          });
        },
      ),
    );
  }

  void _openHandoverModal(CampusItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) => SecureHandoverSheet(
        item: item,
        initialSimulateInsideSafeHub: _simulateInsideSafeHub,
        onHandoverCompleted: (session) {
          setState(() {
            _activeSession = session;
          });
        },
      ),
    );
  }

  void _openItemDetail(CampusItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => _ItemDetailSheet(
        item: item,
        onBorrowPressed: () {
          Navigator.pop(ctx);
          _openHandoverModal(item);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((item) {
      final matchesCategory = _selectedCategory == 'All' ||
          (_selectedCategory == 'Zero Deposit' && item.zeroDeposit) ||
          item.category == _selectedCategory;
      final matchesSearch = item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.category.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    final activeHub = SafeHub.mvsrHubs[_selectedHubIndex];

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. Clean Top Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: AppPalette.emeraldDark,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'MVSR CAMPUS • 99% VERIFIED',
                                  style: AppFonts.monoBadge(size: 10.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'CampusColend',
                              style: AppFonts.brandDisplay(size: 26),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            // 1-Tap Urgent SOS Request Pill
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: AppPalette.coralUrgent.withValues(alpha: 0.1),
                                foregroundColor: AppPalette.coralUrgent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _triggerUrgentSOS,
                              icon: const Icon(Icons.bolt_rounded, size: 17),
                              label: Text(
                                'Need It Now',
                                style: AppFonts.body(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: AppPalette.coralUrgent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Profile Avatar
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                                );
                              },
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppPalette.indigoSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppPalette.primaryIndigo, width: 1.5),
                                ),
                                child: Center(
                                  child: Text(
                                    'MA',
                                    style: AppFonts.brandDisplay(
                                      size: 13,
                                      color: AppPalette.primaryIndigo,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Action Bar: Search Input & "+ Lend Gear"
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppPalette.surfaceWhite,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppPalette.borderLight),
                            ),
                            child: TextField(
                              onChanged: (val) => setState(() => _searchQuery = val),
                              style: AppFonts.body(
                                size: 14,
                                color: AppPalette.textPrimary,
                              ),
                              decoration: InputDecoration(
                                icon: const Icon(
                                  Icons.search_rounded,
                                  color: AppPalette.textSecondary,
                                ),
                                hintText: 'Search calculators, cameras, kits...',
                                hintStyle: AppFonts.body(size: 13),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: _openAddItemModal,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppPalette.indigoNavy,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.add_rounded, size: 18, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  'Lend',
                                  style: AppFonts.body(size: 13, weight: FontWeight.w700, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 3. Clean Category Pills
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 50,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 6,
                      ),
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        final isSelected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          showCheckmark: false,
                          selectedColor: AppPalette.primaryIndigo,
                          backgroundColor: AppPalette.surfaceWhite,
                          labelStyle: AppFonts.body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: isSelected ? Colors.white : AppPalette.textPrimary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected ? AppPalette.primaryIndigo : AppPalette.borderLight,
                            ),
                          ),
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        );
                      },
                    ),
                  ),
                ),

                // 4. Interactive Campus Safe Hub Radar Banner
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppPalette.surfaceWhite,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppPalette.borderLight),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _simulateInsideSafeHub
                                          ? AppPalette.trustEmerald
                                          : AppPalette.coralUrgent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'CAMPUS SAFE HUB RADAR',
                                    style: AppFonts.monoBadge(
                                      size: 10.5,
                                      color: _simulateInsideSafeHub
                                          ? AppPalette.emeraldDark
                                          : AppPalette.coralUrgent,
                                    ),
                                  ),
                                ],
                              ),
                              // Live Geofence Simulator Toggle
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _simulateInsideSafeHub = !_simulateInsideSafeHub;
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      duration: const Duration(milliseconds: 1400),
                                      backgroundColor: _simulateInsideSafeHub
                                          ? AppPalette.emeraldDark
                                          : AppPalette.coralUrgent,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      content: Text(
                                        _simulateInsideSafeHub
                                            ? 'GPS Simulation: Inside Safe Hub (18m ≤ 75m threshold)'
                                            : 'GPS Simulation: Outside Safe Hub (114m > 75m threshold)',
                                        style: AppFonts.body(size: 12, color: Colors.white),
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _simulateInsideSafeHub
                                        ? AppPalette.emeraldSoft
                                        : AppPalette.coralSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _simulateInsideSafeHub
                                            ? Icons.gps_fixed_rounded
                                            : Icons.gps_not_fixed_rounded,
                                        size: 12,
                                        color: _simulateInsideSafeHub
                                            ? AppPalette.emeraldDark
                                            : AppPalette.coralUrgent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _simulateInsideSafeHub ? 'Geofence: Inside' : 'Geofence: Outside',
                                        style: AppFonts.body(
                                          size: 10.5,
                                          weight: FontWeight.w700,
                                          color: _simulateInsideSafeHub
                                              ? AppPalette.emeraldDark
                                              : AppPalette.coralUrgent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activeHub.name,
                            style: AppFonts.cardTitle(size: 14),
                          ),
                          Text(
                            '${activeHub.building} • ${activeHub.verifiedStaff}',
                            style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                          ),
                          const SizedBox(height: 10),
                          // Safe Hub Switcher Pills
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(SafeHub.mvsrHubs.length, (i) {
                                final hub = SafeHub.mvsrHubs[i];
                                final isSelected = i == _selectedHubIndex;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: InkWell(
                                    onTap: () => setState(() => _selectedHubIndex = i),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppPalette.primaryIndigo
                                            : AppPalette.background,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppPalette.primaryIndigo
                                              : AppPalette.borderLight,
                                        ),
                                      ),
                                      child: Text(
                                        hub.name.replaceAll(' Safe Hub', '').replaceAll(' Hub', ''),
                                        style: AppFonts.body(
                                          size: 11,
                                          weight: FontWeight.w600,
                                          color: isSelected ? Colors.white : AppPalette.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 5. Clean Horizontal Cards
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                  sliver: filtered.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 48,
                                    color: AppPalette.textSecondary,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No campus equipment matches this filter',
                                    style: AppFonts.body(size: 14, color: AppPalette.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _buildHorizontalProductCard(
                                context,
                                filtered[index],
                              ),
                            ),
                            childCount: filtered.length,
                          ),
                        ),
                ),
              ],
            ),
          ),

          // 6. Floating Bottom Active Borrow Pill
          if (_activeSession != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActiveRentalScreen(
                        session: _activeSession!,
                        onReturnCompleted: () {
                          setState(() {
                            _activeSession = null;
                          });
                        },
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppPalette.indigoNavy,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppPalette.primaryIndigo.withValues(alpha: 0.3),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Active Borrow • ',
                        style: AppFonts.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _activeSession!.formattedRemaining,
                        style: AppFonts.monoBadge(
                          size: 13,
                          color: const Color(0xFF6EE7B7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHorizontalProductCard(BuildContext context, CampusItem item) {
    return GestureDetector(
      onTap: () => _openItemDetail(item),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppPalette.surfaceWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppPalette.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.category,
                  style: AppFonts.body(size: 12),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppPalette.trustEmerald,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${item.trustScore}% Verified',
                    style: AppFonts.body(
                      size: 11,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: AppPalette.indigoSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    item.icon,
                    size: 42,
                    color: AppPalette.primaryIndigo,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: AppFonts.cardTitle(size: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.ownerName,
                        style: AppFonts.body(size: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppPalette.emeraldSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    item.zeroDeposit ? '₹${item.pricePerDay}/day • Zero Deposit' : '₹${item.pricePerDay}/day',
                    style: AppFonts.cardTitle(
                      size: 14,
                      color: AppPalette.emeraldDark,
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.near_me_rounded,
                      size: 14,
                      color: AppPalette.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.distance,
                      style: AppFonts.body(size: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Item Detail Modal Sheet
class _ItemDetailSheet extends StatelessWidget {
  final CampusItem item;
  final VoidCallback onBorrowPressed;

  const _ItemDetailSheet({
    required this.item,
    required this.onBorrowPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.borderLight,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppPalette.indigoSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(item.icon, size: 32, color: AppPalette.primaryIndigo),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: AppFonts.cardTitle(size: 19)),
                    const SizedBox(height: 4),
                    Text('${item.ownerName} • ${item.ownerDepartment}', style: AppFonts.body(size: 12.5)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(item.description, style: AppFonts.body(size: 13, color: AppPalette.textPrimary, height: 1.4)),
          const SizedBox(height: 16),

          // Specs Grid
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppPalette.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppPalette.borderLight),
            ),
            child: Column(
              children: [
                _specItem('Rental Price', '₹${item.pricePerDay} / calendar day'),
                const Divider(height: 16, color: AppPalette.borderLight),
                _specItem('Deposit Model', item.zeroDeposit ? 'Zero Deposit (Peer Trust)' : '₹${item.depositAmount} UPI Lock'),
                const Divider(height: 16, color: AppPalette.borderLight),
                _specItem('Safe Hub Location', item.safeHub),
                const Divider(height: 16, color: AppPalette.borderLight),
                _specItem('Serial / Audit Tag', item.serialNumber),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Primary CTA
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.indigoNavy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                elevation: 0,
              ),
              onPressed: onBorrowPressed,
              child: Text(
                'Initiate 60s QR Handshake',
                style: AppFonts.body(size: 14.5, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _specItem(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppFonts.body(size: 12.5, color: AppPalette.textSecondary)),
        Text(value, style: AppFonts.body(size: 12.5, weight: FontWeight.w700, color: AppPalette.textPrimary)),
      ],
    );
  }
}

/// 1-Tap 500m Urgent Broadcast Sheet with Animated Sonar Radar
class _UrgentSOSBroadcastSheet extends StatefulWidget {
  final Function(String) onBroadcastSent;

  const _UrgentSOSBroadcastSheet({required this.onBroadcastSent});

  @override
  State<_UrgentSOSBroadcastSheet> createState() => _UrgentSOSBroadcastSheetState();
}

class _UrgentSOSBroadcastSheetState extends State<_UrgentSOSBroadcastSheet>
    with SingleTickerProviderStateMixin {
  final _urgentController = TextEditingController(text: 'Casio Scientific Calculator (Exam in 20m)');
  late final AnimationController _sonarController;

  @override
  void initState() {
    super.initState();
    _sonarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _sonarController.dispose();
    _urgentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppPalette.borderLight,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: AppPalette.coralUrgent, size: 26),
              const SizedBox(width: 8),
              Text('500m "Need It Now" SOS', style: AppFonts.heading(size: 20)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Hyper-local urgent peer broadcast across Central Library, IT Block, and Student Hub.',
            style: AppFonts.body(size: 12.5, color: AppPalette.textSecondary),
          ),
          const SizedBox(height: 16),

          // Sonar Animation Widget
          Center(
            child: SizedBox(
              width: 90,
              height: 90,
              child: AnimatedBuilder(
                animation: _sonarController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _SonarPainter(_sonarController.value),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),
          TextField(
            controller: _urgentController,
            decoration: InputDecoration(
              labelText: 'What urgent gear do you need?',
              filled: true,
              fillColor: AppPalette.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.coralUrgent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
              onPressed: () => widget.onBroadcastSent(_urgentController.text.trim()),
              icon: const Icon(Icons.radar_rounded, size: 20),
              label: Text(
                'Broadcast Urgent Ping (500m)',
                style: AppFonts.body(size: 14.5, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SonarPainter extends CustomPainter {
  final double progress;
  _SonarPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final p = (progress + (i / 3.0)) % 1.0;
      final radius = p * maxRadius;
      final opacity = (1.0 - p).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = AppPalette.coralUrgent.withValues(alpha: opacity * 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(center, radius, paint);
    }

    final centerDot = Paint()
      ..color = AppPalette.coralUrgent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 8, centerDot);
  }

  @override
  bool shouldRepaint(covariant _SonarPainter oldDelegate) => true;
}
