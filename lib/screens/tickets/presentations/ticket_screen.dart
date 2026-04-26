import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../../../services/pdf_service.dart';

class TicketScreen extends ConsumerWidget {
  final Booking booking;

  const TicketScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = booking.schedule;
    final seats = booking.seats;
    final userProfileAsync = ref.watch(userProfileProvider);
    final authState = ref.watch(authStateProvider);
    final authUser = authState.value;

    final passengerName = userProfileAsync.maybeWhen(
      data: (profile) => profile?['name'] ?? authUser?.email?.split('@')[0] ?? 'Passenger',
      orElse: () => authUser?.email?.split('@')[0] ?? 'Passenger',
    );

    final origin = schedule?.originPort?.city ?? schedule?.originPort?.name ?? 'Origin';
    final originCode = schedule?.originPort?.code ?? 'ORG';
    final destination = schedule?.destinationPort?.city ?? schedule?.destinationPort?.name ?? 'Destination';
    final destinationCode = schedule?.destinationPort?.code ?? 'DST';
    final shipName = schedule?.ship?.name ?? 'Premium Vessel';
    final vesselClass = schedule?.ship?.category?.name.toUpperCase() ?? 'VOYAGER CLASS';

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('E-Ticket Detail'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded),
            onPressed: () async {
              try {
                await PdfService.printTicket(booking, passengerName);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error printing ticket: $e')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: () async {
              try {
                await PdfService.shareTicket(booking, passengerName);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error sharing ticket: $e')),
                );
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        child: Column(
          children: [
            // The Main Ticket Card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header Gradient Section
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppTheme.primaryColor, Color(0xFFFF7E7E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'PORTIFY PASS',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                fontSize: 14,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '#${booking.id.substring(0, 8).toUpperCase()}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.directions_boat_rounded, color: AppTheme.primaryColor, size: 32),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          shipName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          vesselClass,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Route Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 32, 28, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildPortDetail(
                          originCode,
                          origin,
                          CrossAxisAlignment.start,
                        ),
                        Column(
                          children: [
                            Icon(Icons.waves_rounded, color: AppTheme.primaryColor.withOpacity(0.3), size: 24),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                schedule != null 
                                  ? '${schedule.arrivalTime.difference(schedule.departureTime).inHours}h Trip'
                                  : 'Trip',
                                style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        _buildPortDetail(
                          destinationCode,
                          destination,
                          CrossAxisAlignment.end,
                        ),
                      ],
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                    child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                  ),

                  // Info Grid
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _buildTicketInfo('PASSENGER', passengerName.toUpperCase())),
                            Expanded(child: _buildTicketInfo('DEPARTURE DATE', schedule != null ? DateFormat('MMM dd, yyyy').format(schedule.departureTime) : 'N/A')),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: _buildTicketInfo('BOARDING TIME', schedule != null ? DateFormat('HH:mm').format(schedule.departureTime.subtract(const Duration(minutes: 30))) : 'N/A')),
                            Expanded(child: _buildTicketInfo('SEAT NUMBER', seats.isEmpty ? 'N/A' : seats.join(', '))),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: _buildTicketInfo('CLASS', 'PREMIUM')),
                            Expanded(child: _buildTicketInfo('TOTAL FARE', '₱${booking.totalPrice.toStringAsFixed(2)}')),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Ticket Cut-out Divider
                  Row(
                    children: [
                      _buildTicketCutout(true),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Flex(
                              direction: Axis.horizontal,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              mainAxisSize: MainAxisSize.max,
                              children: List.generate(
                                (constraints.constrainWidth() / 12).floor(),
                                (index) => SizedBox(
                                  width: 4,
                                  height: 1.5,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(color: Colors.grey.withOpacity(0.3)),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      _buildTicketCutout(false),
                    ],
                  ),

                  // Bottom QR Section
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black.withOpacity(0.05)),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: QrImageView(
                            data: 'PORTIFY-TICKET-${booking.id}',
                            version: QrVersions.auto,
                            size: 140,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'BOARDING PASS QR',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Show this QR at the terminal gate',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Actions
            ElevatedButton.icon(
              onPressed: () => context.go('/home'),
              icon: const Icon(Icons.home_rounded, size: 20),
              label: const Text('Return to Dashboard'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 64),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await PdfService.shareTicket(booking, passengerName);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error saving ticket: $e')),
                  );
                }
              },
              icon: const Icon(Icons.file_download_outlined, size: 20),
              label: const Text('Download Offline Ticket'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                side: BorderSide(color: Colors.black.withOpacity(0.1)),
                foregroundColor: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortDetail(String code, String city, CrossAxisAlignment align) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          code,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimary,
            letterSpacing: -1,
          ),
        ),
        Text(
          city,
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildTicketInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildTicketCutout(bool isLeft) {
    return Container(
      height: 32,
      width: 16,
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.only(
          topRight: isLeft ? const Radius.circular(16) : Radius.zero,
          bottomRight: isLeft ? const Radius.circular(16) : Radius.zero,
          topLeft: !isLeft ? const Radius.circular(16) : Radius.zero,
          bottomLeft: !isLeft ? const Radius.circular(16) : Radius.zero,
        ),
      ),
    );
  }
}
