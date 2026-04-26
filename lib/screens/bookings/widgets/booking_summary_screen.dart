import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

class BookingSummaryScreen extends ConsumerWidget {
  const BookingSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingState = ref.watch(bookingStateProvider);
    final schedule = bookingState.selectedSchedule;
    final selectedSeats = bookingState.selectedSeats;
    final totalPrice = bookingState.totalPrice;

    if (schedule == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          title: const Text('Booking Summary'),
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, size: 64, color: AppTheme.textMuted.withOpacity(0.5)),
              const SizedBox(height: 16),
              const Text('No schedule selected', style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Booking Summary',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppTheme.textPrimary),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress Indicator (Conceptual)
            _buildStepIndicator(),
            const SizedBox(height: 32),
            
            // Schedule Details Card
            _buildSectionHeader('Trip Details'),
            const SizedBox(height: 12),
            _buildScheduleCard(schedule),
            
            const SizedBox(height: 32),
            
            // Seats Details Card
            _buildSectionHeader('Selected Seats'),
            const SizedBox(height: 12),
            _buildSeatsCard(selectedSeats),
            
            const SizedBox(height: 32),
            
            // Promo Code Section
            _buildPromoCodeSection(ref),
            const SizedBox(height: 32),
            
            // Price Summary Card
            _buildSectionHeader('Payment Summary'),
            const SizedBox(height: 12),
            _buildPriceCard(schedule, selectedSeats.length, bookingState),
            
            const SizedBox(height: 40),
            
            // Action Button
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: selectedSeats.isEmpty 
                  ? null 
                  : () => context.push('/payment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppTheme.textMuted.withOpacity(0.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text(
                  'Proceed to Payment',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _stepCircle(Icons.event_seat, true),
        _stepLine(true),
        _stepCircle(Icons.summarize, true),
        _stepLine(false),
        _stepCircle(Icons.payment, false),
      ],
    );
  }

  Widget _stepCircle(IconData icon, bool isActive) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryColor : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: isActive ? AppTheme.primaryColor : AppTheme.textMuted.withOpacity(0.3),
        ),
        boxShadow: isActive ? [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ] : null,
      ),
      child: Icon(
        icon,
        size: 18,
        color: isActive ? Colors.white : AppTheme.textMuted,
      ),
    );
  }

  Widget _stepLine(bool isActive) {
    return Container(
      width: 40,
      height: 2,
      color: isActive ? AppTheme.primaryColor : AppTheme.textMuted.withOpacity(0.2),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppTheme.textPrimary,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildScheduleCard(dynamic schedule) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.directions_boat, color: AppTheme.primaryColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.ship?.name ?? 'Ship Name',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    Text(
                      schedule.ship?.category?.name ?? 'Premium Vessel',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTripPoint(schedule.originPort?.city ?? 'Origin', DateFormat('HH:mm').format(schedule.departureTime), CrossAxisAlignment.start),
              Column(
                children: [
                  const Icon(Icons.arrow_forward, color: AppTheme.textMuted, size: 16),
                  const SizedBox(height: 4),
                  Text(
                    '${schedule.arrivalTime.difference(schedule.departureTime).inHours}h',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textMuted),
                  ),
                ],
              ),
              _buildTripPoint(schedule.destinationPort?.city ?? 'Destination', DateFormat('HH:mm').format(schedule.arrivalTime), CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 14, color: AppTheme.textMuted),
              const SizedBox(width: 8),
              Text(
                DateFormat('EEEE, d MMMM yyyy').format(schedule.departureTime),
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTripPoint(String city, String time, CrossAxisAlignment align) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          city,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          time,
          style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildSeatsCard(List<String> seats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_seat_outlined, size: 20, color: AppTheme.textSecondary),
              const SizedBox(width: 12),
              Text(
                '${seats.length} ${seats.length == 1 ? 'Seat' : 'Seats'} Selected',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: seats.map((seat) => _buildSeatBadge(seat)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSeatBadge(String seat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Text(
        seat,
        style: const TextStyle(
          color: AppTheme.primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildPromoCodeSection(WidgetRef ref) {
    final promoController = TextEditingController();
    final bookingState = ref.watch(bookingStateProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Promo Code'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.confirmation_number_outlined, color: AppTheme.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: promoController,
                  decoration: const InputDecoration(
                    hintText: 'Enter promo code',
                    border: InputBorder.none,
                    hintStyle: TextStyle(fontSize: 14),
                  ),
                ),
              ),
              TextButton(
                onPressed: () async {
                  final success = await ref.read(bookingStateProvider.notifier).applyPromoCode(promoController.text, ref);
                  if (success) {
                    ScaffoldMessenger.of(ref.context).showSnackBar(
                      const SnackBar(content: Text('Promo code applied!')),
                    );
                  } else if (promoController.text.isNotEmpty) {
                    ScaffoldMessenger.of(ref.context).showSnackBar(
                      const SnackBar(content: Text('Invalid or expired promo code')),
                    );
                  }
                },
                child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ),
            ],
          ),
        ),
        if (bookingState.promoCode != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 16),
              const SizedBox(width: 4),
              Text(
                'Code ${bookingState.promoCode} applied (-₱${bookingState.discountAmount.toStringAsFixed(2)})',
                style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPriceCard(dynamic schedule, int seatCount, BookingState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          _priceRow('Ticket Price', '₱${schedule.price.toStringAsFixed(2)}', isDark: true),
          const SizedBox(height: 12),
          _priceRow('Passengers', 'x$seatCount', isDark: true),
          if (state.discountAmount > 0) ...[
            const SizedBox(height: 12),
            _priceRow('Discount', '-₱${state.discountAmount.toStringAsFixed(2)}', isDark: true),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Colors.white24),
          ),
          _priceRow('Total Payable', '₱${state.finalPrice.toStringAsFixed(2)}', isTotal: true, isDark: true),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool isTotal = false, bool isDark = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
            color: isDark ? Colors.white.withOpacity(0.8) : AppTheme.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 24 : 16,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
