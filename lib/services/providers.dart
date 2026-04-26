import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import 'supabase_service.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});

final authStateProvider = StreamProvider<User?>((ref) {
  final service = ref.watch(supabaseServiceProvider);
  return service.authStateChanges;
});

final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  final authState = ref.watch(authStateProvider);
  return authState.maybeWhen(
    data: (user) => user != null ? service.getUserProfile() : null,
    orElse: () => null,
  );
});

final isLoggedInProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.maybeWhen(data: (user) => user != null, orElse: () => false);
});

final portsProvider = FutureProvider<List<Port>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getPorts();
});

final categoriesProvider = FutureProvider<List<ShipCategory>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getCategories();
});

final selectedCategoryIdProvider = StateProvider<String?>((ref) => null);

final shipsProvider = FutureProvider<List<Ship>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  final categoryId = ref.watch(selectedCategoryIdProvider);
  return service.getShips(categoryId: categoryId);
});

final routesProvider = FutureProvider<List<BusRoute>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getRoutes();
});

final schedulesProvider = FutureProvider.family<List<Schedule>, SearchParams>((
  ref,
  params,
) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getSchedules(
    origin: params.origin,
    destination: params.destination,
    date: params.date,
    shipId: params.shipId,
    passengers: params.passengers,
  );
});

final allSchedulesProvider = FutureProvider<List<Schedule>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getSchedules(); // Fetch all upcoming schedules from today onwards
});

final seatsProvider = FutureProvider.family<List<Seat>, String>((
  ref,
  scheduleId,
) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getSeats(scheduleId: scheduleId);
});

final userBookingsProvider = FutureProvider<List<Booking>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getUserBookings();
});

final savedTripsProvider = FutureProvider<List<Schedule>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getSavedTrips();
});

final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((ref) async {
  final service = ref.watch(supabaseServiceProvider);
  return service.getPaymentMethods();
});

class SearchParams {
  final String origin;
  final String destination;
  final DateTime date;
  final String? shipId;
  final int passengers;

  SearchParams({
    required this.origin,
    required this.destination,
    required this.date,
    this.shipId,
    this.passengers = 1,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SearchParams &&
        other.origin == origin &&
        other.destination == destination &&
        other.date == date &&
        other.shipId == shipId &&
        other.passengers == passengers;
  }

  @override
  int get hashCode => Object.hash(origin, destination, date, shipId, passengers);
}

class BookingState {
  final Schedule? selectedSchedule;
  final List<String> selectedSeats;
  final double totalPrice;
  final String? promoCode;
  final double discountAmount;

  const BookingState({
    this.selectedSchedule,
    this.selectedSeats = const [],
    this.totalPrice = 0,
    this.promoCode,
    this.discountAmount = 0,
  });

  double get finalPrice => totalPrice - discountAmount;

  BookingState copyWith({
    Schedule? selectedSchedule,
    List<String>? selectedSeats,
    double? totalPrice,
    String? promoCode,
    double? discountAmount,
  }) {
    return BookingState(
      selectedSchedule: selectedSchedule ?? this.selectedSchedule,
      selectedSeats: selectedSeats ?? this.selectedSeats,
      totalPrice: totalPrice ?? this.totalPrice,
      promoCode: promoCode ?? this.promoCode,
      discountAmount: discountAmount ?? this.discountAmount,
    );
  }
}

final bookingStateProvider =
    StateNotifierProvider<BookingStateNotifier, BookingState>((ref) {
      return BookingStateNotifier();
    });

class BookingStateNotifier extends StateNotifier<BookingState> {
  BookingStateNotifier() : super(const BookingState());

  void selectSchedule(Schedule schedule) {
    state = const BookingState().copyWith(
      selectedSchedule: schedule,
    );
  }

  void toggleSeat(String seatNumber) {
    final currentSeats = List<String>.from(state.selectedSeats);
    if (currentSeats.contains(seatNumber)) {
      currentSeats.remove(seatNumber);
    } else {
      currentSeats.add(seatNumber);
    }
    final price = state.selectedSchedule?.price ?? 0;
    final newTotalPrice = currentSeats.length * price;
    
    // Recalculate discount if promo exists
    double newDiscount = 0;
    if (state.promoCode != null) {
      newDiscount = _calculateDiscount(state.promoCode!, newTotalPrice);
    }

    state = state.copyWith(
      selectedSeats: currentSeats,
      totalPrice: newTotalPrice,
      discountAmount: newDiscount,
    );
  }

  Future<bool> applyPromoCode(String code, WidgetRef ref) async {
    if (code.isEmpty) return false;
    
    final service = ref.read(supabaseServiceProvider);
    final promoData = await service.validatePromoCode(code);

    if (promoData != null) {
      double discount = 0;
      final type = promoData['discount_type'] as String;
      final value = (promoData['discount_value'] as num).toDouble();

      if (type == 'PERCENTAGE') {
        discount = state.totalPrice * (value / 100);
      } else if (type == 'FIXED') {
        discount = value;
      }

      state = state.copyWith(
        promoCode: code.toUpperCase(),
        discountAmount: discount,
      );
      return true;
    }
    
    // Fallback to mock for testing if no DB match (optional, but good for local dev)
    final mockDiscount = _calculateDiscount(code, state.totalPrice);
    if (mockDiscount > 0) {
      state = state.copyWith(
        promoCode: code.toUpperCase(),
        discountAmount: mockDiscount,
      );
      return true;
    }

    return false;
  }

  double _calculateDiscount(String code, double amount) {
    // Mock promo codes
    switch (code.toUpperCase()) {
      case 'PORTIFY10':
        return amount * 0.10;
      case 'WELCOME20':
        return amount * 0.20;
      case 'FREESHIP':
        return 50.0; // Fixed discount
      default:
        return 0;
    }
  }

  void clearSelection() {
    state = const BookingState();
  }
}
