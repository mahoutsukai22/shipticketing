import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/models.dart';
import '../../../services/providers.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

enum TimeFilter { morning, afternoon, night, all }

class ScheduleFilters {
  final String? fromPortId;
  final String? toPortId;
  final TimeFilter timeFilter;

  ScheduleFilters({
    this.fromPortId,
    this.toPortId,
    this.timeFilter = TimeFilter.all,
  });

  ScheduleFilters copyWith({
    String? fromPortId,
    String? toPortId,
    TimeFilter? timeFilter,
  }) {
    return ScheduleFilters(
      fromPortId: fromPortId ?? this.fromPortId,
      toPortId: toPortId ?? this.toPortId,
      timeFilter: timeFilter ?? this.timeFilter,
    );
  }
}

final scheduleFilterProvider = StateProvider<ScheduleFilters>((ref) => ScheduleFilters());

final filteredSchedulesProvider = Provider<AsyncValue<List<Schedule>>>((ref) {
  final schedulesAsync = ref.watch(allSchedulesProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final filters = ref.watch(scheduleFilterProvider);

  return schedulesAsync.whenData((schedules) {
    return schedules.where((s) {
      // Date Filter
      final isSameDay = s.departureTime.year == selectedDate.year &&
          s.departureTime.month == selectedDate.month &&
          s.departureTime.day == selectedDate.day;
      
      if (!isSameDay) return false;

      // Port Filters
      if (filters.fromPortId != null && filters.fromPortId!.isNotEmpty && s.originPortId != filters.fromPortId) return false;
      if (filters.toPortId != null && filters.toPortId!.isNotEmpty && s.destinationPortId != filters.toPortId) return false;

      // Time Filter
      final hour = s.departureTime.hour;
      if (filters.timeFilter == TimeFilter.morning && (hour < 5 || hour >= 12)) return false;
      if (filters.timeFilter == TimeFilter.afternoon && (hour < 12 || hour >= 18)) return false;
      if (filters.timeFilter == TimeFilter.night && (hour < 18 && hour >= 5)) return false;

      return true;
    }).toList();
  });
});

final upcomingUserBookingProvider = Provider<AsyncValue<Booking?>>((ref) {
  final bookingsAsync = ref.watch(userBookingsProvider);
  
  return bookingsAsync.whenData((bookings) {
    if (bookings.isEmpty) return null;
    
    final now = DateTime.now();
    final upcoming = bookings
        .where((b) => b.schedule?.departureTime.isAfter(now) ?? false)
        .toList();
    
    if (upcoming.isEmpty) return null;
    
    upcoming.sort((a, b) => a.schedule!.departureTime.compareTo(b.schedule!.departureTime));
    return upcoming.first;
  });
});
