import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../services/app_theme.dart';
import '../../../services/providers.dart';
import '../providers/home_providers.dart';

class SearchSection extends ConsumerStatefulWidget {
  const SearchSection({super.key});

  @override
  ConsumerState<SearchSection> createState() => _SearchSectionState();
}

class _SearchSectionState extends ConsumerState<SearchSection> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _swapPorts() {
    final searchData = ref.read(homeSearchProvider);
    ref.read(homeSearchProvider.notifier).state = searchData.copyWith(
      fromPort: searchData.toPort,
      toPort: searchData.fromPort,
    );
  }

  void _showPortPicker(String title, bool isOrigin, List<Port> ports) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: ports.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final port = ports[index];
                  return ListTile(
                    title: Text(port.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${port.city}, ${port.country}'),
                    leading: const Icon(Icons.location_on_outlined, color: AppTheme.primaryColor),
                    onTap: () {
                      final current = ref.read(homeSearchProvider);
                      ref.read(homeSearchProvider.notifier).state = isOrigin 
                          ? current.copyWith(fromPort: port) 
                          : current.copyWith(toPort: port);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchData = ref.watch(homeSearchProvider);
    final portsAsync = ref.watch(portsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  children: [
                    _buildField(
                      label: 'From Port',
                      value: searchData.fromPort?.name ?? 'Select Origin',
                      icon: Icons.sailing_outlined,
                      onTap: () => portsAsync.whenData((ports) => _showPortPicker('Origin Port', true, ports)),
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      label: 'To Port',
                      value: searchData.toPort?.name ?? 'Select Destination',
                      icon: Icons.location_on_outlined,
                      onTap: () => portsAsync.whenData((ports) => _showPortPicker('Destination Port', false, ports)),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  child: GestureDetector(
                    onTap: _swapPorts,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.swap_vert, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildField(
              label: 'Departure Date',
              value: DateFormat('EEEE, d MMMM yyyy').format(searchData.date),
              icon: Icons.calendar_today_outlined,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: searchData.date,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  ref.read(homeSearchProvider.notifier).state = searchData.copyWith(date: picked);
                }
              },
            ),
            const SizedBox(height: 24),
            ScaleTransition(
              scale: _scaleAnimation,
              child: SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: searchData.isValid
                      ? () async {
                          _animationController.forward().then((_) => _animationController.reverse());
                          final queryParams = {
                            'origin': searchData.fromPort!.city,
                            'destination': searchData.toPort!.city,
                            'date': searchData.date.toIso8601String(),
                          };
                          context.push(
                            Uri(path: '/schedules-nav', queryParameters: queryParams).toString(),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 8,
                    shadowColor: AppTheme.primaryColor.withOpacity(0.4),
                  ),
                  child: const Text(
                    'Search Trips',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({required String label, required String value, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                  Text(
                    value, 
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
