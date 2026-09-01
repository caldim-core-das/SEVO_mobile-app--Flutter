import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../domain/catalog_models.dart';
import '../../domain/catalog_providers.dart';

/// "Browse Services" screen — every scheduled-service category (AC &
/// Appliances, Electrician/Plumbing/Carpentry, Deep Cleaning, Goods &
/// Transport, Mason, Paintings, etc), excluding the grocery catalog which
/// has its own direct entry point from Home. Reached by tapping the
/// "Services" quick-access tile on Home.
class AllServicesScreen extends ConsumerWidget {
  const AllServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Services'),
      ),
      body: categoriesAsync.when(
        loading: () => GridView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: 6,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 1.3,
          ),
          itemBuilder: (context, index) => const ShimmerCard(height: 110),
        ),
        error: (err, st) => Center(
          child: ErrorStateWidget(
            message: 'Could not load services.',
            onRetry: () => ref.refresh(categoriesProvider),
          ),
        ),
        data: (categories) {
          final services = categories
              .where((c) => c.flowType == CatalogFlowType.serviceBooking)
              // "Consistency Category" (id 20 / slug "consistency-cat") is a
              // backend test/QA artifact, not a real customer-facing
              // category — never show it in the browse-services grid.
              .where((c) =>
                  c.id != 20 &&
                  !c.slug.toLowerCase().contains('consistency') &&
                  !c.name.toLowerCase().contains('consistency'))
              .toList();

          if (services.isEmpty) {
            return const EmptyStateWidget(
              title: 'No Services Found',
              subtitle: 'We are currently expanding our service offerings.',
              emoji: '🛠️',
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: services.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.3,
            ),
            itemBuilder: (context, index) =>
                _ServiceCategoryTile(category: services[index]),
          );
        },
      ),
    );
  }
}

class _ServiceCategoryTile extends StatelessWidget {
  const _ServiceCategoryTile({required this.category});

  final Category category;

  IconData _mapIcon(String slug, String name) {
    final s = '$slug $name'.toLowerCase();
    if (s.contains('ac') || s.contains('appliance')) return Icons.ac_unit_rounded;
    if (s.contains('clean')) return Icons.cleaning_services_rounded;
    if (s.contains('pest')) return Icons.pest_control_rounded;
    if (s.contains('plumb') || s.contains('electric') || s.contains('carpenter')) {
      return Icons.build_rounded;
    }
    if (s.contains('good') || s.contains('transport') || s.contains('truck')) {
      return Icons.local_shipping_rounded;
    }
    if (s.contains('mason') || s.contains('construct')) return Icons.foundation_rounded;
    if (s.contains('paint')) return Icons.format_paint_rounded;
    return Icons.home_repair_service_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final icon = _mapIcon(category.slug, category.name);

    return GestureDetector(
      onTap: () => context.push('/categories/${category.slug}', extra: category),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border, width: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.serviceBlueLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.serviceBlue, size: 24),
            ),
            Text(
              category.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
