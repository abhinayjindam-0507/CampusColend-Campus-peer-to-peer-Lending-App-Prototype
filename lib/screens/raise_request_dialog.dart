import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/item_request.dart';
import '../models/safe_hub.dart';
import '../services/api_service.dart';

class RaiseItemRequestDialog extends StatefulWidget {
  final Function(ItemRequest) onRequestCreated;

  const RaiseItemRequestDialog({
    super.key,
    required this.onRequestCreated,
  });

  @override
  State<RaiseItemRequestDialog> createState() => _RaiseItemRequestDialogState();
}

class _RaiseItemRequestDialogState extends State<RaiseItemRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController(text: 'iPhone 17 Pro Max');
  final _descriptionController = TextEditingController(
    text: 'Need for 1 day for iOS performance testing and camera benchmark project.',
  );
  final _budgetController = TextEditingController(text: '200');

  String _selectedCategory = 'Smartphones';
  String _selectedUrgency = 'Urgent (Today)';
  String _selectedSafeHub = SafeHub.mvsrHubs.first.name;

  final List<String> _categories = [
    'Smartphones',
    'Calculators',
    'Cameras',
    'Lab Kits',
    'Adapters & Cables',
    'Laptops',
    'Other Gear',
  ];

  final List<String> _urgencies = [
    'Urgent (Today)',
    'Within 2 Days',
    'Flexible',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _submitRequest() {
    if (_formKey.currentState!.validate()) {
      final newRequest = ItemRequest(
        id: 'REQ-MVSR-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        maxBudgetPerDay: int.tryParse(_budgetController.text.trim()) ?? 150,
        urgency: _selectedUrgency,
        requestedByName: ApiService.currentUser.fullName,
        requestedByRollNo: ApiService.currentUser.rollNumber,
        preferredSafeHub: _selectedSafeHub,
        status: RequestStatus.open,
        createdAt: DateTime.now(),
      );

      widget.onRequestCreated(newRequest);
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppPalette.primaryIndigo,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Icon(Icons.campaign_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Item Request Posted! Peers in MVSR campus notified for "${newRequest.title}".',
                  style: AppFonts.body(size: 13, color: Colors.white, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.surfaceWhite,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppPalette.coralSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.find_in_page_rounded,
                        color: AppPalette.coralUrgent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Request Unlisted Gear',
                            style: AppFonts.heading(size: 18),
                          ),
                          Text(
                            'Campus peers holding this item will respond with offers',
                            style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Item Title Field
                Text(
                  'Item Title / Model Needed',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  style: AppFonts.body(size: 13.5, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'e.g. iPhone 17 Pro Max / TI-Nspire CX',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Please specify item name' : null,
                ),
                const SizedBox(height: 14),

                // Category & Urgency Row with isExpanded & flexible text
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Category',
                            style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedCategory,
                            style: AppFonts.body(size: 11.5, color: AppPalette.textPrimary),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              filled: true,
                              fillColor: AppPalette.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: AppPalette.borderLight),
                              ),
                            ),
                            items: _categories
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(
                                        c,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedCategory = v!),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Urgency',
                            style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedUrgency,
                            style: AppFonts.body(size: 11.5, color: AppPalette.textPrimary),
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              filled: true,
                              fillColor: AppPalette.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: AppPalette.borderLight),
                              ),
                            ),
                            items: _urgencies
                                .map((u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(
                                        u,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() => _selectedUrgency = v!),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Max Daily Budget Field
                Text(
                  'Max Daily Budget Willing to Pay (₹/day)',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  style: AppFonts.body(size: 13.5, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    hintText: '200',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    filled: true,
                    fillColor: AppPalette.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppPalette.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Preferred Safe Hub Dropdown
                Text(
                  'Preferred Pickup Safe Hub',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedSafeHub,
                  style: AppFonts.body(size: 12, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    filled: true,
                    fillColor: AppPalette.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppPalette.borderLight),
                    ),
                  ),
                  items: SafeHub.mvsrHubs
                      .map((h) => DropdownMenuItem(
                            value: h.name,
                            child: Text(
                              h.name,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSafeHub = v!),
                ),
                const SizedBox(height: 14),

                // Description Field
                Text(
                  'Usage Description & Details',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  style: AppFonts.body(size: 13, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Explain what project or lab evaluation you need this for...',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    filled: true,
                    fillColor: AppPalette.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppPalette.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppPalette.coralUrgent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 0,
                    ),
                    onPressed: _submitRequest,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.send_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Post Request to Campus Peers',
                          style: AppFonts.body(size: 14, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ],
                    ),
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
