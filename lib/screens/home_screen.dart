import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/campus_item.dart';
import '../models/item_request.dart';
import '../models/rental.dart';
import '../models/safe_hub.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/security_service.dart';
import 'active_rental_screen.dart';
import 'add_item_dialog.dart';
import 'handover_sheet.dart';
import 'offer_gear_dialog.dart';
import 'profile_screen.dart';
import 'raise_request_dialog.dart';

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
  bool _useLiveGps = true;
  bool _gpsLoading = false;
  double? _liveLat;
  double? _liveLng;
  double? _gpsAccuracy;
  String? _gpsStatusNote;
  GpsFetchStatus? _gpsErrorStatus;
  bool _apiConnected = false;
  bool _showRequestsTab = false; // Toggle between Available Gear & Campus Requests

  // Active borrow session (starts with default demo session)
  RentalSession? _activeSession = RentalSession(
    rentalId: 'RENT-MVSR-9821',
    itemId: 'CC-101',
    itemTitle: 'Sony Alpha DSLR Kit',
    borrowerName: 'Jindam Abhinay',
    borrowerRollNo: '2451-24-735-070',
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

  // Campus Unlisted Item Requests (e.g. iPhone 17 Pro Max)
  final List<ItemRequest> _requests = [
    ItemRequest(
      id: 'REQ-MVSR-901',
      title: 'iPhone 17 Pro Max',
      description: 'Need for 1 day for mobile iOS application testing & camera benchmark evaluation.',
      category: 'Smartphones',
      maxBudgetPerDay: 250,
      urgency: 'Urgent (Today)',
      requestedByName: 'Jindam Abhinay',
      requestedByRollNo: '2451-24-735-070',
      preferredSafeHub: 'Central Library Safe Hub',
      status: RequestStatus.open,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      offers: [],
    ),
    ItemRequest(
      id: 'REQ-MVSR-902',
      title: 'TI-Nspire CX II CAS Calculator',
      description: 'Required for advanced numerical methods lab evaluation.',
      category: 'Calculators',
      maxBudgetPerDay: 60,
      urgency: 'Within 2 Days',
      requestedByName: 'Pooja R. (ECE 3rd Yr)',
      requestedByRollNo: '2451-23-735-021',
      preferredSafeHub: 'IT Block Lobby Hub',
      status: RequestStatus.offerReceived,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      offers: [
        ItemOffer(
          id: 'OFFER-101',
          requestId: 'REQ-MVSR-902',
          offeredByName: 'Siddharth M. (CSE 3rd Yr)',
          offeredByRollNo: '2451-23-733-108',
          offeredByTrustScore: 99,
          pricePerDay: 50,
          itemNotes: 'I have TI-Nspire CX II with full battery and manual.',
          safeHub: 'IT Block Lobby Hub',
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        ),
      ],
    ),
  ];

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

    _syncWithBackend();
    _refreshLiveGps(silent: true);
  }

  Future<void> _syncWithBackend() async {
    final health = await ApiService.checkHealth();
    final remoteItems = await ApiService.fetchItems();
    final remoteRequests = await ApiService.fetchRequests();
    if (!mounted) return;
    setState(() {
      _apiConnected = health != null || remoteItems != null;
      if (remoteItems != null && remoteItems.isNotEmpty) {
        _items = remoteItems;
      }
      if (remoteRequests != null && remoteRequests.isNotEmpty) {
        _requests
          ..clear()
          ..addAll(remoteRequests);
      }
    });
  }

  Future<void> _refreshLiveGps({bool silent = false}) async {
    setState(() => _gpsLoading = true);
    final res = await LocationService.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _gpsLoading = false;
      _gpsStatusNote = res.message;
      if (res.hasCoordinates) {
        _useLiveGps = true;
        _liveLat = res.latitude;
        _liveLng = res.longitude;
        _gpsAccuracy = res.accuracyMeters;
        _gpsErrorStatus = null;
        // Auto-select closest hub for convenience
        final nearest = SecurityService.verifySafeHubProximity(
          userLat: res.latitude!,
          userLng: res.longitude!,
        );
        final idx = SafeHub.mvsrHubs.indexWhere((h) => h.id == nearest.safeHub.id);
        if (idx != -1) _selectedHubIndex = idx;
      } else {
        _gpsErrorStatus = res.status;
      }
    });
    if (!silent && !res.hasCoordinates) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppPalette.coralUrgent,
          content: Text(res.message),
          action: res.status == GpsFetchStatus.serviceDisabled
              ? SnackBarAction(
                  label: 'Settings',
                  textColor: Colors.white,
                  onPressed: () => LocationService.openLocationSettings(),
                )
              : null,
        ),
      );
    }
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
        onBroadcastSent: (gear) async {
          Navigator.pop(ctx);
          final sos = await ApiService.sendUrgentSos(
            itemRequirement: gear,
            latitude: _useLiveGps ? _liveLat : 17.30058,
            longitude: _useLiveGps ? _liveLng : 78.53205,
            radiusMeters: 500,
          );
          if (!mounted) return;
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
                      sos != null
                          ? '500m SOS sent! Matched ${sos.peersNotified} of ${sos.totalMembersScanned} verified MVSR peers${sos.usedLiveCoords ? " (live GPS)" : ""}.'
                          : '500m Urgent Broadcast queued for "$gear" (offline mode).',
                      style: AppFonts.body(size: 12.5, color: Colors.white, weight: FontWeight.w600),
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
        onItemAdded: (newItem) async {
          setState(() {
            _items.insert(0, newItem);
          });
          final saved = await ApiService.createItem(newItem);
          if (saved != null && mounted) {
            setState(() {
              final idx = _items.indexWhere((i) => i.id == newItem.id);
              if (idx != -1) _items[idx] = saved;
            });
          }
        },
      ),
    );
  }

  void _openRaiseRequestModal() {
    showDialog(
      context: context,
      builder: (_) => RaiseItemRequestDialog(
        onRequestCreated: (newRequest) async {
          setState(() {
            _requests.insert(0, newRequest);
            _showRequestsTab = true;
          });
          await ApiService.createRequest(newRequest);
        },
      ),
    );
  }

  void _openOfferGearModal(ItemRequest request) {
    showDialog(
      context: context,
      builder: (_) => OfferGearDialog(
        request: request,
        onOfferSubmitted: (newOffer) async {
          setState(() {
            final idx = _requests.indexWhere((r) => r.id == request.id);
            if (idx != -1) {
              final existing = _requests[idx];
              final updatedOffers = List<ItemOffer>.from(existing.offers)..add(newOffer);
              _requests[idx] = existing.copyWith(
                status: RequestStatus.offerReceived,
                offers: updatedOffers,
              );
            }
          });
          await ApiService.submitOffer(newOffer);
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
        initialUseLiveGps: _useLiveGps,
        initialLatitude: _useLiveGps ? _liveLat : null,
        initialLongitude: _useLiveGps ? _liveLng : null,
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
            child: RefreshIndicator(
              onRefresh: () async {
                await _syncWithBackend();
                await _refreshLiveGps(silent: true);
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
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
                                  _apiConnected
                                      ? 'MVSR LIVE • 99% VERIFIED'
                                      : 'MVSR CAMPUS • 99% VERIFIED',
                                  style: AppFonts.monoBadge(size: 10),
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
                                  MaterialPageRoute(
                                    builder: (_) => ProfileScreen(
                                      onUserUpdated: () {
                                        if (mounted) {
                                          setState(() {});
                                          _syncWithBackend();
                                        }
                                      },
                                    ),
                                  ),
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
                                    ApiService.currentUser.initials,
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

                // 2. Action Bar: Search Input, "+ Lend", and "+ Request"
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Column(
                      children: [
                        Row(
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
                                    hintText: 'Search calculators, cameras, iPhone...',
                                    hintStyle: AppFonts.body(size: 13),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _openAddItemModal,
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
                        const SizedBox(height: 10),

                        // Segmented Switcher: [ Available Gear Feed ] vs [ Campus Wishlist & Requests ]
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
                                  onTap: () => setState(() => _showRequestsTab = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: !_showRequestsTab
                                          ? AppPalette.surfaceWhite
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: !_showRequestsTab
                                          ? [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.04),
                                                blurRadius: 6,
                                              )
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '📦 Available Gear (${_items.length})',
                                        style: AppFonts.body(
                                          size: 12,
                                          weight: FontWeight.w700,
                                          color: !_showRequestsTab
                                              ? AppPalette.primaryIndigo
                                              : AppPalette.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _showRequestsTab = true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _showRequestsTab
                                          ? AppPalette.surfaceWhite
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: _showRequestsTab
                                          ? [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.04),
                                                blurRadius: 6,
                                              )
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '🙋‍♂️ Campus Requests (${_requests.length})',
                                            style: AppFonts.body(
                                              size: 12,
                                              weight: FontWeight.w700,
                                              color: _showRequestsTab
                                                  ? AppPalette.coralUrgent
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
                      ],
                    ),
                  ),
                ),

                // 3. Clean Category Pills (shown when on Available Gear)
                if (!_showRequestsTab)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 48,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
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
                              size: 12.5,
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

                // 4. Interactive Campus Safe Hub Radar + Live GPS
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
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: (_useLiveGps && _liveLat != null) || (!_useLiveGps && _simulateInsideSafeHub)
                                      ? AppPalette.trustEmerald
                                      : AppPalette.coralUrgent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _useLiveGps && _liveLat != null
                                      ? 'LIVE GPS • ±${(_gpsAccuracy ?? 0).toStringAsFixed(0)}m'
                                      : _gpsLoading
                                          ? 'LOCKING GPS...'
                                          : 'SAFE HUB RADAR',
                                  style: AppFonts.monoBadge(
                                    size: 10,
                                    color: (_useLiveGps && _liveLat != null) || (!_useLiveGps && _simulateInsideSafeHub)
                                        ? AppPalette.emeraldDark
                                        : AppPalette.coralUrgent,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Refresh Live GPS',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                onPressed: _gpsLoading ? null : () => _refreshLiveGps(),
                                icon: Icon(
                                  Icons.my_location_rounded,
                                  size: 16,
                                  color: _gpsLoading ? AppPalette.textMuted : AppPalette.primaryIndigo,
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Explicit Demo Mode Toggle
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    if (_useLiveGps) {
                                      _useLiveGps = false;
                                      _simulateInsideSafeHub = true;
                                    } else if (_simulateInsideSafeHub) {
                                      _simulateInsideSafeHub = false;
                                    } else {
                                      _useLiveGps = true;
                                      _refreshLiveGps();
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _useLiveGps
                                        ? AppPalette.indigoSoft
                                        : (_simulateInsideSafeHub ? AppPalette.emeraldSoft : AppPalette.coralSoft),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    _useLiveGps
                                        ? 'Live GPS'
                                        : (_simulateInsideSafeHub ? 'Demo: In Hub' : 'Demo: Outside'),
                                    style: AppFonts.body(
                                      size: 10,
                                      weight: FontWeight.w700,
                                      color: _useLiveGps
                                          ? AppPalette.primaryIndigo
                                          : (_simulateInsideSafeHub ? AppPalette.emeraldDark : AppPalette.coralUrgent),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeHub.name,
                                style: AppFonts.cardTitle(size: 14),
                              ),
                              Text(
                                _useLiveGps && _liveLat != null && _liveLng != null
                                    ? '${activeHub.building} • ${SecurityService.calculateHaversineDistance(lat1: _liveLat!, lon1: _liveLng!, lat2: activeHub.latitude, lon2: activeHub.longitude).toStringAsFixed(0)}m away'
                                    : (_useLiveGps && _gpsErrorStatus != null
                                        ? (_gpsStatusNote ?? 'Tap GPS icon to enable location')
                                        : '${activeHub.building} • ${activeHub.verifiedStaff}'),
                                style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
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
                                        color: isSelected ? AppPalette.primaryIndigo : AppPalette.background,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected ? AppPalette.primaryIndigo : AppPalette.borderLight,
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

                // 5. Main Feed: Either Available Items or Unlisted Item Requests
                if (_showRequestsTab)
                  _buildRequestsFeedSliver()
                else
                  _buildAvailableItemsSliver(filtered),
              ],
            ),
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
                        color: AppPalette.indigoNavy.withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Active Custody • ',
                                  style: AppFonts.body(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: AppPalette.trustEmerald,
                                  ),
                                ),
                                Text(
                                  _activeSession!.itemTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.body(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Return Time Remaining: ${_activeSession!.formattedRemaining}',
                              style: AppFonts.monoBadge(
                                size: 11.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 16,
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

  /// Available Items Sliver Feed
  Widget _buildAvailableItemsSliver(List<CampusItem> filtered) {
    return SliverPadding(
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
    );
  }

  /// Unlisted Item Requests Sliver Feed (Wishlist & Wants)
  Widget _buildRequestsFeedSliver() {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Post Request Callout Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppPalette.coralSoft,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppPalette.coralUrgent.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppPalette.coralUrgent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.find_in_page_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Can’t find gear listed?',
                        style: AppFonts.cardTitle(size: 14, color: AppPalette.textPrimary),
                      ),
                      Text(
                        'Raise a request for iPhone 17 Pro Max, specialized calculators, or sensors!',
                        style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppPalette.coralUrgent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  onPressed: _openRaiseRequestModal,
                  child: Text(
                    '+ Request',
                    style: AppFonts.body(size: 12, weight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Requests List
          ..._requests.map((req) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildRequestCard(req),
              )),
        ]),
      ),
    );
  }

  /// Request Card Widget with "Offer Gear" Action
  Widget _buildRequestCard(ItemRequest req) {
    final hasOffers = req.offers.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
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
          // Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppPalette.coralSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Icon(
                    Icons.phone_iphone_rounded,
                    color: AppPalette.coralUrgent,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            req.title,
                            style: AppFonts.cardTitle(size: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppPalette.coralSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            req.urgency,
                            style: AppFonts.body(
                              size: 10,
                              weight: FontWeight.w700,
                              color: AppPalette.coralUrgent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Requested by ${req.requestedByName} (${req.requestedByRollNo})',
                      style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          Text(
            req.description,
            style: AppFonts.body(size: 12, color: AppPalette.textPrimary),
          ),
          const SizedBox(height: 12),

          // Details Row: Budget + Safe Hub
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.emeraldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Max Budget: ₹${req.maxBudgetPerDay}/day',
                  style: AppFonts.monoBadge(size: 11, color: AppPalette.emeraldDark),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '📍 ${req.preferredSafeHub}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
                ),
              ),
            ],
          ),

          // Offers Received List Preview (if any)
          if (hasOffers) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.handshake_rounded, size: 14, color: AppPalette.primaryIndigo),
                      const SizedBox(width: 6),
                      Text(
                        'Offers Received (${req.offers.length}):',
                        style: AppFonts.body(size: 11, weight: FontWeight.w700, color: AppPalette.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...req.offers.map((offer) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${offer.offeredByName} (₹${offer.pricePerDay}/day)',
                                style: AppFonts.body(size: 11, color: AppPalette.textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () {
                                // Initiate handover directly for offered item
                                final dummyItem = CampusItem(
                                  id: 'REQ-OFFER-${offer.id}',
                                  title: req.title,
                                  description: offer.itemNotes,
                                  ownerName: offer.offeredByName,
                                  ownerRollNo: offer.offeredByRollNo,
                                  ownerDepartment: 'Campus Peer',
                                  category: req.category,
                                  pricePerDay: offer.pricePerDay,
                                  depositAmount: 100,
                                  distance: '120m away',
                                  distanceMeters: 120,
                                  trustScore: offer.offeredByTrustScore,
                                  safeHub: offer.safeHub,
                                  icon: Icons.phone_iphone_rounded,
                                  serialNumber: 'IP17PM-MVSR-99',
                                );
                                _openHandoverModal(dummyItem);
                              },
                              child: Text(
                                'Accept & Handshake ›',
                                style: AppFonts.body(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: AppPalette.primaryIndigo,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Primary Offer Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.primaryIndigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: () => _openOfferGearModal(req),
              icon: const Icon(Icons.handshake_rounded, size: 16),
              label: Text(
                'I Have This Item — Offer My Gear',
                style: AppFonts.body(size: 12.5, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Clean Horizontal Product Card
  Widget _buildHorizontalProductCard(BuildContext context, CampusItem item) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppPalette.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openItemDetail(item),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Icon Box
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppPalette.indigoSoft,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Center(
                    child: Icon(
                      item.icon,
                      size: 32,
                      color: AppPalette.primaryIndigo,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            item.category,
                            style: AppFonts.body(
                              size: 11,
                              color: AppPalette.textMuted,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.emeraldSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  '${item.trustScore}% Verified',
                                  style: AppFonts.monoBadge(
                                    size: 10,
                                    color: AppPalette.emeraldDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.title,
                        style: AppFonts.cardTitle(size: 16),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.ownerName,
                        style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
                      ),
                      const SizedBox(height: 8),

                      // Price and Distance Pill Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: item.zeroDeposit
                                  ? AppPalette.emeraldSoft
                                  : AppPalette.indigoSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.zeroDeposit
                                  ? '₹${item.pricePerDay}/day • Zero Deposit'
                                  : '₹${item.pricePerDay}/day',
                              style: AppFonts.body(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: item.zeroDeposit
                                    ? AppPalette.emeraldDark
                                    : AppPalette.primaryIndigo,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.near_me_rounded,
                                size: 12,
                                color: AppPalette.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.distance,
                                style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                              ),
                            ],
                          ),
                        ],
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

/// Product Detail Sheet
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
          const SizedBox(height: 20),

          // Top Header Row
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppPalette.indigoSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(item.icon, size: 28, color: AppPalette.primaryIndigo),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: AppFonts.heading(size: 18)),
                    const SizedBox(height: 2),
                    Text(
                      'Lender: ${item.ownerName} (${item.ownerDepartment})',
                      style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Description
          Text('Description & Accessories:', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
          const SizedBox(height: 4),
          Text(item.description, style: AppFonts.body(size: 13, color: AppPalette.textSecondary)),
          const SizedBox(height: 16),

          // Safe Hub Verification Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppPalette.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppPalette.borderLight),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.pin_drop_rounded, size: 18, color: AppPalette.primaryIndigo),
                    const SizedBox(width: 8),
                    Text('Handover Location: ', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
                    Expanded(
                      child: Text(item.safeHub, style: AppFonts.body(size: 12, color: AppPalette.primaryIndigo, weight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.shield_outlined, size: 18, color: AppPalette.emeraldDark),
                    const SizedBox(width: 8),
                    Text('Institutional Trust Score: ', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
                    Text('${item.trustScore}% Verified Student', style: AppFonts.monoBadge(size: 11, color: AppPalette.emeraldDark)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // CTA Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.primaryIndigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                elevation: 0,
              ),
              onPressed: onBorrowPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text('Initiate Safe Hub Handshake', style: AppFonts.body(size: 14, weight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 1-Tap Urgent SOS Broadcast Sheet
class _UrgentSOSBroadcastSheet extends StatefulWidget {
  final Function(String) onBroadcastSent;

  const _UrgentSOSBroadcastSheet({required this.onBroadcastSent});

  @override
  State<_UrgentSOSBroadcastSheet> createState() => _UrgentSOSBroadcastSheetState();
}

class _UrgentSOSBroadcastSheetState extends State<_UrgentSOSBroadcastSheet> {
  final _controller = TextEditingController(text: 'Casio ClassWiz FX-991EX for Exam');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppPalette.coralSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bolt_rounded, color: AppPalette.coralUrgent, size: 22),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('500m "Need It Now" SOS Broadcast', style: AppFonts.heading(size: 18)),
                  Text('Dispatches urgent ping to verified peers within 500m radius', style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _controller,
            style: AppFonts.body(size: 14, color: AppPalette.textPrimary),
            decoration: InputDecoration(
              hintText: 'What item do you urgently need right now?',
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              filled: true,
              fillColor: AppPalette.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppPalette.borderLight),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPalette.coralUrgent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                elevation: 0,
              ),
              onPressed: () {
                if (_controller.text.trim().isNotEmpty) {
                  widget.onBroadcastSent(_controller.text.trim());
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.sensors_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text('Dispatch 500m Urgent Broadcast Ping', style: AppFonts.body(size: 14, weight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
