import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfileAsync = ref.watch(userProfileProvider);
    final authState = ref.watch(authStateProvider);
    final authUser = authState.value;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Row(
        children: [
          // User Avatar with Status Ring
          GestureDetector(
            onTap: () => context.push('/profile'),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.primaryColor.withOpacity(0.3),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: userProfileAsync.when(
                data: (profile) => CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  backgroundImage: (profile?['profile_url'] != null)
                      ? NetworkImage(profile!['profile_url'])
                      : profile?['profile_url'] != null && profile!['profile_url'].toString().isNotEmpty
                          ? NetworkImage(profile['profile_url'])
                          : const NetworkImage('https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?q=80&w=200&auto=format&fit=crop'),
                  child: (profile?['profile_url'] == null && authUser == null)
                      ? const Icon(Icons.person, color: AppTheme.primaryColor)
                      : null,
                ),
                loading: () => const CircleAvatar(radius: 24, backgroundColor: Colors.white),
                error: (_, __) => const CircleAvatar(radius: 24, backgroundColor: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 16),
          
          // Welcome Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                userProfileAsync.when(
                  data: (profile) => Text(
                    'Good morning, ${profile?['name'] ?? authUser?.email?.split('@')[0] ?? 'Traveler'} 👋',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  loading: () => Text(
                    'Good morning, ${authUser?.email?.split('@')[0] ?? 'Traveler'} 👋',
                    style: const TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  error: (_, __) => Text(
                    'Good morning, ${authUser?.email?.split('@')[0] ?? 'Traveler'} 👋',
                    style: const TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const Text(
                  'Where are you sailing today?',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
