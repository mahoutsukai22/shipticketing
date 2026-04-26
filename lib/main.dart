import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/models.dart';
import 'services/app_theme.dart';
import 'services/supabase_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/presentations/home_screen.dart';
import 'screens/schedule/presentations/schedule_screen.dart';
import 'screens/seat/presentations/seat_selection_screen.dart';
import 'screens/bookings/widgets/booking_summary_screen.dart';
import 'screens/payments/presentations/payment_screen.dart';
import 'screens/tickets/presentations/ticket_screen.dart';
import 'screens/profile/presentations/profile_screen.dart';
import 'screens/profile/presentations/saved_trips_screen.dart';
import 'screens/profile/presentations/payment_methods_screen.dart';
import 'screens/bookings/presentations/bookings_screen.dart';
import 'widgets/bottom_nav_scaffold.dart';

// Listener to refresh the router when auth state changes
class AuthRefreshListenable extends ChangeNotifier {
  AuthRefreshListenable() {
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      notifyListeners();
    });
  }
}

int _getCurrentIndex(String location) {
  if (location.startsWith('/home')) {
    return 0;
  }
  if (location.startsWith('/schedules') || location == '/schedules-nav') {
    return 1;
  }
  if (location.startsWith('/bookings') || location.startsWith('/ticket')) {
    return 2;
  }
  if (location.startsWith('/profile')) {
    return 3;
  }
  return 0;
}

Widget _buildScaffold(String location, Widget child) {
  return BottomNavScaffold(
    currentIndex: _getCurrentIndex(location),
    child: child,
  );
}

final _router = GoRouter(
  initialLocation: '/home',
  refreshListenable: AuthRefreshListenable(),
  redirect: (context, state) {
    final isLoggedIn = SupabaseService().isLoggedIn;
    final isLoggingIn = state.uri.path == '/login';
    final isRegistering = state.uri.path == '/register';

    if (!isLoggedIn && !isLoggingIn && !isRegistering) {
      return '/login';
    }

    if (isLoggedIn && (isLoggingIn || isRegistering)) {
      return '/home';
    }

    return null;
  },
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return _buildScaffold(state.uri.toString(), child);
      },
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/schedules-nav',
          builder: (context, state) {
            return ScheduleScreen(
              origin: state.uri.queryParameters['origin'] ?? '',
              destination: state.uri.queryParameters['destination'] ?? '',
              date:
                  DateTime.tryParse(state.uri.queryParameters['date'] ?? '') ??
                  DateTime.now(),
              shipId: state.uri.queryParameters['shipId'],
              categoryId: state.uri.queryParameters['categoryId'],
              passengers: int.tryParse(state.uri.queryParameters['passengers'] ?? '1') ?? 1,
              schedules: const [],
            );
          },
        ),
        GoRoute(
          path: '/bookings',
          builder: (context, state) => const BookingsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(
      path: '/saved-trips',
      builder: (context, state) => const SavedTripsScreen(),
    ),
    GoRoute(
      path: '/payment-methods',
      builder: (context, state) => const PaymentMethodsScreen(),
    ),
    GoRoute(
      path: '/schedules',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return ScheduleScreen(
          origin: extra?['origin'] as String? ?? '',
          destination: extra?['destination'] as String? ?? '',
          date: extra?['date'] as DateTime? ?? DateTime.now(),
          shipId: extra?['shipId'] as String?,
          passengers: extra?['passengers'] as int? ?? 1,
          schedules:
              (extra?['schedules'] as List?)?.cast<Schedule>() ?? const [],
        );
      },
    ),
    GoRoute(
      path: '/seats',
      builder: (context, state) {
        final schedule = state.extra as Schedule;
        return SeatSelectionScreen(schedule: schedule);
      },
    ),
    GoRoute(
      path: '/summary',
      builder: (context, state) => const BookingSummaryScreen(),
    ),
    GoRoute(
      path: '/payment',
      builder: (context, state) => const PaymentScreen(),
    ),
    GoRoute(
      path: '/ticket',
      builder: (context, state) {
        final booking = state.extra as Booking;
        return TicketScreen(booking: booking);
      },
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Portify',
      theme: AppTheme.lightTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final service = SupabaseService();
  await service.init();

  runApp(const ProviderScope(child: MyApp()));
}
