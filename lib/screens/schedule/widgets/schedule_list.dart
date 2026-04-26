import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

final _savedStatusProvider = StateProvider.family<bool?, String>((ref, id) => null);

class ScheduleList extends ConsumerWidget {
  final List<Schedule> schedules;
  final bool isLoading;
  final String? selectedCategoryId;
  final VoidCallback? onClearFilter;

  const ScheduleList({
    super.key,
    required this.schedules,
    this.isLoading = false,
    this.selectedCategoryId,
    this.onClearFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (schedules.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.directions_boat_outlined,
                size: 80,
                color: Colors.white.withOpacity(0.2),
              ),
              const SizedBox(height: 16),
              const Text(
                'No schedules found for this category',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              if (onClearFilter != null) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: onClearFilter,
                  child: const Text('Clear Filters', style: TextStyle(color: AppTheme.primaryColor)),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final schedule = schedules[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _ScheduleCard(schedule: schedule),
            );
          },
          childCount: schedules.length,
        ),
      ),
    );
  }
}

class _ScheduleCard extends ConsumerWidget {
  final Schedule schedule;

  const _ScheduleCard({required this.schedule});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ship = schedule.ship;
    final isPast = schedule.departureTime.isBefore(DateTime.now());

    return Container(
      height: 280, // Fixed height for Sliver child to prevent layout errors
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            // Background Image or Gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  image: (ship?.imageUrl != null && ship!.imageUrl!.isNotEmpty)
                      ? DecorationImage(
                          image: NetworkImage(ship.imageUrl!),
                          fit: BoxFit.cover,
                          colorFilter: ColorFilter.mode(
                            Colors.black.withOpacity(0.4),
                            BlendMode.darken,
                          ),
                        )
                      : null,
                  gradient: (ship?.imageUrl == null || ship!.imageUrl!.isEmpty)
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryColor.withOpacity(0.8),
                            AppTheme.primaryColor,
                          ],
                        )
                      : null,
                ),
              ),
            ),
            
            // Subtle Gradient Overlay to ensure text readability at the bottom
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                    ],
                  ),
                ),
              ),
            ),

            // Decorative Circle
            Positioned(
              top: -50,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Main Content
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isPast
                      ? null
                      : () {
                          ref
                              .read(bookingStateProvider.notifier)
                              .selectSchedule(schedule);
                          context.push('/seats', extra: schedule);
                        },
                  borderRadius: BorderRadius.circular(30),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Text(
                                ship?.category?.name.toUpperCase() ?? 'VESSEL',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            if (isPast)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'DEPARTED',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else
                              _ScheduleBookmarkButton(schedule: schedule),
                          ],
                        ),

                        const Spacer(),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '4.8',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ship?.name ?? 'Unknown Vessel',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Price starts from',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  '₱${NumberFormat('#,###').format(schedule.price)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Route Info Container
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.1),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildPortInfo(
                                DateFormat(
                                  'HH:mm',
                                ).format(schedule.departureTime),
                                schedule.originPort?.code ?? 'ORG',
                                schedule.originPort?.name ?? 'Origin',
                              ),
                              _buildJourneyDivider(schedule),
                              _buildPortInfo(
                                DateFormat('HH:mm').format(schedule.arrivalTime),
                                schedule.destinationPort?.code ?? 'DST',
                                schedule.destinationPort?.name ?? 'Dest',
                                isEnd: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortInfo(
    String time,
    String code,
    String name, {
    bool isEnd = false,
  }) {
    return Column(
      crossAxisAlignment: isEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          time,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          code,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildJourneyDivider(Schedule schedule) {
    final diff = schedule.arrivalTime.difference(schedule.departureTime);
    return Column(
      children: [
        Text(
          '${diff.inHours}h ${diff.inMinutes % 60}m',
          style: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 30,
              height: 1,
              color: Colors.white.withOpacity(0.3),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                Icons.directions_boat,
                color: Colors.white.withOpacity(0.8),
                size: 14,
              ),
            ),
            Container(
              width: 30,
              height: 1,
              color: Colors.white.withOpacity(0.3),
            ),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ScheduleBookmarkButton extends ConsumerStatefulWidget {
  final Schedule schedule;

  const _ScheduleBookmarkButton({required this.schedule});

  @override
  ConsumerState<_ScheduleBookmarkButton> createState() => _ScheduleBookmarkButtonState();
}

class _ScheduleBookmarkButtonState extends ConsumerState<_ScheduleBookmarkButton> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkSavedStatus();
  }

  Future<void> _checkSavedStatus() async {
    final service = ref.read(supabaseServiceProvider);
    final isSaved = await service.isScheduleSaved(widget.schedule.id);
    if (mounted) {
      ref.read(_savedStatusProvider(widget.schedule.id).notifier).state = isSaved;
    }
  }

  Future<void> _toggleSave() async {
    if (_isLoading) return;
    
    setState(() => _isLoading = true);
    
    final service = ref.read(supabaseServiceProvider);
    final currentStatus = ref.read(_savedStatusProvider(widget.schedule.id)) ?? false;
    
    try {
      if (currentStatus) {
        await service.unsaveSchedule(widget.schedule.id);
      } else {
        await service.saveSchedule(widget.schedule);
      }
      ref.read(_savedStatusProvider(widget.schedule.id).notifier).state = !currentStatus;
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(currentStatus ? 'Removed from saved' : 'Added to saved'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
            backgroundColor: currentStatus ? Colors.grey : AppTheme.primaryColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update saved status')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaved = ref.watch(_savedStatusProvider(widget.schedule.id));
    
    return GestureDetector(
      onTap: _isLoading ? null : _toggleSave,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSaved == true 
              ? AppTheme.primaryColor 
              : Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSaved == true 
                ? AppTheme.primaryColor 
                : Colors.white.withOpacity(0.3),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : Icon(
                isSaved == true ? Icons.bookmark : Icons.bookmark_border,
                color: Colors.white,
                size: 22,
              ),
      ),
    );
  }
}
