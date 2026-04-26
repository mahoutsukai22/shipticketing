import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../services/app_theme.dart';

class ScheduleHeader extends StatelessWidget {
  final String origin;
  final String destination;
  final DateTime date;
  final String? shipName;
  final String? categoryName;

  const ScheduleHeader({
    super.key,
    required this.origin,
    required this.destination,
    required this.date,
    this.shipName,
    this.categoryName,
  });

  @override
  Widget build(BuildContext context) {
    String title;
    if (origin.isNotEmpty && destination.isNotEmpty) {
      title = '${origin.split(',')[0]} → ${destination.split(',')[0]}';
    } else if (shipName != null) {
      title = shipName!;
    } else if (categoryName != null) {
      title = '$categoryName Schedules';
    } else {
      title = 'All Schedules';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined, 
                      size: 12, 
                      color: Colors.white.withValues(alpha: 0.6)
                    ),
                    const SizedBox(width: 6),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy').format(date),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
