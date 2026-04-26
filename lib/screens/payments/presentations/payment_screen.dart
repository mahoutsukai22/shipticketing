import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../../../services/supabase_service.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key});

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isProcessing = false;
  String _selectedMethod = 'card';
  
  final _cardNameController = TextEditingController(text: 'JOHN DOE');
  final _cardNumberController = TextEditingController(text: '4242 4242 4242 4242');
  final _expiryController = TextEditingController(text: '12/26');
  final _cvvController = TextEditingController(text: '123');
  bool _saveCard = false;

  @override
  void initState() {
    super.initState();
    _cardNameController.addListener(() => setState(() {}));
    _cardNumberController.addListener(() => setState(() {}));
    _expiryController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cardNameController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    final service = SupabaseService();
    if (!service.isLoggedIn) {
      context.push('/login');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final bookingState = ref.read(bookingStateProvider);
      
      if (bookingState.selectedSchedule == null) throw Exception('No schedule selected');
      
      // Simulate Processing
      await Future.delayed(const Duration(seconds: 2));

      final booking = await service.createBooking(
        scheduleId: bookingState.selectedSchedule!.id,
        seatNumbers: bookingState.selectedSeats,
        totalPrice: bookingState.finalPrice,
      );

      if (!mounted) return;
      ref.read(bookingStateProvider.notifier).clearSelection();
      
      _showSuccessOverlay(booking);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment failed: $e'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSuccessOverlay(dynamic booking) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 80),
            const SizedBox(height: 24),
            const Text('Payment Successful', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text('Your booking has been confirmed.', textAlign: TextAlign.center),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => context.go('/ticket', extra: booking),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('View My Ticket', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookingState = ref.watch(bookingStateProvider);
    final totalPrice = bookingState.finalPrice;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Checkout'), centerTitle: true),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCardVisual(),
                const SizedBox(height: 24),
                const Text('Payment Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _buildCardForm(),
                const SizedBox(height: 24),
                _buildBookingSummary(bookingState),
              ],
            ),
          ),
          _buildBottomBar(totalPrice),
          if (_isProcessing) _buildLoader(),
        ],
      ),
    );
  }

  Widget _buildCardVisual() {
    return Container(
      width: double.infinity,
      height: 210,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF2D3436), Color(0xFF000000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.contactless_rounded, color: Colors.white70, size: 32),
              const Text(
                'VISA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _cardNumberController.text.isEmpty ? '**** **** **** ****' : _cardNumberController.text,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: _cardInfoLabel('CARD HOLDER', _cardNameController.text.toUpperCase())),
              const SizedBox(width: 16),
              _cardInfoLabel('EXPIRES', _expiryController.text),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardInfoLabel(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value.isEmpty ? '-' : value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    );
  }

  Widget _buildCardForm() {
    return Column(
      children: [
        _paymentTextField(controller: _cardNameController, label: 'Full Name', hint: 'John Doe', icon: Icons.person_outline),
        const SizedBox(height: 16),
        _paymentTextField(
          controller: _cardNumberController, 
          label: 'Card Number', 
          hint: '4242 4242 4242 4242', 
          icon: Icons.credit_card,
          keyboardType: TextInputType.number,
          formatters: [FilteringTextInputFormatter.digitsOnly, _CardNumberFormatter()],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _paymentTextField(controller: _expiryController, label: 'Expiry', hint: '12/26', keyboardType: TextInputType.datetime)),
            const SizedBox(width: 16),
            Expanded(child: _paymentTextField(controller: _cvvController, label: 'CVV', hint: '123', isPassword: true, keyboardType: TextInputType.number)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Checkbox(value: _saveCard, activeColor: AppTheme.primaryColor, onChanged: (v) => setState(() => _saveCard = v!)),
            const Text('Save card for future bookings', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _paymentTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    IconData? icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? formatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon != null ? Icon(icon, size: 20) : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black12)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black12)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2)),
          ),
        ),
      ],
    );
  }

  Widget _buildBookingSummary(BookingState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black.withOpacity(0.05))),
      child: Column(
        children: [
          _summaryRow('Seats', state.selectedSeats.join(', ')),
          if (state.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _summaryRow('Promo Discount', '-₱${state.discountAmount.toStringAsFixed(2)}'),
          ],
          const Divider(height: 24),
          _summaryRow('Total Fare', '₱${state.finalPrice.toStringAsFixed(2)}', isBold: true),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.w600, fontSize: isBold ? 16 : 14)),
      ],
    );
  }

  Widget _buildBottomBar(double total) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
        decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
        child: ElevatedButton(
          onPressed: _isProcessing ? null : _processPayment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            elevation: 0,
          ),
          child: Text('Pay ₱${total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildLoader() {
    return Container(
      color: Colors.black45,
      child: const Center(child: CircularProgressIndicator(color: Colors.white)),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonSpaceLength = i + 1;
      if (nonSpaceLength % 4 == 0 && nonSpaceLength != text.length) buffer.write(' ');
    }
    var string = buffer.toString();
    return newValue.copyWith(text: string, selection: TextSelection.collapsed(offset: string.length));
  }
}
