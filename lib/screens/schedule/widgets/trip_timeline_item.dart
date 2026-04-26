import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

class TripTimelineItem extends ConsumerWidget {
  final Schedule schedule;
  final bool isLast;

  const TripTimelineItem({super.key, required this.schedule, this.isLast = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canBook = schedule.departureTime.isAfter(DateTime.now()) && (schedule.availableSeats ?? 0) > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline Column
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: canBook ? AppTheme.primaryColor : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 140,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        canBook ? AppTheme.primaryColor : Colors.grey, 
                        (canBook ? AppTheme.primaryColor : Colors.grey).withOpacity(0.1)
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          
          // Content Card
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canBook ? () {
                    ref.read(bookingStateProvider.notifier).selectSchedule(schedule);
                    context.push('/seats', extra: schedule);
                  } : null,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat('HH:mm').format(schedule.departureTime),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                            ),
                            _StatusChip(status: _getStatus(schedule)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${schedule.originPort?.city ?? schedule.originPort?.name ?? 'Unknown'} → ${schedule.destinationPort?.city ?? schedule.destinationPort?.name ?? 'Unknown'}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.directions_boat_outlined, size: 16, color: AppTheme.primaryColor),
                                const SizedBox(width: 6),
                                Text(schedule.ship?.name ?? 'Swift Ferry', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                              ],
                            ),
                            Text(
                              '₱${schedule.price.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.event_seat_outlined, 
                              size: 16, 
                              color: (schedule.availableSeats ?? 0) > 0 ? Colors.green : Colors.red
                            ),
                            const SizedBox(width: 6),
                            Text(
                              (schedule.availableSeats ?? 0) > 0 
                                ? '${schedule.availableSeats} seats available'
                                : 'Sold Out',
                              style: TextStyle(
                                fontSize: 11, 
                                color: (schedule.availableSeats ?? 0) > 0 ? Colors.green : Colors.red, 
                                fontWeight: FontWeight.w500
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatus(Schedule s) {
    final now = DateTime.now();
    if (s.departureTime.isBefore(now)) return 'Departed';
    if (s.departureTime.difference(now).inMinutes < 30) return 'Boarding';
    return 'On Time';
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'Boarding': color = AppTheme.primaryColor; break;
      case 'Departed': color = Colors.grey; break;
      default: color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
