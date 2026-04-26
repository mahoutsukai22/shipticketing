import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../models/category.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';

class CategorySection extends ConsumerWidget {
  const CategorySection({super.key});

  void _handleCategorySelect(BuildContext context, WidgetRef ref, ShipCategory category) {
    HapticFeedback.lightImpact();
    final notifier = ref.read(selectedCategoryIdProvider.notifier);
    
    // Toggle logic: If clicking already selected, or 'All', clear the filter
    if (category.id.isEmpty) {
      notifier.state = null;
    } else if (notifier.state == category.id) {
      notifier.state = null; // Toggle off if clicked again
    } else {
      notifier.state = category.id;
      
      // If we are on the Home screen, maybe we want to jump to the schedules screen
      // but usually categories on home just filter the ships below.
      // However, the prompt suggests updating CategorySection to optionally navigate.
      // Let's check the current route.
      final location = GoRouterState.of(context).uri.toString();
      if (location.startsWith('/home')) {
        // Optional: Navigate to schedules filtered by this category
        // For now, let's keep it filtering the home screen vessels as requested in key_knowledge
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategoryId = ref.watch(selectedCategoryIdProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Categories',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.8,
                ),
              ),
              if (selectedCategoryId != null)
                TextButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ref.read(selectedCategoryIdProvider.notifier).state = null;
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text(
                    'Clear',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 110,
          child: categoriesAsync.when(
            data: (categories) {
              final allCategories = [
                ShipCategory(id: '', name: 'All', iconName: 'grid_view_rounded'),
                ...categories,
              ];

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: allCategories.length,
                itemBuilder: (context, index) {
                  final category = allCategories[index];
                  final isSelected = (category.id.isEmpty && selectedCategoryId == null) || 
                                    (category.id == selectedCategoryId);
                  
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: GestureDetector(
                      onTap: () => _handleCategorySelect(context, ref, category),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: isSelected ? [
                                BoxShadow(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                )
                              ] : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                              border: Border.all(
                                color: isSelected 
                                  ? AppTheme.primaryColor 
                                  : Colors.black.withValues(alpha: 0.05),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              _getIconData(category.iconName),
                              color: isSelected ? Colors.white : AppTheme.textSecondary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            category.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 5,
              itemBuilder: (_, __) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              ),
            ),
            error: (e, _) => Center(
              child: Text(
                'Failed to load categories',
                style: TextStyle(color: AppTheme.errorColor.withValues(alpha: 0.7), fontSize: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }


  IconData _getIconData(String iconName) {
    final normalizedIconName = iconName.toLowerCase();
    
    switch (normalizedIconName) {
      case 'express':
      case 'bolt_rounded':
        return Icons.bolt_rounded;
      case 'ferry':
      case 'directions_boat_rounded':
        return Icons.directions_boat_filled_rounded;
      case 'cruise':
      case 'sailing_rounded':
        return Icons.sailing_rounded;
      case 'luxury':
      case 'diamond_rounded':
        return Icons.diamond_rounded;
      case 'grid_view_rounded':
      default:
        return Icons.grid_view_rounded;
    }
  }
}
