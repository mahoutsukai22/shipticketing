import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/models.dart';
import '../../../services/providers.dart';

final homeSearchProvider = StateProvider<SearchData>((ref) {
  return SearchData(date: DateTime.now());
});

final recentSearchesProvider = StateProvider<List<SearchData>>((ref) {
  return [];
});

final featuredRoutesProvider = FutureProvider<List<ShipRoute>>((ref) async {
  final schedules = await ref.watch(allSchedulesProvider.future);
  
  // Get unique routes from schedules
  final routes = <String, ShipRoute>{};
  for (var s in schedules) {
    final origin = s.originPort;
    final dest = s.destinationPort;
    
    if (origin != null && dest != null) {
      final key = '${origin.id}-${dest.id}';
      if (!routes.containsKey(key)) {
        final duration = s.arrivalTime.difference(s.departureTime);
        final hours = duration.inHours;
        final minutes = duration.inMinutes % 60;
        final durationStr = '${hours}h ${minutes}m';

        routes[key] = ShipRoute(
          id: s.id,
          fromPort: origin.city.isNotEmpty ? origin.city : origin.name,
          toPort: dest.city.isNotEmpty ? dest.city : dest.name,
          fromPortId: origin.id,
          toPortId: dest.id,
          duration: durationStr,
          startingPrice: s.price,
          imageUrl: s.ship?.imageUrl ?? 'https://images.unsplash.com/photo-1548574505-5e239809ee19?q=80&w=400&auto=format&fit=crop',
        );
      }
    }
  }
  return routes.values.take(5).toList();
});

final promoBannersProvider = Provider<List<Map<String, String>>>((ref) {
  return [
    {
      'title': '20% OFF Weekend Trips',
      'subtitle': 'Book now for your next island getaway',
      'image': 'https://images.unsplash.com/photo-1548574505-5e239809ee19?q=80&w=800&auto=format&fit=crop',
      'tag': 'Limited Offer'
    },
    {
      'title': 'Early Bird Special',
      'subtitle': 'Save 15% when you book 2 weeks ahead',
      'image': 'https://images.unsplash.com/photo-1663801563712-ebf3c6a78239?q=80&w=1248&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
      'tag': 'Promo'
    },
    {
      'title': 'First Booking Reward',
      'subtitle': 'Get \₱100 off your first vessel trip',
      'image': 'https://images.unsplash.com/photo-1721886271546-b97a376f66a1?q=80&w=1267&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
      'tag': 'New User'
    },
  ];
});
