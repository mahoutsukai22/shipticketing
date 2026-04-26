import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../providers/home_providers.dart';

class FeaturedRoutes extends ConsumerWidget {
  const FeaturedRoutes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routesAsync = ref.watch(featuredRoutesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Popular Routes',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: routesAsync.when(
            data: (routes) => routes.isEmpty 
              ? const Center(child: Text('No routes available'))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: routes.length,
                  itemBuilder: (context, index) {
                    final route = routes[index];
                    return Hero(
                      tag: 'route_${route.id}',
                      child: Container(
                        width: 280,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          image: DecorationImage(
                            image: NetworkImage(route.imageUrl ?? ''),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(
                              Colors.black.withOpacity(0.2),
                              BlendMode.darken,
                            ),
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              final schedules = ref.read(allSchedulesProvider).value ?? [];
                              
                              // Find a schedule for this route to get a valid date
                              Schedule? matchedSchedule;
                              for (var s in schedules) {
                                if (s.originPortId == route.fromPortId && s.destinationPortId == route.toPortId) {
                                  matchedSchedule = s;
                                  break;
                                }
                              }

                              final targetDate = matchedSchedule?.departureTime ?? DateTime.now();
                              
                              // Update global search state
                              final ports = ref.read(portsProvider).value ?? [];
                              final fromPort = ports.firstWhere((p) => p.id == route.fromPortId, 
                                orElse: () => Port(id: route.fromPortId, name: route.fromPort, city: route.fromPort, code: '', country: '', createdAt: DateTime.now()));
                              final toPort = ports.firstWhere((p) => p.id == route.toPortId,
                                orElse: () => Port(id: route.toPortId, name: route.toPort, city: route.toPort, code: '', country: '', createdAt: DateTime.now()));
                              
                              ref.read(homeSearchProvider.notifier).state = SearchData(
                                fromPort: fromPort,
                                toPort: toPort,
                                date: targetDate,
                              );

                              // Update Schedule Screen filters
                              ref.read(scheduleFilterProvider.notifier).state = ScheduleFilters(
                                fromPortId: route.fromPortId,
                                toPortId: route.toPortId,
                              );
                              ref.read(selectedDateProvider.notifier).state = targetDate;
                              
                              // Navigate
                              final queryParams = {
                                'origin': route.fromPortId,
                                'destination': route.toPortId,
                                'date': targetDate.toIso8601String(),
                              };
                              
                              context.push(
                                Uri(path: '/schedules-nav', queryParameters: queryParams).toString(),
                              );
                            },
                            borderRadius: BorderRadius.circular(24),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        route.fromPort,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 8),
                                        child: Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                                      ),
                                      Text(
                                        route.toPort,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.access_time, color: Colors.white70, size: 14),
                                          const SizedBox(width: 4),
                                          Text(
                                            route.duration,
                                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        'From ₱${route.startingPrice.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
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
                    );
                  },
                ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),
      ],
    );
  }
}
