import 'package:flutter/material.dart';
import '../constants/fonts.dart';
import '../constants/palette.dart';
import '../models/item_request.dart';

class OfferGearDialog extends StatefulWidget {
  final ItemRequest request;
  final Function(ItemOffer) onOfferSubmitted;

  const OfferGearDialog({
    super.key,
    required this.request,
    required this.onOfferSubmitted,
  });

  @override
  State<OfferGearDialog> createState() => _OfferGearDialogState();
}

class _OfferGearDialogState extends State<OfferGearDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _priceController;
  final _notesController = TextEditingController(
    text: 'I have this item in mint condition with box and original charger.',
  );

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.request.maxBudgetPerDay.toString(),
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submitOffer() {
    if (_formKey.currentState!.validate()) {
      final newOffer = ItemOffer(
        id: 'OFFER-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        requestId: widget.request.id,
        offeredByName: 'Siddharth M. (CSE 3rd Yr)',
        offeredByRollNo: '2451-23-733-108',
        offeredByTrustScore: 99,
        pricePerDay: int.tryParse(_priceController.text.trim()) ?? widget.request.maxBudgetPerDay,
        itemNotes: _notesController.text.trim(),
        safeHub: widget.request.preferredSafeHub,
        createdAt: DateTime.now(),
      );

      widget.onOfferSubmitted(newOffer);
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppPalette.emeraldDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Icon(Icons.verified_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Offer Sent! ${widget.request.requestedByName} notified of your offer.',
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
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
                        color: AppPalette.emeraldSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.handshake_rounded,
                        color: AppPalette.emeraldDark,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offer Your Item',
                            style: AppFonts.heading(size: 18),
                          ),
                          Text(
                            'Responding to ${widget.request.requestedByName}’s request',
                            style: AppFonts.body(size: 11.5, color: AppPalette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Requested Item Target Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppPalette.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppPalette.borderLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_iphone_rounded, color: AppPalette.primaryIndigo, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.request.title,
                              style: AppFonts.cardTitle(size: 14),
                            ),
                            Text(
                              'Budget: ₹${widget.request.maxBudgetPerDay}/day • ${widget.request.preferredSafeHub}',
                              style: AppFonts.body(size: 11, color: AppPalette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Offered Daily Rate
                Text(
                  'Your Offered Daily Rate (₹/day)',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  style: AppFonts.body(size: 13.5, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: AppPalette.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppPalette.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Item Details / Condition Notes
                Text(
                  'Item Specs & Condition Notes',
                  style: AppFonts.body(size: 12, weight: FontWeight.w700, color: AppPalette.textPrimary),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  style: AppFonts.body(size: 13, color: AppPalette.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Describe your item, model, accessories included...',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    filled: true,
                    fillColor: AppPalette.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppPalette.borderLight),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Submit Offer Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppPalette.emeraldDark,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 0,
                    ),
                    onPressed: _submitOffer,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Send Offer to Requester',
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
