import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/campus_item.dart';
import '../models/safe_hub.dart';
import '../services/api_service.dart';

class AddItemDialog extends StatefulWidget {
  final Function(CampusItem) onItemAdded;

  const AddItemDialog({super.key, required this.onItemAdded});

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _depositController = TextEditingController();
  String _selectedCategory = 'Calculators';
  String _selectedSafeHub = SafeHub.mvsrHubs.first.name;
  bool _zeroDeposit = false;

  final List<String> _categories = [
    'Calculators',
    'Cameras',
    'Lab Kits',
    'Adapters & Cables',
    'Books & Notes',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _depositController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_titleController.text.trim().isEmpty) return;

    final price = int.tryParse(_priceController.text.trim()) ?? 50;
    final deposit = _zeroDeposit ? 0 : (int.tryParse(_depositController.text.trim()) ?? 100);

    IconData icon = Icons.devices_other_rounded;
    if (_selectedCategory == 'Calculators') icon = Icons.calculate_rounded;
    if (_selectedCategory == 'Cameras') icon = Icons.camera_alt_rounded;
    if (_selectedCategory == 'Lab Kits') icon = Icons.developer_board_rounded;
    if (_selectedCategory.contains('Adapter')) icon = Icons.electrical_services_rounded;

    final newItem = CampusItem(
      id: 'CC-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      title: _titleController.text.trim(),
      description: 'Lent by verified student on MVSR Campus Network.',
      ownerName: '${ApiService.currentUser.fullName} (${ApiService.currentUser.department} Yr ${ApiService.currentUser.year})',
      ownerRollNo: ApiService.currentUser.rollNumber,
      ownerDepartment: '${ApiService.currentUser.department} Department',
      category: _selectedCategory,
      pricePerDay: price,
      depositAmount: deposit,
      distance: 'Within 50m',
      distanceMeters: 45.0,
      trustScore: 99,
      safeHub: _selectedSafeHub,
      icon: icon,
      zeroDeposit: _zeroDeposit,
      serialNumber: 'MVSR-NEW-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
    );

    widget.onItemAdded(newItem);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppPalette.emeraldDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text('Equipment listed on MVSR CampusColend! Available for peer requests.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.surfaceWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('List Academic Gear', style: AppFonts.heading(size: 20)),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              'Lend to verified MVSR students via Safe Hubs',
              style: AppFonts.body(size: 12, color: AppPalette.textSecondary),
            ),
            const SizedBox(height: 18),

            // Item Title
            Text('Item Title', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'e.g. Casio fx-991CW Calculator',
                hintStyle: AppFonts.body(size: 13),
                filled: true,
                fillColor: AppPalette.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppPalette.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppPalette.borderLight),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),

            // Category Dropdown
            Text('Category', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedCategory,
                  isExpanded: true,
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: AppFonts.body(size: 13, color: AppPalette.textPrimary)))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategory = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Daily Rate & Zero Deposit
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Daily Rate (₹)', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'e.g. 50',
                          hintStyle: AppFonts.body(size: 13),
                          filled: true,
                          fillColor: AppPalette.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: AppPalette.borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: AppPalette.borderLight),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Deposit Lock (₹)', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _depositController,
                        enabled: !_zeroDeposit,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: _zeroDeposit ? '₹0' : 'e.g. 100',
                          hintStyle: AppFonts.body(size: 13),
                          filled: true,
                          fillColor: AppPalette.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: AppPalette.borderLight),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: AppPalette.borderLight),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Zero Deposit Checkbox
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _zeroDeposit,
              activeColor: AppPalette.trustEmerald,
              title: Text('Enable Zero Deposit (Micro-Trust peer lending)', style: AppFonts.body(size: 12, color: AppPalette.textPrimary)),
              onChanged: (val) => setState(() => _zeroDeposit = val ?? false),
            ),

            // Safe Hub selection
            Text('Designated Safe Hub', style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppPalette.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.borderLight),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedSafeHub,
                  isExpanded: true,
                  items: SafeHub.mvsrHubs.map((h) => DropdownMenuItem(value: h.name, child: Text(h.name, style: AppFonts.body(size: 13, color: AppPalette.textPrimary)))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedSafeHub = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.indigoNavy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                onPressed: _submit,
                child: Text('List Item on CampusColend', style: AppFonts.body(size: 14, weight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
