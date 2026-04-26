import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../providers/schedule_providers.dart';
import '../widgets/date_selector.dart';
import '../widgets/upcoming_trip_card.dart';
import '../widgets/filter_bar.dart';
import '../widgets/trip_timeline_item.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  final String? origin;
  final String? destination;
  final DateTime? date;
  final String? shipId;
  final String? categoryId;
  final int? passengers;
  final List<Schedule>? schedules;

  const ScheduleScreen({
    super.key,
    this.origin,
    this.destination,
    this.date,
    this.shipId,
    this.categoryId,
    this.passengers,
    this.schedules,
  });

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.date != null) {
        ref.read(selectedDateProvider.notifier).state = widget.date!;
      }
      if (widget.origin != null || widget.destination != null) {
        ref.read(scheduleFilterProvider.notifier).update((state) => state.copyWith(
              fromPortId: widget.origin,
              toPortId: widget.destination,
            ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredSchedulesAsync = ref.watch(filteredSchedulesProvider);
    final upcomingBookingAsync = ref.watch(upcomingUserBookingProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            // Invalidate the providers to trigger a fresh fetch from Supabase
            ref.invalidate(allSchedulesProvider);
            ref.invalidate(userBookingsProvider);
            
            // Optionally wait for the futures to complete if you want the indicator 
            // to stay visible until data is actually fetched
            await ref.read(allSchedulesProvider.future);
            await ref.read(userBookingsProvider.future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // 1. Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Travel Schedule',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('MMMM yyyy').format(selectedDate),
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Date Selector
              const SliverToBoxAdapter(
                child: DateSelector(),
              ),

              // 3. Upcoming Trip
              SliverToBoxAdapter(
                child: upcomingBookingAsync.when(
                  data: (booking) => booking != null ? UpcomingTripCard(booking: booking) : const SizedBox.shrink(),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),

              // 4. Filters
              const SliverToBoxAdapter(
                child: FilterBar(),
              ),

              // 5. Trips List
              filteredSchedulesAsync.when(
                data: (schedules) {
                  if (schedules.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
                        child: Column(
                          children: [
                            Icon(Icons.event_busy, size: 80, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text(
                              'No trips available for this date.',
                              style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Try selecting another day or adjusting your filters.',
                              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => TripTimelineItem(
                        schedule: schedules[index],
                        isLast: index == schedules.length - 1,
                      ),
                      childCount: schedules.length,
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, stack) => SliverFillRemaining(
                  child: Center(child: Text('Error loading schedules: $e')),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}
