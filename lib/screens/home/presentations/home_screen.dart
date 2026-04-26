import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../widgets/home_header.dart';
import '../widgets/search_section.dart';
import '../widgets/quick_actions.dart';
import '../widgets/promo_banner.dart';
import '../widgets/featured_routes.dart';
import '../widgets/recent_searches.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(portsProvider);
            // Add other provider invalidations if needed
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Header
              const SliverToBoxAdapter(
                child: HomeHeader(),
              ),

              // Search Section (Floating Card)
              const SliverToBoxAdapter(
                child: SearchSection(),
              ),

              // Quick Actions
              const SliverToBoxAdapter(
                child: QuickActionsSection(),
              ),

              // Promo Banner
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 32),
                  child: PromoBanner(),
                ),
              ),

              // Featured Routes
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 32),
                  child: FeaturedRoutes(),
                ),
              ),

              // Recent Searches
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: RecentSearches(),
                ),
              ),
              
              // Bottom spacing
              const SliverToBoxAdapter(
                child: SizedBox(height: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
