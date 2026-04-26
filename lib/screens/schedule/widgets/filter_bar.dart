import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../providers/schedule_providers.dart';

class FilterBar extends ConsumerWidget {
  const FilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(scheduleFilterProvider);
    final portsAsync = ref.watch(portsProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          // Port Filter (Simplified for demo)
          _FilterChip(
            label: 'Ports',
            icon: Icons.place_outlined,
            onTap: () {
              // Show port filter modal
            },
          ),
          const SizedBox(width: 12),
          
          // Time Filter Chips
          _TimeChip(
            label: 'All Day',
            isSelected: filters.timeFilter == TimeFilter.all,
            onTap: () => ref.read(scheduleFilterProvider.notifier).state = filters.copyWith(timeFilter: TimeFilter.all),
          ),
          const SizedBox(width: 8),
          _TimeChip(
            label: 'Morning',
            isSelected: filters.timeFilter == TimeFilter.morning,
            onTap: () => ref.read(scheduleFilterProvider.notifier).state = filters.copyWith(timeFilter: TimeFilter.morning),
          ),
          const SizedBox(width: 8),
          _TimeChip(
            label: 'Afternoon',
            isSelected: filters.timeFilter == TimeFilter.afternoon,
            onTap: () => ref.read(scheduleFilterProvider.notifier).state = filters.copyWith(timeFilter: TimeFilter.afternoon),
          ),
          const SizedBox(width: 8),
          _TimeChip(
            label: 'Night',
            isSelected: filters.timeFilter == TimeFilter.night,
            onTap: () => ref.read(scheduleFilterProvider.notifier).state = filters.copyWith(timeFilter: TimeFilter.night),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TimeChip({required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withOpacity(0.1) : Colors.white,
          border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? AppTheme.primaryColor : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
