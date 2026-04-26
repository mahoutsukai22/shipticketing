import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/models.dart';

class SupabaseService {
  static const String supabaseUrl = 'https://jkmpjhdjupmxutygnkhs.supabase.co';
  static const String supabaseKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImprbXBqaGRqdXBteHV0eWdua2hzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYzNTk4MzQsImV4cCI6MjA5MTkzNTgzNH0.haz3VUdEBcbaOBMojjt5uup4Dfba0EwVXfYd8s99JDE';

  late SupabaseClient _client;

  static final SupabaseService _instance = SupabaseService._internal();

  factory SupabaseService() => _instance;

  SupabaseService._internal();

  Future<void> init() async {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
    _client = Supabase.instance.client;
  }

  SupabaseClient get client => _client;

  User? get currentUser => _client.auth.currentUser;

  bool get isLoggedIn => currentUser != null;

  Stream<User?> get authStateChanges =>
      _client.auth.onAuthStateChange.map((event) => event.session?.user);

  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final response = await _client
          .from('users')
          .select()
          .eq('auth_id', user.id)
          .maybeSingle();
      return response;
    } catch (e) {
      return null;
    }
  }

  Future<String?> uploadAvatar(Uint8List bytes, String fileName) async {
    final user = currentUser;
    if (user == null) return null;

    // Create a unique path for the user
    final fileExt = fileName.split('.').last;
    final path = '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

    try {
      // 1. Upload to 'profiles' bucket
      await _client.storage.from('profiles').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(upsert: true),
      );

      // 2. Get Public URL
      final imageUrl = _client.storage.from('profiles').getPublicUrl(path);

      // 3. Update the profile_url in your users table
      await updateUserProfile(profileUrl: imageUrl);

      return imageUrl;
    } catch (e) {
      print('Error uploading avatar: $e');
      return null;
    }
  }

  Future<void> updateUserProfile({
    String? name,
    String? profileUrl,
    String? phone,
    String? bio,
    Map<String, dynamic>? settings,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final updates = {
      if (name != null) 'name': name,
      if (profileUrl != null) 'profile_url': profileUrl,
      if (phone != null) 'phone': phone,
      if (bio != null) 'bio': bio,
      if (settings != null) 'settings': settings,
      'updated_at': DateTime.now().toIso8601String(),
    };

    await _client.from('users').update(updates).eq('auth_id', user.id);
  }

  Future<Session?> signUp({
    required String email,
    required String password,
    String? name,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: name != null ? {'name': name} : null,
    );
    return response.session;
  }

  Future<Session?> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    return response.session;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  Future<List<Port>> getPorts() async {
    final response = await _client.from('ports').select().order('name');
    return (response as List)
        .map((json) => Port.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<ShipCategory>> getCategories() async {
    try {
      final response = await _client.from('categories').select().order('name');
      return (response as List)
          .map((json) => ShipCategory.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Ship>> getShips({String? categoryId}) async {
    var query = _client.from('vessels').select('*, categories(*)');
    if (categoryId != null && categoryId.isNotEmpty) {
      query = query.eq('category_id', categoryId);
    }
    final response = await query.order('name');
    return (response as List)
        .map((json) => Ship.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<List<BusRoute>> getRoutes() async {
    final response = await _client.from('ports').select();
    return (response as List)
        .map(
          (json) => BusRoute(
            id: json['id'] as String,
            origin: json['city'] as String? ?? json['name'] as String,
            destination: json['name'] as String,
          ),
        )
        .toList();
  }

  Future<List<Schedule>> getSchedules({
    String? origin,
    String? destination,
    DateTime? date,
    String? shipId,
    int? passengers,
    String? id,
  }) async {
    const String selectQuery =
        '*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))';

    try {
      var query = _client.from('trip_schedules').select(selectQuery);

      if (id != null) {
        query = query.eq('id', id);
      }

      if (shipId != null && shipId.isNotEmpty) {
        query = query.eq('vessel_id', shipId);
      }

      if (date != null) {
        final startOfDay = DateTime(date.year, date.month, date.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));
        query = query
            .gte('departure_time', startOfDay.toIso8601String())
            .lt('departure_time', endOfDay.toIso8601String());
      } else {
        final now = DateTime.now();
        final startOfToday = DateTime(now.year, now.month, now.day);
        query = query.gte('departure_time', startOfToday.toIso8601String());
      }

      final response = await query.order('departure_time');
      var list = response as List;

      var schedules = list
          .map((json) => Schedule.fromJson(json as Map<String, dynamic>))
          .toList();

      // Filtering for origin/destination
      if ((origin != null && origin.isNotEmpty) ||
          (destination != null && destination.isNotEmpty)) {
        schedules = schedules.where((s) {
          final originMatch = origin == null ||
              origin.isEmpty ||
              s.originPortId == origin ||
              (s.originPort?.name.toLowerCase().contains(origin.toLowerCase()) ??
                  false) ||
              (s.originPort?.city.toLowerCase().contains(origin.toLowerCase()) ??
                  false);

          final destMatch = destination == null ||
              destination.isEmpty ||
              s.destinationPortId == destination ||
              (s.destinationPort?.name
                      .toLowerCase()
                      .contains(destination.toLowerCase()) ??
                  false) ||
              (s.destinationPort?.city
                      .toLowerCase()
                      .contains(destination.toLowerCase()) ??
                  false);

          return originMatch && destMatch;
        }).toList();
      }

      // Filter by passengers if provided
      if (passengers != null && passengers > 0) {
        schedules =
            schedules.where((s) => s.availableSeats >= passengers).toList();
      }

      return schedules;
    } catch (e) {
      return [];
    }
  }

  Future<List<Schedule>> searchSchedules({
    required String origin,
    required String destination,
    required DateTime date,
  }) async {
    return getSchedules(origin: origin, destination: destination, date: date);
  }

  Future<List<Seat>> getSeats({required String scheduleId}) async {
    final response = await _client
        .from('seats')
        .select()
        .eq('schedule_id', scheduleId)
        .order('seat_number');

    var list = response as List;

    if (list.isEmpty) {
      // Auto-populate seats if missing to fix the connection
      final rows = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];
      final cols = [1, 2, 3, 4];
      final List<Map<String, dynamic>> newSeats = [];

      for (var row in rows) {
        for (var col in cols) {
          newSeats.add({
            'schedule_id': scheduleId,
            'seat_number': '$row$col',
            'is_booked': false,
          });
        }
      }

      try {
        await _client.from('seats').insert(newSeats);
        final secondResponse = await _client
            .from('seats')
            .select()
            .eq('schedule_id', scheduleId)
            .order('seat_number');
        list = secondResponse as List;
      } catch (e) {
        // Silently fail if insertion is not allowed by RLS
      }
    }

    return list
        .map((json) => Seat.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<bool> checkSeatsAvailability({
    required String scheduleId,
    required List<String> seatNumbers,
  }) async {
    final response = await _client
        .from('seats')
        .select()
        .eq('schedule_id', scheduleId)
        .inFilter('seat_number', seatNumbers)
        .eq('is_booked', false);

    return (response as List).length == seatNumbers.length;
  }

  Future<Booking> createBooking({
    required String scheduleId,
    required List<String> seatNumbers,
    required double totalPrice,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('Please login to complete your booking');
    }

    if (seatNumbers.isEmpty) {
      throw Exception('Please select at least one seat');
    }

    // Use a transaction-like approach or parallel execution for speed
    final isAvailable = await checkSeatsAvailability(
      scheduleId: scheduleId,
      seatNumbers: seatNumbers,
    );

    if (!isAvailable) {
      throw Exception(
        'Some seats are no longer available. Please refresh and try again.',
      );
    }

    try {
      // 1. Create the booking
      final bookingResponse = await _client
          .from('bookings')
          .insert({
            'user_id': user.id,
            'schedule_id': scheduleId,
            'total_price': totalPrice,
            'created_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single();

      final bookingId = bookingResponse['id'].toString();

      // 2. Batch insert booking_seats
      final bookingSeatsEntries = seatNumbers.map((seat) => {
        'booking_id': bookingId,
        'seat_number': seat,
      }).toList();
      
      await _client.from('booking_seats').insert(bookingSeatsEntries);

      // 3. Mark seats as booked in the seats table
      await _client.from('seats').update({'is_booked': true}).match({
        'schedule_id': scheduleId,
      }).inFilter('seat_number', seatNumbers);

      // 4. Update available_seats count on the schedule
      // We fetch current count to be safe, or just decrement if we trust the state
      final scheduleRes = await _client.from('trip_schedules').select('available_seats').eq('id', scheduleId).single();
      final currentAvailable = scheduleRes['available_seats'] as int;
      
      await _client.from('trip_schedules').update({
        'available_seats': currentAvailable - seatNumbers.length
      }).eq('id', scheduleId);

      // 5. Fetch full booking details for the return object
      final bookings = await _client
          .from('bookings')
          .select(
            '*, trip_schedules(*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))), booking_seats(*)',
          )
          .eq('id', bookingId);

      return Booking.fromJson(Map<String, dynamic>.from(bookings.first));
    } catch (e) {
      throw Exception('Booking failed: $e');
    }
  }

  Future<List<Booking>> getUserBookings() async {
    final user = currentUser;
    if (user == null) {
      return [];
    }

    try {
      final response = await _client
          .from('bookings')
          .select(
            '*, trip_schedules(*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))), booking_seats(*)',
          )
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      return (response as List).map((json) {
        return Booking.fromJson(json as Map<String, dynamic>);
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<Booking?> getBooking({required String bookingId}) async {
    final response = await _client
        .from('bookings')
        .select(
          '*, trip_schedules(*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))), booking_seats(*)',
        )
        .eq('id', bookingId);

    if (response.isEmpty) {
      return null;
    }

    return Booking.fromJson(Map<String, dynamic>.from(response.first));
  }

  Future<bool> cancelBooking({required String bookingId}) async {
    try {
      final booking = await getBooking(bookingId: bookingId);
      if (booking == null) {
        return false;
      }

      if (booking.schedule != null) {
        // 1. Release seats
        await _client.from('seats').update({'is_booked': false}).match({
          'schedule_id': booking.scheduleId,
        }).inFilter('seat_number', booking.seats);

        // 2. Update available_seats count on the schedule
        final scheduleRes = await _client.from('trip_schedules').select('available_seats').eq('id', booking.scheduleId).single();
        final currentAvailable = scheduleRes['available_seats'] as int;
        
        await _client.from('trip_schedules').update({
          'available_seats': currentAvailable + booking.seats.length
        }).eq('id', booking.scheduleId);
      }

      // 3. Delete associations and booking record
      await _client.from('booking_seats').delete().eq('booking_id', bookingId);
      await _client.from('bookings').delete().eq('id', bookingId);

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> saveSchedule(Schedule schedule) async {
    final user = currentUser;
    if (user == null) return;

    final existing = await _client
        .from('saved_trips')
        .select()
        .eq('user_id', user.id)
        .eq('schedule_id', schedule.id)
        .maybeSingle();

    if (existing == null) {
      await _client.from('saved_trips').insert({
        'user_id': user.id,
        'schedule_id': schedule.id,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> unsaveSchedule(String scheduleId) async {
    final user = currentUser;
    if (user == null) return;

    await _client
        .from('saved_trips')
        .delete()
        .eq('user_id', user.id)
        .eq('schedule_id', scheduleId);
  }

  Future<List<Schedule>> getSavedTrips() async {
    final user = currentUser;
    if (user == null) return [];

    try {
      final saved = await _client
          .from('saved_trips')
          .select('schedule_id, created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (saved.isEmpty) return [];

      final scheduleIds = saved.map((s) => s['schedule_id'] as String).toList();

      final schedules = await _client
          .from('trip_schedules')
          .select(
            '*, origin_port:ports!trip_schedules_origin_port_id_fkey(*), destination_port:ports!trip_schedules_destination_port_id_fkey(*), ships:vessels!trip_schedules_vessel_id_fkey(*, categories(*))',
          )
          .inFilter('id', scheduleIds);

      return (schedules as List)
          .map((json) => Schedule.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> isScheduleSaved(String scheduleId) async {
    final user = currentUser;
    if (user == null) return false;

    final existing = await _client
        .from('saved_trips')
        .select()
        .eq('user_id', user.id)
        .eq('schedule_id', scheduleId)
        .maybeSingle();

    return existing != null;
  }

  Future<List<PaymentMethod>> getPaymentMethods() async {
    final user = currentUser;
    if (user == null) return [];

    try {
      final response = await _client
          .from('payment_methods')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false);
      
      return (response as List)
          .map((json) => PaymentMethod.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addPaymentMethod(PaymentMethod method) async {
    final user = currentUser;
    if (user == null) return;

    if (method.isDefault) {
      await _client.from('payment_methods').update({'is_default': false}).eq('user_id', user.id);
    }

    await _client.from('payment_methods').insert(method.toJson());
  }

  Future<void> deletePaymentMethod(String methodId) async {
    await _client.from('payment_methods').delete().eq('id', methodId);
  }

  Future<Map<String, dynamic>?> validatePromoCode(String code) async {
    try {
      final response = await _client
          .from('promo_codes')
          .select()
          .eq('code', code.toUpperCase())
          .eq('is_active', true)
          .maybeSingle();
      
      if (response == null) return null;

      // Check expiry
      final expiry = DateTime.parse(response['expires_at']);
      if (expiry.isBefore(DateTime.now())) return null;

      return response;
    } catch (e) {
      return null;
    }
  }

  /// Update multiple profile fields at once
  Future<void> updateCompleteProfile({
    required String name,
    String? phone,
    String? bio,
    String? profileUrl,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final updates = {
      'name': name,
      if (phone?.isNotEmpty ?? false) 'phone': phone,
      if (bio?.isNotEmpty ?? false) 'bio': bio,
      if (profileUrl?.isNotEmpty ?? false) 'profile_url': profileUrl,
      'updated_at': DateTime.now().toIso8601String(),
    };

    try {
      await _client.from('users').update(updates).eq('auth_id', user.id);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Delete user account and all associated data
  Future<bool> deleteUserAccount() async {
    final user = currentUser;
    if (user == null) return false;

    try {
      // Delete user profile data
      await _client.from('users').delete().eq('auth_id', user.id);

      // Delete auth user
      await _client.auth.admin.deleteUser(user.id);

      return true;
    } catch (e) {
      print('Error deleting user account: $e');
      return false;
    }
  }

  /// Verify email change (send verification email)
  Future<bool> sendEmailVerification(String newEmail) async {
    try {
      await _client.auth.resetPasswordForEmail(
        newEmail,
        redirectTo: 'com.st-bookings.app://verify-email',
      );
      return true;
    } catch (e) {
      print('Error sending email verification: $e');
      return false;
    }
  }

  /// Check if email already exists
  Future<bool> isEmailTaken(String email) async {
    try {
      final response = await _client
          .from('users')
          .select('id')
          .eq('email', email.toLowerCase())
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Check if phone already exists
  Future<bool> isPhoneTaken(String phone) async {
    try {
      final response = await _client
          .from('users')
          .select('id')
          .eq('phone', phone)
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Get user profile completion percentage
  Future<int> getProfileCompletionPercentage() async {
    final profile = await getUserProfile();
    if (profile == null) return 0;

    int completedFields = 0;
    const totalFields = 6;

    if ((profile['name'] as String?)?.isNotEmpty ?? false) completedFields++;
    if ((profile['email'] as String?)?.isNotEmpty ?? false) completedFields++;
    if ((profile['phone'] as String?)?.isNotEmpty ?? false) completedFields++;
    if ((profile['bio'] as String?)?.isNotEmpty ?? false) completedFields++;
    if ((profile['profile_url'] as String?)?.isNotEmpty ?? false) completedFields++;
    if (profile['auth_id'] != null) completedFields++;

    return ((completedFields / totalFields) * 100).toInt();
  }

  /// Update profile visibility settings
  Future<void> updateProfileVisibility({
    required bool showEmail,
    required bool showPhone,
    required bool showBio,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final settings = {
      'visibility': {
        'email': showEmail,
        'phone': showPhone,
        'bio': showBio,
      },
      'updated_at': DateTime.now().toIso8601String(),
    };

    try {
      final profile = await getUserProfile();
      final currentSettings = profile?['settings'] as Map<String, dynamic>? ?? {};
      currentSettings['visibility'] = settings['visibility'];
      currentSettings['updated_at'] = settings['updated_at'];

      await _client.from('users').update(currentSettings).eq('auth_id', user.id);
    } catch (e) {
      throw Exception('Failed to update visibility settings: $e');
    }
  }

  /// Get profile visibility settings
  Future<Map<String, bool>> getProfileVisibility() async {
    try {
      final profile = await getUserProfile();
      final settings = profile?['settings'] as Map<String, dynamic>? ?? {};
      final visibility = settings['visibility'] as Map<String, dynamic>? ?? {};

      return {
        'email': visibility['email'] as bool? ?? true,
        'phone': visibility['phone'] as bool? ?? true,
        'bio': visibility['bio'] as bool? ?? true,
      };
    } catch (e) {
      return {'email': true, 'phone': true, 'bio': true};
    }
  }

  /// Update user preferences
  Future<void> updateUserPreferences({
    bool? enableNotifications,
    bool? enableNewsletter,
    bool? enablePromotions,
    String? preferredLanguage,
    String? preferredTheme,
  }) async {
    final user = currentUser;
    if (user == null) return;

    try {
      final profile = await getUserProfile();
      final currentSettings = profile?['settings'] as Map<String, dynamic>? ?? {};

      if (enableNotifications != null) {
        currentSettings['notifications_enabled'] = enableNotifications;
      }
      if (enableNewsletter != null) {
        currentSettings['newsletter_enabled'] = enableNewsletter;
      }
      if (enablePromotions != null) {
        currentSettings['promotions_enabled'] = enablePromotions;
      }
      if (preferredLanguage != null) {
        currentSettings['language'] = preferredLanguage;
      }
      if (preferredTheme != null) {
        currentSettings['theme'] = preferredTheme;
      }

      currentSettings['updated_at'] = DateTime.now().toIso8601String();

      await _client.from('users').update({
        'settings': currentSettings,
      }).eq('auth_id', user.id);
    } catch (e) {
      throw Exception('Failed to update preferences: $e');
    }
  }

  /// Get user preferences
  Future<Map<String, dynamic>> getUserPreferences() async {
    try {
      final profile = await getUserProfile();
      final settings = profile?['settings'] as Map<String, dynamic>? ?? {};

      return {
        'notifications_enabled': settings['notifications_enabled'] as bool? ?? true,
        'newsletter_enabled': settings['newsletter_enabled'] as bool? ?? false,
        'promotions_enabled': settings['promotions_enabled'] as bool? ?? true,
        'language': settings['language'] as String? ?? 'en',
        'theme': settings['theme'] as String? ?? 'light',
      };
    } catch (e) {
      return {
        'notifications_enabled': true,
        'newsletter_enabled': false,
        'promotions_enabled': true,
        'language': 'en',
        'theme': 'light',
      };
    }
  }

  /// Delete profile picture
  Future<bool> deleteProfilePicture() async {
    final user = currentUser;
    if (user == null) return false;

    try {
      // Get current profile
      final profile = await getUserProfile();
      final profileUrl = profile?['profile_url'] as String?;

      if (profileUrl == null || profileUrl.isEmpty) return true;

      // Extract file path from URL
      final uri = Uri.parse(profileUrl);
      final pathSegments = uri.pathSegments;

      if (pathSegments.length >= 2) {
        final filePath = '${pathSegments[pathSegments.length - 2]}/${pathSegments.last}';

        // Delete from storage
        await _client.storage.from('profiles').remove([filePath]);

        // Update profile
        await updateUserProfile(profileUrl: '');

        return true;
      }

      return false;
    } catch (e) {
      print('Error deleting profile picture: $e');
      return false;
    }
  }

  /// Validate profile data before saving
  Map<String, String>? validateProfileData({
    String? name,
    String? phone,
    String? bio,
  }) {
    final errors = <String, String>{};

    if (name != null && name.isEmpty) {
      errors['name'] = 'Name cannot be empty';
    } else if (name != null && name.length < 2) {
      errors['name'] = 'Name must be at least 2 characters';
    } else if (name != null && name.length > 100) {
      errors['name'] = 'Name cannot exceed 100 characters';
    }

    if (phone != null && phone.isNotEmpty) {
      if (!RegExp(r'^[\d\s\-\+\(\)]+$').hasMatch(phone)) {
        errors['phone'] = 'Invalid phone number format';
      } else if (phone.replaceAll(RegExp(r'[^\d]'), '').length < 7) {
        errors['phone'] = 'Phone number must have at least 7 digits';
      }
    }

    if (bio != null && bio.length > 500) {
      errors['bio'] = 'Bio cannot exceed 500 characters';
    }

    return errors.isEmpty ? null : errors;
  }

  /// Export user data
  Future<Map<String, dynamic>?> exportUserData() async {
    try {
      final profile = await getUserProfile();
      final bookings = await getUserBookings();
      final savedTrips = await getSavedTrips();
      final paymentMethods = await getPaymentMethods();

      return {
        'profile': profile,
        'bookings': bookings.map((b) => b.toJson()).toList(),
        'saved_trips': savedTrips.map((s) => s.toJson()).toList(),
        'payment_methods': paymentMethods.map((p) => p.toJson()).toList(),
        'export_date': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error exporting user data: $e');
      return null;
    }
  }
}
