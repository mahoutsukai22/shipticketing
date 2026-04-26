import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

class SeatSelectionScreen extends ConsumerStatefulWidget {
  final Schedule schedule;

  const SeatSelectionScreen({super.key, required this.schedule});

  @override
  ConsumerState<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends ConsumerState<SeatSelectionScreen> {
  static const int _maxSeats = 6;
  final _currencyFormat = NumberFormat.currency(symbol: '₱', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentState = ref.read(bookingStateProvider);
      if (currentState.selectedSchedule?.id != widget.schedule.id) {
        ref.read(bookingStateProvider.notifier).selectSchedule(widget.schedule);
      }
    });
  }

  void _onSeatTap(Seat seat) {
    if (seat.isBooked) return;

    final bookingState = ref.read(bookingStateProvider);
    final isSelected = bookingState.selectedSeats.contains(seat.seatNumber);

    if (!isSelected && bookingState.selectedSeats.length >= _maxSeats) {
      _showWarning('You can only select up to $_maxSeats seats per booking.');
      return;
    }

    ref.read(bookingStateProvider.notifier).toggleSeat(seat.seatNumber);
  }

  void _showWarning(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppTheme.warningColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seatsAsync = ref.watch(seatsProvider(widget.schedule.id));
    final bookingState = ref.watch(bookingStateProvider);
    final isLoggedIn = ref.watch(isLoggedInProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Select Your Seats'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(seatsProvider(widget.schedule.id)),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildVesselHeader(),
          Expanded(
            child: seatsAsync.when(
              data: (seats) => seats.isEmpty 
                  ? _buildEmptySeatsState() 
                  : _buildSelectionContent(seats, bookingState),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: AppTheme.errorColor),
                    const SizedBox(height: 16),
                    Text('Error loading seats: $err'),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(seatsProvider(widget.schedule.id)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildBottomAction(bookingState, isLoggedIn),
        ],
      ),
    );
  }

  Widget _buildEmptySeatsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_seat_outlined, size: 64, color: AppTheme.textMuted),
          const SizedBox(height: 16),
          const Text('No seats found for this schedule.', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Please check if seats are generated in Admin.', style: TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => ref.invalidate(seatsProvider(widget.schedule.id)),
            child: const Text('Refresh Availability'),
          ),
        ],
      ),
    );
  }

  Widget _buildVesselHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black.withValues(alpha: 0.05))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.directions_boat_filled, color: AppTheme.primaryColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.schedule.ship?.name ?? 'Premium Vessel',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                Text(
                  '${widget.schedule.originPort?.name} → ${widget.schedule.destinationPort?.name}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            _currencyFormat.format(widget.schedule.price),
            style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectionContent(List<Seat> seats, BookingState bookingState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _buildLegend(seats, bookingState),
          const SizedBox(height: 32),
          _buildVesselInterior(seats, bookingState),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildLegend(List<Seat> seats, BookingState bookingState) {
    final int bookedCount = seats.where((s) => s.isBooked).length;
    final int selectedCount = bookingState.selectedSeats.length;
    final int totalCount = seats.length;
    final int availableCount = totalCount - bookedCount - selectedCount;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _legendItem('Available', AppTheme.seatAvailable, availableCount),
          _legendItem('Selected', AppTheme.seatSelected, selectedCount),
          _legendItem('Booked', AppTheme.seatBooked, bookedCount),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color, int count) {
    return Column(
      children: [
        Container(
          width: 24, height: 8,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.w600)),
        Text(count.toString(), style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildVesselInterior(List<Seat> seats, BookingState bookingState) {
    final rows = <String, List<Seat>>{};
    for (var seat in seats) {
      if (seat.seatNumber.isEmpty) continue;
      final rowName = seat.seatNumber.substring(0, 1);
      rows.putIfAbsent(rowName, () => []).add(seat);
    }
    final sortedRowKeys = rows.keys.toList()..sort();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor.withValues(alpha: 0.4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            ),
            child: const Center(child: Text('BRIDGE / DECK AREA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 3, color: AppTheme.textMuted))),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sortedRowKeys.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final rowSeats = rows[sortedRowKeys[index]]!..sort((a, b) => a.seatNumber.compareTo(b.seatNumber));
                return Row(
                  children: [
                    ...List.generate(2, (i) => i < rowSeats.length ? Expanded(child: _buildSeatWidget(rowSeats[i], bookingState)) : const Expanded(child: SizedBox())),
                    const SizedBox(width: 40, child: Center(child: DecoratedBox(decoration: BoxDecoration(color: Colors.black12, shape: BoxShape.circle), child: SizedBox(width: 4, height: 4)))),
                    ...List.generate(2, (i) {
                      final idx = i + 2;
                      return idx < rowSeats.length ? Expanded(child: _buildSeatWidget(rowSeats[idx], bookingState)) : const Expanded(child: SizedBox());
                    }),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          const Padding(padding: EdgeInsets.only(bottom: 24), child: Text('EXIT', style: TextStyle(fontSize: 10, color: Colors.black12, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildSeatWidget(Seat seat, BookingState state) {
    final isSelected = state.selectedSeats.contains(seat.seatNumber);
    final isBooked = seat.isBooked;

    Color bgColor = isBooked ? AppTheme.seatBooked : (isSelected ? AppTheme.seatSelected : AppTheme.seatAvailable);
    Color textColor = isSelected ? Colors.white : (isBooked ? AppTheme.textMuted : AppTheme.textPrimary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: () => _onSeatTap(seat),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: Colors.white, width: 2) : Border.all(color: Colors.black.withValues(alpha: 0.05)),
          ),
          child: Center(child: Text(seat.seatNumber, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13))),
        ),
      ),
    );
  }

  Widget _buildBottomAction(BookingState state, bool isLoggedIn) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Selected Seats', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                Text(state.selectedSeats.isEmpty ? 'None' : state.selectedSeats.join(', '), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
              Text(_currencyFormat.format(state.totalPrice), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: state.selectedSeats.isEmpty ? null : () => isLoggedIn ? context.push('/summary') : _showLoginPrompt(),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 60), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
            child: Text(state.selectedSeats.isEmpty ? 'Select Seats' : 'Proceed (${state.selectedSeats.length})'),
          ),
        ],
      ),
    );
  }

  void _showLoginPrompt() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Login Required', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: () => context.push('/login'), child: const Text('Go to Login')),
        ]),
      ),
    );
  }
}
